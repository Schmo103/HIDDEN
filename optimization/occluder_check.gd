@tool
class_name OccluderCheck
extends Node
## Put this in a building to test its OccluderInstance3D boxes: solid parts that hide whatever is behind them.
##
## A box must stay inside solid walls and floors. If it sticks out, or covers a window or a door,
## things vanish that should be seen. The Check button looks for such boxes.

@export_tool_button("Check for boxes that stick out", "Search") var check_button := print_check

const RAYS_PER_BOX := 400
## A few rays slip through slits too thin to matter, such as louvres.
const ALLOWED_PART := 0.02
## A box may touch the surface that covers it.
const TOLERANCE := 0.02


## Prints which boxes can be seen from the outside, or from any room that has a light.
func print_check() -> void:
	var exposed := find_exposed_occluders()
	for path in exposed:
		push_warning("%s sticks out of the building" % path)
	print("%s: %d boxes checked, %d stick out" % [
		_building().name, _occluders().size(), exposed.size(),
	])


func find_exposed_occluders() -> Array[NodePath]:
	var models: Array[MeshInstance3D] = []
	models.assign(_building().find_children("*", "MeshInstance3D", true, false))
	var walls := SightBlocker.new(_building(), models)
	var viewpoints := _viewpoints(walls.bounds)
	var random := RandomNumberGenerator.new()
	random.seed = 1

	var exposed: Array[NodePath] = []
	for occluder in _occluders():
		if _is_exposed(occluder, walls, viewpoints, random):
			exposed.append(get_path_to(occluder))
	return exposed


func _is_exposed(
		occluder: OccluderInstance3D, walls: SightBlocker,
		viewpoints: PackedVector3Array, random: RandomNumberGenerator) -> bool:
	var size: Vector3 = occluder.occluder.size
	var box := AABB(-size / 2.0, size)
	var to_building := _to_building(occluder)
	var to_box := to_building.affine_inverse()
	var exposed_rays := 0
	for i in RAYS_PER_BOX:
		var eye := viewpoints[random.randi() % viewpoints.size()]
		if box.has_point(to_box * eye):
			continue
		var inside_box := size * Vector3(
			random.randf() - 0.5, random.randf() - 0.5, random.randf() - 0.5)
		var box_hit: Variant = box.intersects_segment(to_box * eye, inside_box)
		if box_hit == null:
			continue
		var distance := eye.distance_to(to_building * (box_hit as Vector3))
		var direction := eye.direction_to(to_building * inside_box)
		if walls.distance_to_wall(eye, direction) > distance + TOLERANCE:
			exposed_rays += 1
	return exposed_rays > RAYS_PER_BOX * ALLOWED_PART


## Points around the building, plus one under each lamp.
func _viewpoints(bounds: AABB) -> PackedVector3Array:
	var points := PackedVector3Array()
	var radius := bounds.size.length()
	for height: float in [0.05, 0.3, 0.6, 1.2]:
		for step in 24:
			var around := Vector3.FORWARD.rotated(Vector3.UP, TAU * step / 24.0) * radius
			points.append(around + Vector3(bounds.get_center().x, bounds.size.y * height, bounds.get_center().z))
	for lamp: Node3D in _building().find_children("*", "OmniLight3D", true, false):
		points.append(_to_building(lamp) * Vector3(0.0, -0.8, 0.0))
	return points


func _occluders() -> Array[OccluderInstance3D]:
	var boxes: Array[OccluderInstance3D] = []
	boxes.assign(_building().find_children("*", "OccluderInstance3D", true, false).filter(
		func(node: OccluderInstance3D) -> bool: return node.occluder is BoxOccluder3D))
	return boxes


func _building() -> Node3D:
	return get_parent() as Node3D


func _to_building(node: Node3D) -> Transform3D:
	return _building().global_transform.affine_inverse() * node.global_transform
