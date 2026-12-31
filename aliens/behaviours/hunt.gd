class_name HuntBehaviour
extends AlienBehaviour
## Runs at somebody it can see and strikes when they are within reach.

signal struck(prey: Player)

## Between walking (3.4) and sprinting (6.5), so sprinting gets you away until your breath runs out.
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var speed := 5.0
## It tears its cloak open when this near.
@export_range(0.0, 20.0, 0.1, "suffix:m") var threat_distance := 4.5

@export_group("Striking")
@export_range(0.0, 10.0, 0.1, "suffix:m") var reach := 2.0
## From being within reach to the first strike, which is the chance to get away.
@export_range(0.0, 5.0, 0.05, "suffix:s") var wind_up := 0.45
@export_range(0.0, 10.0, 0.1, "suffix:s") var seconds_between_strikes := 1.5
## Every strike gives one of these, at random. More of the same makes it more likely.
@export var wounds: Array[WoundKind] = []
@export_range(0.0, 1.0, 0.05) var mildest := 0.5
@export_range(0.0, 1.0, 0.05) var worst := 0.9

var _seconds_until_strike := 0.0


func is_wanted() -> bool:
	return senses.prey != null


func start() -> void:
	_seconds_until_strike = wind_up


func stop() -> void:
	alien.is_threatening = false
	alien.stop_staring()


func act(delta: float) -> void:
	var prey := senses.prey
	var distance := alien.global_position.distance_to(prey.global_position)
	alien.stare(prey.head.global_position)
	alien.is_threatening = distance < threat_distance
	if distance > reach:
		_seconds_until_strike = maxf(_seconds_until_strike, wind_up)
		brain.go_to(prey.global_position, speed)
		return
	brain.stand_still()
	_seconds_until_strike -= delta
	if _seconds_until_strike <= 0.0 and senses.can_see(prey):
		_seconds_until_strike = seconds_between_strikes
		_strike(prey)


func describe() -> String:
	return "Hunting"


## In debug mode the Body takes no harm.
func _strike(prey: Player) -> void:
	var body := Body.of(prey)
	struck.emit(prey)
	body.hurt(body.parts.pick_random(), wounds.pick_random(), randf_range(mildest, worst))
