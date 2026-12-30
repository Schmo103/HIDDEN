@tool
class_name RoadTool
extends MapTool
## Draws roads point by point.

const JOIN_DISTANCE := 6.0
## Roads lie a little above the land, so that the land never shows through.
const LIFT := 0.05
const BEND := 0.3

var style: RoadStyle
var levels_land := true
var border := 10.0
var is_curved := true

var _points: Array[Vector3] = []


func hint() -> String:
	if session.map == null:
		return "Open or make a map first."
	if _points.is_empty():
		return "Click where the road starts. Near the end of another road it joins that one."
	return "Click to add points. Enter or a click on the last point finishes.\nBackspace takes one back, Esc stops."


func moved(pointer: MapPointer) -> void:
	var preview := session.preview
	preview.begin()
	if session.map and pointer.has_hit and style:
		var at := _joined(pointer.position)
		preview.ring(at, style.width / 2.0 + style.pavement_width, session.land())
		var points := _points.duplicate()
		points.append(at)
		if points.size() > 1:
			_show_road(points)
	preview.finish()


func pressed(pointer: MapPointer) -> void:
	if session.map == null or style == null or not pointer.has_hit:
		return
	var at := _joined(pointer.position)
	if not _points.is_empty() and at.distance_to(_points[-1]) < 1.0:
		_finish()
		return
	_points.append(at)


func key(keycode: Key) -> bool:
	match keycode:
		KEY_ENTER, KEY_KP_ENTER:
			_finish()
		KEY_BACKSPACE:
			_points.pop_back()
		_:
			return false
	return true


func cancel() -> bool:
	var was_busy := not _points.is_empty()
	_points.clear()
	session.update_hint()
	return was_busy


func exit() -> void:
	_points.clear()


## Levels the land under roads that were moved by hand.
func level_selected() -> void:
	for node in EditorInterface.get_selection().get_selected_nodes():
		if node is MapRoad and session.map:
			session.begin("Level land under road")
			session.land_editor.fit_under_road(node, border)
			session.clear_plants_under_road(node)
			session.commit()


func _finish() -> void:
	if _points.size() >= 2:
		var road := MapRoad.new()
		road.name = style.label.to_pascal_case()
		road.style = style
		road.curve = _curve(_points)
		session.begin("Draw road")
		session.add_node(session.map.roads, road, Transform3D.IDENTITY)
		if levels_land:
			session.land_editor.fit_under_road(road, border)
			session.clear_plants_under_road(road)
		session.commit()
	_points.clear()
	session.update_hint()


func _curve(points: Array[Vector3]) -> Curve3D:
	var curve := Curve3D.new()
	for i in points.size():
		var before := points[maxi(i - 1, 0)]
		var after := points[mini(i + 1, points.size() - 1)]
		var along := (after - before).normalized() if is_curved else Vector3.ZERO
		curve.add_point(points[i],
			-along * points[i].distance_to(before) * BEND, along * points[i].distance_to(after) * BEND)
	return curve


func _show_road(points: Array[Vector3]) -> void:
	var road := MapRoad.new()
	road.curve = _curve(points)
	var half := style.width / 2.0 + style.pavement_width
	var sections := road.cross_sections() if road.curve.get_baked_length() > 0.5 else []
	for i in sections.size() - 1:
		for side: float in [-half, 0.0, half]:
			var offset := Vector3(side, 0.3, 0.0)
			session.preview.line(sections[i] * offset, sections[i + 1] * offset,
				MapPreview.QUIET if side == 0.0 else MapPreview.GOOD)
	road.free()


## The end of a road close to this place, or the place itself.
func _joined(at: Vector3) -> Vector3:
	for road: MapRoad in session.map.roads.find_children("*", "MapRoad", true, false):
		if road.curve == null or road.curve.point_count < 2:
			continue
		for end: int in [0, road.curve.point_count - 1]:
			var place := road.global_transform * road.curve.get_point_position(end)
			if place.distance_to(at) < JOIN_DISTANCE:
				return place
	return at + Vector3.UP * LIFT
