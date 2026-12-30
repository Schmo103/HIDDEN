class_name Player
extends CharacterBody3D
## First-person character: walk, sprint, crouch, jump and a torch.
## The keys are actions in Project Settings > Input Map.

@export_group("Movement")
@export var walk_speed := 3.4
@export var sprint_speed := 6.5
@export var crouch_speed := 1.7
@export var ground_acceleration := 12.0
@export var air_acceleration := 3.0
@export var jump_height := 1.0

@export_group("Body")
@export var standing_height := 1.8
@export var crouching_height := 1.1
## How far the eyes sit below the top of the head.
@export var eye_offset := 0.15

@export_group("View")
@export var mouse_sensitivity := 0.0022
@export var bob_height := 0.035
## Metres walked for one full step cycle.
@export var stride_length := 2.6

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera
@onready var torch: SpotLight3D = $Head/Camera/Torch
@onready var capsule: CapsuleShape3D = $Shape.shape
@onready var shape: CollisionShape3D = $Shape
@onready var headroom: ShapeCast3D = $Headroom
@onready var spawn_point := global_transform

var _distance_walked := 0.0


func _physics_process(delta: float) -> void:
	_update_height(delta)
	_apply_gravity_and_jump(delta)

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var target := basis * Vector3(input.x, 0.0, input.y) * _current_speed()
	var acceleration := ground_acceleration if is_on_floor() else air_acceleration
	var weight := 1.0 - exp(-acceleration * delta)
	velocity.x = lerpf(velocity.x, target.x, weight)
	velocity.z = lerpf(velocity.z, target.z, weight)
	move_and_slide()

	_bob_head(delta)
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
	elif event.is_action_pressed("torch"):
		torch.visible = not torch.visible


## Turns the character on or off, for example while another camera is in use.
func set_active(active: bool) -> void:
	set_physics_process(active)
	set_process_unhandled_input(active)
	velocity = Vector3.ZERO
	if active:
		camera.make_current()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func respawn() -> void:
	global_transform = spawn_point
	velocity = Vector3.ZERO


func is_crouching() -> bool:
	return capsule.height < standing_height - 0.05


func _current_speed() -> float:
	if is_crouching():
		return crouch_speed
	return sprint_speed if Input.is_action_pressed("sprint") else walk_speed


func _apply_gravity_and_jump(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_action_just_pressed("jump") and not is_crouching():
		velocity.y = sqrt(2.0 * get_gravity().length() * jump_height)


func _update_height(delta: float) -> void:
	var wants_to_crouch := Input.is_action_pressed("crouch")
	if not wants_to_crouch and is_crouching() and headroom.is_colliding():
		return
	var target := crouching_height if wants_to_crouch else standing_height
	capsule.height = move_toward(capsule.height, target, 5.0 * delta)
	shape.position.y = capsule.height / 2.0


func _bob_head(delta: float) -> void:
	if is_on_floor():
		_distance_walked += Vector2(velocity.x, velocity.z).length() * delta
	var bob := sin(_distance_walked / stride_length * TAU) * bob_height
	head.position.y = capsule.height - eye_offset + bob
