class_name HandView
extends GridView
## Draws a HandSlot as one square. Something held with both hands is also faintly in the other one.


func _draw() -> void:
	if grid == null:
		return
	var square := Rect2(Vector2.ZERO, Vector2(grid.size) * cell_size())
	var colour := &"cell"
	if not _marked.is_empty():
		colour = &"cell_free" if _is_mark_free else &"cell_blocked"
	draw_rect(square, get_theme_color(colour, "GridView"))


func _rebuild() -> void:
	super()
	var hand := grid as HandSlot
	if hand == null or hand.held() == null or hand.held() in hand.stacks:
		return
	var view := _add_view(hand.held())
	view.modulate.a = 0.25
