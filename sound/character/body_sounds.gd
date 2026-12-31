class_name BodySounds
extends Node
## Pain, panting and the heartbeat of somebody who is nearly dead.

@export var hurt: SoundDef
@export var hurt_badly: SoundDef
@export var died: SoundDef
## Losing more health than this at once hurts badly.
@export_range(1.0, 100.0, 1.0) var bad_damage := 20.0

@export_group("Always")
@export var panting: AudioStreamPlayer
## Panting starts below this much stamina, and gets louder as it runs out.
@export_range(0.0, 100.0, 1.0) var tired := 45.0
@export var heartbeat: AudioStreamPlayer
## The heart is heard below this much health.
@export_range(0.0, 100.0, 1.0) var weak := 40.0
@export_range(0.1, 10.0, 0.1, "suffix:s") var fade_seconds := 1.5

const SILENT := 0.001

var _player: Player


func _ready() -> void:
	set_process(false)


func listen_to(player: Player) -> void:
	_player = player
	player.body.struck.connect(_on_struck)
	player.body.wounded.connect(_on_wounded)
	player.body.died.connect(func() -> void: _play(died))
	set_process(true)


func _process(delta: float) -> void:
	var body := _player.body
	var is_alive := _player.hud.visible and not body.is_dead
	_fade(panting, 1.0 - body.stamina / tired if is_alive else 0.0, delta)
	_fade(heartbeat, 1.0 - body.health / weak if is_alive else 0.0, delta)


func _fade(player: AudioStreamPlayer, wanted: float, delta: float) -> void:
	var part := db_to_linear(player.volume_db) if player.playing else 0.0
	part = move_toward(part, clampf(wanted, 0.0, 1.0), delta / fade_seconds)
	player.volume_db = linear_to_db(maxf(part, SILENT))
	if part > SILENT and not player.playing:
		player.play()
	elif part <= SILENT:
		player.stop()


func _on_struck(damage: float) -> void:
	if not _player.body.is_dead:
		_play(hurt_badly if damage > bad_damage else hurt)


func _on_wounded(wound: Wound) -> void:
	_play(wound.kind.sound)


func _play(sound: SoundDef) -> void:
	Sounds.play(sound, _player.head.global_position, _player)
