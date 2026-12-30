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


func area() -> Rect2:
	return Rect2(position.x, position.z, size.x, size.y)


func _build(builder: SolidBuilder) -> void:
	var whole := Rect2(Vector2.ZERO, size)
	var right := Vector3.RIGHT
	var back := Vector3.BACK
	for part in SolidBuilder.cut(whole, holes):
		var corner := Vector3(part.position.x, 0.0, part.position.y)
		var place := part.position + Vector2(position.x, position.z)
		builder.add_face(top, corner + back * part.size.y, right * part.size.x, -back * part.size.y, place)
		builder.add_face(ceiling, corner + Vector3.DOWN * thickness, right * part.size.x, back * part.size.y, place)
		add_solid_box(AABB(corner + Vector3.DOWN * thickness, Vector3(part.size.x, thickness, part.size.y)))
	_build_sides(builder, whole, false)
	for hole in holes:
		_build_sides(builder, hole.intersection(whole), true)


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
