class_name HangingRope
extends Ladder
## A rope that hangs over an edge. People climb it like a ladder and can take it back.
## The origin is as high as the edge, and as far out as somebody who hangs on the rope.

const LONGEST := 10.0
## How far the climbing space reaches above the edge, to lift climbers over it.
const ABOVE_EDGE := 0.5
## How far out from the edge the origin has to be.
const CLEARANCE := 0.36

var length := LONGEST

@onready var _shape: CollisionShape3D = $Shape
@onready var _model: MeshInstance3D = $Model


func _ready() -> void:
	super()
	var box: BoxShape3D = _shape.shape
	box.size.y = length + ABOVE_EDGE
	_shape.position.y = (ABOVE_EDGE - length) / 2.0
	var strand: CylinderMesh = _model.mesh
	strand.height = length
	_model.position.y = -length / 2.0


## Keeps climbers on the rope where there is no wall behind it, until they can step onto the edge.
func centres(climber: Player) -> bool:
	return to_local(climber.global_position).y < 0.0
