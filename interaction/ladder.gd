class_name Ladder
extends Area3D
## The space in front of a ladder's rungs. A Player inside it climbs instead of falling.
## The wall with the rungs is on the -Z side. Let the area reach a little above the top edge,
## so that climbers are lifted over it. Ladders stacked on top of each other climb as one.

## What a hand or foot on it sounds like. Leave empty for iron rungs.
@export var climb_sound: SoundDef


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


## Direction from the climber to the rungs.
func into_wall() -> Vector3:
	return -global_basis.z.normalized()


## True where the climber has to be right in the middle to fit through.
func centres(_climber: Player) -> bool:
	return false


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		body.ladders.append(self)


func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		body.ladders.erase(self)
