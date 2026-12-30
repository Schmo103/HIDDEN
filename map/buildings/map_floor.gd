@tool
class_name MapFloor
extends Node3D
## One storey of a MapBuilding. It joins its parts: walls meet cleanly at corners, floors open up
## where stairs come through, and stairs reach exactly to the next floor.

const JOIN_DISTANCE := 0.03
const DEFAULT_HEIGHT := 3.5
const SLAB_THICKNESS := 0.2

@export_range(1.0, 20.0, 0.05, "or_greater", "suffix:m") var height := DEFAULT_HEIGHT:
	set(value):
		height = value
		if is_node_ready() and get_parent() is MapBuilding:
			get_parent().arrange()

@onready var walls: Node3D = $Walls
@onready var slabs: Node3D = $Slabs
@onready var stairs: Node3D = $Stairs
## Furniture and everything else that stands in the rooms.
@onready var inside: Node3D = $Inside


## Fits all parts together again. Call it after adding, moving or removing any of them.
## `openings` are the holes that the stairs of the floor below need in this one.
func refresh(openings: Array[Rect2] = []) -> void:
	if not is_node_ready():
		return
	_join_walls()
	_open_slabs(openings)
	for flight in stair_nodes():
		flight.rise = height


func wall_nodes() -> Array[MapWall]:
	var found: Array[MapWall] = []
	found.assign(walls.find_children("*", "MapWall", false, false))
	return found


func slab_nodes() -> Array[MapSlab]:
	var found: Array[MapSlab] = []
	found.assign(slabs.find_children("*", "MapSlab", false, false))
	return found


func stair_nodes() -> Array[MapStairs]:
	var found: Array[MapStairs] = []
	found.assign(stairs.find_children("*", "MapStairs", false, false))
	return found


## The holes this floor's stairs need in the floor above.
func stair_openings() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for flight in stair_nodes():
		found.append(flight.area())
	return found


## True when a point, seen from above, lies on this floor.
func has_floor_at(point: Vector2) -> bool:
	return slab_nodes().any(func(slab: MapSlab) -> bool: return slab.area().has_point(point))


func slab_thickness() -> float:
	var found := slab_nodes()
	return found[0].thickness if not found.is_empty() else SLAB_THICKNESS


static func start_of(wall: MapWall) -> Vector2:
	return Vector2(wall.position.x, wall.position.z)


static func direction_of(wall: MapWall) -> Vector2:
	return Vector2(wall.basis.x.x, wall.basis.x.z).normalized()


static func end_of(wall: MapWall) -> Vector2:
	return start_of(wall) + direction_of(wall) * wall.length


func _join_walls() -> void:
	var all := wall_nodes()
	for wall in all:
		wall.start_reach = _reach(wall, start_of(wall), all)
		wall.end_reach = _reach(wall, end_of(wall), all)


## How far a wall goes on past one of its ends. At a corner, one wall covers the corner and the
## other one stops against it, so that no two faces share the same place.
func _reach(wall: MapWall, corner: Vector2, all: Array[MapWall]) -> float:
	var same_way: Array[MapWall] = [wall]
	var crossing: Array[MapWall] = []
	for other in all:
		if other == wall or not _touches(other, corner):
			continue
		if absf(direction_of(other).dot(direction_of(wall))) > 0.99:
			same_way.append(other)
		else:
			crossing.append(other)
			if not _ends_at(other, corner):
				return -other.thickness / 2.0
	if crossing.is_empty():
		return 0.0
	var half := crossing[0].thickness / 2.0
	if same_way.size() != crossing.size():
		return 0.0 if same_way.size() > crossing.size() else -half
	var goes_first := _first_index(same_way) < _first_index(crossing)
	if not goes_first:
		return -half
	return half if same_way.size() == 1 else 0.0


func _touches(wall: MapWall, point: Vector2) -> bool:
	var closest := Geometry2D.get_closest_point_to_segment(point, start_of(wall), end_of(wall))
	return closest.distance_to(point) < JOIN_DISTANCE


func _ends_at(wall: MapWall, point: Vector2) -> bool:
	return (start_of(wall).distance_to(point) < JOIN_DISTANCE
			or end_of(wall).distance_to(point) < JOIN_DISTANCE)


func _first_index(group: Array[MapWall]) -> int:
	return group.map(func(wall: MapWall) -> int: return wall.get_index()).min()


func _open_slabs(openings: Array[Rect2]) -> void:
	var all := openings.duplicate()
	for hole: FloorHole in slabs.find_children("*", "FloorHole", false, false):
		all.append(hole.area())
	for slab in slab_nodes():
		var own: Array[Rect2] = []
		for opening in all:
			if slab.area().intersects(opening):
				own.append(Rect2(opening.position - slab.area().position, opening.size))
		slab.holes = own
		slab.rims = _rims(slab)


## The floor goes on under the outer half of the walls, except where another slab already lies.
func _rims(slab: MapSlab) -> Array[Rect2]:
	var area := slab.area()
	var wide := area.grow(_wall_thickness() / 2.0)
	var taken: Array[Rect2] = []
	for other in slab_nodes():
		taken.append(other.area())
	var found: Array[Rect2] = []
	for strip in SolidBuilder.cut(wide, taken):
		found.append(Rect2(strip.position - area.position, strip.size))
	return found


func _wall_thickness() -> float:
	var all := wall_nodes()
	return all[0].thickness if not all.is_empty() else 0.15
