class_name Interactor
extends RayCast3D
## Finds the Interactable in front of a camera and uses it when the interact key is pressed,
## or held down for things that take a while. Its length is the reach of an arm.

## Who does the interacting.
@export var user: Node3D
## Shows what the key would do.
@export var prompt_label: Label
## Fills up while the key is held down.
@export var hold_bar: HoldBar

var target: Interactable:
	set(value):
		if value == target:
			return
		if is_instance_valid(target):
			target.aimed_at.emit(false)
		target = value
		if target:
			target.aimed_at.emit(true)


func _physics_process(_delta: float) -> void:
	var seen := Interactable.of(get_collider() as Node)
	if seen != target or not is_instance_valid(target):
		stop()
		target = seen
	prompt_label.text = _describe_target()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("interact"):
		stop()
	elif target and event.is_action_pressed("interact") and target.can_use(user):
		hold_bar.start(target.seconds_for(user), _use_target, target.work_sound_for(user))


## Lets go of the key, for example because the tool that was used is no longer in the hands.
func stop() -> void:
	hold_bar.stop(_use_target)


func _use_target() -> void:
	if is_instance_valid(target):
		target.use(user)


func _describe_target() -> String:
	if target == null:
		return ""
	var prompt := target.prompt_for(user)
	if not target.can_use(user):
		return prompt
	return "%s   %s" % ["Hold E" if target.seconds_for(user) > 0.0 else "E", prompt]
