class_name Spinner
extends Node3D
## Turns around its own axis for as long as it is switched on, like the blades of a fan.

@export var axis := Vector3.BACK
@export_range(0.0, 600.0, 1.0, "suffix:rpm") var speed := 40.0
@export var is_on := true
## How long it takes to get up to speed and to run down.
@export_range(0.1, 20.0, 0.1, "suffix:s") var seconds_to_full_speed := 4.0

var _current_speed := 0.0


func _ready() -> void:
	_current_speed = speed if is_on else 0.0


func _process(delta: float) -> void:
	var wanted := speed if is_on else 0.0
	_current_speed = move_toward(_current_speed, wanted, speed / seconds_to_full_speed * delta)
	rotate_object_local(axis.normalized(), _current_speed / 60.0 * TAU * delta)
