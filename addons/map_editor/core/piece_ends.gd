@tool
class_name PieceEnds
extends RefCounted
## Finds the open ends of a kit piece by looking out from its middle. Because this reads the meshes,
## pieces can change size or shape, and new ones need no setup.
##
## Kits follow one rule: a piece has its origin on its middle line, either at one end or in the
## centre of a junction.

const SAMPLE_STEP := 0.1
const THIN := 0.6
const EDGE := 0.02
## An opening smaller than this many samples is only a gap in the model. A manhole is the smallest
## way up, and a vent the smallest way along.
const LEAST_SAMPLES_UP := 45
const LEAST_SAMPLES_ALONG := 60

static var _known: Dictionary[String, Array] = {}


## Every end as a transform: the origin lies in the opening, and -Z points out of it.
static func of(scene_path: String) -> Array[Transform3D]:
	if not _known.has(scene_path):
		var piece: Node3D = load(scene_path).instantiate()
		_known[scene_path] = _find(piece)
		piece.free()
	var ends: Array[Transform3D] = []
	ends.assign(_known[scene_path])
	return ends


## Forget measurements, in case a piece was changed.
static func forget() -> void:
	_known.clear()


static func _find(piece: Node3D) -> Array[Transform3D]:
	var ends: Array[Transform3D] = []
	var walls: Array[Dictionary] = []
	var box := _collect(piece, Transform3D.IDENTITY, walls)
	if walls.is_empty():
		return ends
	if box.size.z < THIN and box.size.z < box.size.x * 0.5:
		# A cap closes the end of a tunnel. With a door in it, the way goes on behind it.
		ends.append(_end(Vector3.ZERO, Vector3.BACK))
		if not piece.find_children("*", "AnimatableBody3D", true, false).is_empty():
			ends.append(_end(Vector3(0.0, 0.0, box.position.z), Vector3.FORWARD))
		return ends
	var middle := Vector3(0.0, box.get_center().y, 0.0)
	for axis: int in [0, 2]:
		if box.position[axis] > -EDGE * 2.0 or box.end[axis] < EDGE * 2.0:
			middle[axis] = box.get_center()[axis]
	for direction: Vector3 in [
			Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.DOWN]:
		var opening: Variant = _opening(direction, middle, box, walls)
		if opening != null:
			ends.append(_end(opening, direction))
	# Something open only from below is no tunnel but a slab, such as a bridge.
	if ends.size() == 1 and ends[0].basis.z.y > 0.9:
		ends.clear()
	return ends


## The middle of the opening on one side, or null when that side is closed.
static func _opening(direction: Vector3, middle: Vector3, box: AABB, walls: Array[Dictionary]) -> Variant:
	var axis := direction.abs().max_axis_index()
	var side_a := (axis + 1) % 3
	var side_b := (axis + 2) % 3
	var free := Vector3.ZERO
	var count := 0
	for a in _samples(box.position[side_a], box.end[side_a]):
		for b in _samples(box.position[side_b], box.end[side_b]):
			var start := middle
			start[side_a] = a
			start[side_b] = b
			# Points that cannot be seen from the middle lie outside the walls.
			if not _is_blocked(middle, start, walls) and not _is_blocked(start, start + direction * 100.0, walls):
				free += start
				count += 1
	if count < (LEAST_SAMPLES_UP if axis == 1 else LEAST_SAMPLES_ALONG):
		return null
	var at := free / count
	at[axis] = box.end[axis] if direction[axis] > 0.0 else box.position[axis]
	if axis == 1:
		at.x = snappedf(at.x, 0.05)
		at.z = snappedf(at.z, 0.05)
	else:
		at[2 - axis] = 0.0
		at.y = 0.0
	return at


## Evenly spread around the middle, so that the middle of a round hole comes out right.
static func _samples(from: float, to: float) -> Array[float]:
	var count := floori((to - from) / SAMPLE_STEP)
	var first := (from + to - (count - 1) * SAMPLE_STEP) / 2.0
	var samples: Array[float] = []
	for i in count:
		samples.append(first + i * SAMPLE_STEP)
	return samples


static func _is_blocked(from: Vector3, to: Vector3, walls: Array[Dictionary]) -> bool:
	for wall in walls:
		var to_wall: Transform3D = wall.to_wall
		if not (wall.triangles as TriangleMesh).intersect_segment(to_wall * from, to_wall * to).is_empty():
			return true
	return false


## Gathers the fixed meshes of a piece. Doors do not close an opening.
static func _collect(node: Node, place: Transform3D, walls: Array[Dictionary]) -> AABB:
	var box := AABB()
	if node is AnimatableBody3D:
		return box
	if node is MeshInstance3D and node.mesh:
		walls.append({triangles = node.mesh.generate_triangle_mesh(), to_wall = place.affine_inverse()})
		box = place * node.mesh.get_aabb()
	for child in node.get_children():
		var part := _collect(child, place * child.transform if child is Node3D else place, walls)
		if part.size != Vector3.ZERO:
			box = part if box.size == Vector3.ZERO else box.merge(part)
	return box


static func _end(at: Vector3, outward: Vector3) -> Transform3D:
	var up := Vector3.UP if absf(outward.y) < 0.5 else Vector3.FORWARD
	return Transform3D(Basis.looking_at(outward, up), at)
