class_name RoamBehaviour
extends AlienBehaviour
## Wanders around the place where it started, and stops now and then to listen.

@export_range(0.0, 10.0, 0.1, "suffix:m/s") var speed := 1.2
## How far it strays from where it started.
@export_range(1.0, 200.0, 1.0, "suffix:m") var range_m := 35.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var shortest_rest := 1.5
@export_range(0.0, 60.0, 0.5, "suffix:s") var longest_rest := 5.0

@onready var _home := alien.global_position

var _seconds_to_rest := 0.0


func is_wanted() -> bool:
	return true


func start() -> void:
	_pick_place()


func act(delta: float) -> void:
	if not brain.has_arrived():
		return
	brain.stand_still()
	_seconds_to_rest -= delta
	if _seconds_to_rest <= 0.0:
		_pick_place()


func describe() -> String:
	return "Listening" if brain.has_arrived() else "Roaming"


func _pick_place() -> void:
	_seconds_to_rest = randf_range(shortest_rest, longest_rest)
	brain.go_to(brain.place_near(_home, 0.0, range_m), speed)
