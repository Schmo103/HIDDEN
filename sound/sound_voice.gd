class_name SoundVoice
extends AudioStreamPlayer3D
## Plays one sound at one place in the world. Walls between that place and the listener make it
## quieter and duller.

const CLEAR_BUS := &"World"
const MUFFLED_BUS := &"Muffled"
const HEAVY_BUS := &"Heavy"

const WORLD_LAYER := 1
## Volume lost at each wall in between.
const WALL_LOSS_DB := 7.0
## More walls than this make no difference.
const MOST_WALLS := 3
const MOST_THINGS := 8
const MOUNTING_DEPTH := 0.3
## At this part of its range a sound is as loud as its recording. Further away it fades.
const FULL_VOLUME_PART := 0.12

var sound: SoundDef
## Bodies that make the sound themselves, so that they do not stand in its way.
var makers: Array[RID] = []

var _loudness_db := 0.0


func _init() -> void:
	bus = CLEAR_BUS
	max_db = 6.0
	attenuation_filter_cutoff_hz = 20500.0


## `loudness` is a part of the full loudness, for example 0.5 for a careful step.
func start(what: SoundDef, loudness := 1.0, pitch := 1.0) -> void:
	sound = what
	stream = what.pick()
	max_distance = what.range_m
	unit_size = what.range_m * FULL_VOLUME_PART
	pitch_scale = what.random_pitch() * pitch
	_loudness_db = what.random_volume_db() + linear_to_db(maxf(loudness, 0.001))
	muffle(1.0)
	play()


## Works out again what is in the way. `weight` is how much of the change happens at once.
func muffle(weight: float) -> void:
	var walls := count_walls()
	bus = CLEAR_BUS if walls == 0 else MUFFLED_BUS if walls == 1 else HEAVY_BUS
	volume_db = lerpf(volume_db, _loudness_db - walls * WALL_LOSS_DB, weight)


## How many walls, floors and shut doors there are between the listener and the sound. Furniture does
## not count, and neither does the wall that something hangs on.
func count_walls() -> int:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return 0
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, global_position, WORLD_LAYER)
	query.exclude = makers
	var space := get_world_3d().direct_space_state
	var walls := 0
	for i in MOST_THINGS:
		var hit := space.intersect_ray(query)
		if hit.is_empty() or walls == MOST_WALLS:
			break
		if hit.position.distance_to(global_position) > MOUNTING_DEPTH and Interactable.of(hit.collider) is not Breakable:
			walls += 1
		query.exclude += [hit.rid]
	return walls


## The bodies that belong to whatever makes a sound: itself and those right below it.
static func bodies_of(maker: Node) -> Array[RID]:
	var found: Array[RID] = []
	if maker == null:
		return found
	for node: Node in [maker] + maker.get_children():
		if node is CollisionObject3D:
			found.append(node.get_rid())
	return found
