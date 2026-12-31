@tool
@abstract
class_name Openable
extends Node3D
## Base of everything that opens and shuts: doors, lids, hatches, grates and lift doors.
## Every Interactable below it works it. A subclass only says what moves, and where to.
##
## For online play only `goal` has to be shared, since every copy moves there by itself.

signal opened
signal closed

## Name used in the prompt, for example "Open door".
@export var label := "door"
@export var locked := false:
	set(value):
		locked = value
		_update_prompts()
## 0 is shut and 1 is fully open. Doors that swing both ways also open to -1.
@export_range(-1.0, 1.0, 0.01) var openness := 0.0:
	set(value):
		openness = value
		if is_node_ready():
			_place_parts(openness)
@export_range(0.05, 10.0, 0.05, "suffix:s") var seconds_to_open := 0.7
## What it sounds like. Leave empty for something silent.
@export var sounds: OpeningSounds
## Aliens burst through it unless it is locked. Leave off for anything that hides a secret route.
@export var aliens_can_open := false

const CHARACTER_LAYER := 2
const PROP_LAYER := 4
## How much faster it flies open when somebody runs into it.
const RAM_SPEED_UP := 4.0

## Where it is heading, on the same scale as openness.
var goal := 0.0:
	set(value):
		goal = value
		_update_prompts()
		set_physics_process(true)

var _parts: Array[PhysicsBody3D] = []
var _interactables: Array[Interactable] = []
## Whoever is running through it right now.
var _rammer: PhysicsBody3D
var _has_moved := false


func _ready() -> void:
	_parts = _moving_parts()
	_place_parts(openness)
	if Engine.is_editor_hint():
		set_physics_process(false)
		return
	for interactable: Interactable in find_children("*", "Interactable", true, false):
		if interactable is Fastening:
			continue
		_interactables.append(interactable)
		interactable.used.connect(toggle)
		interactable.rammed.connect(ram)
	goal = openness


func _physics_process(delta: float) -> void:
	if is_equal_approx(openness, goal):
		_arrive()
		return
	_has_moved = true
	var before := openness
	var speed := (RAM_SPEED_UP if _rammer else 1.0) / seconds_to_open
	openness = move_toward(openness, goal, speed * delta)
	if _is_blocked():
		openness = before


func is_open() -> bool:
	return not is_zero_approx(goal)


func toggle(by: Node3D = null) -> void:
	if is_open():
		close()
	else:
		open(by)


func open(by: Node3D = null) -> void:
	if locked:
		_play_sound(&"locked")
		return
	if not is_open():
		_play_sound(&"burst" if _rammer else &"opening")
	goal = _open_goal(by)


func close() -> void:
	if is_open():
		_play_sound(&"closing")
	goal = 0.0


## Leaves an open hole, for a cover that was torn off.
func remove_panels() -> void:
	for part in _parts:
		part.queue_free()
	_parts.clear()
	_interactables.clear()
	_rammer = null
	goal = 1.0
	set_physics_process(false)
	opened.emit()


## Bursts open for somebody running into it, who passes through while it swings.
func ram(by: Node3D) -> void:
	var stands_open := is_open() and is_equal_approx(openness, goal)
	if locked or stands_open or by is not PhysicsBody3D:
		return
	_rammer = by
	for part in _parts:
		part.add_collision_exception_with(_rammer)
	if not is_open():
		open(by)


## The doors, lids or grates themselves, without the frame.
func panels() -> Array[PhysicsBody3D]:
	return _parts


## The bodies that move.
@abstract func _moving_parts() -> Array[PhysicsBody3D]


## Puts the moving bodies where they belong at this openness.
@abstract func _place_parts(at: float) -> void


## Which way it opens for somebody. Doors that swing both ways override this.
func _open_goal(_by: Node3D) -> float:
	return 1.0


func _arrive() -> void:
	set_physics_process(false)
	if is_instance_valid(_rammer):
		for part in _parts:
			part.remove_collision_exception_with(_rammer)
	_rammer = null
	if is_open():
		opened.emit()
	else:
		if _has_moved:
			_play_sound(&"shut")
		closed.emit()


## True when a moving part has reached a character, so it waits for them. Loose props are set free.
func _is_blocked() -> bool:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = CHARACTER_LAYER | PROP_LAYER
	for part in _parts:
		for owner_id in part.get_shape_owners():
			query.shape = part.shape_owner_get_shape(owner_id, 0)
			query.transform = part.global_transform * part.shape_owner_get_transform(owner_id)
			for hit in space.intersect_shape(query):
				if hit.collider is LooseProp:
					hit.collider.wake()
				elif hit.collider != _rammer:
					return true
	return false


## Plays one of its OpeningSounds.
func _play_sound(moment: StringName) -> void:
	if sounds and not _parts.is_empty():
		Sounds.play(sounds.get(moment), _parts[0].global_position, _parts[0])


func _update_prompts() -> void:
	var action := "Close" if is_open() else "Open"
	for interactable in _interactables:
		interactable.prompt = "Locked" if locked and not is_open() else "%s %s" % [action, label]
