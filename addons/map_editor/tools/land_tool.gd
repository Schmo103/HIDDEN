@tool
class_name LandTool
extends MapTool
## Shapes the land, paints what covers it, cuts holes, and adds or removes whole squares of it.

enum Mode { RAISE, LOWER, SMOOTH, FLATTEN, RAMP, PAINT, CUT_HOLE, FILL_HOLE, ADD_LAND, REMOVE_LAND }

const AUTOMATIC := -1
const SECONDS_BETWEEN_STROKES := 1.0 / 30.0
const RAMP_STEP := 0.25

var mode := Mode.RAISE:
	set(value):
		if session.tool == self and session.map and _is_about_squares(value) != _is_about_squares(mode):
			session.land_editor.show_squares(_is_about_squares(value))
		mode = value
var size := 20.0
var strength := 30.0
var brush := LandEditor.Brush.SOFT
## The surface to paint, or AUTOMATIC for grass on flat land and rock on slopes.
var surface := AUTOMATIC
var soft_paint := false

var _ramp_start: Variant = null
var _time_since_stroke := 0.0
var _touched := AABB()


func hint() -> String:
	if session.map == null:
		return "This scene has no land. Open or make a map first."
	match mode:
		Mode.RAMP:
			return "Click the start of the ramp." if _ramp_start == null else "Click the end of the ramp. Esc starts over."
		Mode.FLATTEN:
			return "Drag to level the land to the height where you start."
		Mode.ADD_LAND:
			return "Click an empty square to add land there."
		Mode.REMOVE_LAND:
			return "Click a square to remove that land."
		Mode.RAISE, Mode.LOWER:
			return "Drag to shape the land. Ctrl does the opposite.\n[ and ] change the brush size."
	return "Drag over the land. [ and ] change the brush size."


func enter() -> void:
	if session.map and _is_about_squares(mode):
		session.land_editor.show_squares(true)


func moved(pointer: MapPointer) -> void:
	var preview := session.preview
	preview.begin()
	if session.map:
		if _is_about_squares(mode):
			_show_square(pointer)
		elif pointer.has_hit:
			preview.ring(pointer.position, size / 2.0, session.land(), _colour(pointer))
			preview.ring(pointer.position, size / 5.0, session.land(), MapPreview.QUIET)
			if _ramp_start != null:
				preview.line(_ramp_start, pointer.position)
	preview.finish()


func pressed(pointer: MapPointer) -> void:
	if session.map == null:
		return
	if _is_about_squares(mode):
		_change_square(pointer)
		return
	if not pointer.has_hit:
		return
	_touched = AABB(pointer.position, Vector3.ZERO)
	if mode == Mode.RAMP:
		_place_ramp_point(pointer.position)
		return
	var goes_down := (mode == Mode.LOWER) != pointer.ctrl
	var editor := session.land_editor
	var at := pointer.position
	match mode:
		Mode.RAISE, Mode.LOWER:
			editor.start(Terrain3DEditor.SCULPT,
				Terrain3DEditor.SUBTRACT if goes_down else Terrain3DEditor.ADD, at, size, strength, brush)
		Mode.SMOOTH:
			editor.start(Terrain3DEditor.SCULPT, Terrain3DEditor.AVERAGE, at, size, strength, brush)
		Mode.FLATTEN:
			editor.start(Terrain3DEditor.HEIGHT, Terrain3DEditor.ADD, at, size, strength, brush, {"height": at.y})
		Mode.PAINT:
			_start_paint(at)
		Mode.CUT_HOLE, Mode.FILL_HOLE:
			var operation := Terrain3DEditor.ADD if mode == Mode.CUT_HOLE else Terrain3DEditor.SUBTRACT
			editor.start(Terrain3DEditor.HOLES, operation, at, size, 100.0, LandEditor.Brush.HARD)
	_time_since_stroke = SECONDS_BETWEEN_STROKES


func held(pointer: MapPointer, delta: float) -> void:
	_time_since_stroke += delta
	if not pointer.has_hit or _time_since_stroke < SECONDS_BETWEEN_STROKES:
		return
	_time_since_stroke = 0.0
	_touched = _touched.expand(pointer.position)
	session.land_editor.stroke(pointer.position)


func released(_pointer: MapPointer) -> void:
	session.land_editor.stop()
	if session.map and mode <= Mode.RAMP and _ramp_start == null:
		session.settle_plants(_touched.grow(size / 2.0))


func exit() -> void:
	if session.map:
		session.land_editor.stop()
		if _is_about_squares(mode):
			session.land_editor.show_squares(false)
	_ramp_start = null


func key(keycode: Key) -> bool:
	match keycode:
		KEY_BRACKETLEFT:
			size = maxf(2.0, size * 0.85)
		KEY_BRACKETRIGHT:
			size = minf(300.0, size / 0.85)
		_:
			return false
	return true


func cancel() -> bool:
	var was_busy := _ramp_start != null
	_ramp_start = null
	session.update_hint()
	return was_busy


static func _is_about_squares(some_mode: Mode) -> bool:
	return some_mode in [Mode.ADD_LAND, Mode.REMOVE_LAND]


func _colour(pointer: MapPointer) -> Color:
	var takes_away := mode in [Mode.LOWER, Mode.CUT_HOLE]
	if mode in [Mode.RAISE, Mode.LOWER] and pointer.ctrl:
		takes_away = not takes_away
	return MapPreview.BAD if takes_away else MapPreview.GOOD


func _start_paint(at: Vector3) -> void:
	var editor := session.land_editor
	if surface == AUTOMATIC:
		editor.start(Terrain3DEditor.AUTOSHADER, Terrain3DEditor.ADD, at, size, 100.0, LandEditor.Brush.HARD)
		return
	var settings := {"texture_asset_ids": [surface]}
	if soft_paint:
		editor.start(Terrain3DEditor.TEXTURE, Terrain3DEditor.ADD, at, size, strength * 3.0, brush, settings)
	else:
		editor.start(Terrain3DEditor.TEXTURE, Terrain3DEditor.REPLACE, at, size, 100.0, brush, settings)


func _place_ramp_point(at: Vector3) -> void:
	if _ramp_start == null:
		_ramp_start = at
		return
	var start: Vector3 = _ramp_start
	_ramp_start = null
	_touched = _touched.expand(start)
	session.land_editor.start(Terrain3DEditor.SCULPT, Terrain3DEditor.GRADIENT, start, size, 60.0, brush,
		{"gradient_points": PackedVector3Array([start, at])})
	var steps := maxi(2, ceili(start.distance_to(at) / (size * RAMP_STEP)))
	for i in steps + 1:
		session.land_editor.stroke(start.lerp(at, float(i) / steps))


func _square_at(pointer: MapPointer) -> Variant:
	var at: Variant = pointer.position if pointer.has_hit else pointer.on_level(0.0)
	return null if at == null else session.land().data.get_region_location(at)


func _show_square(pointer: MapPointer) -> void:
	var square: Variant = _square_at(pointer)
	if square == null:
		return
	var width := session.land().region_size * session.land().vertex_spacing
	var corner := Vector3(square.x, 0.0, square.y) * width
	var has_land := session.land().data.has_region(square)
	var is_useful := has_land != (mode == Mode.ADD_LAND)
	session.preview.box(AABB(corner, Vector3(width, 1.0, width)), Transform3D.IDENTITY,
		MapPreview.GOOD if is_useful else MapPreview.QUIET)


func _change_square(pointer: MapPointer) -> void:
	var square: Variant = _square_at(pointer)
	var adds := mode == Mode.ADD_LAND
	if square == null or session.land().data.has_region(square) == adds:
		return
	var width := session.land().region_size * session.land().vertex_spacing
	var middle := (Vector3(square.x, 0.0, square.y) + Vector3(0.5, 0.0, 0.5)) * width
	session.land_editor.start(Terrain3DEditor.REGION,
		Terrain3DEditor.ADD if adds else Terrain3DEditor.SUBTRACT, middle, 2.0, 100.0, LandEditor.Brush.HARD)
	session.land_editor.stroke(middle)
	session.land_editor.stop()
