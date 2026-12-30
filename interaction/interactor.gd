class_name Interactor
extends RayCast3D
## Finds the Interactable in front of a camera and uses it when the interact key is pressed.
## Its length is the reach of an arm.

## Who does the interacting.
@export var user: Node3D
## Shows what the key would do. Optional.
@export var prompt_label: Label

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
	target = Interactable.of(get_collider() as Node)
	if prompt_label:
		prompt_label.text = "E   %s" % target.prompt if target else ""


func _unhandled_input(event: InputEvent) -> void:
	if target and event.is_action_pressed("interact"):
		target.used.emit(user)
