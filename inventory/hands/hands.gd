class_name Hands
extends Node
## What a player does with the items in their hands: use, throw, put down, swap and put away.
## What each hand holds is kept in the Inventory. What a click does is up to the item's ItemUse.

signal thrown

@export var user: CharacterBody3D
@export var inventory: Inventory
@export var view: Camera3D
@export var interactor: Interactor
@export var hold_bar: HoldBar
@export var reader: Reader

@export_group("Throwing")
## Light things fly faster than heavy ones.
@export_range(1.0, 30.0, 0.5, "suffix:m/s") var throw_speed := 13.0
## The weight at which a throw is only half as fast.
@export_range(0.1, 50.0, 0.1, "suffix:kg") var heavy_throw := 4.0

## Stamina that a throw takes.
const THROW_EFFORT := 5.0
const REACH := 2.4
const SOUND_DISTANCE := 0.4
const SOLID_LAYERS := 0b10101
## Only things that lie on something flatter than this are put down upright.
const FLAT := 0.7


func _ready() -> void:
	inventory.changed.connect(_on_inventory_changed)


func _process(delta: float) -> void:
	for stack in inventory.held():
		if stack.is_on:
			(stack.item.use as LightUse).burn(stack, delta, self)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("use_item"):
		hold_bar.stop(_finish_use)
	elif event.is_action_pressed("left_hand"):
		inventory.active_hand = inventory.left_hand
	elif event.is_action_pressed("right_hand"):
		inventory.active_hand = inventory.right_hand
	elif event.is_action_pressed("swap_hands"):
		inventory.active_hand = inventory.active_hand.other
	elif event.is_action_pressed("torch"):
		_toggle_torch()
	elif inventory.active_item() == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	elif event.is_action_pressed("use_item"):
		_start_use(inventory.active_item())
	elif event.is_action_pressed("throw_item"):
		_throw(inventory.active_item())
	elif event.is_action_pressed("drop_item"):
		_put_down(inventory.active_item())
	elif event.is_action_pressed("put_away"):
		inventory.put_away(inventory.active_item())


## Where things that are placed or thrown end up in the scene tree.
func world() -> Node:
	return user.get_parent()


## What a line through the world hits first, or an empty Dictionary.
func cast(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, SOLID_LAYERS, [user.get_rid()])
	return user.get_world_3d().direct_space_state.intersect_ray(query)


## The wall or floor within reach that the player looks at, or an empty Dictionary.
func surface_ahead() -> Dictionary:
	return cast(view.global_position, view.global_position - view.global_basis.z * REACH)


## A point straight ahead, or just before whatever is in the way.
func point_ahead(distance: float) -> Vector3:
	var from := view.global_position
	var to := from - view.global_basis.z * distance
	var hit := cast(from, to)
	return from.lerp(hit.position, 0.8) if hit else to


## Where things spill when there is no room for them.
func feet_ahead() -> Vector3:
	return user.global_position - user.global_basis.z * 0.5


func _start_use(stack: ItemStack) -> void:
	var use := stack.item.use
	if use == null:
		return
	var problem := use.problem(stack, self)
	if problem:
		inventory.refused.emit(problem)
	else:
		hold_bar.start(use.seconds_for(stack, self), _finish_use, use.work_sound_for(stack, self))


## Checks again, because the player may have turned away while holding the button.
func _finish_use() -> void:
	var stack := inventory.active_item()
	if stack and stack.item.use and stack.item.use.problem(stack, self).is_empty():
		_apply(stack)


func _apply(stack: ItemStack) -> void:
	Sounds.play(stack.item.use.sound, point_ahead(SOUND_DISTANCE), user)
	stack.item.use.apply(stack, self)


func _throw(stack: ItemStack) -> void:
	var prop := inventory.drop(stack, 1)
	var speed := throw_speed * heavy_throw / (heavy_throw + prop.mass)
	prop.linear_velocity = user.velocity - view.global_basis.z * speed + Vector3.UP
	prop.angular_velocity = view.global_basis.x * -speed
	Body.of(user).spend_stamina(THROW_EFFORT)
	thrown.emit()


## Sets it upright on the floor or table that the player looks at, facing them.
func _put_down(stack: ItemStack) -> void:
	var surface := surface_ahead()
	var prop := inventory.drop(stack)
	if surface.is_empty() or surface.normal.y < FLAT:
		return
	prop.global_position = surface.position + Vector3.UP * -ItemModel.bounds_of(prop).position.y
	prop.global_rotation = Vector3(0.0, user.global_rotation.y, 0.0)


## Works from either hand, and takes the torch out first when it is put away.
func _toggle_torch() -> void:
	var torch := _find_torch()
	if torch == null:
		inventory.refused.emit("You have no torch")
		return
	if torch not in inventory.held():
		torch.is_on = false
		if not inventory.hold(torch, _hand_for_torch()):
			return
	_start_torch(torch)


func _start_torch(torch: ItemStack) -> void:
	var problem := torch.item.use.problem(torch, self)
	if problem:
		inventory.refused.emit(problem)
	else:
		_apply(torch)


func _find_torch() -> ItemStack:
	for stack in inventory.all_stacks():
		if stack.item.use is LightUse:
			return stack
	return null


## Leaves the active item alone where possible.
func _hand_for_torch() -> HandSlot:
	return inventory.active_hand.other if inventory.active_item() else inventory.active_hand


func _on_inventory_changed() -> void:
	hold_bar.stop(_finish_use)
	interactor.stop()
