class_name AlienBrain
extends Node
## Decides what an alien does. Its children are the things it can do, the most urgent at the top: the
## first one that wants to happen is what it does.
##
## Orders from the alien team can become one more AlienBehaviour, placed above Roam.
## For online play only the host has to run this. The others need the alien's place and turn.

signal changed_its_mind(behaviour: AlienBehaviour)

@export var alien: Listener
@export var senses: AlienSenses
@export var navigation: NavigationAgent3D

const DOOR_LAYERS := 1
const DOOR_REACH := 1.3
const CHEST_HEIGHT := 1.0
## A place that moved less than this needs no new path.
const SAME_PLACE := 0.4

## What it is doing now.
var behaviour: AlienBehaviour

var _speed := 0.0
var _knows_the_way := false


func _ready() -> void:
	navigation.velocity_computed.connect(alien.walk)


func _physics_process(delta: float) -> void:
	_knows_the_way = _knows_the_way or _find_ground()
	if not _knows_the_way:
		return
	var wanted := _most_urgent()
	if wanted != behaviour:
		if behaviour:
			behaviour.stop()
		behaviour = wanted
		behaviour.start()
		changed_its_mind.emit(behaviour)
	behaviour.act(delta)
	_follow_path()


## Walks to a place, or as near to it as it can get.
func go_to(place: Vector3, speed: float) -> void:
	_speed = speed
	if navigation.target_position.distance_to(place) > SAME_PLACE:
		navigation.target_position = place


func stand_still() -> void:
	_speed = 0.0


func has_arrived() -> bool:
	return navigation.is_navigation_finished()


## A random place to walk to, at about the same height as `around`.
func place_near(around: Vector3, nearest: float, furthest: float) -> Vector3:
	var offset := Vector2.from_angle(randf() * TAU) * randf_range(nearest, furthest)
	return NavigationServer3D.map_get_closest_point(
		navigation.get_navigation_map(), around + Vector3(offset.x, 0.0, offset.y))


## False until the AlienTerritory has been worked out. Before that there is no ground to find.
func _find_ground() -> bool:
	var map := navigation.get_navigation_map()
	return NavigationServer3D.map_get_iteration_id(map) > 0 \
		and NavigationServer3D.map_get_closest_point_owner(map, alien.global_position).is_valid()


func _most_urgent() -> AlienBehaviour:
	for each: AlienBehaviour in get_children():
		if each.is_wanted():
			return each
	return null


func _follow_path() -> void:
	var velocity := Vector3.ZERO
	if _speed > 0.0 and not has_arrived():
		var ahead := navigation.get_next_path_position() - alien.global_position
		ahead.y = 0.0
		velocity = ahead.normalized() * _speed
		_burst_through_door(ahead.normalized())
	# The agent answers with a velocity that keeps aliens from walking into each other.
	navigation.velocity = velocity


func _burst_through_door(direction: Vector3) -> void:
	var from := alien.global_position + Vector3.UP * CHEST_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * DOOR_REACH, DOOR_LAYERS)
	var hit := alien.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var door := (hit.collider as Node).get_parent() as Openable
	if door and door.aliens_can_open:
		door.ram(alien.collision)
