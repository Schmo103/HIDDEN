extends Node
## Plays the sounds of the game, reachable everywhere as Sounds.
##
##     Sounds.play(sound, global_position, self)
##
## Every player's own copy of the game does this by itself, so nothing here has to go online.

## Something made a noise that can be heard from `reach` metres away. Things that hunt by ear listen
## to this. `maker` is whoever or whatever made it, and may be null.
signal noise_made(at: Vector3, reach: float, maker: Node)

## How many sounds can be heard at once. When all are busy, the one that started first gives way.
@export_range(4, 64) var voice_count := 32
## How many of them can be the same sound.
@export_range(1, 16) var most_alike := 5

## What the open air sounds like now. The LightingRig sets it to that of the time of day.
var outdoors: Ambience

const SECONDS_BETWEEN_CHECKS := 0.15
## The same sound, twice within this time, counts as one.
const ECHO_SECONDS := 0.04

## From the one that started first to the latest.
var _voices: Array[SoundVoice] = []
var _started: Dictionary[SoundDef, float] = {}
var _seconds_until_check := 0.0


func _ready() -> void:
	for i in voice_count:
		var voice := SoundVoice.new()
		add_child(voice)
		_voices.append(voice)


func _process(delta: float) -> void:
	_seconds_until_check -= delta
	if _seconds_until_check > 0.0:
		return
	_seconds_until_check = SECONDS_BETWEEN_CHECKS
	for voice in _voices:
		if voice.playing and voice.bus != Surroundings.DETAIL_BUS:
			voice.muffle(0.5)


## Plays a sound somewhere in the world. A sound that is null is silent, so nobody has to check.
## `loudness` also counts for how far away it gives somebody away.
func play(sound: SoundDef, at: Vector3, maker: Node = null, loudness := 1.0, pitch := 1.0) -> void:
	if sound == null or _just_played(sound):
		return
	make_noise(sound, at, maker, loudness)
	var voice := _start_voice(sound, at, loudness, pitch, maker)
	if voice:
		_started[sound] = _now()


## Plays a sound that belongs to the surroundings. It gives nobody away and no wall stops it.
func play_around(sound: SoundDef, at: Vector3) -> void:
	var voice := _start_voice(sound, at, 1.0, 1.0, null)
	if voice:
		voice.bus = Surroundings.DETAIL_BUS
		voice.volume_db = sound.random_volume_db()


## Lets things that hunt by ear know of a sound, without playing it.
func make_noise(sound: SoundDef, at: Vector3, maker: Node, loudness := 1.0) -> void:
	if sound.noise_m > 0.0:
		noise_made.emit(at, sound.noise_m * loudness, maker)


## How many sounds from play() can be heard now.
func count_playing() -> int:
	return _voices.filter(func(voice: SoundVoice) -> bool: return voice.playing).size()


func _start_voice(sound: SoundDef, at: Vector3, loudness: float, pitch: float, maker: Node) -> SoundVoice:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(at) > sound.range_m or sound.clips().is_empty():
		return null
	var voice := _free_voice(sound)
	_voices.erase(voice)
	_voices.append(voice)
	voice.global_position = at
	voice.makers = SoundVoice.bodies_of(maker)
	voice.start(sound, loudness, pitch)
	return voice


func _free_voice(sound: SoundDef) -> SoundVoice:
	var alike := _voices.filter(
		func(voice: SoundVoice) -> bool: return voice.playing and voice.sound == sound)
	if alike.size() >= most_alike:
		return alike[0]
	for voice in _voices:
		if not voice.playing:
			return voice
	return _voices[0]


func _just_played(sound: SoundDef) -> bool:
	return _now() - _started.get(sound, -INF) < ECHO_SECONDS


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
