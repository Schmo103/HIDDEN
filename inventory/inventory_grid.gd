class_name InventoryGrid
extends RefCounted
## A grid of cells in which every ItemStack covers the cells of its shape.

signal changed

var size: Vector2i
var stacks: Array[ItemStack] = []
## The place on someone's back, which holds a single bag and nothing else.
var is_back := false


func _init(grid_size: Vector2i) -> void:
	size = grid_size


## Whether a stack may lie here. It never gets in its own way when it is already in this grid.
func can_place(stack: ItemStack, cell: Vector2i, turns: int, ignored: ItemStack = null) -> bool:
	if not _accepts(stack, ignored):
		return false
	var room := Rect2i(Vector2i.ZERO, size)
	for offset in stack.item.cells(turns):
		if not room.has_point(cell + offset):
			return false
		var occupant := stack_at(cell + offset)
		if occupant and occupant != ignored:
			return false
	return true


func place(stack: ItemStack, cell: Vector2i, turns: int) -> void:
	stack.cell = cell
	stack.turns = turns
	if stack not in stacks:
		stacks.append(stack)
	changed.emit()


## Puts a stack in the first free place, turning it if it has to. Returns false when there is none.
func place_anywhere(stack: ItemStack) -> bool:
	for turn in 4:
		var turns := (stack.turns + turn) % 4
		for y in size.y:
			for x in size.x:
				if can_place(stack, Vector2i(x, y), turns):
					place(stack, Vector2i(x, y), turns)
					return true
	return false


func remove(stack: ItemStack) -> void:
	stacks.erase(stack)
	changed.emit()


func stack_at(cell: Vector2i) -> ItemStack:
	for stack in stacks:
		if cell - stack.cell in stack.item.cells(stack.turns):
			return stack
	return null


## The stack of the same item that would be topped up by dropping one here, or null.
func stack_to_fill(stack: ItemStack, cell: Vector2i, turns: int) -> ItemStack:
	for offset in stack.item.cells(turns):
		var other := stack_at(cell + offset)
		if other and other != stack and other.item == stack.item and other.room() > 0:
			return other
	return null


func weight() -> float:
	return stacks.reduce(func(sum: float, stack: ItemStack) -> float: return sum + stack.weight(), 0.0)


## Bags are only carried inside something else while they are empty.
func _accepts(stack: ItemStack, ignored: ItemStack) -> bool:
	if is_back:
		return stack.item is BagData and (stacks.is_empty() or stacks[0] == ignored)
	return stack.contents == null or (stack.is_empty_bag() and stack.contents != self)
