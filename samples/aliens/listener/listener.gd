class_name Listener
extends Node3D
## The body of a tall alien sealed in a black cloak that walks on spider legs.
## It only does as it is told: walk(), stare() and is_threatening. Deciding what to do is up to the
## AlienBrain below it. Where the ceiling is low it folds itself down, so doors do not stop it.

## A group of feet came down.
signal stepped

@export_group("Walking")
## Its pace when nothing is going on. Above it the legs move faster to keep up.
@export var calm_speed := 1.1
@export var turn_speed := 2.0
## A foot steps once it is this far from where it should rest.
@export var stride := 0.34
@export var sway_height := 0.03
## How fast it gets up to speed, in metres per second every second.
@export var acceleration := 20.0

@export_group("Stooping")
## Height of the hood above the ground when it folds down as far as it can.
@export var stooped_height := 1.95
## Room it keeps between the hood and the ceiling.
@export var ceiling_gap := 0.1
## Seconds to fold down all the way.
@export var stoop_time := 0.35

@export_group("Staring")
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
@export var open_time := 0.35
@export var close_time := 1.4
@export var writhe_speed := 1.6

@export_group("Skull")
## The skull starts to lean out of the hood's shadow when what it stares at is this near.
@export var skull_distance := 9.0
## At this distance the skull is all the way out.
@export var bare_skull_distance := 4.5
## How far the jaws drop when the cloak is fully open.
@export_range(0.0, 90.0, 1.0, "radians_as_degrees") var jaw_drop := deg_to_rad(24.0)
## How far the two halves of the jaw split apart sideways.
@export_range(0.0, 90.0, 1.0, "radians_as_degrees") var jaw_split := deg_to_rad(16.0)

## How far back in the hood the skull waits, unseen, while nobody is near.
const SKULL_HIDDEN_DEPTH := 0.2
const CHATTER_ANGLE := deg_to_rad(5.0)
const BREATHS_PER_SECOND := 0.45
const GROUND_LAYER := 1
const STANDING_HEIGHT := 3.67
const NECK_HEIGHT := 2.64
## Where the hem of the cloak hangs, which stays in place when it stoops.
const HEM_HEIGHT := 0.54
## How far the head bows and flattens when it is folded down.
const BOW := deg_to_rad(35.0)
const FLATTENED_HOOD := 0.7
## How far ahead it looks for low ceilings.
const LOOK_AHEAD := 1.1
const NOTHING := Vector3.INF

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

## Tears the cloak open, or lets it fall shut.
var is_threatening := false

## The point in the world that it stares at, or NOTHING.
var _gaze := NOTHING
var _wanted_velocity := Vector3.ZERO
var _velocity := Vector3.ZERO
var _distance := 0.0
## 0 is upright, 1 is folded down.
var _stoop := 0.0
var _last_group := 1
var _time := 0.0
var _head_goal := Quaternion.IDENTITY
var _head_tilt := 0.0
var _next_head_move := 0.0
var _skull_shown := 0.0


func _ready() -> void:
	_show_openness()
	DebugMode.enemies_switched.connect(_come_or_go)
	_come_or_go()
	# The ground can only be found once the physics world is running.
	set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	set_physics_process(true)
	for leg: SpiderLeg in legs:
		leg.plant(_ground_below(leg.rest_point()))


func _physics_process(delta: float) -> void:
	_time += delta
	_move(delta)
	_fold_down(delta)
	_move_legs(delta)
	_move_head(delta)
	_move_skull(delta)
	_move_cloak(delta)


## Debug mode can take all enemies out of the game.
func _come_or_go() -> void:
	visible = DebugMode.has_enemies()
	process_mode = PROCESS_MODE_INHERIT if visible else PROCESS_MODE_DISABLED


## Keeps walking at this velocity until told otherwise.
func walk(velocity: Vector3) -> void:
	_wanted_velocity = Vector3(velocity.x, 0.0, velocity.z)


## Turns the head, and when it stands still the body too, to a point in the world.
func stare(at: Vector3) -> void:
	_gaze = at


func stop_staring() -> void:
	_gaze = NOTHING


## Where it sees and hears from.
func eyes() -> Vector3:
	return head.global_transform * Vector3(0.0, 0.38, 0.15)


func facing() -> Vector3:
	return head.global_basis.z


func _move(delta: float) -> void:
	_velocity = _velocity.move_toward(_wanted_velocity, acceleration * delta)
	_distance += _velocity.length() * delta
	var point := global_position + _velocity * delta
	point.y = lerpf(point.y, _ground_below(point).y, 1.0 - exp(-6.0 * _haste() * delta))
	global_position = point

	var heading := _velocity
	if _velocity.length() < 0.2:
		if _gaze == NOTHING:
			return
		heading = _gaze - global_position
	var goal := atan2(heading.x, heading.z)
	rotation.y = rotate_toward(rotation.y, goal, turn_speed * _haste() * delta)


## 1 while it walks calmly, and more the faster it goes.
func _haste() -> float:
	return maxf(_velocity.length() / calm_speed, 1.0)


## Shrinks to fit below the ceiling, here and where it is going.
func _fold_down(delta: float) -> void:
	var ceiling := minf(_room_above(Vector3.ZERO), _room_above(_velocity.normalized() * LOOK_AHEAD))
	var wanted := clampf(inverse_lerp(STANDING_HEIGHT, stooped_height, ceiling - ceiling_gap), 0.0, 1.0)
	_stoop = move_toward(_stoop, wanted, delta / stoop_time)

	var stooped_neck := stooped_height - (STANDING_HEIGHT - NECK_HEIGHT) * FLATTENED_HOOD
	var neck := lerpf(NECK_HEIGHT, stooped_neck, _stoop)
	var squash := (neck - HEM_HEIGHT) / (NECK_HEIGHT - HEM_HEIGHT)
	head.position.y = neck
	head.scale.y = lerpf(1.0, FLATTENED_HOOD, _stoop)
	for part: Node3D in [cloak, underneath, tentacles]:
		part.scale.y = squash
		part.position.y = HEM_HEIGHT * (1.0 - squash)


## Height of the ceiling above the feet, up to its own height.
func _room_above(offset: Vector3) -> float:
	var from := global_position + offset + Vector3.UP
	var to := global_position + offset + Vector3.UP * (STANDING_HEIGHT + ceiling_gap)
	var query := PhysicsRayQueryParameters3D.create(from, to, GROUND_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position.y - global_position.y if hit else STANDING_HEIGHT + ceiling_gap


func _move_legs(delta: float) -> void:
	body.position.y = sin(_distance / stride * PI) * sway_height
	var someone_is_stepping := false
	for leg: SpiderLeg in legs:
		leg.advance(delta * _haste())
		someone_is_stepping = someone_is_stepping or leg.is_stepping()
	if someone_is_stepping:
		return
	# Every other leg forms a group. The groups take turns, so four feet are always on the ground.
	for group: int in [1 - _last_group, _last_group]:
		if _step_with_group(group):
			_last_group = group
			stepped.emit()
			return


## Steps with every leg of the group that lags behind. Returns false if none lags by a full stride.
func _step_with_group(group: int) -> bool:
	var lagging := {}
	var needs_step := false
	for i in range(group, legs.size(), 2):
		var leg: SpiderLeg = legs[i]
		var wanted := _ground_below(leg.rest_point() + _velocity * leg.step_time / _haste())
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
	var bow := BOW * _stoop
	if _gaze == NOTHING:
		_head_tilt = 0.0
		return Quaternion.from_euler(Vector3(bow, 0.0, 0.0))
	if randf() < 0.25:
		_head_tilt = randf_range(-max_head_tilt, max_head_tilt)
	var direction := (_gaze - head.global_position) * body.global_basis
	var turn := clampf(atan2(direction.x, direction.z), -max_head_turn, max_head_turn)
	var nod := clampf(-atan2(direction.y, Vector2(direction.x, direction.z).length()), -0.5, 0.6)
	return Quaternion.from_euler(Vector3(maxf(nod, bow), turn, _head_tilt))


## Slides the skull out of the dark as what it stares at comes near. The jaws chatter in short
## bursts, then drop and split apart as the cloak opens.
func _move_skull(delta: float) -> void:
	var nearness := smoothstep(skull_distance, bare_skull_distance, global_position.distance_to(_gaze))
	_skull_shown = move_toward(_skull_shown, maxf(nearness, openness), delta)
	skull.visible = _skull_shown > 0.0
	skull.position.z = -SKULL_HIDDEN_DEPTH * (1.0 - _skull_shown)

	var is_chattering := sin(_time * 1.7) + sin(_time * 2.9) > 0.7
	var chatter := absf(sin(_time * 38.0)) * CHATTER_ANGLE if is_chattering else 0.0
	var drop := openness * jaw_drop + chatter
	var split := openness * jaw_split
	jaw_left.rotation = Vector3(drop, -split, 0.0)
	jaw_right.rotation = Vector3(drop * 0.8, split, 0.0)


func _move_cloak(delta: float) -> void:
	var goal := 1.0 if is_threatening else 0.0
	openness = move_toward(openness, goal, delta / (open_time if is_threatening else close_time))
	if openness > 0.0:
		_writhe()
		_breathe()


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


func _ground_below(point: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(point.x, global_position.y + 1.5, point.z),
		Vector3(point.x, global_position.y - 3.0, point.z),
	)
	query.collision_mask = GROUND_LAYER
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if hit else Vector3(point.x, global_position.y, point.z)
