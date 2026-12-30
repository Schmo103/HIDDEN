class_name Listener
extends Node3D
## A tall alien sealed in a black cloak that walks on eight spider legs.
## It follows a Path3D, and opens its cloak when its target comes close.

@export_group("Walking")
## The loop to walk. Leave empty to stand still.
@export var route: Path3D
@export var walk_speed := 1.1
@export var turn_speed := 2.0
## A foot steps once it is this far from where it should rest.
@export var stride := 0.42
@export var sway_height := 0.035

@export_group("Cloak")
## 0 is fully closed, 1 is fully open with the arms reaching out.
@export_range(0.0, 1.0) var openness := 0.0:
	set(value):
		openness = value
		if is_node_ready():
			_show_openness()
## The cloak opens when this node comes near, usually the player.
@export var target: Node3D
## Set to 0 to keep the cloak shut.
@export var open_distance := 4.5
@export var open_time := 0.9

@onready var body: Node3D = $Body
@onready var cloak: MeshInstance3D = $Body/Cloak
@onready var underneath: MeshInstance3D = $Body/Underneath
@onready var chest_glow: OmniLight3D = $Body/ChestGlow
@onready var collision: AnimatableBody3D = $Collision
@onready var legs: Array[Node] = $Body/Legs.get_children()

var _distance := 0.0
var _velocity := Vector3.ZERO
var _last_group := 1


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
	if route:
		_walk(delta)
	_move_legs(delta)
	_react_to_target(delta)


func _walk(delta: float) -> void:
	var before := global_position
	_distance = fposmod(_distance + walk_speed * delta, route.curve.get_baked_length())
	var point := route.to_global(route.curve.sample_baked(_distance))
	point.y = lerpf(before.y, _ground_below(point).y, 1.0 - exp(-6.0 * delta))
	global_position = point
	_velocity = (point - before) / delta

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


func _react_to_target(delta: float) -> void:
	if target == null:
		return
	var is_close := global_position.distance_to(target.global_position) < open_distance
	var wanted := 1.0 if is_close else 0.0
	if openness != wanted:
		openness = move_toward(openness, wanted, delta / open_time)


func _show_openness() -> void:
	var amount := smoothstep(0.0, 1.0, openness)
	cloak.set("blend_shapes/open", amount)
	underneath.set("blend_shapes/reach", amount)
	underneath.visible = openness > 0.0
	chest_glow.visible = openness > 0.0
	chest_glow.light_energy = amount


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
