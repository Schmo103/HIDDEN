@tool
class_name LandEditor
extends Node
## Works the land through Terrain3D's own editing engine. Terrain3D asks its "plugin" to store undo
## steps and to turn the brush picture, so this node stands in for that plugin.

const BRUSH_PIXELS := 128
## Land under a building or road ends up this far below it, so that it never pokes through.
const FIT_GAP := 0.06

enum Brush { SOFT, HARD, ROUGH }

var session: MapSession
## Read by Terrain3D.
var ui: Node = self

var _engine := Terrain3DEditor.new()
var _land: Terrain3D
var _brushes: Dictionary[Brush, Array] = {}
## True while an undo step of the session is open and the land should join it.
var _joins_action := false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_engine.free()


func connect_land(land: Terrain3D) -> void:
	_land = land
	_engine.set_tool(Terrain3DEditor.SCULPT)
	land.set_plugin(self)
	land.set_editor(_engine)
	_engine.set_terrain(land)


## Draws lines around the squares of the land. Terrain3D does that by itself while its engine holds
## the tool for squares.
func show_squares(is_on: bool) -> void:
	_engine.set_tool(Terrain3DEditor.REGION if is_on else Terrain3DEditor.SCULPT)
	_land.material.update(Terrain3DMaterial.FULL_REBUILD)


## Starts a stroke. `settings` adds to or replaces the usual brush settings of Terrain3D.
func start(
		tool: Terrain3DEditor.Tool, operation: Terrain3DEditor.Operation, at: Vector3,
		size: float, strength: float, brush: Brush, settings := {}) -> void:
	var data := {
		"brush": _brush_picture(brush), "size": size, "strength": strength, "mouse_pressure": 1.0,
		"height": 0.0, "color": Color.WHITE, "roughness": 0.0, "slope": Vector2(0.0, 90.0),
		"enable_texture": true, "texture_filter": false, "margin": 0,
		"enable_angle": false, "dynamic_angle": false, "angle": 0.0, "enable_scale": false, "scale": 0.0,
		"gradient_points": PackedVector3Array(), "texture_asset_ids": [0], "mesh_asset_ids": [],
		"auto_regions": false, "align_to_view": false, "brush_spin_speed": 0.0, "gamma": 1.0,
		"modifier_alt": false, "modifier_ctrl": false, "modifier_shift": false,
	}
	data.merge(settings, true)
	_engine.set_tool(tool)
	_engine.set_operation(operation)
	_engine.set_brush_data(data)
	_engine.start_operation(at)


func stroke(at: Vector3) -> void:
	if _engine.is_operating():
		_engine.operate(at, 0.0)


func stop() -> void:
	if _engine.is_operating():
		_engine.stop_operation()


## Levels the land under a box, with a slope of `border` metres around it. Use it between
## begin() and commit() of the session, and it becomes part of that undo step.
func fit_under_box(box: AABB, place: Transform3D, border: float) -> void:
	var height := (place * box.position).y - FIT_GAP
	var to_box := place.affine_inverse()
	var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	_fit(place * box, border, func(at: Vector3, current: float) -> float:
		var local := to_box * at
		var point := Vector2(local.x, local.z)
		var distance := point.distance_to(point.clamp(flat.position, flat.end))
		return lerpf(height, current, smoothstep(0.0, border, distance - 0.5)))


## Levels the land under a road.
func fit_under_road(road: MapRoad, border: float) -> void:
	var sections := road.placed_sections()
	var points := PackedVector3Array()
	var area := AABB(sections[0].origin, Vector3.ZERO)
	for section in sections:
		points.append(section.origin)
		area = area.expand(points[-1])
	var reach := road.reach()
	_fit(area.grow(reach), border, func(at: Vector3, current: float) -> float:
		var nearest := nearest_on_line(points, at)
		var distance := Vector2(at.x - nearest.x, at.z - nearest.z).length() - reach
		return lerpf(nearest.y - FIT_GAP, current, smoothstep(0.0, border, distance - 0.5)))


## Opens the land above a manhole or a cellar. Returns the place that lies open, seen from above:
## the land goes missing up to the next point of its grid.
func cut_hole(area: Rect2) -> Rect2:
	var spacing := _land.vertex_spacing
	var first := (area.position / spacing).floor() * spacing
	var last := (area.end / spacing).ceil() * spacing
	_edit_pixels(Terrain3DEditor.HOLES, AABB(
		Vector3(first.x, 0.0, first.y), Vector3(last.x - first.x, 0.0, last.y - first.y)), func(at: Vector3) -> void:
			_land.data.set_control_hole(at, true))
	_land.data.update_maps(Terrain3DRegion.TYPE_CONTROL, true, false)
	return Rect2(first, last - first).grow(spacing)


func _fit(area: AABB, border: float, new_height: Callable) -> void:
	_edit_pixels(Terrain3DEditor.HEIGHT, area.grow(border + 1.0), func(at: Vector3) -> void:
		var current := _land.data.get_height(at)
		if is_finite(current):
			_land.data.set_height(at, new_height.call(at, current)))
	_land.data.update_maps(Terrain3DRegion.TYPE_HEIGHT, true, false)


func _edit_pixels(tool: Terrain3DEditor.Tool, area: AABB, edit: Callable) -> void:
	var spacing := _land.vertex_spacing
	start(tool, Terrain3DEditor.ADD, area.get_center(), 2.0, 1.0, Brush.SOFT)
	var known: Dictionary[Vector2i, bool] = {}
	for x in range(floori(area.position.x / spacing + 0.001), ceili(area.end.x / spacing - 0.001) + 1):
		for z in range(floori(area.position.z / spacing + 0.001), ceili(area.end.z / spacing - 0.001) + 1):
			var at := Vector3(x * spacing, 0.0, z * spacing)
			var region := _land.data.get_region_location(at)
			if not known.has(region):
				known[region] = _land.data.has_region(region)
				if known[region]:
					_engine.backup_region(_land.data.get_region(region))
			if known[region]:
				edit.call(at)
	_joins_action = true
	_engine.stop_operation()
	_joins_action = false


static func nearest_on_line(points: PackedVector3Array, at: Vector3) -> Vector3:
	var nearest := points[0]
	var shortest := INF
	var flat := Vector2(at.x, at.z)
	for i in points.size() - 1:
		var a := Vector2(points[i].x, points[i].z)
		var b := Vector2(points[i + 1].x, points[i + 1].z)
		var part := clampf((flat - a).dot(b - a) / maxf((b - a).length_squared(), 0.0001), 0.0, 1.0)
		var distance := flat.distance_squared_to(a.lerp(b, part))
		if distance < shortest:
			shortest = distance
			nearest = points[i].lerp(points[i + 1], part)
	return nearest


func _brush_picture(brush: Brush) -> Array:
	if not _brushes.has(brush):
		var noise := FastNoiseLite.new()
		noise.frequency = 0.035
		var picture := Image.create_empty(BRUSH_PIXELS, BRUSH_PIXELS, false, Image.FORMAT_RF)
		for x in BRUSH_PIXELS:
			for y in BRUSH_PIXELS:
				var distance := (Vector2(x, y) / (BRUSH_PIXELS - 1.0) - Vector2.ONE * 0.5).length() * 2.0
				var value := 1.0 - smoothstep(0.0, 1.0, distance)
				if brush == Brush.HARD:
					value = 1.0 - smoothstep(0.92, 1.0, distance)
				elif brush == Brush.ROUGH:
					value *= clampf(noise.get_noise_2d(x, y) * 1.6 + 0.5, 0.0, 1.0)
				picture.set_pixel(x, y, Color(value, 0.0, 0.0))
		_brushes[brush] = [picture, ImageTexture.create_from_image(picture)]
	return _brushes[brush]


# Called by Terrain3D

func set_decal_rotation(_angle: float) -> void:
	pass


func create_undo_action(action: String) -> void:
	if not _joins_action:
		session.begin(action.replace("Terrain3D ", "Land: "))


func add_do_method(method: Callable) -> void:
	session.undo.add_do_method.callv([method.get_object(), method.get_method()] + method.get_bound_arguments())


func add_undo_method(method: Callable) -> void:
	session.undo.add_undo_method.callv([method.get_object(), method.get_method()] + method.get_bound_arguments())


func commit_action(execute: bool) -> void:
	if not _joins_action:
		session.undo.commit_action(execute)
