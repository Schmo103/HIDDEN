class_name AlienSenses
extends Node
## What an alien hears and sees. Its hearing is far better than its sight.
##
## Everything it notices becomes a clue: the place where it believes somebody is. A noise only gives a
## rough place, and rougher from further away. Seeing somebody gives the exact place.

## It heard or saw something that tells it where to look.
signal clue_found
signal prey_spotted(prey: Node3D)

@export var alien: Listener

@export_group("Hearing")
## 1 is as far as a sound says it carries. Sprinting on stone carries 14 m, a crouched step 3 m.
@export_range(0.0, 5.0, 0.1) var sharpness := 2.0
## What is left of that distance when a wall or a floor is in the way.
@export_range(0.0, 1.0, 0.05) var through_walls := 0.55
## How far off its guess of the place can be, as a part of the distance to the sound.
@export_range(0.0, 1.0, 0.01) var vagueness := 0.15

@export_group("Sight")
@export_range(0.0, 100.0, 0.5, "suffix:m") var sight_range := 12.0
## Part of that range at which it sees somebody who crouches or crawls.
@export_range(0.0, 1.0, 0.05) var crouched_visibility := 0.5
## Full width of what it sees.
@export_range(0.0, 360.0, 1.0, "degrees") var field_of_view := 100.0
## Nearer than this it notices people behind it too.
@export_range(0.0, 10.0, 0.1, "suffix:m") var touch_range := 1.4
## Somebody has to be in sight for this long before it is sure.
@export_range(0.0, 5.0, 0.05, "suffix:s") var seconds_to_notice := 0.6
## It still knows where somebody went for this long after they are out of sight.
@export_range(0.0, 5.0, 0.05, "suffix:s") var seconds_to_lose := 1.0

const SOLID_LAYER := 1
const SECONDS_BETWEEN_LOOKS := 0.1
## A door or a prop that makes a noise this close to an alien was moved by that alien.
const OWN_NOISE_RANGE := 3.0

## Whoever it sees right now, or null.
var prey: Player
## Where it believes somebody is. Only means something while has_clue is true.
var clue := Vector3.ZERO
var has_clue := false
## The clue is where it lost sight of somebody.
var clue_was_seen := false

var _certainty := 0.0
var _seconds_unseen := 0.0
var _seconds_until_look := randf() * SECONDS_BETWEEN_LOOKS


func _ready() -> void:
	Sounds.noise_made.connect(_on_noise_made)


func _physics_process(delta: float) -> void:
	_seconds_until_look -= delta
	if _seconds_until_look <= 0.0:
		_seconds_until_look += SECONDS_BETWEEN_LOOKS
		_look_around(SECONDS_BETWEEN_LOOKS)


func forget() -> void:
	has_clue = false


func can_see(human: Player) -> bool:
	if Body.of(human).is_dead:
		return false
	var visibility := crouched_visibility if human.is_crouching() else 1.0
	var to_human := human.head.global_position - alien.eyes()
	if to_human.length() > sight_range * visibility:
		return false
	var is_in_view := alien.facing().angle_to(to_human) < deg_to_rad(field_of_view / 2.0)
	var is_touching := alien.global_position.distance_to(human.global_position) < touch_range
	return (is_in_view or is_touching) and not _is_wall_between(human.head.global_position)


func _look_around(seconds: float) -> void:
	var seen := prey if prey and can_see(prey) else _nearest_in_sight()
	if seen:
		_certainty += seconds / maxf(seconds_to_notice, seconds)
		_seconds_unseen = 0.0
		if prey or _certainty >= 1.0:
			_follow(seen)
		return
	_certainty = maxf(_certainty - seconds, 0.0)
	if prey == null:
		return
	_seconds_unseen += seconds
	if _seconds_unseen > seconds_to_lose or Body.of(prey).is_dead:
		prey = null
		_certainty = 0.0
	else:
		_follow(prey)


func _follow(human: Player) -> void:
	var is_new := prey != human
	prey = human
	clue = human.global_position
	has_clue = true
	clue_was_seen = true
	if is_new:
		prey_spotted.emit(human)


func _nearest_in_sight() -> Player:
	var nearest: Player = null
	var shortest := INF
	for human: Player in get_tree().get_nodes_in_group("humans"):
		var distance := alien.global_position.distance_to(human.global_position)
		if distance < shortest and can_see(human):
			nearest = human
			shortest = distance
	return nearest


func _on_noise_made(at: Vector3, reach: float, maker: Node) -> void:
	if not can_process() or prey or not _can_hear(at, reach) or _is_from_alien(at, maker):
		return
	var guess := Vector2.from_angle(randf() * TAU) * randf() * vagueness * alien.eyes().distance_to(at)
	clue = at + Vector3(guess.x, 0.0, guess.y)
	has_clue = true
	clue_was_seen = false
	clue_found.emit()


func _can_hear(at: Vector3, reach: float) -> bool:
	var distance := alien.eyes().distance_to(at)
	var carried := reach * sharpness
	if distance > carried:
		return false
	return distance <= carried * through_walls or not _is_wall_between(at)


func _is_from_alien(at: Vector3, maker: Node) -> bool:
	if maker is Player:
		return false
	return maker is Listener or get_tree().get_nodes_in_group("aliens").any(
		func(other: Node3D) -> bool: return other.global_position.distance_to(at) < OWN_NOISE_RANGE)


func _is_wall_between(point: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(alien.eyes(), point, SOLID_LAYER)
	return not alien.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
