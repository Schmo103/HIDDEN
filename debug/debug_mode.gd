extends Node
## The debug switch of the game, reachable everywhere as DebugMode. While it is on nobody gets
## hungry, tired or hurt, falls included. Turning it off starts survival.
## Whether the game starts with it on is in the Inspector of debug_mode.tscn.

signal switched(on: bool)
## Enemies were taken out of the game or put back.
signal enemies_switched

@export var is_on := true:
	set(value):
		if value != is_on:
			is_on = value
			switched.emit(is_on)
			enemies_switched.emit()

## Only counts in debug mode. Without it there are always enemies.
@export var enemies_on := true:
	set(value):
		enemies_on = value
		enemies_switched.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_mode"):
		is_on = not is_on
	elif event.is_action_pressed("debug_enemies") and is_on:
		enemies_on = not enemies_on


func has_enemies() -> bool:
	return enemies_on or not is_on
