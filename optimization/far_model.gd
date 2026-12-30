@tool
class_name FarModel
extends MeshInstance3D
## A light copy of a building, made only of the surfaces that can be seen from far away.
## Rooms, furniture and hidden faces are left out. Press Bake again whenever the building changes.

## The full building to copy.
@export var source: Node3D
## Nobody closer than this sees the copy. Keep it a little under the DetailLevel's view distance,
## which is measured to the middle of the building.
@export_range(10.0, 500.0, 1.0, "or_greater", "suffix:m") var seen_from := 50.0
## Slivers thinner than this are left out, unless they stand against the sky like a mast.
## At 1080p a pixel covers 7 cm at 50 m.
@export_range(0.0, 0.5, 0.01, "suffix:m") var thinnest_detail := 0.05
@export_tool_button("Bake", "Bake") var bake_button := bake_and_save

## The building is looked at from rings of points around it, at these heights above the ground.
const EYE_HEIGHTS: Array[float] = [1.7, 12.0, 35.0, 80.0]
const EYES_PER_RING := 12
const SURFACE_GAP := 0.004


## Bakes, then saves the mesh beside the building's scene. A big building pauses the editor for a few minutes.
func bake_and_save() -> void:
	bake()
	var path := owner.scene_file_path.get_basename() + "_far_mesh.res"
	var error := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error("Could not save %s: %s" % [path, error_string(error)])
		return
	mesh.take_over_path(path)
	print("Saved %s" % path)


func bake() -> void:
	var models := _source_models()
	var walls := SightBlocker.new(self, models)
	var eyes := _eyes(walls.bounds)

	# One surface for each material, so the whole building takes only a few draw calls.
	var surfaces: Dictionary[Material, SurfaceTool] = {}
	for model in models:
		var placement := global_transform.affine_inverse() * model.global_transform
		for i in model.mesh.get_surface_count():
			var visible_part := _visible_part(model.mesh, i, placement, walls, eyes)
			if visible_part:
				var material := model.get_active_material(i)
				if not surfaces.has(material):
					surfaces[material] = SurfaceTool.new()
					surfaces[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				surfaces[material].append_from(visible_part, 0, Transform3D.IDENTITY)

	var result := ImporterMesh.new()
	for material in surfaces:
		var arrays := surfaces[material].commit_to_arrays()
		result.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, material)
	result.generate_lods(60.0, 25.0, [])
	mesh = result.get_mesh()


func _source_models() -> Array[MeshInstance3D]:
	var models: Array[MeshInstance3D] = []
	models.assign(source.find_children("*", "MeshInstance3D", true, false))
	if source is MeshInstance3D:
		models.append(source)
	models.erase(self)
	return models


func _eyes(bounds: AABB) -> PackedVector3Array:
	var eyes := PackedVector3Array()
	var centre := bounds.get_center() * Vector3(1.0, 0.0, 1.0)
	for height in EYE_HEIGHTS:
		for i in EYES_PER_RING:
			var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / EYES_PER_RING)
			eyes.append(centre + direction * seen_from + Vector3.UP * height)
	return eyes


## The triangles of one surface that any eye can see, or null when there are none.
func _visible_part(
		model: Mesh, index: int, placement: Transform3D,
		walls: SightBlocker, eyes: PackedVector3Array) -> ArrayMesh:
	var placed := SurfaceTool.new()
	placed.begin(Mesh.PRIMITIVE_TRIANGLES)
	placed.append_from(model, index, placement)
	var arrays := placed.commit_to_arrays()

	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var visible_triangles := []
	visible_triangles.resize(floori(indices.size() / 3.0))
	# Every triangle writes only its own slot, so the threads never touch the same data.
	var check := func(triangle: int) -> void:
		var first := triangle * 3
		visible_triangles[triangle] = _is_visible(
			corners[indices[first]], corners[indices[first + 1]], corners[indices[first + 2]], walls, eyes)
	var task := WorkerThreadPool.add_group_task(check, visible_triangles.size())
	WorkerThreadPool.wait_for_group_task_completion(task)

	var kept := PackedInt32Array()
	for triangle in visible_triangles.size():
		if visible_triangles[triangle]:
			kept.append_array(indices.slice(triangle * 3, triangle * 3 + 3))
	if kept.is_empty():
		return null
	arrays[Mesh.ARRAY_INDEX] = kept
	return _without_unused_vertices(arrays)


func _thickness(a: Vector3, b: Vector3, c: Vector3) -> float:
	var longest_side := maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
	return (b - a).cross(c - a).length() / maxf(longest_side, 0.0001)


## Looks at the middle of the triangle and at a point near each corner.
func _is_visible(
		a: Vector3, b: Vector3, c: Vector3,
		walls: SightBlocker, eyes: PackedVector3Array) -> bool:
	var facing := SightBlocker.facing(a, b, c)
	var is_thin := _thickness(a, b, c) < thinnest_detail
	var middle := (a + b + c) / 3.0
	for point: Vector3 in [middle, middle.lerp(a, 0.9), middle.lerp(b, 0.9), middle.lerp(c, 0.9)]:
		var target := point + facing * SURFACE_GAP
		for eye in eyes:
			if facing.dot(eye - point) <= 0.0:
				continue
			if is_thin and not _has_sky_behind(point, eye, walls):
				continue
			if walls.can_see(eye, target):
				return true
	return false


func _has_sky_behind(point: Vector3, eye: Vector3, walls: SightBlocker) -> bool:
	var direction := eye.direction_to(point)
	return walls.distance_to_wall(point + direction * SURFACE_GAP, direction) == INF


func _without_unused_vertices(arrays: Array) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.create_from_arrays(arrays)
	surface.deindex()
	surface.index()
	return surface.commit()
