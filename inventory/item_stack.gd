class_name ItemStack
extends RefCounted
## One or more of the same item, at one place in an InventoryGrid or lying in the world.

var item: ItemData
var count: int
## Top left cell of its shape in the grid.
var cell := Vector2i.ZERO
## Clockwise quarter turns.
var turns := 0
## What is inside, when the item is a bag.
var contents: InventoryGrid


func _init(of_item: ItemData, amount := 1) -> void:
	item = of_item
	count = amount
	if item is BagData:
		contents = InventoryGrid.new(Vector2i(item.columns, item.rows))


## A new stack with some of these. A bag keeps what is inside.
func portion(amount: int) -> ItemStack:
	var part := ItemStack.new(item, amount)
	part.contents = contents
	part.turns = turns
	return part


func weight() -> float:
	return item.weight * count + (contents.weight() if contents else 0.0)


## How many more of the same item fit on top.
func room() -> int:
	return item.max_stack - count


func is_empty_bag() -> bool:
	return contents != null and contents.stacks.is_empty()
