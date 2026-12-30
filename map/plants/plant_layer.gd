@tool
class_name PlantLayer
extends Node3D
## All plants of one kind on a map. They are drawn in square blocks, so far ones and those behind the
## camera cost nothing, and trees and rocks can be bumped into.

@export var kind: PlantKind:
	set(value):
		kind = value
		if is_node_ready():
			rebuild_all()
@export var placements: PlantPlacements

@export_group("Growing by rules")
@export var random_seed := 1
@export_range(0.0, 1.0, 0.01) var density := 0.5

const HARD_SURFACES: Array[String] = ["Dirt", "Gravel", "Paving", "Asphalt", "Concrete"]
## Plants keep this far away from buildings and roads.
const CLEAR_MARGIN := 1.5
## Growing a whole map spreads small plants thinner instead of making more than this.
const MOST_GROWN := 150000

## Plants seen from further away than this are drawn in blocks this many chunks wide. Whole forests are
## in view at once, and fewer blocks are quicker to draw. Small plants hide sooner in small blocks.
const FAR_VIEW := 200.0
const FAR_BLOCK := 4

## The map editor reads this to know which plants to write when the map is saved.
var has_unsaved_changes := false

var _block_nodes: Dictionary[Vector2i, Array] = {}
## One plant, kept outside the scene, to copy meshes and shapes from.
var _model: Node3D


func _ready() -> void:
	if placements == null:
		placements = PlantPlacements.new()
	rebuild_all()
	has_unsaved_changes = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_model):
		_model.free()


func rebuild_all() -> void:
	_read_scene()
	for block: Vector2i in _block_nodes.keys():
		_remove_block(block)
	rebuild_chunks(placements.chunks.keys())


## Draws these chunks again, with the rest of their blocks.
func rebuild_chunks(chunks: Array[Vector2i]) -> void:
	has_unsaved_changes = true
	var blocks: Dictionary[Vector2i, bool] = {}
	for chunk in chunks:
		blocks[Vector2i((Vector2(chunk) / _block_width()).floor())] = true
	for block in blocks:
		_rebuild_block(block)


func _rebuild_block(block: Vector2i) -> void:
	_remove_block(block)
	var plants := _plants_in(block)
	if plants.is_empty() or kind == null:
		return
	# Blocks sit at their own middle, because that is where the view distance is measured.
	var middle := (Vector2(block) + Vector2.ONE / 2.0) * _block_width() * PlantPlacements.CHUNK_SIZE
	var place := Vector3(middle.x, plants[1], middle.y)
	var places := _places(plants, place)
	var nodes: Array[Node3D] = []
	for model: MeshInstance3D in _model_parts("MeshInstance3D"):
		nodes.append(_make_multimesh(model, places))
	var shapes := _model_parts("CollisionShape3D")
	if not Engine.is_editor_hint() and not shapes.is_empty():
		nodes.append(_make_body(shapes, places))
	for node in nodes:
		node.position = place
		add_child(node, false, INTERNAL_MODE_BACK)
	_block_nodes[block] = nodes


func _block_width() -> int:
	return FAR_BLOCK if kind and kind.view_distance > FAR_VIEW else 1


func _plants_in(block: Vector2i) -> PackedFloat32Array:
	var plants := PackedFloat32Array()
	var width := _block_width()
	for x in width:
		for z in width:
			plants.append_array(placements.chunks.get(block * width + Vector2i(x, z), PackedFloat32Array()))
	return plants


## Replaces some chunks at once. Undo and redo use this.
func set_chunks(changed: Dictionary[Vector2i, PackedFloat32Array], clearings: PackedVector3Array) -> void:
	placements.clearings = clearings
	for chunk in changed:
		if changed[chunk].is_empty():
			placements.chunks.erase(chunk)
		else:
			placements.chunks[chunk] = changed[chunk]
	rebuild_chunks(changed.keys())


## Grows plants on the whole land by the rules of their kind. Plants placed by hand stay, clearings
## stay empty, and the same seed gives the same forest again.
func grow(land: Terrain3D, keep_clear: Array[AABB]) -> void:
	for chunk: Vector2i in placements.chunks.keys():
		placements.filter_chunk(chunk, func(_at: Vector3, by_hand: bool) -> bool: return by_hand)
	var patches := FastNoiseLite.new()
	patches.seed = random_seed
	patches.frequency = 1.0 / kind.patch_size
	var hard := _hard_surface_ids(land)
	var region_size := land.region_size * land.vertex_spacing
	var whole_area := land.data.get_region_count() * region_size * region_size
	var spacing := maxf(kind.spacing, sqrt(whole_area / MOST_GROWN))
	var built := _by_chunk(keep_clear)
	for region: Vector2i in land.data.region_locations:
		_grow_area(Rect2(Vector2(region) * region_size, Vector2.ONE * region_size), spacing, land, patches, hard, built)
	rebuild_all()


## Puts the plants of these chunks back on the land after it was sculpted.
func settle(land: Terrain3D, chunks: Array[Vector2i]) -> void:
	var planted := chunks.filter(func(chunk: Vector2i) -> bool: return placements.chunks.has(chunk))
	for chunk: Vector2i in planted:
		var plants := placements.chunks[chunk]
		for i in range(0, plants.size(), PlantPlacements.STRIDE):
			var height := land.data.get_height(Vector3(plants[i], 0.0, plants[i + 2]))
			if not is_nan(height):
				plants[i + 1] = height
		placements.chunks[chunk] = plants
	rebuild_chunks(planted)


## Sorts boxes by the chunks they touch, so that each plant is only compared with those near it.
func _by_chunk(boxes: Array[AABB]) -> Dictionary[Vector2i, Array]:
	var sorted: Dictionary[Vector2i, Array] = {}
	for box in boxes:
		var wide := box.grow(CLEAR_MARGIN)
		var first := PlantPlacements.chunk_at(wide.position.x, wide.position.z)
		var last := PlantPlacements.chunk_at(wide.end.x, wide.end.z)
		for x in range(first.x, last.x + 1):
			for z in range(first.y, last.y + 1):
				sorted.get_or_add(Vector2i(x, z), []).append(wide)
	return sorted


func _grow_area(
		area: Rect2, spacing: float, land: Terrain3D, patches: FastNoiseLite,
		hard: Array[int], built: Dictionary[Vector2i, Array]) -> void:
	# One try in each cell of a grid, moved by chance: even spacing without visible rows.
	var random := RandomNumberGenerator.new()
	var cells := floori(area.size.x / spacing)
	var cell_size := area.size.x / cells
	random.seed = hash([random_seed, area.position])
	for cell_x in cells:
		for cell_z in cells:
			var jitter := Vector2(random.randf(), random.randf()) * 0.85
			var luck := random.randf()
			var turn := random.randf() * TAU
			var size := random.randf_range(kind.smallest, kind.largest)
			var place := area.position + (Vector2(cell_x, cell_z) + jitter) * cell_size
			if luck > _chance_at(place, patches) or placements.is_cleared(place.x, place.y):
				continue
			var at := Vector3(place.x, 0.0, place.y)
			if _can_grow(at, land, hard, built):
				at.y = land.data.get_height(at)
				placements.add(at, turn, size, false)


func _chance_at(place: Vector2, patches: FastNoiseLite) -> float:
	var patch := patches.get_noise_2dv(place) * 0.5 + 0.5
	# A higher density makes the patches wider until they cover everything.
	var in_patch := smoothstep(-0.1, 0.1, patch - (1.0 - density))
	return lerpf(density, in_patch, kind.patchiness)


func _can_grow(at: Vector3, land: Terrain3D, hard: Array[int], built: Dictionary[Vector2i, Array]) -> bool:
	var height := land.data.get_height(at)
	if is_nan(height) or height < kind.lowest or height > kind.highest:
		return false
	if land.data.get_normal(at).y < cos(deg_to_rad(kind.steepest_slope)):
		return false
	if not land.data.get_control_auto(at) and land.data.get_control_base_id(at) in hard:
		return false
	for box: AABB in built.get(PlantPlacements.chunk_at(at.x, at.z), []):
		if at.x > box.position.x and at.x < box.end.x and at.z > box.position.z and at.z < box.end.z:
			return false
	return true


func _hard_surface_ids(land: Terrain3D) -> Array[int]:
	var ids: Array[int] = []
	for i in land.assets.get_texture_count():
		if land.assets.get_texture_asset(i).name in HARD_SURFACES:
			ids.append(i)
	return ids


func _read_scene() -> void:
	if is_instance_valid(_model):
		_model.free()
	_model = kind.scene.instantiate() if kind and kind.scene else null


func _model_parts(type: String) -> Array[Node]:
	return _model.find_children("*", type, true, false) if _model else []


## Where a part of the model sits on the plant.
func _place_on_plant(part: Node3D) -> Transform3D:
	var place := part.transform
	var parent := part.get_parent()
	while parent != _model and parent is Node3D:
		place = parent.transform * place
		parent = parent.get_parent()
	return place


func _places(plants: PackedFloat32Array, middle: Vector3) -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for i in range(0, plants.size(), PlantPlacements.STRIDE):
		var turned := Basis(Vector3.UP, plants[i + 3]).scaled(Vector3.ONE * plants[i + 4])
		places.append(Transform3D(turned, Vector3(plants[i], plants[i + 1], plants[i + 2]) - middle))
	return places


func _make_multimesh(model: MeshInstance3D, places: Array[Transform3D]) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = model.mesh
	many.instance_count = places.size()
	var on_plant := _place_on_plant(model)
	for i in places.size():
		many.set_instance_transform(i, places[i] * on_plant)
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = many
	instance.material_override = model.material_override
	instance.cast_shadow = model.cast_shadow if kind.casts_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = kind.view_distance
	instance.visibility_range_end_margin = kind.view_distance * 0.05
	return instance


func _make_body(shapes: Array[Node], places: Array[Transform3D]) -> StaticBody3D:
	var body := StaticBody3D.new()
	for place in places:
		for model: CollisionShape3D in shapes:
			var shape := CollisionShape3D.new()
			shape.shape = model.shape
			shape.transform = place * _place_on_plant(model)
			body.add_child(shape)
	return body


func _remove_block(block: Vector2i) -> void:
	for node: Node in _block_nodes.get(block, []):
		node.queue_free()
	_block_nodes.erase(block)
