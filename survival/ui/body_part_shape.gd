class_name BodyPartShape
extends Polygon2D
## One part of the BodyFigure. It is named after the BodyPart it shows, and turns redder the more
## that part hurts. Drag its points in the editor to change the shape.

const HEALTHY := Color(0.36, 0.47, 0.51)
const ACHING := Color(0.80, 0.60, 0.28)
const RUINED := Color(0.68, 0.18, 0.20)
const CARED_FOR := Color(0.36, 0.62, 0.53)
const EDGE := Color(0.05, 0.08, 0.10)
const EDGE_POINTED_AT := Color(0.94, 0.91, 0.83)
const BLOOD := Color(0.86, 0.13, 0.16)
const DROP_RADIUS := 5.5

var is_pointed_at := false:
	set(value):
		is_pointed_at = value
		queue_redraw()

var _is_bleeding := false


func show_part(part: BodyPart) -> void:
	color = _colour_of(part)
	_is_bleeding = part.is_bleeding()
	queue_redraw()


func has_point(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point - position, polygon)


func _draw() -> void:
	var outline := polygon.duplicate()
	outline.append(polygon[0])
	draw_polyline(outline, EDGE_POINTED_AT if is_pointed_at else EDGE, 2.0, true)
	if _is_bleeding:
		_draw_drop(_middle())


func _colour_of(part: BodyPart) -> Color:
	if part.wounds.is_empty():
		return HEALTHY
	if part.is_cared_for():
		return CARED_FOR
	return ACHING.lerp(RUINED, part.pain())


func _draw_drop(at: Vector2) -> void:
	var tip := at + Vector2.UP * DROP_RADIUS * 2.0
	var side := Vector2.RIGHT * DROP_RADIUS
	for grown: float in [1.5, 0.0]:
		var paint := EDGE if grown else BLOOD
		var wide := side * (1.0 + grown / DROP_RADIUS)
		draw_colored_polygon([tip + Vector2.UP * grown * 2.0, at + wide, at - wide], paint)
		draw_circle(at, DROP_RADIUS + grown, paint, true, -1.0, true)


func _middle() -> Vector2:
	var total := Vector2.ZERO
	for point in polygon:
		total += point
	return total / polygon.size()
