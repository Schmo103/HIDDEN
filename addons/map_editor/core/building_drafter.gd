@tool
class_name BuildingDrafter
extends RefCounted
## Changes a MapBuilding: rooms, walls, floors, roof. Every method adds its steps to the open undo
## action of the session, so call it between begin() and commit().
##
## Places are in the space of the building, seen from above: x and z.

const FLOOR_SCENE := preload("res://map/buildings/map_floor.tscn")
const ON_LINE := 0.03
const PARAPET_HEIGHT := 1.0
## How far beside a wall to look for a floor, to know whether that side is indoors.
const LOOK_ASIDE := 0.4

var session: MapSession
var building: MapBuilding

var inside: Finish
var outside: Finish
var floor_finish: Finish
var ceiling: Finish
var wall_thickness := 0.15


func _init(in_session: MapSession) -> void:
	session = in_session


# Storeys

## Starts a building with one empty floor. `place` is in world space.
func start_building(place: Transform3D) -> void:
	building = MapBuilding.new()
	building.name = "Building"
	building.add_child(_new_storey("Ground"))
	session.add_node(session.layer("Buildings"), building, place)


## Adds a floor above another one, over all of its rooms.
func add_storey(below: MapFloor, height: float) -> void:
	var storey := _new_storey("Floor%d" % building.floors().size())
	storey.height = height
	for slab in _slabs_over(below):
		storey.get_node(^"Slabs").add_child(slab, true)
	_insert_above(below, storey)


## Adds a copy of a whole floor right above it, furniture included.
func copy_storey(storey: MapFloor) -> void:
	var copy: MapFloor = storey.duplicate()
	var slabs := copy.get_node(^"Slabs")
	for slab in slabs.find_children("*", "MapSlab", false, false):
		slabs.remove_child(slab)
		slab.free()
	for slab in _slabs_over(storey):
		slabs.add_child(slab, true)
	_insert_above(storey, copy)


## Closes the top with a flat roof and a low wall around it.
func add_roof(below: MapFloor, roof_finish: Finish) -> void:
	var roof := _new_storey("Roof")
	roof.height = PARAPET_HEIGHT
	for cover in _slabs_over(below):
		cover.top = roof_finish
		roof.get_node(^"Slabs").add_child(cover, true)
	for wall in below.wall_nodes():
		if is_indoors(below, wall, 1.0) != is_indoors(below, wall, -1.0):
			var parapet := _new_wall(MapFloor.start_of(wall), MapFloor.end_of(wall), PARAPET_HEIGHT)
			parapet.thickness = wall.thickness
			parapet.inside = wall.outside
			parapet.outside = wall.outside
			roof.get_node(^"Walls").add_child(parapet, true)
	_insert_above(below, roof)


func remove_storey(storey: MapFloor) -> void:
	session.remove_node(storey)
	_arrange_after()


## Changes the height of a floor. Walls that reached the ceiling still do afterwards.
func set_storey_height(storey: MapFloor, height: float) -> void:
	var full := building.wall_height(storey)
	for wall in storey.wall_nodes():
		if is_equal_approx(wall.height, full):
			session.change(wall, &"height", full + height - storey.height)
	session.change(storey, &"height", height)
	_arrange_after()


# Rooms and their parts

## Adds the floor and the walls of a room. Walls that are there already are shared.
func add_room(storey: MapFloor, area: Rect2) -> void:
	add_slab(storey, area)
	var a := area.position
	var b := area.end
	for side: Array in [
			[a, Vector2(b.x, a.y)], [Vector2(b.x, a.y), b], [b, Vector2(a.x, b.y)], [Vector2(a.x, b.y), a]]:
		_draw_wall(storey, side[0], side[1], inside, outside)
	_arrange_after()


## Adds a wall between rooms, with the inside finish on both sides.
func add_wall(storey: MapFloor, from: Vector2, to: Vector2) -> void:
	_draw_wall(storey, from, to, inside, inside)
	_arrange_after()


## Adds floor where there is none yet.
func add_slab(storey: MapFloor, area: Rect2) -> void:
	var taken: Array[Rect2] = []
	for slab in _slabs_of(storey):
		taken.append(slab.area())
	for part in SolidBuilder.cut(area, taken):
		session.add_node(storey.get_node(^"Slabs"), _new_slab(part))
	_arrange_after()


func add_stairs(storey: MapFloor, stairs: MapStairs) -> void:
	session.add_node(storey.get_node(^"Stairs"), stairs)
	_arrange_after()


func add_hole(storey: MapFloor, area: Rect2) -> void:
	var hole := FloorHole.new()
	hole.name = "Hole"
	hole.size = area.size
	hole.position = Vector3(area.get_center().x, 0.0, area.get_center().y)
	session.add_node(storey.get_node(^"Slabs"), hole)
	_arrange_after()


func remove_part(part: Node) -> void:
	session.remove_node(part)
	_arrange_after()


## True when there is a room beside the wall, on its +Z side (1.0) or its -Z side (-1.0).
func is_indoors(storey: MapFloor, wall: MapWall, side: float) -> bool:
	var walls := storey.wall_nodes()
	var point := _beside(wall, side)
	return storey.has_floor_at(point) and _has_walls_around(point, walls)


func _beside(wall: MapWall, side: float) -> Vector2:
	var along := MapFloor.direction_of(wall)
	var middle := (MapFloor.start_of(wall) + MapFloor.end_of(wall)) / 2.0
	return middle + Vector2(-along.y, along.x) * side * LOOK_ASIDE


## New slabs that cover the rooms of a floor, but not its balconies and other open parts.
## Without any room, they cover everything.
func _slabs_over(storey: MapFloor) -> Array[MapSlab]:
	var walls := storey.wall_nodes()
	var slabs: Array[MapSlab] = []
	for slab in storey.slab_nodes():
		# Every wall could divide the slab, so each piece between them is looked at on its own.
		var pieces := _pieces_between(slab.area(), walls)
		var rooms := pieces.filter(func(piece: Rect2) -> bool: return _has_walls_around(piece.get_center(), walls))
		if rooms.size() == pieces.size():
			rooms = [slab.area()]
		for room: Rect2 in rooms:
			slabs.append(_part_of_slab(slab, room))
	if slabs.is_empty():
		for slab in storey.slab_nodes():
			slabs.append(_part_of_slab(slab, slab.area()))
	return slabs


func _part_of_slab(slab: MapSlab, area: Rect2) -> MapSlab:
	var part: MapSlab = slab.duplicate()
	part.position = Vector3(area.position.x, 0.0, area.position.y)
	part.size = area.size
	return part


func _pieces_between(area: Rect2, walls: Array[MapWall]) -> Array[Rect2]:
	var pieces: Array[Rect2] = [area]
	for wall in walls:
		for axis in 2:
			var at := MapFloor.start_of(wall)[axis]
			if absf(MapFloor.end_of(wall)[axis] - at) > ON_LINE:
				continue
			var next: Array[Rect2] = []
			for piece in pieces:
				if at < piece.position[axis] + ON_LINE or at > piece.end[axis] - ON_LINE:
					next.append(piece)
					continue
				var first := piece
				first.size[axis] = at - piece.position[axis]
				var second := piece
				second.position[axis] = at
				second.size[axis] = piece.end[axis] - at
				next.append_array([first, second])
			pieces = next
	return pieces


func _has_walls_around(point: Vector2, walls: Array[MapWall]) -> bool:
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var meets := walls.any(func(wall: MapWall) -> bool:
			return Geometry2D.segment_intersects_segment(
				point, point + way * 1000.0, MapFloor.start_of(wall), MapFloor.end_of(wall)) != null)
		if not meets:
			return false
	return true


## Draws a wall from one point to another, with its inside to the right-hand side of the way.
## Where a wall stands already, only its side towards the new room gets the new finish.
func _draw_wall(storey: MapFloor, from: Vector2, to: Vector2, near_side: Finish, far_side: Finish) -> void:
	var length := from.distance_to(to)
	if length < ON_LINE:
		return
	var along := (to - from) / length
	var taken: Array[Rect2] = []
	for wall in _walls_of(storey):
		var start := MapFloor.start_of(wall) - from
		var end := MapFloor.end_of(wall) - from
		if absf(start.cross(along)) > ON_LINE or absf(end.cross(along)) > ON_LINE:
			continue
		var first := maxf(0.0, minf(start.dot(along), end.dot(along)))
		var last := minf(length, maxf(start.dot(along), end.dot(along)))
		if last - first < ON_LINE:
			continue
		taken.append(Rect2(first, 0.0, last - first, 1.0))
		_finish_part(storey, wall, from + along * first, from + along * last, near_side)
	for part in SolidBuilder.cut(Rect2(0.0, 0.0, length, 1.0), taken):
		var wall := _new_wall(
			from + along * part.position.x, from + along * part.end.x,
			storey.height - MapFloor.SLAB_THICKNESS)
		wall.inside = near_side
		wall.outside = far_side
		session.add_node(storey.get_node(^"Walls"), wall)


## Gives one side of a part of a wall another finish. The wall is split when it goes on further.
func _finish_part(storey: MapFloor, wall: MapWall, from: Vector2, to: Vector2, finish: Finish) -> void:
	var runs_along := MapFloor.direction_of(wall).dot(to - from) > 0.0
	var side := &"inside" if runs_along else &"outside"
	if wall.get(side) == finish:
		return
	var start := MapFloor.start_of(wall)
	var first := start.distance_to(from if runs_along else to)
	var last := start.distance_to(to if runs_along else from)
	var cuts: Array[float] = [0.0]
	for cut: float in [first, last]:
		if cut > ON_LINE and cut < wall.length - ON_LINE and not _is_in_opening(wall, cut):
			cuts.append(cut)
	cuts.append(wall.length)
	if cuts.size() == 2:
		session.change(wall, side, finish)
		return
	session.remove_node(wall)
	for i in cuts.size() - 1:
		var part := _part_of(wall, cuts[i], cuts[i + 1])
		var middle := (cuts[i] + cuts[i + 1]) / 2.0
		if middle > first and middle < last:
			part.set(side, finish)
		session.add_node(storey.get_node(^"Walls"), part)


## A copy of a wall from `first` to `last` metres along it, with the openings that lie there.
func _part_of(wall: MapWall, first: float, last: float) -> MapWall:
	var part: MapWall = wall.duplicate()
	part.length = last - first
	part.position = wall.position + wall.basis.x * first
	for opening in part.openings():
		if opening.position.x < first or opening.position.x > last:
			part.remove_child(opening)
			opening.free()
		else:
			opening.position.x -= first
	return part


func _is_in_opening(wall: MapWall, at: float) -> bool:
	return wall.holes().any(func(hole: Rect2) -> bool: return at > hole.position.x and at < hole.end.x)


func _new_wall(from: Vector2, to: Vector2, height: float) -> MapWall:
	var wall := MapWall.new()
	wall.name = "Wall"
	wall.length = from.distance_to(to)
	wall.height = height
	wall.thickness = wall_thickness
	wall.position = Vector3(from.x, 0.0, from.y)
	wall.rotation.y = -(to - from).angle()
	return wall


func _new_slab(area: Rect2) -> MapSlab:
	var slab := MapSlab.new()
	slab.name = "Slab"
	slab.size = area.size
	slab.top = floor_finish
	slab.ceiling = ceiling
	slab.edge = outside
	slab.position = Vector3(area.position.x, 0.0, area.position.y)
	return slab


func _new_storey(storey_name: String) -> MapFloor:
	var storey: MapFloor = FLOOR_SCENE.instantiate()
	# The floor becomes part of the map, so that everything in it can be edited there.
	storey.scene_file_path = ""
	storey.name = storey_name
	return storey


func _insert_above(below: MapFloor, storey: MapFloor) -> void:
	session.add_node(building, storey)
	session.undo.add_do_method(building, &"move_child", storey, below.get_index() + 1)
	_arrange_after()


func _arrange_after() -> void:
	session.call_after(building, &"queue_arrange")


## Works for a floor that is not in the tree yet as well.
func _walls_of(storey: MapFloor) -> Array[MapWall]:
	return storey.wall_nodes() if storey.is_node_ready() else [] as Array[MapWall]


func _slabs_of(storey: MapFloor) -> Array[MapSlab]:
	return storey.slab_nodes() if storey.is_node_ready() else [] as Array[MapSlab]
