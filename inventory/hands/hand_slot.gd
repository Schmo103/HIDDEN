class_name HandSlot
extends InventoryGrid
## What one hand holds: a single stack of any shape. Something for two hands lies in one of the
## slots and keeps the other hand busy as well.

## Big enough for the longest item.
const SIZE := Vector2i(5, 5)

var other: HandSlot


func _init() -> void:
	super(SIZE)


func can_place(stack: ItemStack, _cell: Vector2i, _turns: int, ignored: ItemStack = null) -> bool:
	if not _is_free(ignored):
		return false
	if other._is_free(ignored):
		return true
	return not stack.item.two_handed and not other.stacks[0].item.two_handed


## Always in the middle and upright.
func place(stack: ItemStack, _cell: Vector2i, _turns: int) -> void:
	super(stack, (SIZE - stack.item.size()) / 2, 0)


func stack_to_fill(stack: ItemStack, _cell: Vector2i, _turns: int) -> ItemStack:
	for held in stacks:
		if held != stack and held.item == stack.item and held.room() > 0:
			return held
	return null


## What this hand is busy with, which can be in the other slot. Null when it is free.
func held() -> ItemStack:
	if not stacks.is_empty():
		return stacks[0]
	if not other.stacks.is_empty() and other.stacks[0].item.two_handed:
		return other.stacks[0]
	return null


func _is_free(ignored: ItemStack) -> bool:
	return stacks.is_empty() or stacks[0] == ignored
