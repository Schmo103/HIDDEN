@tool
class_name MapRoad
extends Path3D
## A road along a curve. Drag the points of the path and the road follows.
## Its middle lies at the height of the curve.

## A new cross-section at least this often. Shorter ones make smoother bends.
const STEP := 2.0
## Sections drawn as one mesh, so the parts behind the camera can be skipped.
const SECTIONS_PER_PART := 16
const DEPTH := 0.4
const LINE_WIDTH := 0.12
const LINE_LIFT := 0.012
const DASH_SECTIONS := 2

@export var style: RoadStyle:
	set(value):
		style = value
		queue_rebuild()

## The real distance between two sections, so that a whole number of them fits.
var _section_length := STEP
var _parts: Array[Node] = []
var _is_waiting := false


func _ready() -> void:
	curve_changed.connect(queue_rebuild)
	rebuild()


func queue_rebuild() -> void:
	if _is_waiting or not is_node_ready():
		return
	_is_waiting = true
	rebuild.call_deferred()


## The cross-sections in the space of the map. Works before the road is part of the scene as well.
func placed_sections() -> Array[Transform3D]:
	var place := global_transform if is_inside_tree() else transform
	var placed: Array[Transform3D] = []
	for section in cross_sections():
		placed.append(place * section)
	return placed


## Half the width of the whole road, pavements included.
func reach() -> float:
	return style.width / 2.0 + style.pavement_width


func rebuild() -> void:
	_is_waiting = false
	for part in _parts:
		part.queue_free()
	_parts.clear()
	if style == null or curve == null or curve.get_baked_length() < STEP:
		return
	var sections := cross_sections()
	for first in range(0, sections.size() - 1, SECTIONS_PER_PART):
		_build_part(sections, first, mini(first + SECTIONS_PER_PART, sections.size() - 1))


## Places along the road, with X to the right and -Z ahead. The road is never tilted sideways.
func cross_sections() -> Array[Transform3D]:
	var length := curve.get_baked_length()
	var count := maxi(1, ceili(length / STEP))
	var places: Array[Transform3D] = []
	_section_length = length / count
	for i in count + 1:
		var offset := length * i / count
		var ahead := curve.sample_baked(minf(offset + 0.1, length), true) - curve.sample_baked(maxf(offset - 0.1, 0.0), true)
		ahead.y = 0.0
		var facing := Basis.looking_at(ahead.normalized()) if not ahead.is_zero_approx() else Basis.IDENTITY
		places.append(Transform3D(facing, curve.sample_baked(offset, true)))
	return places


func _build_part(sections: Array[Transform3D], first: int, last: int) -> void:
	var builder := SolidBuilder.new()
	for i in range(first, last):
		_build_section(builder, sections[i], sections[i + 1], i)
		if i == 0:
			_build_end(builder, sections[0], 1.0)
		if i == sections.size() - 2:
			_build_end(builder, sections[-1], -1.0)
	var model := MeshInstance3D.new()
	model.mesh = builder.commit()
	_add_part(model)
	var body := StaticBody3D.new()
	body.physics_material_override = style.surface.surface if style.surface else null
	var shape := CollisionShape3D.new()
	shape.shape = model.mesh.create_trimesh_shape()
	body.add_child(shape)
	_add_part(body)


func _build_section(builder: SolidBuilder, from: Transform3D, to: Transform3D, index: int) -> void:
	var half := style.width / 2.0
	var along := index * _section_length
	builder.add_strip(style.surface, from, to, Vector2(-half, 0.0), Vector2(half, 0.0), along)
	if style.lines:
		for side: float in [-1.0, 1.0]:
			var x := side * (half - 0.25)
			_build_line(builder, from, to, x, along)
		if index % (DASH_SECTIONS * 2) < DASH_SECTIONS:
			_build_line(builder, from, to, 0.0, along)
	for side: float in [-1.0, 1.0]:
		_build_side(builder, from, to, side, along)


func _build_line(builder: SolidBuilder, from: Transform3D, to: Transform3D, x: float, along: float) -> void:
	builder.add_strip(
		style.lines, from, to, Vector2(x - LINE_WIDTH / 2.0, LINE_LIFT), Vector2(x + LINE_WIDTH / 2.0, LINE_LIFT), along)


## The kerb, the pavement and the outer edge, which goes down into the land.
func _build_side(builder: SolidBuilder, from: Transform3D, to: Transform3D, side: float, along: float) -> void:
	var half := style.width / 2.0
	var outer := side * reach()
	var top := 0.0
	var profile: Array[Vector2] = [Vector2(side * half, 0.0)]
	var finish := style.surface
	if style.pavement_width > 0.0:
		top = style.kerb_height
		finish = style.pavement
		profile.append(Vector2(side * half, top))
		profile.append(Vector2(outer, top))
	profile.append(Vector2(outer, -DEPTH))
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		if side < 0.0:
			builder.add_strip(finish, from, to, b, a, along)
		else:
			builder.add_strip(finish, from, to, a, b, along)


func _build_end(builder: SolidBuilder, at: Transform3D, side: float) -> void:
	var half := reach()
	var corner := at * Vector3(-half * side, -DEPTH, 0.0)
	builder.add_face(style.pavement if style.pavement_width > 0.0 else style.surface,
		corner, at.basis.x * half * 2.0 * side, Vector3.UP * DEPTH)


func _add_part(part: Node) -> void:
	add_child(part, false, INTERNAL_MODE_FRONT)
	_parts.append(part)
