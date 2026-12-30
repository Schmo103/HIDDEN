@tool
class_name SlidingDoor
extends Openable
## Panels that slide out of the way, for lifts, blast doors and shutters.
## An optional SecondLeaf slides the opposite way.

## How far the Leaf moves when fully open.
@export var slide := Vector3(-0.7, 0.0, 0.0)

@onready var _leaf: PhysicsBody3D = $Leaf
@onready var _second_leaf: PhysicsBody3D = get_node_or_null("SecondLeaf")
@onready var _shut := _leaf.position
@onready var _second_shut := _second_leaf.position if _second_leaf else Vector3.ZERO


func _moving_parts() -> Array[PhysicsBody3D]:
	var parts: Array[PhysicsBody3D] = [_leaf]
	if _second_leaf:
		parts.append(_second_leaf)
	return parts


func _place_parts(at: float) -> void:
	var moved := slide * smoothstep(0.0, 1.0, absf(at))
	_leaf.position = _shut + moved
	if _second_leaf:
		_second_leaf.position = _second_shut - moved
