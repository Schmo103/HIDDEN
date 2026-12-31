@tool
class_name SoundZone
extends Area3D
## A place with its own Ambience. Give it a CollisionShape3D. Without a zone, the game finds out by
## itself whether somebody is outside, in a room or in a vent.

const LAYER := 64

@export var ambience: Ambience


func _init() -> void:
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false
