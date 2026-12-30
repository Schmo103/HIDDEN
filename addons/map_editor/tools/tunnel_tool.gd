@tool
class_name TunnelTool
extends MapTool
## Builds sewers, bunkers and vents from pieces that snap end to end.

const JOINED := 0.06
## How close to an open end the mouse must be on the screen, as an angle.
const REACH := 0.05
const GRID := 0.5
## How far around the middle of a manhole the land is opened at least.
const HOLE_REACH := 0.2
const COLLAR_BORDER := 0.25
const COLLAR_THICKNESS := 0.3

var kit: PieceKit:
	set(value):
		kit = value
		depth = value.depth
		if session.tool == self:
			_show_land()
var piece_path := "":
	set(value):
		piece_path = value
		_own_end = 0
		if session.tool == self:
			_pick_up()
var depth := 6.5
var hides_land := true:
	set(value):
		hides_land = value
		if session.tool == self:
			_show_land()

var _open_ends: Array[Dictionary] = []
var _own_ends: Array[Transform3D] = []
## The end of the piece in hand that joins on.
var _own_end := 0
var _turn := 0.0
var _snapped: Dictionary = {}
var _target: Node3D


func hint() -> String:
	if piece_path.is_empty():
		return "Choose a piece in the panel. X removes the piece under the mouse."
	if _snapped.is_empty():
		return "Click to start a new tunnel, or point at a glowing open end to go on from there.\nR turns the piece. X removes a piece."
	return "Click to join the piece here. R joins it by another end.\nX removes the piece under the mouse."


func enter() -> void:
	PieceEnds.forget()
	_show_land()
	_find_open_ends()
	_pick_up()


func moved(pointer: MapPointer) -> void:
	_target = session.piece_at(pointer.node)
	var was_snapped := not _snapped.is_empty()
	_snapped = _end_under(pointer) if not piece_path.is_empty() else {}
	if was_snapped == _snapped.is_empty():
		session.update_hint()
	var preview := session.preview
	preview.begin()
	for open in _open_ends:
		var place: Transform3D = open.place
		preview.arrow(place.origin, -place.basis.z, 0.9,
			MapPreview.GOOD if open == _snapped else MapPreview.QUIET)
	if is_instance_valid(preview.piece):
		var box := MeshBounds.of(preview.piece)
		preview.piece.global_transform = _place_for(pointer)
		preview.box(box, preview.piece.global_transform)
		if _snapped.is_empty() and session.map and depth > 0.0:
			var foot := preview.piece.global_position
			preview.line(foot, foot + Vector3.UP * depth, MapPreview.QUIET)
	elif _target:
		preview.box(MeshBounds.of(_target), _target.global_transform, MapPreview.QUIET)
	preview.finish()


func pressed(_pointer: MapPointer) -> void:
	if not is_instance_valid(session.preview.piece):
		return
	var place := session.preview.piece.global_transform
	var piece: Node3D = load(piece_path).instantiate()
	var parent := _parent()
	session.begin("Place " + piece.name)
	if parent.get_parent() == null:
		session.add_node(session.layer("Tunnels"), parent)
	session.add_node(parent, piece, place)
	_open_land(piece, place)
	session.commit()
	_find_open_ends()


func key(keycode: Key) -> bool:
	match keycode:
		KEY_R:
			if _snapped.is_empty():
				_turn += PI / 2.0
			else:
				_next_own_end()
		KEY_X, KEY_DELETE:
			_remove_target()
		_:
			return false
	return true


func cancel() -> bool:
	if piece_path.is_empty():
		return false
	piece_path = ""
	session.update_hint()
	return true


func _pick_up() -> void:
	if piece_path.is_empty():
		session.preview.drop()
		_own_ends.clear()
		return
	session.preview.hold(load(piece_path))
	_own_ends = PieceEnds.of(piece_path)


func _show_land() -> void:
	session.show_hidden()
	if session.map and hides_land and kit and kit.is_underground:
		session.hide_for_now(session.land())


## Ends of all pieces of every kit that no other piece joins yet.
func _find_open_ends() -> void:
	var all: Array[Dictionary] = []
	_collect_ends(session.root, all)
	_open_ends = all.filter(func(open: Dictionary) -> bool:
		return not all.any(func(other: Dictionary) -> bool: return _joins(open.place, other.place)))
	_snapped = {}


func _collect_ends(node: Node, all: Array[Dictionary]) -> void:
	if node == session.preview or node == session.land():
		return
	if node is Node3D and _is_kit_piece(node.scene_file_path):
		for end in PieceEnds.of(node.scene_file_path):
			all.append({place = node.global_transform * end, piece = node})
		return
	for child in node.get_children():
		_collect_ends(child, all)


func _is_kit_piece(path: String) -> bool:
	return kit != null and path.get_base_dir() in _kit_folders()


func _kit_folders() -> Array[String]:
	var folders: Array[String] = [kit.folder]
	if kit.is_underground:
		for file in DirAccess.get_files_at(MapLibrary.KITS_FOLDER):
			var other := load(MapLibrary.KITS_FOLDER.path_join(file)) as PieceKit
			if other and other.is_underground:
				folders.append(other.folder)
	return folders


static func _joins(a: Transform3D, b: Transform3D) -> bool:
	return a.origin.distance_to(b.origin) < JOINED and a.basis.z.dot(b.basis.z) < -0.99


## The open end closest to the mouse that the piece in hand can join.
func _end_under(pointer: MapPointer) -> Dictionary:
	var best := {}
	var smallest := REACH
	for open in _open_ends:
		var outward := -(open.place as Transform3D).basis.z
		var at := (open.place as Transform3D).origin + outward * 0.45
		var angle := pointer.direction.angle_to(at - pointer.from)
		# Close by, an end fills much of the view, so the reach grows with it.
		var reach := maxf(REACH, atan(1.2 / pointer.from.distance_to(at)))
		if angle < reach and angle < maxf(smallest, reach) and (best.is_empty() or angle < smallest) and _matching_end(outward) >= 0:
			best = open
			smallest = angle
	return best


## The end of the piece in hand to join by, starting from the chosen one, or -1.
func _matching_end(outward: Vector3) -> int:
	for i in _own_ends.size():
		var index := (_own_end + i) % _own_ends.size()
		var own := _own_ends[index].basis.z * -1.0
		if absf(outward.y) > 0.9:
			if own.y * outward.y < -0.9:
				return index
		elif absf(own.y) < 0.1:
			return index
	return -1


func _next_own_end() -> void:
	var outward := -(_snapped.place as Transform3D).basis.z
	_own_end = (_matching_end(outward) + 1) % _own_ends.size()
	if absf(outward.y) > 0.9:
		_turn += PI / 2.0


func _place_for(pointer: MapPointer) -> Transform3D:
	var level: Transform3D
	if _snapped.is_empty():
		var at: Vector3 = pointer.position if pointer.has_hit else pointer.on_level(0.0) if pointer.on_level(0.0) != null else Vector3.ZERO
		at = at.snappedf(GRID) + Vector3.DOWN * depth
		return Transform3D(Basis(Vector3.UP, _turn), at)
	level = _snapped.place
	var outward := -level.basis.z
	var own := _own_ends[_matching_end(outward)]
	var facing := Basis(Vector3.UP, _turn)
	if absf(outward.y) < 0.9:
		var own_outward := -own.basis.z
		var wanted := -outward
		facing = Basis(Vector3.UP, own_outward.signed_angle_to(wanted, Vector3.UP))
	return Transform3D(facing, level.origin - facing * own.origin)


## Pieces that join each other belong to the same route.
func _parent() -> Node3D:
	if not _snapped.is_empty():
		var parent := (_snapped.piece as Node).get_parent() as Node3D
		if parent and parent.owner == session.root and (parent is TunnelRoute) == kit.is_underground:
			return parent
	var layer := session.layer("Tunnels")
	if session.map == null:
		return layer
	var route := TunnelRoute.new() if kit.is_underground else Node3D.new()
	route.name = kit.label
	return route


## Cuts the land where a piece comes up to it, and lays concrete around the hole.
func _open_land(piece: Node3D, place: Transform3D) -> void:
	if session.map == null or not kit.is_underground:
		return
	var box := place * MeshBounds.of(session.preview.piece)
	var middle := box.get_center()
	var height := session.map.land_height(middle)
	if box.end.y < height - 0.2 or box.position.y > height + 0.5:
		return
	var open := session.land_editor.cut_hole(Rect2(middle.x, middle.z, 0.0, 0.0).grow(HOLE_REACH))
	if _stands_on_something(middle, height):
		return
	open = open.grow(COLLAR_BORDER)
	var collar := MapSlab.new()
	collar.name = piece.name + "Collar"
	collar.size = open.size
	collar.thickness = COLLAR_THICKNESS
	var concrete: Finish = load(MapLibrary.FLOOR_FINISHES.path_join("concrete.tres"))
	collar.top = concrete
	collar.edge = concrete
	collar.ceiling = concrete
	collar.holes = [Rect2(box.position.x - open.position.x, box.position.z - open.position.y, box.size.x, box.size.z)]
	var corner := Vector3(open.position.x, maxf(height + 0.03, box.end.y - 0.01), open.position.y)
	session.add_node(session.layer("Tunnels"), collar, Transform3D(Basis.IDENTITY, corner))
	session.clear_plants_under_box(
		AABB(Vector3.ZERO, Vector3(open.size.x, 1.0, open.size.y)), Transform3D(Basis.IDENTITY, corner))


## A manhole in a road or a floor needs no concrete of its own.
func _stands_on_something(middle: Vector3, height: float) -> bool:
	var probe := MapPointer.new()
	probe.from = Vector3(middle.x + 0.9, height + 2.0, middle.z + 0.9)
	probe.direction = Vector3.DOWN
	session.picker.pick(probe, session.root.get_world_3d(), null, ignored_nodes())
	return probe.has_hit and probe.position.y > height - 0.3


func _remove_target() -> void:
	if is_instance_valid(_target):
		session.begin("Remove " + _target.name)
		session.remove_node(_target)
		session.commit()
		_target = null
		_find_open_ends()
