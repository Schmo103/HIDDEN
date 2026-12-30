@tool
class_name Solid
extends StaticBody3D
## Base of the walls, floors and stairs of a custom building. They make their own mesh, collision and
## occluders from a few numbers in the Inspector, so any size is possible and scenes stay small.
##
## The made nodes are internal: they are not saved, and cannot be edited by hand.

const OCCLUDER_INSET := 0.02
const SMALLEST_OCCLUDER := 0.5

var _model: MeshInstance3D
var _parts: Array[Node] = []
var _is_waiting := false


func _ready() -> void:
	rebuild()


## Asks for a rebuild at the end of the frame. Several changes in one frame cost one rebuild.
func queue_rebuild() -> void:
	if _is_waiting or not is_node_ready():
		return
	_is_waiting = true
	rebuild.call_deferred()


func rebuild() -> void:
	_is_waiting = false
	for part in _parts:
		part.queue_free()
	_parts.clear()
	if _model == null:
		_model = MeshInstance3D.new()
		add_child(_model, false, INTERNAL_MODE_FRONT)
	var builder := SolidBuilder.new()
	_build(builder)
	_model.mesh = builder.commit()


## Adds faces to the builder, and solid boxes with add_solid_box().
func _build(_builder: SolidBuilder) -> void:
	pass


func add_solid_box(box: AABB, hides_what_is_behind := true) -> void:
	var shape := BoxShape3D.new()
	shape.size = box.size
	add_shape(shape, box.get_center())
	if not hides_what_is_behind or Engine.is_editor_hint() or _is_small(box.size):
		return
	var occluder := OccluderInstance3D.new()
	var solid := BoxOccluder3D.new()
	solid.size = (box.size - Vector3.ONE * OCCLUDER_INSET * 2.0).maxf(0.01)
	occluder.occluder = solid
	occluder.position = box.get_center()
	_add_part(occluder)


func add_shape(shape: Shape3D, at := Vector3.ZERO) -> void:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = at
	_add_part(collision)


func _add_part(part: Node) -> void:
	add_child(part, false, INTERNAL_MODE_FRONT)
	_parts.append(part)


## Hiding things behind a sliver costs more than it saves.
func _is_small(size: Vector3) -> bool:
	var sides := [size.x, size.y, size.z]
	sides.sort()
	return sides[1] < SMALLEST_OCCLUDER
