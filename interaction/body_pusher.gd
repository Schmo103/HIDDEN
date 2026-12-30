class_name BodyPusher
extends Node
## Lets a character knock over loose props and burst through doors.
## Call push() right after move_and_slide().

@export var character: CharacterBody3D
@export_range(1.0, 200.0, 1.0, "suffix:kg") var mass := 40.0
## Running into something faster than this knocks it over or bursts it open. Slower only nudges it.
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var ram_speed := 4.5
@export_range(0.0, 1.0, 0.05) var nudge_strength := 0.45

const FOOT_HEIGHT := 0.1


## Pushes everything the character just ran into. Returns true if something burst open to let it pass.
## `velocity_before` is the speed it arrived with and `wanted` the speed it keeps trying to walk at.
func push(velocity_before: Vector3, wanted: Vector3) -> bool:
	var broke_through := false
	for i in character.get_slide_collision_count():
		var collision := character.get_slide_collision(i)
		var into := -collision.get_normal()
		into.y = 0.0
		var is_ramming := velocity_before.dot(into) > ram_speed
		var body := collision.get_collider()
		if body is LooseProp:
			var speed := velocity_before.dot(into)
			var at := collision.get_position()
			if not is_ramming:
				# Nudged along with the feet, so it slides instead of tipping over.
				speed = wanted.dot(into) * nudge_strength
				at.y = character.global_position.y + FOOT_HEIGHT
			if speed > 0.1:
				body.shove(into * speed, mass, at)
		elif is_ramming:
			broke_through = _ram(body) or broke_through
	return broke_through


func _ram(body: Node) -> bool:
	var interactable := Interactable.of(body)
	if interactable == null:
		return false
	interactable.rammed.emit(character)
	return character in body.get_collision_exceptions()
