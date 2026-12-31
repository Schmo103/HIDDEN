class_name LoopingSound
extends SoundVoice
## A sound that goes on and on, such as the hum of a fridge. Put it where the sound comes from.
## It only plays while somebody is near enough to hear it. Each wall in between makes it as good as
## that much further away, so that a whole building of fridges is not heard at once.

@export var def: SoundDef
@export var is_on := true

const SECONDS_BETWEEN_CHECKS := 0.25
const SMOOTHING := 0.5

## All of them share these moments, one after the other, instead of checking in the same frame.
static var _turn := 0.0

var _seconds_until_check := 0.0


func _ready() -> void:
	_turn = fmod(_turn + 0.037, SECONDS_BETWEEN_CHECKS)
	_seconds_until_check = _turn
	makers = SoundVoice.bodies_of(get_parent())
	finished.connect(_on_finished)


func _process(delta: float) -> void:
	_seconds_until_check -= delta
	if _seconds_until_check > 0.0:
		return
	_seconds_until_check = SECONDS_BETWEEN_CHECKS
	if not _is_audible():
		stop()
	elif playing:
		muffle(SMOOTHING)
	else:
		start(def)
		# Two machines of the same kind should not hum in step.
		seek(randf() * stream.get_length())


func _is_audible() -> bool:
	var camera := get_viewport().get_camera_3d()
	if not is_on or def == null or camera == null or not is_visible_in_tree():
		return false
	var distance := camera.global_position.distance_to(global_position)
	return distance < def.range_m and distance * (1 + count_walls()) < def.range_m


## For recordings that are not set to loop in the Import tab.
func _on_finished() -> void:
	play()
