class_name SightBlocker
extends RefCounted
## Answers "is there a wall in the way?" using the opaque triangles of a building's meshes.
## Walls are only drawn from the front, so looking at the back of one does not block the view.

const STEP_THROUGH := 0.002

var bounds: AABB

var _triangles: TriangleMesh
var _corners: PackedVector3Array


## Collects the meshes under a node, measured in that node's space.
func _init(building: Node3D, models: Array[MeshInstance3D]) -> void:
	var surfaces := SurfaceTool.new()
	surfaces.begin(Mesh.PRIMITIVE_TRIANGLES)
	var to_building := building.global_transform.affine_inverse()
	for model in models:
		for i in model.mesh.get_surface_count():
			if not is_see_through(model.get_active_material(i)):
				surfaces.append_from(model.mesh, i, to_building * model.global_transform)
	var walls := surfaces.commit()
	bounds = walls.get_aabb()
	_triangles = walls.generate_triangle_mesh()
	_corners = _triangles.get_faces()


static func is_see_through(material: Material) -> bool:
	var standard := material as BaseMaterial3D
	return standard != null and standard.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED


## Direction a triangle faces. Godot draws triangles whose corners run clockwise.
static func facing(a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	return (c - a).cross(b - a).normalized()


## Distance to the first wall that would be drawn, or INF.
func distance_to_wall(eye: Vector3, direction: Vector3) -> float:
	var from := eye
	while true:
		var hit := _triangles.intersect_ray(from, direction)
		if hit.is_empty():
			break
		if direction.dot(_facing_of(hit.face_index)) < 0.0:
			return eye.distance_to(hit.position)
		from = hit.position + direction * STEP_THROUGH
	return INF


func can_see(eye: Vector3, target: Vector3) -> bool:
	return distance_to_wall(eye, eye.direction_to(target)) >= eye.distance_to(target)


func _facing_of(triangle: int) -> Vector3:
	var first := triangle * 3
	return facing(_corners[first], _corners[first + 1], _corners[first + 2])
