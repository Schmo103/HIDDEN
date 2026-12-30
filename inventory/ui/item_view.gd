class_name ItemView
extends Control
## Draws an ItemStack: a plate in its shape, its picture and how many there are.
## Colours, fonts and the cell size are in theme.tres, under the types ItemView and GridView.

var stack: ItemStack:
	set(value):
		stack = value
		if stack:
			show_as(stack.count, stack.turns)
## Which of the plate colours in the theme it has.
var plate := &"plate":
	set(value):
		plate = value
		queue_redraw()

var _count := 1
var _turns := 0

const ICON_MARGIN := 4.0
const COUNT_MARGIN := Vector2(6.0, 5.0)


## Shows another amount or rotation than the stack has now, for something that is being moved.
func show_as(count: int, turns: int) -> void:
	_count = count
	_turns = turns
	size = Vector2(stack.item.size(turns)) * _cell_size()
	queue_redraw()


func _draw() -> void:
	if stack == null:
		return
	_draw_plate()
	_draw_icon()
	if stack.item.max_stack > 1:
		_draw_count()


func _draw_plate() -> void:
	var fill := get_theme_color(plate, "ItemView")
	var edge := get_theme_color("edge", "ItemView")
	var cell_size := _cell_size()
	var cells := stack.item.cells(_turns)
	for cell in cells:
		draw_rect(Rect2(Vector2(cell) * cell_size, Vector2.ONE * cell_size), fill)
	for cell in cells:
		var corner := Vector2(cell) * cell_size
		for side: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			if cell + side not in cells:
				var middle := corner + (Vector2.ONE + Vector2(side)) * cell_size / 2.0
				var half := Vector2(side).orthogonal() * cell_size / 2.0
				draw_line(middle - half, middle + half, edge, 2.0)


func _draw_icon() -> void:
	if stack.item.icon == null:
		return
	var icon_size := Vector2(stack.item.size()) * _cell_size() - Vector2.ONE * ICON_MARGIN * 2.0
	draw_set_transform(size / 2.0, _turns * PI / 2.0)
	draw_texture_rect(stack.item.icon, Rect2(-icon_size / 2.0, icon_size), false)
	draw_set_transform(Vector2.ZERO)


## In the bottom right corner of the last cell, so that it always sits on the plate.
func _draw_count() -> void:
	var last := Vector2i.ZERO
	for cell in stack.item.cells(_turns):
		if cell.y > last.y or (cell.y == last.y and cell.x > last.x):
			last = cell
	var font := get_theme_font("count", "ItemView")
	var font_size := get_theme_font_size("count", "ItemView")
	var text := str(_count)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := Vector2(last + Vector2i.ONE) * _cell_size() - COUNT_MARGIN - Vector2(width, 0.0)
	var outline := get_theme_color("count_outline", "ItemView")
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, outline)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, get_theme_color("count", "ItemView"))


func _cell_size() -> int:
	return get_theme_constant("cell_size", "GridView")
