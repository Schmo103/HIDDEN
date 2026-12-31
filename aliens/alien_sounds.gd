class_name AlienSounds
extends Node
## What an alien sounds like. Its steps come from the Surface below its feet, like those of people.

@export var alien: Listener
@export var brain: AlienBrain
## It noticed a noise or saw somebody.
@export var notice: SoundDef
## It hit somebody.
@export var strike: SoundDef

@export_group("Steps")
## Its feet are small and light: quieter and higher than those of people.
@export_range(0.0, 1.0, 0.05) var step_loudness := 0.3
@export_range(0.5, 2.0, 0.05) var step_pitch := 1.4


func _ready() -> void:
	alien.stepped.connect(_on_stepped)
	brain.changed_its_mind.connect(_on_changed_its_mind)
	for behaviour in brain.get_children():
		if behaviour is HuntBehaviour:
			behaviour.struck.connect(_on_struck)


func _on_stepped() -> void:
	var surface := Ground.below(alien.collision)
	if surface:
		Sounds.play(surface.step, alien.global_position, alien, step_loudness, step_pitch)


func _on_changed_its_mind(behaviour: AlienBehaviour) -> void:
	if behaviour is not RoamBehaviour:
		Sounds.play(notice, alien.eyes(), alien)


func _on_struck(prey: Player) -> void:
	Sounds.play(strike, prey.global_position + Vector3.UP, alien)
