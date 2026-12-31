class_name Lift
extends Node3D
## A lift for a building of any height. It has no list of floors: every LiftLanding straight above
## or below it is a stop, whichever scene that landing is in. Add a landing and it gets a button.
##
## For online play only `calls` has to be shared, plus the car's height when somebody joins.

@export var speed := 3.0
@export var acceleration := 1.5
@export_range(0.5, 30.0, 0.5, "suffix:s") var seconds_open := 4.0
## Buttons in the car stand in columns of this many.
@export_range(1, 20) var buttons_per_column := 7
@export var button_scene: PackedScene

@export_group("Sounds")
@export var departure: SoundDef
@export var arrival: SoundDef
@export var bell: SoundDef

@export_group("Floor numbers")
## Height of floor 1 above the lift's own origin, which is on the ground floor, "G".
@export var first_floor_height := 4.0
@export var floor_height := 4.0

enum State { WAITING, MOVING, OPEN }

const BUTTON_SPACING := Vector2(0.15, 0.11)
## How far a landing may be out of line and still count as a stop.
const ALIGNMENT := 0.3

@onready var car: AnimatableBody3D = $Car
@onready var car_doors: SlidingDoor = $Car/Doors
## The first button goes here and the rest follow upwards and to the right.
@onready var panel: Marker3D = $Car/Panel
@onready var indicator: Label3D = $Car/Indicator
## Hums while the car moves.
@onready var motor: LoopingSound = $Car/Motor

## All landings it serves, from the lowest to the highest.
var stops: Array[LiftLanding] = []
## Where it still has to go.
var calls: Array[LiftLanding] = []
var state := State.WAITING

var _here: LiftLanding
var _speed := 0.0
var _direction := 1.0
var _time_open := 0.0
var _buttons: Dictionary[LiftLanding, LiftButton] = {}


func _ready() -> void:
	# Landings can be anywhere in the level, so wait until all of it is there.
	await get_tree().process_frame
	refresh_stops()


## Looks for landings again. Call it after adding or removing one during the game.
func refresh_stops() -> void:
	stops.clear()
	for landing: LiftLanding in get_tree().get_nodes_in_group(LiftLanding.GROUP):
		if _is_in_line(landing):
			stops.append(landing)
			if not landing.called.is_connected(call_to):
				landing.called.connect(call_to)
	stops.sort_custom(func(a: LiftLanding, b: LiftLanding) -> bool: return _height(a) < _height(b))
	_build_buttons()
	if _here == null and not stops.is_empty():
		_here = _first_open_stop()
		car.position.y = _height(_here)
	_show_floor()


## Sends the lift to a landing, after the calls it already has.
func call_to(landing: LiftLanding) -> void:
	if landing.locked or landing in calls:
		return
	calls.append(landing)
	_light_buttons(landing, true)


func _physics_process(delta: float) -> void:
	match state:
		State.WAITING:
			if not calls.is_empty():
				_set_off()
		State.MOVING:
			_move(delta)
		State.OPEN:
			_wait_with_open_doors(delta)


func _set_off() -> void:
	var next := _next_call()
	if next == _here:
		_open_doors()
		return
	_here = next
	_direction = signf(_height(next) - car.position.y)
	_speed = 0.0
	state = State.MOVING
	motor.is_on = true
	Sounds.play(departure, motor.global_position, car)


func _move(delta: float) -> void:
	var left := absf(_height(_here) - car.position.y)
	var braking_speed := sqrt(2.0 * acceleration * left)
	_speed = minf(minf(_speed + acceleration * delta, speed), maxf(braking_speed, 0.05))
	car.position.y = move_toward(car.position.y, _height(_here), _speed * delta)
	_show_floor()
	if is_equal_approx(car.position.y, _height(_here)):
		_arrive()


func _arrive() -> void:
	motor.is_on = false
	Sounds.play(arrival, motor.global_position, car)
	Sounds.play(bell, indicator.global_position, car)
	_open_doors()


func _open_doors() -> void:
	calls.erase(_here)
	_light_buttons(_here, false)
	_here.doors.open()
	car_doors.open()
	_time_open = 0.0
	state = State.OPEN


func _wait_with_open_doors(delta: float) -> void:
	if _here in calls:
		_open_doors()
		return
	_time_open += delta
	if _time_open < seconds_open:
		return
	_here.doors.close()
	car_doors.close()
	if is_zero_approx(_here.doors.openness) and is_zero_approx(car_doors.openness):
		state = State.WAITING


## The nearest call further along the way it is going, or the nearest behind it.
func _next_call() -> LiftLanding:
	var ahead: Array[LiftLanding] = calls.filter(
		func(stop: LiftLanding) -> bool: return (_height(stop) - car.position.y) * _direction >= 0.0)
	var choices := calls if ahead.is_empty() else ahead
	return _nearest(choices)


func _nearest(landings: Array[LiftLanding]) -> LiftLanding:
	var nearest: LiftLanding = null
	for landing in landings:
		if nearest == null or _distance(landing) < _distance(nearest):
			nearest = landing
	return nearest


func _distance(landing: LiftLanding) -> float:
	return absf(_height(landing) - car.position.y)


func _height(landing: LiftLanding) -> float:
	return to_local(landing.global_position).y


func _is_in_line(landing: LiftLanding) -> bool:
	var place := to_local(landing.global_position)
	return Vector2(place.x, place.z).length() < ALIGNMENT


func _first_open_stop() -> LiftLanding:
	for stop in stops:
		if not stop.locked:
			return stop
	return stops[0]


func _build_buttons() -> void:
	for button: LiftButton in _buttons.values():
		button.queue_free()
	_buttons.clear()
	for i in stops.size():
		var button: LiftButton = button_scene.instantiate()
		var column := floori(float(i) / buttons_per_column)
		var row := i % buttons_per_column
		button.position = Vector3(column * BUTTON_SPACING.x, row * BUTTON_SPACING.y, 0.0)
		button.text = _floor_name(stops[i])
		button.pressed.connect(call_to.bind(stops[i]))
		panel.add_child(button)
		_buttons[stops[i]] = button


func _light_buttons(landing: LiftLanding, lit: bool) -> void:
	_buttons[landing].is_lit = lit
	landing.call_button.is_lit = lit


func _show_floor() -> void:
	if stops.is_empty():
		return
	var shown := _floor_name(_nearest(stops))
	if indicator.text != shown:
		indicator.text = shown
		for stop in stops:
			stop.indicator.text = shown


func _floor_name(landing: LiftLanding) -> String:
	if landing.floor_name:
		return landing.floor_name
	var floors_up := roundi((_height(landing) - first_floor_height) / floor_height) + 1
	return "G" if floors_up < 1 else str(floors_up)
