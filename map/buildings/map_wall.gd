@tool
class_name MapWall
extends Solid
## A straight wall of any size. It runs from its origin along +X. The room is on its +Z side.
##
## Everything you put under a wall cuts a hole of its own size in it: doors, windows and vent ports.
## Move or delete them and the hole follows.

## A frame covers this much of the wall around its hole.
const FRAME_OVERLAP := 0.07

@export_range(0.1, 100.0, 0.05, "or_greater", "suffix:m") var length := 4.0:
	set(value):
		length = value
		queue_rebuild()
@export_range(0.1, 20.0, 0.05, "or_greater", "suffix:m") var height := 3.3:
	set(value):
		height = value
		queue_rebuild()
@export_range(0.05, 1.0, 0.01, "suffix:m") var thickness := 0.15:
	set(value):
		thickness = value
		queue_rebuild()
@export var inside: Finish:
	set(value):
		inside = value
		queue_rebuild()
@export var outside: Finish:
	set(value):
		outside = value
		queue_rebuild()

## How far each end reaches past its corner point. MapFloor sets these so that corners close.
@export_storage var start_reach := 0.0:
	set(value):
		start_reach = value
		queue_rebuild()
@export_storage var end_reach := 0.0:
	set(value):
		end_reach = value
		queue_rebuild()

## The size of every opening scene that was measured before.
static var _known_holes: Dictionary[String, Rect2] = {}

var _seen_openings: Array = []


func _ready() -> void:
	super()
	set_process(Engine.is_editor_hint())


## In the editor, notices openings that were added, moved or deleted.
func _process(_delta: float) -> void:
	var openings := []
	for child in get_children():
		if child is Node3D:
			openings.append([child, child.transform])
	if openings != _seen_openings:
		_seen_openings = openings
		queue_rebuild()


## The hole an opening needs, in metres along and up from the origin of the opening.
static func hole_for(opening: Node3D) -> Rect2:
	var path := opening.scene_file_path
	if path.is_empty() or not _known_holes.has(path):
		var box := MeshBounds.of(opening)
		var hole := Rect2(box.position.x, box.position.y, box.size.x, box.size.y)
		hole = hole.grow_individual(-FRAME_OVERLAP, _bottom_overlap(box), -FRAME_OVERLAP, -FRAME_OVERLAP)
		if path.is_empty():
			return hole
		_known_holes[path] = hole
	return _known_holes[path]


## A door has no frame along the floor.
static func _bottom_overlap(box: AABB) -> float:
	return 0.0 if absf(box.position.y) < 0.03 else -FRAME_OVERLAP


func openings() -> Array[Node3D]:
	var found: Array[Node3D] = []
	found.assign(get_children().filter(func(child: Node) -> bool: return child is Node3D))
	return found


func holes() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for opening in openings():
		var hole := hole_for(opening)
		if opening.basis.x.x < 0.0:
			# Turned around, so that it opens to the other side.
			hole.position.x = -hole.end.x
		hole.position += Vector2(opening.position.x, opening.position.y)
		# A doorway goes all the way down, so no sliver of wall is left under it.
		if hole.position.y < 0.1:
			hole = Rect2(hole.position.x, 0.0, hole.size.x, hole.end.y)
		found.append(hole)
	return found


func _build(builder: SolidBuilder) -> void:
	var half := thickness / 2.0
	var area := Rect2(-start_reach, 0.0, length + start_reach + end_reach, height)
	var cuts := holes()
	for part in SolidBuilder.cut(area, cuts):
		var right := Vector3.RIGHT * part.size.x
		builder.add_wall_face(
			inside, Vector3(part.position.x, 0.0, half), right,
			part.position.y, part.end.y, height, part.position.x)
		builder.add_wall_face(
			outside, Vector3(part.end.x, 0.0, -half), -right,
			part.position.y, part.end.y, height, length - part.end.x)
		add_solid_box(AABB(
			Vector3(part.position.x, part.position.y, -half),
			Vector3(part.size.x, part.size.y, thickness)))
	_build_ends(builder, area, half)
	for hole in cuts:
		_build_hole_sides(builder, hole.intersection(area), half)


func _build_ends(builder: SolidBuilder, area: Rect2, half: float) -> void:
	var up := Vector3.UP * area.size.y
	var across := Vector3.BACK * thickness
	builder.add_face(outside, Vector3(area.position.x, 0.0, -half), across, up)
	builder.add_face(outside, Vector3(area.end.x, 0.0, half), -across, up)
	builder.add_face(outside, Vector3(area.position.x, height, half), Vector3.RIGHT * area.size.x, -across)


func _build_hole_sides(builder: SolidBuilder, hole: Rect2, half: float) -> void:
	if not hole.has_area():
		return
	var up := Vector3.UP * hole.size.y
	var across := Vector3.BACK * thickness
	var right := Vector3.RIGHT * hole.size.x
	builder.add_face(outside, Vector3(hole.position.x, hole.position.y, half), -across, up)
	builder.add_face(outside, Vector3(hole.end.x, hole.position.y, -half), across, up)
	builder.add_face(outside, Vector3(hole.position.x, hole.end.y, -half), right, across)
	if hole.position.y > 0.0:
		builder.add_face(outside, Vector3(hole.position.x, hole.position.y, half), right, -across)
