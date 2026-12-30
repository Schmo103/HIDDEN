@tool
class_name MapPreview
extends Node3D
## What a tool shows in the 3D view: glowing lines, and a see-through copy of the piece in hand.
## It is never part of the saved scene.

const GOOD := Color(0.35, 0.95, 0.75)
const BAD := Color(1.0, 0.4, 0.3)
const QUIET := Color(1.0, 1.0, 1.0, 0.45)
const RING_POINTS := 64

var piece: Node3D

var _lines := ImmediateMesh.new()
var _line_material := StandardMaterial3D.new()
var _ghost_material := StandardMaterial3D.new()
var _points: Array[Vector3] = []
var _colours: Array[Color] = []


func _init() -> void:
	_line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_material.vertex_color_use_as_albedo = true
	_line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_line_material.no_depth_test = true
	_line_material.disable_fog = true
	_ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_material.albedo_color = Color(GOOD, 0.28)
	var model := MeshInstance3D.new()
	model.mesh = _lines
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.ignore_occlusion_culling = true
	model.extra_cull_margin = 10000.0
	add_child(model)
	top_level = true


## Shows a copy of a scene at the mouse.
func hold(scene: PackedScene) -> void:
	drop()
	if scene:
		hold_node(scene.instantiate())


func hold_node(node: Node3D) -> void:
	drop()
	piece = node
	add_child(piece)
	for model: GeometryInstance3D in piece.find_children("*", "GeometryInstance3D", true, false):
		model.material_overlay = _ghost_material
	if piece is GeometryInstance3D:
		piece.material_overlay = _ghost_material


func drop() -> void:
	if is_instance_valid(piece):
		piece.queue_free()
	piece = null


## Lines are collected between begin() and finish().
func begin() -> void:
	_points.clear()
	_colours.clear()


func line(from: Vector3, to: Vector3, colour := GOOD) -> void:
	_points.append_array([from, to])
	_colours.append_array([colour, colour])


func box(area: AABB, place := Transform3D.IDENTITY, colour := GOOD) -> void:
	for i in 8:
		for axis in 3:
			var other := i | (1 << (2 - axis))
			if other != i:
				line(place * area.get_endpoint(i), place * area.get_endpoint(other), colour)


## A circle that lies on the land.
func ring(centre: Vector3, radius: float, land: Terrain3D, colour := GOOD) -> void:
	var last := Vector3.ZERO
	for i in RING_POINTS + 1:
		var angle := TAU * i / RING_POINTS
		var point := centre + Vector3(cos(angle), 0.0, sin(angle)) * radius
		if land:
			var height := land.data.get_height(point)
			point.y = height if is_finite(height) else centre.y
		point.y += 0.08
		if i > 0:
			line(last, point, colour)
		last = point


## An arrow that points out of the open end of a tunnel or road.
func arrow(at: Vector3, outward: Vector3, size: float, colour := GOOD) -> void:
	var side := outward.cross(Vector3.UP if absf(outward.y) < 0.9 else Vector3.RIGHT).normalized() * size * 0.4
	var tip := at + outward * size
	line(at, tip, colour)
	line(tip, tip - outward * size * 0.4 + side, colour)
	line(tip, tip - outward * size * 0.4 - side, colour)
	line(at - side, at + side, colour)


func finish() -> void:
	_lines.clear_surfaces()
	if _points.is_empty():
		return
	_lines.surface_begin(Mesh.PRIMITIVE_LINES, _line_material)
	for i in _points.size():
		_lines.surface_set_color(_colours[i])
		_lines.surface_add_vertex(_points[i])
	_lines.surface_end()


func clear() -> void:
	drop()
	begin()
	finish()
