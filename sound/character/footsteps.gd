class_name Footsteps
extends Node
## Steps, landings and climbing. What they sound like comes from the Surface below the feet.

@export var jump: SoundDef
## For ladders that have no sound of their own.
@export var rung: SoundDef

@export_group("Loudness")
@export_range(0.0, 1.0, 0.05) var walking := 0.6
@export_range(0.0, 1.0, 0.05) var sprinting := 1.0
@export_range(0.0, 1.0, 0.05) var crouching := 0.2
@export_range(0.0, 1.0, 0.05) var crawling := 0.35
## Landing at this speed is as loud as it gets.
@export_range(1.0, 20.0, 0.5, "suffix:m/s") var hardest_landing := 9.0

## Coming off a kerb is not a landing.
const SOFTEST_LANDING := 2.5

var _player: Player


func listen_to(player: Player) -> void:
	_player = player
	player.stepped.connect(_on_stepped)
	player.climbed.connect(_on_climbed)
	player.jumped.connect(func() -> void: _play(jump, 1.0))
	player.landed.connect(_on_landed)


func _on_stepped() -> void:
	var surface := Ground.below(_player)
	if surface == null:
		return
	if _player.is_crawling():
		_play(surface.crawl, crawling)
	elif _player.is_crouching():
		_play(surface.step, crouching)
	else:
		var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
		var pace := inverse_lerp(_player.walk_speed, _player.sprint_speed, speed)
		_play(surface.step, lerpf(walking, sprinting, clampf(pace, 0.0, 1.0)))


func _on_climbed(ladder: Ladder) -> void:
	_play(ladder.climb_sound if ladder.climb_sound else rung, walking)


func _on_landed(speed: float) -> void:
	var surface := Ground.below(_player)
	if surface and speed > SOFTEST_LANDING:
		_play(surface.landing, clampf(speed / hardest_landing, 0.3, 1.0))


func _play(sound: SoundDef, loudness: float) -> void:
	Sounds.play(sound, _player.global_position + Vector3.UP * 0.1, _player, loudness)
