@abstract
class_name AlienBehaviour
extends Node
## One thing an alien can do. Add it as a child of its AlienBrain, above everything less urgent.

@onready var brain: AlienBrain = get_parent()
@onready var alien := brain.alien
@onready var senses := brain.senses


## True while it should happen, unless something above it wants to as well.
@abstract func is_wanted() -> bool


## Runs in every physics frame while the alien does this.
@abstract func act(delta: float) -> void


func start() -> void:
	pass


func stop() -> void:
	pass


## What it is up to, for the debug label.
@abstract func describe() -> String
