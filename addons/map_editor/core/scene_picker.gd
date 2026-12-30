@tool
class_name ScenePicker
extends RefCounted
## Finds what a ray hits in the edited scene: the land, or the exact triangle of a mesh.
## Works on meshes instead of collision, so pieces without collision can be hit too.

const FAR := 4000.0

var _triangles: Dictionary[Mesh, TriangleMesh] = {}


## Fills in the pointer. Everything below the nodes in `ignored` is looked through.
func pick(pointer: MapPointer, world: World3D, land: Terrain3D, ignored: Array[Node]) -> void:
	pointer.has_hit = false
	var nearest := FAR
	if land and land.data:
		var ground := land.get_intersection(pointer.from, pointer.direction, false)
		if ground.is_finite() and ground.z < 3.4e38:
			var normal := land.data.get_normal(ground)
			nearest = pointer.from.distance_to(ground)
			_set_hit(pointer, ground, normal if normal.is_finite() else Vector3.UP, null)

	var end := pointer.from + pointer.direction * FAR
	for id in RenderingServer.instances_cull_ray(pointer.from, end, world.scenario):
		var model := instance_from_id(id) as MeshInstance3D
		if model == null or model.mesh == null or not model.is_visible_in_tree():
			continue
		if ignored.any(func(node: Node) -> bool: return node == model or node.is_ancestor_of(model)):
			continue
		var hit := _hit_mesh(model, pointer)
		if not hit.is_empty() and pointer.from.distance_to(hit.position) < nearest:
			nearest = pointer.from.distance_to(hit.position)
			_set_hit(pointer, hit.position, hit.normal, model)


func _hit_mesh(model: MeshInstance3D, pointer: MapPointer) -> Dictionary:
	var to_mesh := model.global_transform.affine_inverse()
	var local_direction := (to_mesh.basis * pointer.direction).normalized()
	var triangles := _triangles_of(model.mesh)
	if triangles == null:
		return {}
	var hit := triangles.intersect_ray(to_mesh * pointer.from, local_direction)
	if hit.is_empty():
		return {}
	return {
		position = model.global_transform * (hit.position as Vector3),
		normal = (model.global_basis.inverse().transposed() * (hit.normal as Vector3)).normalized(),
	}


func _triangles_of(mesh: Mesh) -> TriangleMesh:
	if not _triangles.has(mesh):
		_triangles[mesh] = mesh.generate_triangle_mesh()
	return _triangles[mesh]


## Meshes of walls and roads change all the time, so old ones must not pile up.
func forget() -> void:
	_triangles.clear()


func _set_hit(pointer: MapPointer, position: Vector3, normal: Vector3, node: Node3D) -> void:
	pointer.has_hit = true
	pointer.position = position
	pointer.normal = normal if normal.dot(pointer.direction) < 0.0 else -normal
	pointer.node = node
