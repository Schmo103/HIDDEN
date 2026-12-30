class_name ClimbOpening
extends Ladder
## Lets a Player pull themselves up through an opening above them, such as a vent in a ceiling.
## The origin of the area is at the lip. Any direction works: they climb the way they look.

## The grate or hatch that has to be open first.
@export var cover: Openable

## Whoever passes by inside, with their feet above the lip, is not climbing.
const HIGHEST_START := -0.2

var _climber: Player


func _ready() -> void:
	super()
	cover.opened.connect(_on_cover_opened)


func into_wall() -> Vector3:
	return -_climber.global_basis.z if _climber else super()


func centres(climber: Player) -> bool:
	return to_local(climber.global_position).y < 0.0


func _on_body_entered(body: Node3D) -> void:
	if body is Player and cover.is_open() and to_local(body.global_position).y < HIGHEST_START:
		_climber = body
		super(body)


## Somebody may already be standing below it.
func _on_cover_opened() -> void:
	for body in get_overlapping_bodies():
		if not body.ladders.has(self):
			_on_body_entered(body)
