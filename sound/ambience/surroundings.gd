class_name Surroundings
extends Node
## Feels out the space around the listener, and makes the game sound like it: the Ambience, the echo
## and how much of the open air comes in. It works in every building, also in new ones.

const WORLD_BUS := &"World"
const OUTDOORS_BUS := &"Outdoors"
const BEDS_BUS := &"Ambience"
const DETAIL_BUS := &"Ambience"

## For any room without something more special.
@export var indoors: Ambience
## Longest distance at which a wall still counts.
@export_range(5.0, 100.0, 1.0, "suffix:m") var reach := 30.0
## How long one place takes to fade into the next.
@export_range(0.1, 10.0, 0.1, "suffix:s") var fade_seconds := 2.0
@export_range(0.0, 1.0, 0.01) var strongest_echo := 0.5

## Tones of the open air above this are lost behind walls.
@export_range(200.0, 20000.0, 10.0, "suffix:Hz") var dullness := 900.0

const SECONDS_BETWEEN_CHECKS := 0.25
const WORLD_LAYER := 1
const SIDES := 8
const SILENT_DB := -60.0
const CLEAR_HZ := 20000.0
## With this much of the sky hidden, somebody is indoors.
const COVERED := 0.6
## With walls closer than this on most sides, they decide what it sounds like themselves.
const TIGHT := 1.6
const NEAREST_DETAIL := 5.0
const FURTHEST_DETAIL := 14.0

## Where the listener is now.
var here: Ambience
## Part of the sky that is hidden.
var cover := 0.0
## Average distance to the walls.
var openness := 0.0

var _seen: Ambience
var _beds: Dictionary[SoundDef, AudioStreamPlayer] = {}
var _seconds_until_check := 0.0
var _seconds_until_detail := 10.0
var _outdoors_share := 1.0

@onready var _reverb: AudioEffectReverb = _effect(WORLD_BUS)
@onready var _outdoors_filter: AudioEffectLowPassFilter = _effect(OUTDOORS_BUS)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_seconds_until_check -= delta
	if _seconds_until_check <= 0.0:
		_seconds_until_check = SECONDS_BETWEEN_CHECKS
		_look_around(camera)
	if here == null:
		return
	_fade_beds(delta)
	_fade_space(delta)
	_seconds_until_detail -= delta
	if _seconds_until_detail <= 0.0:
		_play_detail(camera.global_position)


## A new place counts once it was seen twice in a row, so that a doorway does not flicker.
func _look_around(camera: Camera3D) -> void:
	var seen := _find_ambience(camera)
	if seen == _seen or here == null:
		if here != seen:
			_seconds_until_detail = _pause(seen)
		here = seen
	_seen = seen


func _find_ambience(camera: Camera3D) -> Ambience:
	var space := camera.get_world_3d().direct_space_state
	var from := camera.global_position
	var walls := _walls_around(space, from)
	var zone := _zone_at(space, from)
	if zone and zone.ambience:
		return zone.ambience
	if cover < COVERED:
		return Sounds.outdoors
	return _ambience_of(walls) if walls.size() > SIDES / 2 else indoors


## Casts rays to all sides and upwards. Returns the walls that are within arm's reach.
func _walls_around(space: PhysicsDirectSpaceState3D, from: Vector3) -> Array[Node]:
	var found: Array[Node] = []
	var distance := 0.0
	var hidden := 0.0
	for i in SIDES:
		var side := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / SIDES)
		var wall := _cast(space, from, side)
		distance += from.distance_to(wall.position) if wall else reach
		if wall and from.distance_to(wall.position) < TIGHT:
			found.append(wall.collider)
		if _cast(space, from, side + Vector3.UP * 1.5):
			hidden += 0.5 / SIDES
	if _cast(space, from, Vector3.UP):
		hidden += 0.5
	openness = distance / SIDES
	cover = hidden
	return found


func _cast(space: PhysicsDirectSpaceState3D, from: Vector3, direction: Vector3) -> Dictionary:
	var to := from + direction.normalized() * reach
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD_LAYER))


func _zone_at(space: PhysicsDirectSpaceState3D, point: Vector3) -> SoundZone:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = point
	query.collision_mask = SoundZone.LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hits := space.intersect_point(query, 1)
	return hits[0].collider as SoundZone if hits else null


## That of the Surface that most of these are made of, such as the tin of a vent.
func _ambience_of(walls: Array[Node]) -> Ambience:
	var special := walls.filter(func(wall: Node) -> bool: return Surface.of(wall).ambience_within != null)
	if special.size() * 2 < walls.size():
		return indoors
	return Surface.of(special[0]).ambience_within


func _fade_beds(delta: float) -> void:
	var outdoors: Array[SoundDef] = Sounds.outdoors.beds if Sounds.outdoors else ([] as Array[SoundDef])
	var wanted := here.beds + outdoors
	for bed in wanted:
		if bed not in _beds:
			_beds[bed] = _start_bed(bed)
	for bed in _beds:
		var player := _beds[bed]
		player.bus = OUTDOORS_BUS if bed in outdoors else BEDS_BUS
		var is_wanted := bed in wanted
		var part := move_toward(db_to_linear(player.volume_db - bed.volume_db), 1.0 if is_wanted else 0.0, delta / fade_seconds)
		player.volume_db = bed.volume_db + maxf(linear_to_db(part), SILENT_DB)
		if not is_wanted and is_zero_approx(part):
			player.queue_free()
			_beds.erase(bed)
			return


func _start_bed(bed: SoundDef) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = bed.pick()
	player.volume_db = SILENT_DB
	add_child(player)
	if player.stream:
		player.finished.connect(player.play)
		player.play(randf() * player.stream.get_length())
	return player


func _fade_space(delta: float) -> void:
	var share := here.outdoors_heard if here != Sounds.outdoors else 1.0
	_outdoors_share = move_toward(_outdoors_share, share, delta / fade_seconds)
	var volume := maxf(linear_to_db(_outdoors_share), SILENT_DB)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(OUTDOORS_BUS), volume)
	_outdoors_filter.cutoff_hz = dullness * pow(CLEAR_HZ / dullness, _outdoors_share)

	var size := clampf(openness / 15.0, 0.0, 1.0)
	var weight := minf(delta / fade_seconds * 3.0, 1.0)
	_reverb.wet = lerpf(_reverb.wet, here.echo * strongest_echo * lerpf(0.6, 1.4, size), weight)
	_reverb.room_size = lerpf(_reverb.room_size, lerpf(0.15, 0.9, size), weight)


func _play_detail(around: Vector3) -> void:
	_seconds_until_detail = _pause(here)
	if here.details.is_empty():
		return
	var away := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(NEAREST_DETAIL, FURTHEST_DETAIL)
	Sounds.play_around(here.details.pick_random(), around + away)


func _pause(place: Ambience) -> float:
	return randf_range(place.seconds_between.x, place.seconds_between.y) if place else 0.0


func _effect(bus: StringName) -> AudioEffect:
	return AudioServer.get_bus_effect(AudioServer.get_bus_index(bus), 0)
