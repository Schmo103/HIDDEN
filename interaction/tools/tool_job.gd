class_name ToolJob
extends Resource
## The ways in which a kind of thing can be opened or taken apart, best one first.
## Many props share one job, so a change in jobs/ counts for all of them.

@export var ways: Array[ToolWay] = []


## The way that fits what somebody holds, active hand first. Null when they hold nothing that works.
func way_for(inventory: Inventory) -> ToolWay:
	for stack in inventory.held():
		var way := _way_with(stack)
		if way:
			return way
	return _way_by_hand()


## The first tool for this that is still in a bag or pocket, or null.
func tool_put_away(inventory: Inventory) -> ItemStack:
	for way in ways:
		for grid in inventory.storage():
			for stack in grid.stacks:
				if way.tool in stack.item.tools:
					return stack
	return null


## Like way_for(), but tools that are put away count too.
func way_with_anything_carried(inventory: Inventory) -> ToolWay:
	var way := way_for(inventory)
	if way == null:
		var stack := tool_put_away(inventory)
		way = _way_with(stack) if stack else null
	return way


## What is needed, for example "a screwdriver or a crowbar".
func needed() -> String:
	var kinds: Array[Tool.Kind] = []
	for way in ways:
		kinds.append(way.tool)
	return Tool.list(kinds)


func _way_with(stack: ItemStack) -> ToolWay:
	for way in ways:
		if way.tool in stack.item.tools:
			return way
	return null


func _way_by_hand() -> ToolWay:
	for way in ways:
		if way.tool == Tool.Kind.BARE_HANDS:
			return way
	return null
