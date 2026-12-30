@tool
class_name PlantTool
extends MapTool
## Plants with a brush, clears with a brush, and grows whole forests by rules.

const TRIES_PER_STROKE := 40
const SECONDS_BETWEEN_STROKES := 0.05

var kinds: Array[PlantKind] = []
var size := 24.0
## 1 plants as close together as the kind allows.
var density := 0.5
var clears_all_kinds := false

var _edit: PlantEdit
var _is_clearing := false
var _time_since_stroke := 0.0
var _random := RandomNumberGenerator.new()


func hint() -> String:
	if session.map == null:
		return "This scene has no land. Open or make a map first."
	if kinds.is_empty():
		return "Choose one or more plants in the panel. Ctrl+click picks several."
	return "Drag to plant. Ctrl+drag clears.\n[ and ] change the brush size."


func moved(pointer: MapPointer) -> void:
	session.preview.begin()
	if session.map and pointer.has_hit:
		session.preview.ring(pointer.position, size / 2.0, session.land(),
			MapPreview.BAD if pointer.ctrl else MapPreview.GOOD)
	session.preview.finish()


func pressed(pointer: MapPointer) -> void:
	if session.map == null or kinds.is_empty() and not pointer.ctrl:
		return
	_edit = PlantEdit.new()
	_is_clearing = pointer.ctrl
	_time_since_stroke = SECONDS_BETWEEN_STROKES


func held(pointer: MapPointer, delta: float) -> void:
	_time_since_stroke += delta
	if _edit == null or not pointer.has_hit or _time_since_stroke < SECONDS_BETWEEN_STROKES:
		return
	_time_since_stroke = 0.0
	for layer in _layers():
		var chunks := PlantPlacements.chunks_around(pointer.position.x, pointer.position.z, size / 2.0)
		_edit.remember(layer, chunks)
		if _is_clearing:
			session.clear_circle(layer, chunks, pointer.position, size / 2.0)
		else:
			_plant(layer, pointer.position)
		layer.rebuild_chunks(chunks)


func released(_pointer: MapPointer) -> void:
	if _edit and not _edit.is_empty():
		session.begin("Clear plants" if _is_clearing else "Plant")
		_edit.add_to(session.undo)
		session.undo.commit_action(false)
	_edit = null


func exit() -> void:
	released(null)


func key(keycode: Key) -> bool:
	match keycode:
		KEY_BRACKETLEFT:
			size = maxf(2.0, size * 0.85)
		KEY_BRACKETRIGHT:
			size = minf(200.0, size / 0.85)
		_:
			return false
	return true


## Grows the chosen kinds on the whole map by their rules. Growing again replaces what grew before.
func grow(random_seed: int) -> void:
	if session.map == null or kinds.is_empty():
		return
	var edit := PlantEdit.new()
	for kind in kinds:
		var layer := session.plant_layer(kind)
		layer.random_seed = random_seed
		layer.density = density
		edit.remember(layer, _all_chunks())
		layer.grow(session.land(), session.built_places())
	session.begin("Grow plants")
	edit.add_to(session.undo)
	session.undo.commit_action(false)


## Removes every plant of the chosen kinds.
func remove_all() -> void:
	if session.map == null:
		return
	var edit := PlantEdit.new()
	for layer in session.plant_layers():
		if layer.kind in kinds:
			edit.remember(layer, layer.placements.chunks.keys())
			layer.placements.chunks.clear()
			layer.placements.clearings = PackedVector3Array()
			layer.rebuild_all()
	if edit.is_empty():
		return
	session.begin("Remove plants")
	edit.add_to(session.undo)
	session.undo.commit_action(false)


func _layers() -> Array[PlantLayer]:
	if _is_clearing and (clears_all_kinds or kinds.is_empty()):
		return session.plant_layers()
	var layers: Array[PlantLayer] = []
	for kind in kinds:
		layers.append(session.plant_layer(kind))
	return layers


func _plant(layer: PlantLayer, middle: Vector3) -> void:
	var kind := layer.kind
	var spacing := kind.spacing / lerpf(0.35, 1.0, density)
	var room := PI * size * size / 4.0 / (spacing * spacing)
	for i in clampi(ceili(room * 0.5), 1, TRIES_PER_STROKE):
		var offset := Vector2.from_angle(_random.randf() * TAU) * sqrt(_random.randf()) * size / 2.0
		var at := middle + Vector3(offset.x, 0.0, offset.y)
		at.y = session.land().data.get_height(at)
		if is_finite(at.y) and not layer.placements.has_plant_near(at.x, at.z, spacing * 0.8):
			layer.placements.add(at, _random.randf() * TAU, _random.randf_range(kind.smallest, kind.largest), true)


func _all_chunks() -> Array[Vector2i]:
	var chunks: Array[Vector2i] = []
	var land := session.land()
	var width := land.region_size * land.vertex_spacing
	for region: Vector2i in land.data.region_locations:
		var middle := (Vector2(region) + Vector2.ONE * 0.5) * width
		chunks.append_array(PlantPlacements.chunks_around(middle.x, middle.y, width / 2.0 - 0.01))
	return chunks
