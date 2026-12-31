class_name InvestigateBehaviour
extends AlienBehaviour
## Goes after a clue. It freezes and turns its head to the sound, walks there, and searches the places
## around it. When it finds nobody it gives up. A new noise makes it start over there.

enum Step { LISTEN, APPROACH, SEARCH }

@export_range(0.0, 10.0, 0.1, "suffix:m/s") var speed := 2.8
## Speed to where it lost sight of somebody.
@export_range(0.0, 10.0, 0.1, "suffix:m/s") var chase_speed := 5.0
## How long it stands frozen after the first noise.
@export_range(0.0, 10.0, 0.1, "suffix:s") var freeze_seconds := 0.9

@export_group("Searching")
@export_range(0, 20) var places_to_search := 4
@export_range(1.0, 50.0, 0.5, "suffix:m") var search_range := 7.0
@export_range(0.0, 10.0, 0.1, "suffix:s") var seconds_per_place := 1.4

const HEAD_HEIGHT := 1.4

var _step := Step.LISTEN
var _seconds_left := 0.0
var _places_left := 0


func _ready() -> void:
	senses.clue_found.connect(_on_clue_found)


func is_wanted() -> bool:
	return senses.has_clue


func start() -> void:
	if senses.clue_was_seen:
		_approach()
		return
	_step = Step.LISTEN
	_seconds_left = freeze_seconds
	brain.stand_still()


func stop() -> void:
	alien.stop_staring()


func act(delta: float) -> void:
	if _step != Step.SEARCH:
		alien.stare(senses.clue + Vector3.UP * HEAD_HEIGHT)
	match _step:
		Step.LISTEN:
			_seconds_left -= delta
			if _seconds_left <= 0.0:
				_approach()
		Step.APPROACH:
			if brain.has_arrived():
				_step = Step.SEARCH
				_places_left = places_to_search
				_rest()
		Step.SEARCH:
			_search(delta)


func describe() -> String:
	match _step:
		Step.LISTEN:
			return "Heard something"
		Step.APPROACH:
			return "Chasing" if senses.clue_was_seen else "Going to a noise"
	return "Searching"


func _approach() -> void:
	_step = Step.APPROACH
	brain.go_to(senses.clue, chase_speed if senses.clue_was_seen else speed)


func _search(delta: float) -> void:
	if not brain.has_arrived():
		return
	brain.stand_still()
	_seconds_left -= delta
	if _seconds_left > 0.0:
		return
	if _places_left == 0:
		senses.forget()
		return
	_places_left -= 1
	alien.stop_staring()
	brain.go_to(brain.place_near(senses.clue, search_range * 0.3, search_range), speed)
	_rest()


func _rest() -> void:
	_seconds_left = seconds_per_place * randf_range(0.6, 1.4)


func _on_clue_found() -> void:
	if brain.behaviour == self and _step != Step.LISTEN:
		_approach()
