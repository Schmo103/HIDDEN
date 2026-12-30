@tool
class_name Door
extends Node3D
## A hinged door. Each leaf turns around its own origin; a second leaf mirrors the first.

@export_range(-110.0, 110.0, 1.0, "degrees") var open_angle := 0.0:
	set(value):
		open_angle = value
		_turn_leaves()

@onready var _leaf: Node3D = $Leaf
@onready var _second_leaf: Node3D = get_node_or_null("SecondLeaf")


func _ready() -> void:
	_turn_leaves()


func _turn_leaves() -> void:
	if not is_node_ready():
		return
	_leaf.rotation_degrees.y = open_angle
	if _second_leaf:
		_second_leaf.rotation_degrees.y = 180.0 - open_angle
