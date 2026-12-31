class_name AlienLabel
extends Label3D
## Shows what an alien is thinking while debug mode is on.

@export var brain: AlienBrain


func _process(_delta: float) -> void:
	visible = DebugMode.is_on and brain.behaviour != null
	if visible:
		text = brain.behaviour.describe()
