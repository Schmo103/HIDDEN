class_name SpiderLeg
extends Node3D
## One two-part leg. It keeps its foot planted in the world and bends the knee to reach it.
## The leg points along this node's -Z axis, so turn the node to aim the leg.

@export var thigh_length := 0.52
@export var shin_length := 0.76
## How far out from the hip the foot rests.
@export var stance := 0.62
@export var step_height := 0.22
@export var step_time := 0.2

@onready var thigh: Node3D = $Thigh
@onready var shin: Node3D = $Shin

var foot := Vector3.ZERO

var _step_from := Vector3.ZERO
var _step_to := Vector3.ZERO
var _step_progress := 1.0


## Where the foot would like to be, level with the hip.
func rest_point() -> Vector3:
	return global_transform * Vector3(0.0, 0.0, -stance)


func is_stepping() -> bool:
	return _step_progress < 1.0


func plant(point: Vector3) -> void:
	foot = point
	_step_progress = 1.0
	_bend()


func step_to(point: Vector3) -> void:
	_step_from = foot
	_step_to = point
	_step_progress = 0.0


func advance(delta: float) -> void:
	if is_stepping():
		_step_progress = minf(_step_progress + delta / step_time, 1.0)
		foot = _step_from.lerp(_step_to, smoothstep(0.0, 1.0, _step_progress))
		foot.y += sin(_step_progress * PI) * step_height
	_bend()


## Finds the knee with the law of cosines, then points both parts along it.
func _bend() -> void:
	var hip := global_position
	var to_foot := foot - hip
	var reach := clampf(to_foot.length(), shin_length - thigh_length + 0.05, thigh_length + shin_length - 0.01)
	var direction := to_foot.normalized()
	var knee_side := (Vector3.UP - direction * direction.y).normalized()
	var along := (thigh_length ** 2 + reach ** 2 - shin_length ** 2) / (2.0 * reach)
	var lift := sqrt(maxf(thigh_length ** 2 - along ** 2, 0.0))
	var knee := hip + direction * along + knee_side * lift
	var ankle := hip + direction * reach
	var hinge := direction.cross(knee_side)
	thigh.look_at_from_position(hip, knee, hinge.cross(knee - hip))
	shin.look_at_from_position(knee, ankle, hinge.cross(ankle - knee))
