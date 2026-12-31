class_name GridView
extends Control
## Draws an InventoryGrid with an ItemView for every stack in it.

const ITEM_VIEW := preload("res://inventory/ui/item_view.tscn")

var grid: InventoryGrid:
	set(value):
		if grid:
			grid.changed.disconnect(_rebuild)
		grid = value
		if grid:
			grid.changed.connect(_rebuild)
		_rebuild()

## Cells that are marked to show where something would land.
var _marked: Array[Vector2i] = []
var _is_mark_free := true


func cell_size() -> int:
	return get_theme_constant("cell_size", "GridView")


## The position in cells of a point on the screen. (0, 0) is the top left corner of the grid.
func to_cells(screen_point: Vector2) -> Vector2:
	return (get_global_transform().affine_inverse() * screen_point) / cell_size()


func stack_under(screen_point: Vector2) -> ItemStack:
	if grid == null or not is_visible_in_tree():
		return null
	return grid.stack_at(Vector2i(to_cells(screen_point).floor()))


func view_of(stack: ItemStack) -> ItemView:
	for view: ItemView in get_children():
		if view.stack == stack:
			return view
	return null


func mark(cells: Array[Vector2i], is_free: bool) -> void:
	_marked = cells
	_is_mark_free = is_free
	queue_redraw()


func _draw() -> void:
	if grid == null:
		return
	var step := cell_size()
	for y in grid.size.y:
		for x in grid.size.x:
			var cell := Vector2i(x, y)
			var square := Rect2(Vector2(cell) * step, Vector2.ONE * step).grow(-1.0)
			draw_rect(square, get_theme_color(_colour_name(cell), "GridView"))


func _colour_name(cell: Vector2i) -> StringName:
	if cell not in _marked:
		return &"cell"
	return &"cell_free" if _is_mark_free else &"cell_blocked"


func _rebuild() -> void:
	for view in get_children():
		remove_child(view)
		view.queue_free()
	custom_minimum_size = Vector2(grid.size) * cell_size() if grid else Vector2.ZERO
	if grid:
		for stack in grid.stacks:
			_add_view(stack)
	queue_redraw()


func _add_view(stack: ItemStack) -> ItemView:
	var view: ItemView = ITEM_VIEW.instantiate()
	add_child(view)
	view.stack = stack
	view.position = Vector2(stack.cell) * cell_size()
	return view
