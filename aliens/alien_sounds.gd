class_name AlienSounds
extends Node
## What an alien sounds like. Its steps come from the Surface below its feet, like those of people.

@export var alien: Listener
@export var brain: AlienBrain

@export_group("Voice")
## Now and then while it roams.
@export var breathe: SoundDef
## Now and then while it follows a clue.
@export var sniff: SoundDef
## It noticed a noise, or lost sight of somebody.
@export var notice: SoundDef
## It saw somebody.
@export var spotted: SoundDef
## It lashes out.
@export var attack: SoundDef
## What it does to the body it hits.
@export var strike: SoundDef
@export_range(0.0, 60.0, 0.5, "suffix:s") var shortest_silence := 4.0
@export_range(0.0, 60.0, 0.5, "suffix:s") var longest_silence := 10.0

@export_group("Steps")
## Its feet are small and light: quieter and higher than those of people.
@export_range(0.0, 1.0, 0.05) var step_loudness := 0.3
@export_range(0.5, 2.0, 0.05) var step_pitch := 1.4


var _seconds_until_voice := randf() * longest_silence


func _ready() -> void:
	alien.stepped.connect(_on_stepped)
	brain.changed_its_mind.connect(_on_changed_its_mind)
	for behaviour in brain.get_children():
		if behaviour is HuntBehaviour:
			behaviour.struck.connect(_on_struck)


func _process(delta: float) -> void:
	_seconds_until_voice -= delta
	if _seconds_until_voice > 0.0 or brain.behaviour is HuntBehaviour:
		return
	_say(sniff if brain.behaviour is InvestigateBehaviour else breathe)


func _say(sound: SoundDef) -> void:
	_seconds_until_voice = randf_range(shortest_silence, longest_silence)
	Sounds.play(sound, alien.eyes(), alien)


func _on_stepped() -> void:
	var surface := Ground.below(alien.collision)
	if surface:
		Sounds.play(surface.step, alien.global_position, alien, step_loudness, step_pitch)


func _on_changed_its_mind(behaviour: AlienBehaviour) -> void:
	if behaviour is HuntBehaviour:
		_say(spotted)
	elif behaviour is InvestigateBehaviour:
		_say(notice)


func _on_struck(prey: Player) -> void:
	_say(attack)
	Sounds.play(strike, prey.global_position + Vector3.UP, alien)
