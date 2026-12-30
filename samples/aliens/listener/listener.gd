class_name Listener
extends Node3D
## A tall alien sealed in a black cloak that walks on spider legs.
## It follows a Path3D. When its target comes near it stares, and when the target
## comes too close it stops dead, waits, and tears its cloak and its jaws open.

@export_group("Walking")
## The loop to walk. Leave empty to stand still.
@export var route: Path3D
@export var walk_speed := 1.1
@export var turn_speed := 2.0
## A foot steps once it is this far from where it should rest.
@export var stride := 0.34
@export var sway_height := 0.03

@export_group("Staring")
## Who it reacts to, usually the player.
@export var target: Node3D
## Height of the target's eyes above its origin.
@export var target_height := 1.6
@export var look_distance := 14.0
## How far the head can turn. A person manages about 80 degrees.
@export_range(0.0, 180.0, 1.0, "radians_as_degrees") var max_head_turn := deg_to_rad(160.0)
## The head moves in quick clicks instead of smoothly.
@export var head_speed := 9.0
## How far the head may tip to one side.
@export_range(0.0, 90.0, 1.0, "radians_as_degrees") var max_head_tilt := deg_to_rad(32.0)

@export_group("Cloak")
## 0 is fully closed, 1 is fully open with the tentacles reaching out.
@export_range(0.0, 1.0) var openness := 0.0:
	set(value):
		openness = value
		if is_node_ready():
			_show_openness()
## The cloak opens when the target is nearer than this. 0 keeps it shut.
@export var open_distance := 4.5
## Seconds it stands still and stares before it opens.
@export var open_delay := 0.8
@export var open_time := 0.35
@export var close_time := 1.4
@export var writhe_speed := 1.6

@export_group("Skull")
## The skull starts to lean out of the hood's shadow when the target is this near.
@export var skull_distance := 9.0
## How far the jaws drop when the cloak is fully open.
@export_range(0.0, 90.0, 1.0, "radians_as_degrees") var jaw_drop := deg_to_rad(24.0)
## How far the two halves of the jaw split apart sideways.
@export_range(0.0, 90.0, 1.0, "radians_as_degrees") var jaw_split := deg_to_rad(16.0)

## How far back in the hood the skull waits, unseen, while nobody is near.
const SKULL_HIDDEN_DEPTH := 0.2
const CHATTER_ANGLE := deg_to_rad(5.0)
const BREATHS_PER_SECOND := 0.45

@onready var body: Node3D = $Body
@onready var head: Node3D = $Body/Head
@onready var skull: Node3D = $Body/Head/Skull
@onready var jaw_left: Node3D = $Body/Head/Skull/JawLeft
@onready var jaw_right: Node3D = $Body/Head/Skull/JawRight
@onready var cloak: MeshInstance3D = $Body/Cloak
@onready var underneath: MeshInstance3D = $Body/Underneath
@onready var tentacles: MeshInstance3D = $Body/Tentacles
@onready var chest_glow: OmniLight3D = $Body/ChestGlow
@onready var collision: AnimatableBody3D = $Collision
@onready var legs: Array[Node] = $Body/Legs.get_children()

var _distance := 0.0
var _pace := 1.0
var _velocity := Vector3.ZERO
var _last_group := 1
var _time := 0.0
var _seconds_close := 0.0
var _head_goal := Quaternion.IDENTITY
var _head_tilt := 0.0
var _next_head_move := 0.0
var _skull_shown := 0.0


func _ready() -> void:
	_show_openness()
	# The ground can only be found once the physics world is running.
	set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	set_physics_process(true)
	for leg: SpiderLeg in legs:
		leg.plant(_ground_below(leg.rest_point()))


func _physics_process(delta: float) -> void:
	_time += delta
	_react_to_target(delta)
	if route:
		_walk(delta)
	_move_legs(delta)
	_move_head(delta)
	_move_skull(delta)
	if openness > 0.0:
		_writhe()
		_breathe()


func _react_to_target(delta: float) -> void:
	var is_close := _distance_to_target() < open_distance
	_seconds_close = _seconds_close + delta if is_close else 0.0
	_pace = move_toward(_pace, 0.0 if is_close else 1.0, delta * 4.0)
	if is_close:
		var to_target := target.global_position - global_position
		rotation.y = rotate_toward(rotation.y, atan2(to_target.x, to_target.z), turn_speed * 0.4 * delta)

	if is_close and _seconds_close > open_delay:
		openness = move_toward(openness, 1.0, delta / open_time)
	elif not is_close:
		openness = move_toward(openness, 0.0, delta / close_time)


func _walk(delta: float) -> void:
	var before := global_position
	_distance = fposmod(_distance + walk_speed * _pace * delta, route.curve.get_baked_length())
	var point := route.to_global(route.curve.sample_baked(_distance))
	point.y = lerpf(before.y, _ground_below(point).y, 1.0 - exp(-6.0 * delta))
	global_position = point
	_velocity = (point - before) / delta
	if _pace == 1.0:
		var heading := atan2(_velocity.x, _velocity.z)
		rotation.y = rotate_toward(rotation.y, heading, turn_speed * delta)


func _move_legs(delta: float) -> void:
	body.position.y = sin(_distance / stride * PI) * sway_height
	var someone_is_stepping := false
	for leg: SpiderLeg in legs:
		leg.advance(delta)
		someone_is_stepping = someone_is_stepping or leg.is_stepping()
	if someone_is_stepping:
		return
	# Every other leg forms a group. The groups take turns, so four feet are always on the ground.
	for group: int in [1 - _last_group, _last_group]:
		if _step_with_group(group):
			_last_group = group
			return


## Steps with every leg of the group that lags behind. Returns false if none lags by a full stride.
func _step_with_group(group: int) -> bool:
	var lagging := {}
	var needs_step := false
	for i in range(group, legs.size(), 2):
		var leg: SpiderLeg = legs[i]
		var wanted := _ground_below(leg.rest_point() + _velocity * leg.step_time)
		var lag := leg.foot.distance_to(wanted)
		needs_step = needs_step or lag > stride
		if lag > stride * 0.3:
			lagging[leg] = wanted
	if needs_step:
		for leg: SpiderLeg in lagging:
			var ahead := _velocity.normalized() * stride * 0.5
			leg.step_to(_ground_below(lagging[leg] + ahead))
	return needs_step


## Holds the head perfectly still, then clicks it to a new angle, like an insect.
func _move_head(delta: float) -> void:
	_next_head_move -= delta
	if _next_head_move <= 0.0:
		_next_head_move = randf_range(0.08, 0.4)
		_head_goal = _pick_head_goal()
	var current := head.quaternion
	var angle := current.angle_to(_head_goal)
	if angle > 0.001:
		head.quaternion = current.slerp(_head_goal, minf(head_speed * delta / angle, 1.0))


func _pick_head_goal() -> Quaternion:
	if _distance_to_target() > look_distance:
		_head_tilt = 0.0
		return Quaternion.IDENTITY
	if randf() < 0.25:
		_head_tilt = randf_range(-max_head_tilt, max_head_tilt)
	var eyes := target.global_position + Vector3.UP * target_height
	var direction := (eyes - head.global_position) * body.global_basis
	var turn := clampf(atan2(direction.x, direction.z), -max_head_turn, max_head_turn)
	var nod := clampf(-atan2(direction.y, Vector2(direction.x, direction.z).length()), -0.5, 0.6)
	return Quaternion.from_euler(Vector3(nod, turn, _head_tilt))


## Slides the skull out of the dark as the target comes near. The jaws chatter in short
## bursts, then drop and split apart as the cloak opens.
func _move_skull(delta: float) -> void:
	var nearness := smoothstep(skull_distance, open_distance, _distance_to_target())
	_skull_shown = move_toward(_skull_shown, maxf(nearness, openness), delta)
	skull.visible = _skull_shown > 0.0
	skull.position.z = -SKULL_HIDDEN_DEPTH * (1.0 - _skull_shown)

	var is_chattering := sin(_time * 1.7) + sin(_time * 2.9) > 0.7
	var chatter := absf(sin(_time * 38.0)) * CHATTER_ANGLE if is_chattering else 0.0
	var drop := openness * jaw_drop + chatter
	var split := openness * jaw_split
	jaw_left.rotation = Vector3(drop, -split, 0.0)
	jaw_right.rotation = Vector3(drop * 0.8, split, 0.0)


## A slow breath in and out, with a shiver at the top.
func _breathe() -> void:
	var breath := 0.5 + 0.5 * sin(_time * TAU * BREATHS_PER_SECOND)
	var shiver := 0.06 * sin(_time * 31.0) * breath
	underneath.set("blend_shapes/breathe", breath + shiver)


func _writhe() -> void:
	var amount := smoothstep(0.3, 1.0, openness)
	tentacles.set("blend_shapes/writhe_a", sin(_time * writhe_speed) * amount)
	tentacles.set("blend_shapes/writhe_b", cos(_time * writhe_speed * 0.77) * amount)
	chest_glow.light_energy = openness * (0.55 + 0.2 * sin(_time * 9.0) * sin(_time * 2.3))


func _show_openness() -> void:
	var amount := smoothstep(0.0, 1.0, openness)
	var is_open := openness > 0.0
	cloak.set("blend_shapes/open", amount)
	tentacles.set("blend_shapes/reach", amount)
	underneath.visible = is_open
	tentacles.visible = is_open
	chest_glow.visible = is_open


func _distance_to_target() -> float:
	return global_position.distance_to(target.global_position) if target else INF


func _ground_below(point: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(point.x, global_position.y + 1.5, point.z),
		Vector3(point.x, global_position.y - 3.0, point.z),
	)
	query.exclude = [collision.get_rid()]
	if target is CollisionObject3D:
		query.exclude += [target.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else Vector3(point.x, global_position.y, point.z)
