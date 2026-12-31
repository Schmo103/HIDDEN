@tool
class_name TunnelRoute
extends Node3D
## A sewer, bunker or other way below the ground, made of kit pieces that snap end to end.
##
## While the camera is inside it, LightingRig switches off the sun and the haze, and it sounds like
## its Ambience. The route marks that space by itself from the pieces it has when the game starts.

const UNDERGROUND_LAYER := 16
const MARGIN := 0.3

## What it sounds like in there.
@export var ambience: Ambience = preload("res://sound/ambience/sewer.tres")
## The faint light that is left where no lamp reaches.
@export var darkness := Color(0.3, 0.36, 0.4)
@export_range(0.0, 2.0, 0.05) var darkness_energy := 0.5


func _ready() -> void:
	if not Engine.is_editor_hint():
		_mark_underground()


func pieces() -> Array[Node3D]:
	var found: Array[Node3D] = []
	found.assign(get_children().filter(
		func(child: Node) -> bool: return child is Node3D and not child.scene_file_path.is_empty()))
	return found


func _mark_underground() -> void:
	var area := SoundZone.new()
	area.name = "Underground"
	area.collision_layer |= UNDERGROUND_LAYER
	area.ambience = ambience
	var whole := AABB()
	for piece in pieces():
		var box := piece.transform * MeshBounds.of(piece)
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		shape.shape.size = box.size
		shape.position = box.get_center()
		area.add_child(shape)
		whole = box if whole.size == Vector3.ZERO else whole.merge(box)
	if whole.size == Vector3.ZERO:
		area.free()
		return
	add_child(area)
	_add_darkness(whole.grow(MARGIN))


func _add_darkness(space: AABB) -> void:
	var probe := ReflectionProbe.new()
	probe.name = "Darkness"
	probe.position = space.get_center()
	probe.size = space.size
	probe.interior = true
	probe.cull_mask = 0
	probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	probe.ambient_color = darkness
	probe.ambient_color_energy = darkness_energy
	add_child(probe)
