class_name Player
extends CharacterBody3D
## First-person character: walk, sprint, crouch, crawl, jump, climb ladders and carry an inventory.
## What it does with the items it holds is in Hands.
## The keys are actions in Project Settings > Input Map.

## Hit the ground at this many metres per second.
signal landed(speed: float)
## A foot, or in a vent a knee, came down.
signal stepped
signal climbed(ladder: Ladder)
signal jumped

@export_group("Movement")
@export var walk_speed := 3.4
@export var sprint_speed := 6.5
@export var crouch_speed := 1.7
@export var crawl_speed := 1.8
@export var climb_speed := 2.2
@export var ground_acceleration := 12.0
@export var air_acceleration := 3.0
@export var jump_height := 1.0

@export_group("Body")
@export var standing_height := 1.8
@export var crouching_height := 1.1
## Low enough for a vent.
@export var crawling_height := 0.72
## How far the eyes sit below the top of the head.
@export var eye_offset := 0.15

@export_group("View")
@export var mouse_sensitivity := 0.0022
@export var bob_height := 0.035
## Metres walked for one full step cycle, a step with each foot. Faster means longer strides.
@export var stride_length := 2.6

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera
@onready var capsule: CapsuleShape3D = $Shape.shape
@onready var shape: CollisionShape3D = $Shape
@onready var headroom: ShapeCast3D = $Headroom
@onready var pusher: BodyPusher = $BodyPusher
@onready var inventory: Inventory = $Inventory
@onready var body: Body = $Body
@onready var hands: Hands = $Hands
@onready var interactor: Interactor = $Head/Camera/Interactor
@onready var hud: CanvasLayer = $Hud
@onready var hold_bar: HoldBar = $Hud/HoldBar
@onready var inventory_screen: InventoryScreen = $Hud/InventoryScreen
@onready var health_screen: HealthScreen = $Hud/HealthScreen
@onready var spawn_point := global_transform

## Looking further down than this turns climbing up into climbing down.
const LOOK_DOWN_PITCH := -0.6
const STEER_TO_LADDER := 6.0
## The stride of somebody who barely moves, as a part of the walking stride.
const SHORTEST_STRIDE := 0.33
## Metres between two grips on a ladder.
const RUNG_DISTANCE := 0.45

## The ladders within reach. They add and remove themselves.
var ladders: Array[Ladder] = []

## In step cycles.
var _cycles_walked := 0.0
var _distance_climbed := 0.0


func _physics_process(delta: float) -> void:
	_update_height(delta)
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := basis * Vector3(input.x, 0.0, input.y)
	if _is_climbing(direction):
		_climb(direction)
	else:
		_walk(direction, delta)

	var velocity_before := velocity
	var was_in_air := not is_on_floor()
	move_and_slide()
	if was_in_air and is_on_floor() and velocity_before.y < 0.0:
		landed.emit(-velocity_before.y)
	if pusher.push(velocity_before, direction * _current_speed()):
		velocity = velocity_before

	_take_steps(delta)
	_climb_rungs(delta)
	_bob_head()
	if global_position.y < -50.0:
		respawn()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		var pitch: float = head.rotation.x - event.relative.y * mouse_sensitivity
		head.rotation.x = clampf(pitch, -1.5, 1.5)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Turns the character on or off, for example while another camera is in use.
func set_active(active: bool) -> void:
	_set_in_control(active and not body.is_dead)
	inventory_screen.close()
	health_screen.close()
	body.set_physics_process(active)
	hud.visible = active
	hud.process_mode = PROCESS_MODE_INHERIT if active else PROCESS_MODE_DISABLED
	velocity = Vector3.ZERO
	if active:
		camera.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _set_in_control(in_control: bool) -> void:
	set_physics_process(in_control)
	set_process_unhandled_input(in_control)
	interactor.set_process_unhandled_input(in_control)
	hands.set_process_unhandled_input(in_control)


func respawn() -> void:
	global_transform = spawn_point
	velocity = Vector3.ZERO


## Only one screen is open at a time.
func _on_inventory_screen_toggled() -> void:
	if inventory_screen.visible and health_screen.visible:
		health_screen.close()


func _on_health_screen_toggled() -> void:
	if health_screen.visible and inventory_screen.visible:
		inventory_screen.close()


func _on_died() -> void:
	inventory_screen.close()
	health_screen.close()
	_set_in_control(false)


func _on_revived() -> void:
	respawn()
	_set_in_control(true)


func is_crouching() -> bool:
	return capsule.height < standing_height - 0.05


func is_crawling() -> bool:
	return capsule.height < crouching_height - 0.05


func _walk(direction: Vector3, delta: float) -> void:
	_apply_gravity_and_jump(delta)
	var target := direction * _current_speed()
	var acceleration := ground_acceleration if is_on_floor() else air_acceleration
	var weight := 1.0 - exp(-acceleration * delta)
	velocity.x = lerpf(velocity.x, target.x, weight)
	velocity.z = lerpf(velocity.z, target.z, weight)
	if _is_sprinting() and direction and is_on_floor():
		body.sprint()


## Standing at the foot of a ladder, only walking into it starts a climb.
func _is_climbing(direction: Vector3) -> bool:
	if ladders.is_empty():
		return false
	return (
		not is_on_floor()
		or direction.dot(ladders.back().into_wall()) > 0.3
		or _is_pushing_over_edge(direction)
	)


## Leaving a shaft sideways, the feet can catch on the edge of the opening. Its normal leans upwards,
## unlike that of a flat wall.
func _is_pushing_over_edge(direction: Vector3) -> bool:
	return is_on_wall() and get_wall_normal().y > 0.1 and direction.dot(get_wall_normal()) < -0.5


func _climb(direction: Vector3) -> void:
	var ladder: Ladder = ladders.back()
	var into_wall := ladder.into_wall()
	if Input.is_action_just_pressed("jump"):
		velocity = -into_wall * walk_speed
		ladders.clear()
		return
	var towards_rungs := direction.dot(into_wall)
	var is_going_down := head.rotation.x < LOOK_DOWN_PITCH and not is_zero_approx(towards_rungs)
	velocity = direction * crawl_speed
	velocity.y = climb_speed * towards_rungs
	if _is_pushing_over_edge(direction):
		velocity.y = climb_speed
	if is_going_down:
		# Guides the feet into a narrow hatch from above.
		_line_up_with(ladder)
		velocity.y = -climb_speed * absf(towards_rungs)
	elif ladder.centres(self):
		_line_up_with(ladder)


func _line_up_with(ladder: Ladder) -> void:
	var to_ladder := ladder.global_position - global_position
	var steering := Vector2(to_ladder.x, to_ladder.z) * STEER_TO_LADDER
	steering = steering.limit_length(crawl_speed)
	velocity = Vector3(steering.x, velocity.y, steering.y)


## Slower when carrying a lot or with hurt legs.
func _current_speed() -> float:
	return _stance_speed() * inventory.speed_factor() * body.speed_factor()


func _stance_speed() -> float:
	if is_crawling():
		return crawl_speed
	if is_crouching():
		return crouch_speed
	return sprint_speed if _is_sprinting() else walk_speed


func _is_sprinting() -> bool:
	return Input.is_action_pressed("sprint") and body.can_sprint() and not is_crouching()


func _apply_gravity_and_jump(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif _wants_to_jump() and body.spend_stamina(body.jump_cost):
		velocity.y = sqrt(2.0 * get_gravity().length() * jump_height)
		jumped.emit()


func _wants_to_jump() -> bool:
	return Input.is_action_just_pressed("jump") and not is_crouching()


func _update_height(delta: float) -> void:
	var wanted := standing_height
	if Input.is_action_pressed("crawl"):
		wanted = crawling_height
	elif Input.is_action_pressed("crouch"):
		wanted = crouching_height
	# On a ladder nobody stands up, so a climb inside a narrow shaft stays a crawl.
	# Bumping their head makes them tuck in, to fit into a vent above them.
	if not ladders.is_empty() and not is_on_floor():
		wanted = crawling_height if is_on_ceiling() else minf(wanted, capsule.height)
	var free_height := _free_height()
	if free_height < crouching_height:
		wanted = crawling_height
	var target := minf(wanted, free_height)
	capsule.height = move_toward(capsule.height, target, 5.0 * delta)
	shape.position.y = capsule.height / 2.0


## How tall the character can be here before the head touches something.
func _free_height() -> float:
	var ball: SphereShape3D = headroom.shape
	var reach := headroom.target_position.y * headroom.get_closest_collision_safe_fraction()
	return headroom.position.y + reach + ball.radius


func _take_steps(delta: float) -> void:
	if not is_on_floor():
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	var stride := stride_length * lerpf(SHORTEST_STRIDE, 1.0, speed / walk_speed)
	var steps_before := floori(_cycles_walked * 2.0)
	_cycles_walked += speed * delta / stride
	if floori(_cycles_walked * 2.0) > steps_before:
		stepped.emit()


func _climb_rungs(delta: float) -> void:
	if ladders.is_empty() or is_on_floor():
		return
	_distance_climbed += absf(velocity.y) * delta
	if _distance_climbed > RUNG_DISTANCE:
		_distance_climbed = 0.0
		climbed.emit(ladders.back())


func _bob_head() -> void:
	var bob := sin(_cycles_walked * TAU) * bob_height
	head.position.y = capsule.height - eye_offset + bob
