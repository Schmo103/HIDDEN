@tool
class_name MapSlab
extends Solid
## A floor of any size. It spans +X and +Z from its origin, and its top is at height 0.
## Its underside is the ceiling of the floor below.

@export var size := Vector2(4.0, 4.0):
	set(value):
		size = value
		queue_rebuild()
@export_range(0.05, 2.0, 0.05, "suffix:m") var thickness := 0.2:
	set(value):
		thickness = value
		queue_rebuild()
@export var top: Finish:
	set(value):
		top = value
		queue_rebuild()
@export var ceiling: Finish:
	set(value):
		ceiling = value
		queue_rebuild()
@export var edge: Finish:
	set(value):
		edge = value
		queue_rebuild()
## Where stairs and shafts come through, in the space of the slab. MapFloor fills this in.
@export_storage var holes: Array[Rect2] = []:
	set(value):
		if value != holes:
			holes = value
			queue_rebuild()


## Strips that carry the floor on under the outer half of the walls. MapFloor fills this in too.
@export_storage var rims: Array[Rect2] = []:
	set(value):
		if value != rims:
			rims = value
			queue_rebuild()


func area() -> Rect2:
	return Rect2(position.x, position.z, size.x, size.y)


func _build(builder: SolidBuilder) -> void:
	physics_material_override = top.surface if top else null
	var whole := Rect2(Vector2.ZERO, size)
	for part in SolidBuilder.cut(whole, holes):
		_build_plate(builder, part)
		add_solid_box(AABB(
			Vector3(part.position.x, -thickness, part.position.y), Vector3(part.size.x, thickness, part.size.y)))
	for rim in rims:
		_build_plate(builder, rim)
		_build_sides(builder, rim, false)
	_build_sides(builder, whole, false)
	for hole in holes:
		_build_sides(builder, hole.intersection(whole), true)


func _build_plate(builder: SolidBuilder, part: Rect2) -> void:
	var corner := Vector3(part.position.x, 0.0, part.position.y)
	var place := part.position + Vector2(position.x, position.z)
	var right := Vector3.RIGHT * part.size.x
	var back := Vector3.BACK * part.size.y
	builder.add_face(top, corner + back, right, -back, place)
	builder.add_face(ceiling, corner + Vector3.DOWN * thickness, right, back, place)


func _build_sides(builder: SolidBuilder, around: Rect2, faces_in: bool) -> void:
	if not around.has_area():
		return
	var up := Vector3.UP * thickness
	var corners: Array[Vector2] = [
		around.position, Vector2(around.position.x, around.end.y),
		around.end, Vector2(around.end.x, around.position.y),
	]
	for i in 4:
		var from := corners[i]
		var to := corners[(i + 1) % 4]
		if faces_in:
			var swap := from
			from = to
			to = swap
		var along := Vector3(to.x - from.x, 0.0, to.y - from.y)
		builder.add_face(edge, Vector3(from.x, -thickness, from.y), along, up)
