extends Node
## The debug switch of the game, reachable everywhere as DebugMode. While it is on nobody gets
## hungry, tired or hurt, falls included. Turning it off starts survival.
## Whether the game starts with it on is in the Inspector of debug_mode.tscn.

signal switched(on: bool)

@export var is_on := true:
	set(value):
		if value != is_on:
			is_on = value
			switched.emit(is_on)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_mode"):
		is_on = not is_on
