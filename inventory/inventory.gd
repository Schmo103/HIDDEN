class_name Inventory
extends Node
## Everything a character carries: a bag on the back, what is inside that bag, and the pockets.
## Add it as a child of the character.
##
## Every change goes through take(), move() and drop(), so for online play the host can run those
## three and tell everybody the result.

## Anything about what is carried changed.
signal changed
signal taken(item: ItemData, count: int)
## Something could not be picked up. The reason can be shown to the player.
signal refused(reason: String)

@export var pocket_size := Vector2i(6, 2)
## Room for the bag itself. A bag with a bigger shape than this cannot be worn.
@export var back_size := Vector2i(4, 5)
## Things are dropped in front of this, usually the camera.
@export var hands: Node3D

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

var pockets: InventoryGrid
var back := InventoryGrid.new(Vector2i.ONE)


func _ready() -> void:
	pockets = InventoryGrid.new(pocket_size)
	back.size = back_size
	back.is_back = true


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


func weight() -> float:
	return back.weight() + pockets.weight()


## 1 at a comfortable weight, and less when overloaded.
func speed_factor() -> float:
	var overload := inverse_lerp(comfortable_weight, max_weight, weight())
	return lerpf(1.0, slowest_speed, clampf(overload, 0.0, 1.0))


## Picks up as many as fit and returns how many that were. The given stack itself is not changed.
func take(stack: ItemStack) -> int:
	var liftable := _count_liftable(stack)
	if liftable == 0:
		refused.emit("%s is too heavy to carry as well" % stack.item.name)
		return 0
	var left := _fill_stacks(stack.item, liftable)
	while left > 0:
		var part := stack.portion(mini(left, stack.item.max_stack))
		if not _place_anywhere(part):
			break
		left -= part.count
	var amount := liftable - left
	if amount > 0:
		taken.emit(stack.item, amount)
		changed.emit()
	if amount < stack.count:
		refused.emit(_reason_left_behind(stack, liftable))
	return amount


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
			changed.emit()
			return true
	return false


## Puts some of a carried stack in the world, in front of the hands.
func drop(stack: ItemStack, count := stack.count) -> void:
	var part := stack.portion(count)
	_remove(stack, count)
	Collectable.spawn(part, owner.get_parent(), _drop_position())
	changed.emit()


## The grid a carried stack lies in, or null when it is not carried.
func grid_of(stack: ItemStack) -> InventoryGrid:
	for grid: InventoryGrid in [back] + storage():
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


## Tops up stacks of the same item and returns how many are left over.
func _fill_stacks(item: ItemData, count: int) -> int:
	for grid in storage():
		count = _fill_grid(grid, item, count)
	return count


func _fill_grid(grid: InventoryGrid, item: ItemData, count: int) -> int:
	for stack in grid.stacks:
		if stack.item == item:
			var added := mini(count, stack.room())
			stack.count += added
			count -= added
	return count


func _place_anywhere(stack: ItemStack) -> bool:
	if back.place_anywhere(stack):
		return true
	for grid in storage():
		if grid.place_anywhere(stack):
			return true
	return false


func _reason_left_behind(stack: ItemStack, liftable: int) -> String:
	if liftable < stack.count:
		return "The rest is too heavy"
	if stack.contents and not stack.is_empty_bag():
		return "Already wearing a bag. Empty %s first" % stack.item.name
	return "No room for %s" % stack.item.name


func _drop_position() -> Vector3:
	var from := hands.global_position
	var forward := -hands.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(from, from + forward * DROP_DISTANCE, SOLID_LAYERS)
	var hit := hands.get_world_3d().direct_space_state.intersect_ray(query)
	var reach := from.distance_to(hit.position) if hit else DROP_DISTANCE
	return from + forward * maxf(reach - DROP_CLEARANCE, 0.0)
