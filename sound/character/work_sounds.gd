class_name WorkSounds
extends Node3D
## The sound of whatever the hands are busy with: sawing, eating, bandaging. It goes on until the
## work is done or given up. Its place is where the hands are.

@export var voice: SoundVoice

const HAND := Vector3(0.0, -0.25, -0.35)

var _player: Player
var _work: SoundDef


func listen_to(player: Player) -> void:
	_player = player
	voice.makers = [player.get_rid()]
	voice.finished.connect(_play_next)
	player.hold_bar.started.connect(_start)
	player.hold_bar.stopped.connect(_stop)
	player.health_screen.task_started.connect(_start)
	player.health_screen.task_stopped.connect(_stop)


func _start(work: SoundDef) -> void:
	_work = work
	_play_next()


func _play_next() -> void:
	if _work == null:
		return
	voice.global_position = _player.camera.to_global(HAND)
	voice.start(_work)
	Sounds.make_noise(_work, voice.global_position, _player)


func _stop() -> void:
	_work = null
	voice.stop()
