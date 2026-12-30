@tool
class_name BuildTool
extends MapTool
## Draws custom buildings: rooms, walls, floors, stairs, doors, windows, holes and paint.

signal building_changed

enum Mode { ROOM, WALL, FLOOR, STAIRS, OPENING, HOLE, PAINT, ERASE }

const GRID := 0.5
const OPENING_GRID := 0.25
const LEAST_ROOM := 1.0
const SILL := 0.9
const LEAST_LINTEL := 0.15
const TURN := deg_to_rad(15.0)
const LAND_BORDER := 6.0
## The ground floor lies this far above the land where the building was started.
const GROUND_LIFT := 0.08

var drafter: BuildingDrafter
var mode := Mode.ROOM:
	set(value):
		mode = value
		_start = null
		if session.tool == self:
			_pick_up()
## The building being worked on, or null to start a new one.
var building: MapBuilding:
	set(value):
		building = value
		drafter.building = value
		level = 0
		building_changed.emit()
## Which floor of it, counted from the ground.
var level := 0:
	set(value):
		level = value
		_hide_floors_above()
var opening: LibraryItem:
	set(value):
		opening = value
		if session.tool == self:
			_pick_up()
var stairs_width := 1.4
var stairs_turn_back := false
var stairs_finish: Finish
var rail_finish: Finish
var levels_land := true

## The corner where a drag started, in the space of the building.
var _start: Variant = null
var _turn := 0.0
var _lift := 0.0
var _faces_other_way := false
var _target: Node3D
var _is_good := false
## Where a new building would stand while its first room is being drawn.
var _new_place := Transform3D.IDENTITY


func _init(in_session: MapSession) -> void:
	super(in_session)
	drafter = BuildingDrafter.new(in_session)


func hint() -> String:
	if building == null:
		if mode == Mode.ROOM:
			return "Drag to draw the first room of a new building. R turns the grid.\nOr click a building to work on it."
		return "Click a building to work on it, or draw a room to start one."
	match mode:
		Mode.ROOM:
			return "Drag to draw a room. Rooms side by side share their wall."
		Mode.WALL:
			return "Drag to draw a wall."
		Mode.FLOOR:
			return "Drag to draw floor without walls, such as a balcony."
		Mode.STAIRS:
			return "Click to place stairs. R turns them. They open the floor above by themselves."
		Mode.OPENING:
			return "Point at a wall and click. Q and E lower and lift, R swaps the sides."
		Mode.HOLE:
			return "Drag to cut a hole in the floor, for a shaft or a hatch."
		Mode.PAINT:
			return "Click a wall, floor or ceiling to give it the chosen finish.\nShift+click does the same for the whole floor."
	return "Click a part to remove it."


func enter() -> void:
	if not is_instance_valid(building) or not session.root.is_ancestor_of(building) and session.root != building:
		building = _selected_building()
	_hide_floors_above()
	_pick_up()


func exit() -> void:
	_start = null


func moved(pointer: MapPointer) -> void:
	_check_building()
	var preview := session.preview
	preview.begin()
	_target = null
	_is_good = false
	if building == null and mode != Mode.ROOM:
		_show_building_under(pointer)
	else:
		match mode:
			Mode.ROOM, Mode.FLOOR, Mode.HOLE, Mode.WALL:
				_show_drawing(pointer)
			Mode.STAIRS:
				_show_stairs(pointer)
			Mode.OPENING:
				_show_opening(pointer)
			Mode.PAINT, Mode.ERASE:
				_show_target(pointer)
	preview.finish()


func pressed(pointer: MapPointer) -> void:
	_check_building()
	if building == null:
		var other := _building_under(pointer)
		if other:
			building = other
			_hide_floors_above()
			return
		if mode != Mode.ROOM:
			return
	match mode:
		Mode.ROOM, Mode.FLOOR, Mode.HOLE, Mode.WALL:
			if building == null and pointer.has_hit:
				var ground := pointer.position.snappedf(GRID)
				_new_place = Transform3D(
					Basis(Vector3.UP, _turn), Vector3(ground.x, pointer.position.y + GROUND_LIFT, ground.z))
			_start = _point_under(pointer)
		Mode.STAIRS:
			_place_stairs()
		Mode.OPENING:
			_place_opening()
		Mode.PAINT:
			_paint(pointer)
		Mode.ERASE:
			_erase()


func released(pointer: MapPointer) -> void:
	if _start == null:
		return
	var from: Vector2 = _start
	var to: Variant = _drag_end(pointer)
	_start = null
	if to == null:
		return
	var area := Rect2(from, to - from).abs()
	if mode == Mode.WALL:
		if from.distance_to(to) >= GRID and storey():
			session.begin("Draw wall")
			drafter.add_wall(storey(), from, to)
			session.commit()
		return
	if area.size.x < GRID or area.size.y < GRID:
		return
	match mode:
		Mode.ROOM:
			if minf(area.size.x, area.size.y) >= LEAST_ROOM:
				_draw_room(area)
		Mode.FLOOR:
			session.begin("Draw floor")
			drafter.add_slab(storey(), area)
			session.commit()
		Mode.HOLE:
			session.begin("Cut hole")
			drafter.add_hole(storey(), area)
			session.commit()


func key(keycode: Key) -> bool:
	match keycode:
		KEY_R:
			if mode == Mode.OPENING:
				_faces_other_way = not _faces_other_way
			else:
				_turn += PI / 2.0 if mode == Mode.STAIRS else TURN
		KEY_Q:
			_lift -= 0.1
		KEY_E:
			_lift += 0.1
		KEY_PAGEUP:
			choose_level(level + 1)
		KEY_PAGEDOWN:
			choose_level(level - 1)
		_:
			return false
	return true


func cancel() -> bool:
	if _start != null:
		_start = null
		return true
	if building and building != session.root:
		building = null
		_hide_floors_above()
		session.update_hint()
		return true
	return false


# Floors of the building

func storey() -> MapFloor:
	if not is_instance_valid(building):
		return null
	var all := building.floors()
	return all[clampi(level, 0, all.size() - 1)] if not all.is_empty() else null


func choose_level(next: int) -> void:
	if is_instance_valid(building):
		level = clampi(next, 0, building.floors().size() - 1)
		_pick_up()
		building_changed.emit()


func add_floor() -> void:
	_change_floors("Add floor", func(below: MapFloor) -> void:
		drafter.add_storey(below, below.height), 1)


func copy_floor() -> void:
	_change_floors("Copy floor", drafter.copy_storey, 1)


func add_roof(finish: Finish) -> void:
	_change_floors("Add roof", drafter.add_roof.bind(finish), 1)


func remove_floor() -> void:
	if storey() and building.floors().size() > 1:
		_change_floors("Remove floor", drafter.remove_storey, -1 if level > 0 else 0)


func set_floor_height(height: float) -> void:
	if storey() and not is_equal_approx(storey().height, height):
		_change_floors("Change floor height", drafter.set_storey_height.bind(height), 0)


func _change_floors(action: String, change: Callable, step: int) -> void:
	var current := storey()
	if current == null:
		return
	session.begin(action)
	change.call(current)
	session.commit()
	choose_level(level + step)


## Everything above the current floor is out of sight, so that you can look into the rooms.
func _hide_floors_above() -> void:
	session.show_hidden()
	if session.tool != self or not is_instance_valid(building):
		return
	var all := building.floors()
	for i in range(level + 1, all.size()):
		session.hide_for_now(all[i])


func _check_building() -> void:
	# Undo can take the building away.
	if building != null and (not is_instance_valid(building) or not building.is_inside_tree()):
		building = null


func _selected_building() -> MapBuilding:
	if session.root is MapBuilding:
		return session.root
	for node in EditorInterface.get_selection().get_selected_nodes():
		var found := _building_above(node)
		if found:
			return found
	return null


func _building_under(pointer: MapPointer) -> MapBuilding:
	return _building_above(pointer.node) if pointer.has_hit and pointer.node else null


func _building_above(node: Node) -> MapBuilding:
	while node and node != session.root:
		if node is MapBuilding and node.owner == session.root and node.scene_file_path.is_empty():
			return node
		node = node.get_parent()
	return null


# Drawing on the floor

func _place() -> Transform3D:
	return building.global_transform if is_instance_valid(building) else _new_place


func _floor_place() -> Transform3D:
	var height := storey().position.y if storey() else 0.0
	return _place().translated_local(Vector3.UP * height)


## The grid point under the mouse on the current floor, or null when it points at the sky.
func _point_under(pointer: MapPointer, grid := GRID) -> Variant:
	var place := _floor_place()
	var hit: Variant = Plane(Vector3.UP, place.origin).intersects_ray(pointer.from, pointer.direction)
	if hit == null:
		return null
	var local: Vector3 = place.affine_inverse() * (hit as Vector3)
	return Vector2(local.x, local.z).snappedf(grid)


func _drag_end(pointer: MapPointer) -> Variant:
	var point: Variant = _point_under(pointer)
	if point == null or mode != Mode.WALL or pointer.shift:
		return point
	# Walls run straight along the grid. Shift frees them.
	var way: Vector2 = point - _start
	return _start + (Vector2(way.x, 0.0) if absf(way.x) > absf(way.y) else Vector2(0.0, way.y))


func _show_drawing(pointer: MapPointer) -> void:
	var preview := session.preview
	if _start == null and building == null:
		if pointer.has_hit:
			_new_place = Transform3D(Basis(Vector3.UP, _turn), pointer.position + Vector3.UP * GROUND_LIFT)
			_show_grid(Vector2.ZERO)
			var other := _building_under(pointer)
			if other:
				preview.box(session.box_of(other), other.global_transform)
		return
	var point: Variant = _drag_end(pointer) if _start != null else _point_under(pointer)
	if point == null:
		return
	_show_grid(point)
	var place := _floor_place()
	if _start == null:
		_show_cross(point)
		return
	var from: Vector2 = _start
	var height := (storey().height if storey() else MapFloor.DEFAULT_HEIGHT) - MapFloor.SLAB_THICKNESS
	var colour := MapPreview.BAD if mode == Mode.HOLE else MapPreview.GOOD
	if mode == Mode.WALL:
		var a := Vector3(from.x, 0.0, from.y)
		var b := Vector3(point.x, 0.0, point.y)
		var up := Vector3.UP * height
		for edge: Array in [[a, b], [b, b + up], [b + up, a + up], [a + up, a]]:
			preview.line(place * (edge[0] as Vector3), place * (edge[1] as Vector3))
		session.hint_changed.emit("%.1f m" % from.distance_to(point))
		return
	var area := Rect2(from, point - from).abs()
	preview.box(AABB(
		Vector3(area.position.x, 0.0, area.position.y),
		Vector3(area.size.x, height if mode == Mode.ROOM else 0.0, area.size.y)), place, colour)
	session.hint_changed.emit("%.1f x %.1f m" % [area.size.x, area.size.y])


func _show_grid(around: Vector2) -> void:
	var place := _floor_place()
	var reach := 6
	for i in range(-reach, reach + 1):
		for turned: bool in [false, true]:
			var a := Vector2(i, -reach)
			var b := Vector2(i, reach)
			if turned:
				a = Vector2(a.y, a.x)
				b = Vector2(b.y, b.x)
			a = around.round() + a
			b = around.round() + b
			session.preview.line(
				place * Vector3(a.x, 0.02, a.y), place * Vector3(b.x, 0.02, b.y), Color(1.0, 1.0, 1.0, 0.13))


func _show_cross(point: Vector2) -> void:
	var place := _floor_place()
	for arm: Vector2 in [Vector2(0.3, 0.0), Vector2(0.0, 0.3)]:
		session.preview.line(
			place * Vector3(point.x - arm.x, 0.03, point.y - arm.y),
			place * Vector3(point.x + arm.x, 0.03, point.y + arm.y))


func _draw_room(area: Rect2) -> void:
	var is_first := building == null
	session.begin("Draw room")
	if is_first:
		drafter.start_building(_new_place)
		building = drafter.building
	drafter.add_room(building.floors()[level], area)
	if levels_land and level == 0 and session.map:
		var box := AABB(Vector3(area.position.x, -0.02, area.position.y), Vector3(area.size.x, 1.0, area.size.y))
		session.land_editor.fit_under_box(box, _new_place if is_first else _place(), LAND_BORDER)
		session.clear_plants_under_box(box, _new_place if is_first else _place())
	session.commit()
	building_changed.emit()


# Stairs

func _show_stairs(pointer: MapPointer) -> void:
	var stairs := session.preview.piece as MapStairs
	var point: Variant = _point_under(pointer, GRID / 2.0)
	if stairs == null or point == null or storey() == null:
		return
	_show_grid(point)
	stairs.global_transform = _floor_place() * Transform3D(Basis(Vector3.UP, _turn), Vector3(point.x, 0.0, point.y))
	var foot := stairs.footprint()
	session.preview.box(AABB(
		Vector3(foot.position.x, 0.0, foot.position.y), Vector3(foot.size.x, stairs.rise, foot.size.y)),
		stairs.global_transform)
	_is_good = true


func _place_stairs() -> void:
	if not _is_good:
		return
	var stairs := _new_stairs()
	stairs.transform = _floor_place().affine_inverse() * session.preview.piece.global_transform
	session.begin("Place stairs")
	drafter.add_stairs(storey(), stairs)
	session.commit()


func _new_stairs() -> MapStairs:
	var stairs := MapStairs.new()
	stairs.name = "Stairs"
	stairs.rise = storey().height if storey() else MapFloor.DEFAULT_HEIGHT
	stairs.width = stairs_width
	stairs.turns_back = stairs_turn_back
	stairs.finish = stairs_finish
	stairs.rail = rail_finish
	return stairs


# Doors, windows and vents

func _show_opening(pointer: MapPointer) -> void:
	var piece := session.preview.piece
	var wall := _wall_under(pointer)
	if not is_instance_valid(piece):
		return
	piece.visible = wall != null
	if wall == null:
		return
	_target = wall
	var box := MeshBounds.of(piece)
	var place := _opening_place(wall, box, wall.to_local(pointer.position))
	piece.global_transform = wall.global_transform * place
	var hole := MapWall.hole_for(piece)
	hole.position += Vector2(place.origin.x, place.origin.y)
	_is_good = Rect2(0.0, -0.01, wall.length, wall.height + 0.01).encloses(hole)
	for other in wall.holes():
		_is_good = _is_good and not other.grow(0.05).intersects(hole)
	session.preview.box(box, piece.global_transform, MapPreview.GOOD if _is_good else MapPreview.BAD)


## Where an opening sits in its wall. Doors stand on the floor, windows hang at a usual height,
## and vents go where the mouse is.
func _opening_place(wall: MapWall, box: AABB, at: Vector3) -> Transform3D:
	var kind := opening.path.get_file()
	var y := 0.0
	var z := 0.0
	if kind.begins_with("vent"):
		y = snappedf(at.y, OPENING_GRID)
		z = wall.thickness / 2.0
	elif kind.begins_with("window"):
		z = -wall.thickness / 2.0
		if box.position.y < -0.03:
			y = maxf(0.0, minf(SILL, wall.height - box.end.y - LEAST_LINTEL))
	var facing := Basis.IDENTITY
	if _faces_other_way:
		facing = Basis(Vector3.UP, PI)
		z = -z
	return Transform3D(facing, Vector3(snappedf(at.x, OPENING_GRID), y + _lift, z))


func _place_opening() -> void:
	if not _is_good or not _target is MapWall:
		return
	var node: Node3D = load(opening.path).instantiate()
	session.begin("Place " + opening.label)
	session.add_node(_target, node, session.preview.piece.global_transform)
	session.commit()


func _wall_under(pointer: MapPointer) -> MapWall:
	var node: Node = pointer.node
	while node and node != building:
		if node is MapWall:
			return node if building.is_ancestor_of(node) else null
		node = node.get_parent()
	return null


# Paint and erase

func _show_target(pointer: MapPointer) -> void:
	_target = session.piece_at(pointer.node)
	if _target and building.is_ancestor_of(_target):
		session.preview.box(session.box_of(_target), _target.global_transform,
			MapPreview.BAD if mode == Mode.ERASE else MapPreview.GOOD)
	else:
		_target = null


func _paint(pointer: MapPointer) -> void:
	if _target is MapWall:
		_paint_walls(_target, _target.to_local(pointer.position).z > 0.0, pointer.shift)
	elif _target is MapSlab:
		var is_top := pointer.normal.y > 0.0
		var slabs: Array[MapSlab] = [_target]
		if pointer.shift:
			slabs = _storey_of(_target).slab_nodes()
		session.begin("Paint floor" if is_top else "Paint ceiling")
		for slab in slabs:
			session.change(slab, &"top" if is_top else &"ceiling", drafter.floor_finish if is_top else drafter.ceiling)
		session.commit()
	elif _target is MapStairs:
		session.begin("Paint stairs")
		session.change(_target, &"finish", stairs_finish)
		session.commit()


## Sides that look into a room get the inside finish, and the others the outside finish.
func _paint_walls(clicked: MapWall, is_front: bool, whole_floor: bool) -> void:
	var on := _storey_of(clicked)
	var indoors := drafter.is_indoors(on, clicked, 1.0 if is_front else -1.0)
	var walls: Array[MapWall] = [clicked]
	if whole_floor:
		walls = on.wall_nodes()
	session.begin("Paint walls" if whole_floor else "Paint wall")
	for wall in walls:
		for front: bool in [true, false]:
			var fits := front == is_front if not whole_floor else (
				drafter.is_indoors(on, wall, 1.0 if front else -1.0) == indoors)
			if fits:
				session.change(wall, &"inside" if front else &"outside", drafter.inside if indoors else drafter.outside)
	session.commit()


func _erase() -> void:
	if _target:
		session.begin("Remove " + _target.name)
		drafter.remove_part(_target)
		session.commit()
		_target = null


func _storey_of(part: Node) -> MapFloor:
	while not part is MapFloor:
		part = part.get_parent()
	return part


# In hand and on the shelf

func refresh_piece() -> void:
	if session.tool == self:
		_pick_up()


func _pick_up() -> void:
	_lift = 0.0
	_faces_other_way = false
	match mode:
		Mode.STAIRS:
			session.preview.hold_node(_new_stairs())
		Mode.OPENING when opening:
			session.preview.hold(load(opening.path))
		_:
			session.preview.drop()


func _show_building_under(pointer: MapPointer) -> void:
	var other := _building_under(pointer)
	if other:
		session.preview.box(session.box_of(other), other.global_transform)


## Saves the building as a scene of its own, with everything it needs to be drawn cheaply from afar.
## Returns the path, or "" when it did not work.
func save_to_library(label: String) -> String:
	if not is_instance_valid(building):
		return ""
	session.show_hidden()
	var path := MapLibrary.OWN_BUILDINGS.path_join(label.to_snake_case() + ".tscn")
	DirAccess.make_dir_recursive_absolute(MapLibrary.OWN_BUILDINGS)
	var copy: MapBuilding = building.duplicate()
	copy.name = label.to_pascal_case()
	copy.level = load("res://optimization/levels/building.tres")
	session.preview.add_child(copy)
	copy.global_transform = Transform3D.IDENTITY

	var far_model := FarModel.new()
	far_model.name = "FarModel"
	copy.add_child(far_model)
	far_model.source = copy
	far_model.bake()
	var mesh_path := path.get_basename() + "_far_mesh.res"
	ResourceSaver.save(far_model.mesh, mesh_path, ResourceSaver.FLAG_COMPRESS)
	far_model.mesh.take_over_path(mesh_path)
	copy.far_model = far_model

	_own_all(copy, copy)
	var scene := PackedScene.new()
	scene.pack(copy)
	var error := ResourceSaver.save(scene, path)
	copy.queue_free()
	_hide_floors_above()
	EditorInterface.get_resource_filesystem().scan()
	return path if error == OK else ""


func _own_all(node: Node, owner: Node) -> void:
	for child in node.get_children():
		child.owner = owner
		if child.scene_file_path.is_empty():
			_own_all(child, owner)
