class_name PlayerStart
extends Marker3D
## Where the player appears when a map is played on its own with F6.

@export var player_scene: PackedScene


func _ready() -> void:
	if get_viewport().get_camera_3d() == null:
		var player: Node3D = player_scene.instantiate()
		player.transform = transform
		add_sibling.call_deferred(player)
