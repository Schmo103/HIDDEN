class_name CharacterSounds
extends Node3D
## Everything a Player can be heard doing. Add character_sounds.tscn under one.
## Each child takes care of one kind of sound, and has its sounds in the Inspector.


func _ready() -> void:
	var player: Player = get_parent()
	await player.ready
	for part in get_children():
		part.listen_to(player)
