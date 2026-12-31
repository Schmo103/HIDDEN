class_name Inventory
extends Node
## Everything a character carries: what is in the hands, a bag on the back, what is inside that bag,
## and the pockets. Add it as a child of the character.
##
## Every change goes through take(), move(), hold(), use_up() and drop(), so for online play the
## host can run those and tell everybody the result.

## Anything about what is carried changed.
signal changed
signal taken(item: ItemData, count: int)
## Something was put down or let go.
signal dropped
## Something went from one place to another: a hand, a bag or a pocket.
signal rearranged
## Something could not be picked up. The reason can be shown to the player.
signal refused(reason: String)

@export var pocket_size := Vector2i(6, 2)
## Room for the bag itself. A bag with a bigger shape than this cannot be worn.
@export var back_size := Vector2i(4, 5)
## Things are dropped in front of this, usually the camera.
@export var view: Node3D

@export_group("Weight")
## Up to here weight does not matter.
@export_range(0.0, 200.0, 0.5, "suffix:kg") var comfortable_weight := 18.0
## Nothing more can be picked up beyond this.
@export_range(0.0, 200.0, 0.5, "suffix:kg") var max_weight := 45.0
## Part of the normal speed that is left at the maximum weight.
@export_range(0.1, 1.0, 0.05) var slowest_speed := 0.45

const SOLID_LAYERS := 0b10101
const DROP_DISTANCE := 1.1
const DROP_CLEARANCE := 0.3
const SPILL_HEIGHT := 0.4
const SPILL_RADIUS := 0.25

var pockets: InventoryGrid
var back := InventoryGrid.new(Vector2i.ONE)
var left_hand := HandSlot.new()
var right_hand := HandSlot.new()
## The hand whose item answers to the use key. Its item is the active item.
var active_hand := right_hand:
	set(value):
		active_hand = value
		changed.emit()


func _ready() -> void:
	pockets = InventoryGrid.new(pocket_size)
	back.size = back_size
	back.is_back = true
	left_hand.other = right_hand
	right_hand.other = left_hand


## Returns the Inventory of a character, or null when it has none.
static func of(carrier: Node) -> Inventory:
	if carrier:
		for child in carrier.get_children():
			if child is Inventory:
				return child
	return null


func worn_bag() -> ItemStack:
	return null if back.stacks.is_empty() else back.stacks[0]


## The grids that hold ordinary items, in the order in which they fill up.
func storage() -> Array[InventoryGrid]:
	var grids: Array[InventoryGrid] = []
	if worn_bag():
		grids.append(worn_bag().contents)
	grids.append(pockets)
	return grids


func active_item() -> ItemStack:
	return active_hand.held()


## What is in the hands, the active item first.
func held() -> Array[ItemStack]:
	return active_hand.stacks + active_hand.other.stacks


## Everything carried outside a bag, and what is in the worn bag.
func all_stacks() -> Array[ItemStack]:
	var found := held() + back.stacks
	for grid in storage():
		found += grid.stacks
	return found


func count_of(item: ItemData) -> int:
	var count := 0
	for stack in all_stacks():
		if stack.item == item:
			count += stack.count
	return count


## Takes away some of an item, wherever it is carried.
func spend(item: ItemData, count: int) -> void:
	for stack in all_stacks():
		if stack.item == item and count > 0:
			var used := mini(count, stack.count)
			_remove(stack, used)
			count -= used
	changed.emit()


## Whether a kind of tool is carried, in the hands or put away.
func has_tool(kind: Tool.Kind) -> bool:
	return all_stacks().any(func(stack: ItemStack) -> bool: return kind in stack.item.tools)


## How fast somebody works with the best tool of a kind in their hands.
func tool_speed(kind: Tool.Kind) -> float:
	var best := 0.0
	for stack in held():
		if kind in stack.item.tools:
			best = maxf(best, stack.item.tool_speed)
	return best if best > 0.0 else 1.0


## What doing it this way sounds like, with the tool that is in the hands.
func work_sound(way: ToolWay) -> SoundDef:
	for stack in held():
		if way.tool in stack.item.tools and stack.item.work_sound:
			return stack.item.work_sound
	return way.sound


func weight() -> float:
	return back.weight() + pockets.weight() + left_hand.weight() + right_hand.weight()


## 1 at a comfortable weight, and less when overloaded.
func speed_factor() -> float:
	var overload := inverse_lerp(comfortable_weight, max_weight, weight())
	return lerpf(1.0, slowest_speed, clampf(overload, 0.0, 1.0))


## Picks up as many as fit and returns how many that were. The given stack itself is not changed.
## Tools go to a free hand. So does anything that fits nowhere else, unless `into_hands` is false.
func take(stack: ItemStack, into_hands := true) -> int:
	var liftable := _count_liftable(stack)
	if liftable == 0:
		refused.emit("%s is too heavy to carry as well" % stack.item.name)
		return 0
	var left := _fill_stacks(stack.item, liftable)
	while left > 0:
		var part := stack.portion(mini(left, stack.item.max_stack))
		if not _place_anywhere(part, into_hands):
			break
		left -= part.count
	var amount := liftable - left
	if amount > 0:
		taken.emit(stack.item, amount)
		changed.emit()
	if amount < stack.count:
		refused.emit(_reason_left_behind(stack, liftable))
	return amount


## Takes what is left of a number of parts. What does not fit lands on the floor around a point.
func take_parts(parts: Dictionary[ItemData, int], share: float, at: Vector3) -> void:
	for item in parts:
		var stack := ItemStack.new(item, ceili(parts[item] * share))
		if stack.count == 0:
			continue
		stack.count -= take(stack, false)
		if stack.count > 0:
			var offset := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * SPILL_RADIUS
			Collectable.spawn(stack, owner.get_parent(), at + offset + Vector3.UP * SPILL_HEIGHT)


## Takes a carried stack in a hand, the active one if none is given. What was there is put away,
## and when there is no room for that, nothing happens.
func hold(stack: ItemStack, hand := active_hand) -> bool:
	if stack in hand.stacks:
		return true
	var moved: Array[ItemStack] = [stack]
	moved.append_array(hand.stacks)
	for other in hand.other.stacks:
		if other != stack and (stack.item.two_handed or other.item.two_handed):
			moved.append(other)
	var places := moved.map(_place_of)
	for each in moved:
		grid_of(each).remove(each)
	hand.place(stack, Vector2i.ZERO, 0)
	for each in moved.slice(1):
		if not _put_in_storage(each):
			_put_back(moved, places)
			refused.emit("No room to put away %s" % each.item.name)
			return false
	rearranged.emit()
	changed.emit()
	return true


## Puts something from the hands in a bag or pocket.
func put_away(stack: ItemStack) -> bool:
	var hand := grid_of(stack)
	hand.remove(stack)
	if not _put_in_storage(stack):
		hand.place(stack, Vector2i.ZERO, 0)
		refused.emit("No room to put away %s" % stack.item.name)
		return false
	rearranged.emit()
	changed.emit()
	return true


## Uses part of the charge of a carried item. The item is gone once that is empty.
func use_up(stack: ItemStack, charge := 1.0) -> void:
	stack.charge -= charge
	if stack.charge < ItemStack.EMPTY:
		stack.charge = 1.0
		_remove(stack, 1)
	changed.emit()


func can_move(stack: ItemStack, count: int, to: InventoryGrid, cell: Vector2i, turns: int) -> bool:
	var ignored := stack if count == stack.count else null
	return to.can_place(stack, cell, turns, ignored) or to.stack_to_fill(stack, cell, turns) != null


## Moves some of a carried stack to a place in one of the grids, or on top of the same kind of item.
func move(stack: ItemStack, count: int, to: InventoryGrid, cell: Vector2i, turns: int) -> bool:
	if not can_move(stack, count, to, cell, turns):
		return false
	var other := to.stack_to_fill(stack, cell, turns)
	if other:
		count = mini(count, other.room())
		other.count += count
		_remove(stack, count)
	elif count < stack.count:
		_remove(stack, count)
		to.place(stack.portion(count), cell, turns)
	else:
		_remove(stack, count)
		to.place(stack, cell, turns)
	rearranged.emit()
	changed.emit()
	return true


## Moves as much of a stack as fits to the other storage grid.
func move_across(stack: ItemStack) -> bool:
	for to in storage():
		if stack in to.stacks:
			continue
		var left := _fill_grid(to, stack.item, stack.count)
		if left > 0 and to.place_anywhere(stack.portion(left)):
			left = 0
		if left < stack.count:
			_remove(stack, stack.count - left)
			rearranged.emit()
			changed.emit()
			return true
	return false


## Puts some of a carried stack in the world, in front of the view, and returns what lies there now.
func drop(stack: ItemStack, count := stack.count) -> LooseProp:
	var part := stack.portion(count)
	_remove(stack, count)
	var prop := Collectable.spawn(part, owner.get_parent(), _drop_position())
	dropped.emit()
	changed.emit()
	return prop


## The grid a carried stack lies in, or null when it is not carried.
func grid_of(stack: ItemStack) -> InventoryGrid:
	for grid: InventoryGrid in [left_hand, right_hand, back] + storage():
		if stack in grid.stacks:
			return grid
	return null


func _remove(stack: ItemStack, count: int) -> void:
	if count < stack.count:
		stack.count -= count
	else:
		grid_of(stack).remove(stack)


func _count_liftable(stack: ItemStack) -> int:
	var spare := max_weight - weight()
	if stack.weight() <= spare:
		return stack.count
	if stack.contents:
		return 0
	return maxi(0, floori(spare / stack.item.weight))


func _place_of(stack: ItemStack) -> Dictionary:
	return { grid = grid_of(stack), cell = stack.cell, turns = stack.turns }


func _put_back(stacks: Array[ItemStack], places: Array) -> void:
	for stack in stacks:
		if grid_of(stack):
			grid_of(stack).remove(stack)
	for i in stacks.size():
		places[i].grid.place(stacks[i], places[i].cell, places[i].turns)


## Tops up stacks of the same item and returns how many are left over.
func _fill_stacks(item: ItemData, count: int) -> int:
	for grid: InventoryGrid in [left_hand, right_hand] + storage():
		count = _fill_grid(grid, item, count)
	return count


func _fill_grid(grid: InventoryGrid, item: ItemData, count: int) -> int:
	for stack in grid.stacks:
		if stack.item == item:
			var added := mini(count, stack.room())
			stack.count += added
			count -= added
	return count


func _place_anywhere(stack: ItemStack, into_hands: bool) -> bool:
	if into_hands and stack.item.is_tool() and _place_in_free_hand(stack):
		return true
	return _put_in_storage(stack) or (into_hands and _place_in_free_hand(stack))


func _put_in_storage(stack: ItemStack) -> bool:
	if back.place_anywhere(stack):
		return true
	for grid in storage():
		if grid.place_anywhere(stack):
			return true
	return false


func _place_in_free_hand(stack: ItemStack) -> bool:
	return active_hand.place_anywhere(stack) or active_hand.other.place_anywhere(stack)


func _reason_left_behind(stack: ItemStack, liftable: int) -> String:
	if liftable < stack.count:
		return "The rest is too heavy"
	if stack.contents and not stack.is_empty_bag():
		return "Already wearing a bag. Empty %s first" % stack.item.name
	return "No room for %s" % stack.item.name


func _drop_position() -> Vector3:
	var from := view.global_position
	var forward := -view.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(from, from + forward * DROP_DISTANCE, SOLID_LAYERS)
	var hit := view.get_world_3d().direct_space_state.intersect_ray(query)
	var reach := from.distance_to(hit.position) if hit else DROP_DISTANCE
	return from + forward * maxf(reach - DROP_CLEARANCE, 0.0)
