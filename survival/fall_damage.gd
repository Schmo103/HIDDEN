class_name FallDamage
extends Node
## Hurts a Body when its character lands too hard. Connect the character's `landed` signal to land().

@export var body: Body
## What a fall does, from light to heavy.
@export var wounds: Array[FallWound] = []
## Nobody survives a fall from here or higher.
@export_range(1.0, 100.0, 0.5, "suffix:m") var deadly_height := 14.0


## Takes the speed at which the character hit the ground.
func land(speed: float) -> void:
	var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var height := speed * speed / (2.0 * gravity)
	for wound in wounds:
		var severity := wound.severity(height)
		if severity > 0.0:
			body.hurt(body.part(wound.where.pick_random()), wound.kind, severity)
	if height >= deadly_height:
		body.lose_health(body.health)
