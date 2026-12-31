@tool
class_name MapStairs
extends Solid
## Stairs that climb exactly one floor, whatever its height. They start at their origin and go up
## towards -Z. The floor above gets a hole for them by itself.

const TREAD := 0.27
const TALLEST_STEP := 0.19
const SLAB := 0.18
const RAIL_HEIGHT := 0.95
const RAIL_WIDTH := 0.05
const LANDING := 1.2

## MapFloor keeps this equal to the height of the floor.
@export_range(0.2, 20.0, 0.05, "or_greater", "suffix:m") var rise := 3.5:
	set(value):
		rise = value
		queue_rebuild()
@export_range(0.7, 6.0, 0.1, "suffix:m") var width := 1.4:
	set(value):
		width = value
		queue_rebuild()
## Turns back halfway, so that the stairs are half as long and twice as wide.
@export var turns_back := false:
	set(value):
		turns_back = value
		queue_rebuild()
@export var finish: Finish:
	set(value):
		finish = value
		queue_rebuild()
@export var rail: Finish:
	set(value):
		rail = value
		queue_rebuild()


func step_count() -> int:
	var count := ceili(rise / TALLEST_STEP)
	return count + count % 2 if turns_back else count


## The space the stairs need, seen from above, in their own space.
func footprint() -> Rect2:
	var run := step_count() * TREAD
	if turns_back:
		var depth := run / 2.0 + LANDING
		return Rect2(-width / 2.0, -depth, width * 2.0 + 0.1, depth)
	return Rect2(-width / 2.0, -run, width, run)


## The hole the floor above needs, in the space of the floor.
func area() -> Rect2:
	var own := footprint()
	var box := transform * AABB(
		Vector3(own.position.x, 0.0, own.position.y), Vector3(own.size.x, 0.1, own.size.y))
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


func _build(builder: SolidBuilder) -> void:
	physics_material_override = finish.surface if finish else null
	var count := step_count()
	if not turns_back:
		_build_flight(builder, Transform3D.IDENTITY, count)
		return
	var half := count >> 1
	var step := rise / count
	var top := half * step
	var front := -half * TREAD
	_build_flight(builder, Transform3D.IDENTITY, half)
	var landing := AABB(
		Vector3(-width / 2.0, top - SLAB, front - LANDING), Vector3(width * 2.0 + 0.1, SLAB, LANDING))
	builder.add_box(finish, landing)
	add_solid_box(landing, false)
	var turned := Transform3D(Basis(Vector3.UP, PI), Vector3(width + 0.1, top, front))
	_build_flight(builder, turned, half)


func _build_flight(builder: SolidBuilder, place: Transform3D, count: int) -> void:
	var step := rise / count if not turns_back else rise / (count * 2.0)
	var left := -width / 2.0
	for i in count:
		var foot := Vector3(left, i * step, -i * TREAD)
		_add_face(builder, place, finish, foot, Vector3.RIGHT * width, Vector3.UP * step)
		_add_face(builder, place, finish, foot + Vector3.UP * step, Vector3.RIGHT * width, Vector3.FORWARD * TREAD)
		_add_step_sides(builder, place, foot, step)
	var run := Vector3(0.0, count * step, -count * TREAD)
	var under := Vector3(left, -SLAB, 0.0)
	_add_face(builder, place, finish, under + run, Vector3.RIGHT * width, -run)
	_add_ramp(place, run)
	for side: float in [left, -left - RAIL_WIDTH]:
		_add_rail(builder, place, side, run)


## The triangle of a step and the sloping band below it, seen from both sides.
func _add_step_sides(builder: SolidBuilder, place: Transform3D, foot: Vector3, step: float) -> void:
	var climb := Vector3(0.0, step, -TREAD)
	var band := Vector3.UP * SLAB
	var low := foot + Vector3.DOWN * SLAB
	var across := Vector3.RIGHT * width
	_add_face(builder, place, finish, low + climb, -climb, band)
	_add_face(builder, place, finish, low + across, climb, band)
	var top := foot + Vector3.UP * step
	builder.add_triangle(finish, place * (foot + climb), place * top, place * foot)
	builder.add_triangle(finish, place * (foot + across), place * (top + across), place * (foot + climb + across))


## Feet slide up a smooth ramp instead of bumping into every step.
func _add_ramp(place: Transform3D, run: Vector3) -> void:
	var points := PackedVector3Array()
	for x: float in [-width / 2.0, width / 2.0]:
		for y: float in [0.0, -SLAB]:
			points.append(place * Vector3(x, y, 0.0))
			points.append(place * (Vector3(x, y, 0.0) + run))
	var ramp := ConvexPolygonShape3D.new()
	ramp.points = points
	add_shape(ramp)


func _add_rail(builder: SolidBuilder, place: Transform3D, x: float, run: Vector3) -> void:
	var foot := Vector3(x, 0.0, 0.0)
	var across := Vector3.RIGHT * RAIL_WIDTH
	var thick := Vector3.UP * RAIL_WIDTH
	for height: float in [RAIL_HEIGHT, RAIL_HEIGHT * 0.5]:
		var low := foot + Vector3.UP * height
		_add_face(builder, place, rail, low + thick, across, run)
		_add_face(builder, place, rail, low + run, across, -run)
		_add_face(builder, place, rail, low + run, -run, thick)
		_add_face(builder, place, rail, low + across, run, thick)
	var posts := maxi(2, roundi(run.length() / 1.2))
	for i in posts + 1:
		var at := foot + run * (float(i) / posts)
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI / 2.0)
			var middle := at + Vector3(RAIL_WIDTH / 2.0, 0.0, 0.0)
			var corner := middle + turn * Vector3(-RAIL_WIDTH / 2.0, 0.0, RAIL_WIDTH / 2.0)
			_add_face(builder, place, rail, corner, turn * across, Vector3.UP * RAIL_HEIGHT)


func _add_face(
		builder: SolidBuilder, place: Transform3D, with: Finish,
		corner: Vector3, right: Vector3, up: Vector3) -> void:
	builder.add_face(with, place * corner, place.basis * right, place.basis * up, Vector2(corner.x, corner.z))
