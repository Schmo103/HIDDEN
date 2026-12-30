@tool
class_name PlaceTool
extends MapTool
## Puts anything from the library into the scene.

const NEIGHBOUR_DISTANCE := 0.5
const NEIGHBOUR_RANGE := 40.0
const FIT_BORDER := 8.0

var item: LibraryItem:
	set(value):
		item = value
		_turn = 0.0
		if session.tool == self:
			_pick_up()

## Metres between grid lines. 0 places freely.
var grid := 0.0
var snaps_to_neighbours := true
var turn_step := 45.0
var turns_randomly := false
var leans_with_slope := false
var levels_land := true

var _turn := 0.0
var _lift := 0.0
var _box := AABB()
var _target: Node3D


func hint() -> String:
	if item == null:
		return "Choose something in the panel, then click where it should go.\nX removes what is under the mouse."
	return "Click to place. R and Shift+R turn, Q and E lower and lift.\nX removes what is under the mouse. Esc puts it away."


func enter() -> void:
	_pick_up()


func moved(pointer: MapPointer) -> void:
	_target = session.piece_at(pointer.node)
	var preview := session.preview
	preview.begin()
	if is_instance_valid(preview.piece):
		preview.piece.visible = pointer.has_hit or pointer.on_level(0.0) != null
		if preview.piece.visible:
			preview.piece.global_transform = _place_for(pointer)
			preview.box(_box, preview.piece.global_transform)
	elif _target:
		preview.box(session.box_of(_target), _target.global_transform, MapPreview.QUIET)
	preview.finish()


func pressed(pointer: MapPointer) -> void:
	if item == null or not is_instance_valid(session.preview.piece):
		if _target:
			EditorInterface.get_selection().clear()
			EditorInterface.get_selection().add_node(_target)
		return
	var place := session.preview.piece.global_transform
	var node: Node3D = load(item.path).instantiate()
	session.begin("Place " + item.label)
	session.add_node(_parent_for(pointer), node, place)
	if item.is_building and levels_land and session.map:
		session.land_editor.fit_under_box(_box, place, FIT_BORDER)
		session.clear_plants_under_box(_box, place)
	session.commit()
	if turns_randomly:
		_turn = randf() * TAU


func key(keycode: Key) -> bool:
	match keycode:
		KEY_R:
			_turn += deg_to_rad(turn_step) * (-1.0 if Input.is_key_pressed(KEY_SHIFT) else 1.0)
		KEY_Q:
			_lift -= maxf(grid, 0.1)
		KEY_E:
			_lift += maxf(grid, 0.1)
		KEY_X, KEY_DELETE:
			_remove_target()
		_:
			return false
	return true


func cancel() -> bool:
	if item == null:
		return false
	item = null
	session.update_hint()
	return true


func _pick_up() -> void:
	_lift = 0.0
	if item == null:
		session.preview.drop()
		return
	session.preview.hold(load(item.path))
	_box = MeshBounds.of(session.preview.piece)
	if turns_randomly:
		_turn = randf() * TAU


func _place_for(pointer: MapPointer) -> Transform3D:
	var at: Vector3 = pointer.position if pointer.has_hit else pointer.on_level(0.0)
	var facing := Basis(Vector3.UP, _turn)
	var is_wall := pointer.has_hit and absf(pointer.normal.y) < 0.3
	if is_wall:
		# Things for the wall have their back at their origin and look along +Z.
		facing = Basis.looking_at(-pointer.normal) * facing
	elif leans_with_slope and pointer.has_hit:
		facing = Basis(Quaternion(Vector3.UP, pointer.normal)) * facing
	if grid > 0.0:
		at.x = snappedf(at.x, grid)
		at.z = snappedf(at.z, grid)
		if is_wall:
			at.y = snappedf(at.y, grid)
	var place := Transform3D(facing, at + Vector3.UP * _lift)
	return _next_to_neighbours(place) if snaps_to_neighbours and not is_wall else place


## Moves the piece so that its sides line up with the sides of things close by.
func _next_to_neighbours(place: Transform3D) -> Transform3D:
	var box := place * _box
	var best := Vector3.INF
	for other in _neighbours(place.origin):
		var area := other.global_transform * session.box_of(other)
		if not area.grow(NEIGHBOUR_DISTANCE).intersects(box):
			continue
		for axis in 3:
			for move: float in [
					area.position[axis] - box.end[axis], area.end[axis] - box.position[axis],
					area.position[axis] - box.position[axis], area.end[axis] - box.end[axis]]:
				if absf(move) < absf(best[axis]):
					best[axis] = move
	for axis in 3:
		if absf(best[axis]) < NEIGHBOUR_DISTANCE and (axis != 1 or absf(best[axis]) < 0.1):
			place.origin[axis] += best[axis]
	return place


func _neighbours(around: Vector3) -> Array[Node3D]:
	var found: Array[Node3D] = []
	var parent := session.layer(_layer_name())
	for child in parent.get_children():
		if child is Node3D and child.global_position.distance_to(around) < NEIGHBOUR_RANGE:
			found.append(child)
	return found


## Furniture goes into the floor of the custom building it stands on.
func _parent_for(pointer: MapPointer) -> Node3D:
	var node: Node = pointer.node
	while node and node != session.root:
		if node is MapFloor and node.owner == session.root:
			return node.inside
		node = node.get_parent()
	return session.layer(_layer_name())


func _layer_name() -> String:
	return "Buildings" if item and item.is_building else "Props"


func _remove_target() -> void:
	if not is_instance_valid(_target):
		return
	session.begin("Remove " + _target.name)
	session.remove_node(_target)
	if _target.get_parent() and _target.get_parent().get_parent() is MapFloor:
		session.call_after(_target.get_parent().get_parent().get_parent(), &"arrange")
	session.commit()
	_target = null
