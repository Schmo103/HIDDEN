class_name UndergroundArea
extends Area3D
## Keeps the haze of the valley out of tunnels: while the player is in here,
## their camera draws the same surroundings without fog.


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		var surroundings: Environment = get_world_3d().environment.duplicate()
		surroundings.fog_enabled = false
		body.camera.environment = surroundings


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		body.camera.environment = null
