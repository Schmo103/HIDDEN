class_name Interactor
extends RayCast3D
## Finds the Interactable in front of a camera and uses it when the interact key is pressed,
## or held down for things that take a while. Its length is the reach of an arm.

## Who does the interacting.
@export var user: Node3D
## Shows what the key would do. Optional.
@export var prompt_label: Label
## Fills up while the key is held down. Optional.
@export var hold_bar: Range

var target: Interactable:
	set(value):
		if value == target:
			return
		if is_instance_valid(target):
			target.aimed_at.emit(false)
		target = value
		if target:
			target.aimed_at.emit(true)

var _is_holding := false
var _held_seconds := 0.0


func _physics_process(delta: float) -> void:
	var seen := Interactable.of(get_collider() as Node)
	if seen != target or not is_instance_valid(target):
		target = seen
		_stop_holding()
	if _is_holding:
		_hold(delta)
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("interact"):
		_stop_holding()
	elif target and event.is_action_pressed("interact"):
		if target.hold_seconds > 0.0:
			_is_holding = true
		else:
			target.used.emit(user)


func _hold(delta: float) -> void:
	_held_seconds += delta
	if _held_seconds >= target.hold_seconds:
		_stop_holding()
		target.used.emit(user)


func _stop_holding() -> void:
	_is_holding = false
	_held_seconds = 0.0


func _update_hud() -> void:
	if prompt_label:
		var key := "Hold E" if target and target.hold_seconds > 0.0 else "E"
		prompt_label.text = "%s   %s" % [key, target.prompt] if target else ""
	if hold_bar:
		hold_bar.visible = _is_holding
		if _is_holding:
			hold_bar.value = _held_seconds / target.hold_seconds
