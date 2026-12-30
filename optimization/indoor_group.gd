@tool
class_name IndoorGroup
extends Node3D
## A room or a flat. Its contents cast sun shadows only while the camera is in or near it,
## because walls hide those shadows from everywhere else. Torches and lamps are not affected.
##
## Works through render layers: the sun ignores layer 2, "Indoors, no sun shadow".

## How close to the room the camera has to be.
@export_range(0.0, 50.0, 0.5, "suffix:m") var sun_shadow_distance := 5.0

const OUTDOOR_LAYER := 1
const INDOOR_LAYER := 2
const SECONDS_BETWEEN_CHECKS := 0.2

var _bounds: AABB
var _casts_sun_shadows := true
var _time_to_check := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		# Rooms placed in another scene leave these shadows out for good. Nothing walks around in them.
		set_process(false)
		if PlacedScene.holds(self):
			_set_sun_shadows(false)
		return
	_bounds = _measure()
	_set_sun_shadows(false)
	# Rooms take turns, so they never all check in the same frame.
	_time_to_check = randf() * SECONDS_BETWEEN_CHECKS


func _process(delta: float) -> void:
	_time_to_check -= delta
	if _time_to_check > 0.0:
		return
	_time_to_check = SECONDS_BETWEEN_CHECKS
	var camera := get_viewport().get_camera_3d()
	if camera:
		_set_sun_shadows(_is_near(camera.global_position))


func _is_near(point: Vector3) -> bool:
	return _bounds.grow(sun_shadow_distance).has_point(to_local(point))


func _set_sun_shadows(enabled: bool) -> void:
	if enabled == _casts_sun_shadows:
		return
	_casts_sun_shadows = enabled
	for geometry in _contents():
		geometry.layers = OUTDOOR_LAYER if enabled else INDOOR_LAYER


## Looked up each time, so things placed or destroyed during the game are included.
func _contents() -> Array[GeometryInstance3D]:
	var contents: Array[GeometryInstance3D] = []
	contents.assign(find_children("*", "GeometryInstance3D", true, false))
	return contents


func _measure() -> AABB:
	var bounds := AABB()
	for geometry in _contents():
		var box := global_transform.affine_inverse() * geometry.global_transform * geometry.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	return bounds
