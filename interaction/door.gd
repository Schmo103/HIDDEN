@tool
class_name Door
extends Openable
## A panel on hinges: a door, a grate, a hatch or a lid. It turns around the origin of its Leaf.
## An optional SecondLeaf mirrors the first.

## How far it swings when fully open.
@export_range(0.0, 180.0, 1.0, "degrees") var swing := 95.0:
	set(value):
		swing = value
		if is_node_ready():
			_place_parts(openness)
## The line the hinges sit on, seen from the leaf.
@export var hinge := Vector3.UP
## Opens away from whoever opens it. Otherwise it only opens to the positive side.
@export var both_ways := true

@onready var _leaf: PhysicsBody3D = $Leaf
@onready var _second_leaf: PhysicsBody3D = get_node_or_null("SecondLeaf")
@onready var _shut := _leaf.basis
@onready var _second_shut := _second_leaf.basis if _second_leaf else Basis.IDENTITY


func _moving_parts() -> Array[PhysicsBody3D]:
	var parts: Array[PhysicsBody3D] = [_leaf]
	if _second_leaf:
		parts.append(_second_leaf)
	return parts


func _place_parts(at: float) -> void:
	var angle := deg_to_rad(swing) * signf(at) * smoothstep(0.0, 1.0, absf(at))
	_leaf.basis = _shut * Basis(hinge, angle)
	if _second_leaf:
		_second_leaf.basis = _second_shut * Basis(hinge, -angle)


func _open_goal(by: Node3D) -> float:
	if both_ways and by and to_local(by.global_position).z < 0.0:
		return -1.0
	return 1.0
