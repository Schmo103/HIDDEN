class_name AlienTerritory
extends NavigationRegion3D
## Where aliens can walk. When the game starts it looks at the land and everything solid inside its
## box, and works out all the ways through. It does so in the background, so there is nothing to bake
## by hand after changing a map.
##
## The box stops just below the ground, which keeps aliens out of sewers and bunkers for now.

signal mapped

## Middle of the box, as x and z on the map. The node itself stays where the map starts.
@export var centre := Vector2.ZERO
@export var size := Vector2(170.0, 170.0)
@export_range(-60.0, 0.0, 0.5, "suffix:m") var lowest := -1.5
@export_range(0.0, 200.0, 0.5, "suffix:m") var highest := 60.0

@export_group("Alien")
## How far it keeps from walls. Has to fit through a door.
@export var alien_radius := 0.2
## The least room above the ground, when it stoops.
@export var alien_height := 1.8
@export var highest_step := 0.4
@export_range(0.0, 60.0, 1.0, "degrees") var steepest_slope := 45.0

## How finely it looks. The kerbs, stairs and doors of the city have been tested with this. With a
## finer height it loses the pavement.
const CELL_SIZE := 0.2
## Keeps the edges of narrow ways apart when Godot joins them.
const MERGE_SCALE := 0.5
const SOLID_LAYER := 1


func _ready() -> void:
	NavigationServer3D.map_set_cell_size(get_navigation_map(), CELL_SIZE)
	NavigationServer3D.map_set_cell_height(get_navigation_map(), CELL_SIZE)
	NavigationServer3D.map_set_merge_rasterizer_cell_scale(get_navigation_map(), MERGE_SCALE)
	# Buildings and maps put some of their parts together in their own _ready().
	await get_tree().physics_frame
	explore()


## Works out the ways again, for example after a wall came down.
func explore() -> void:
	var ways := _new_navigation_mesh()
	var solids := NavigationMeshSourceGeometryData3D.new()
	_gather_solids(ways, solids)
	NavigationServer3D.bake_from_source_geometry_data_async(ways, solids, _on_explored.bind(ways))


func is_mapped() -> bool:
	return navigation_mesh != null


func _new_navigation_mesh() -> NavigationMesh:
	var ways := NavigationMesh.new()
	ways.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	ways.geometry_collision_mask = SOLID_LAYER
	ways.cell_size = CELL_SIZE
	ways.cell_height = CELL_SIZE
	ways.agent_radius = alien_radius
	ways.agent_height = alien_height
	ways.agent_max_climb = highest_step
	ways.agent_max_slope = steepest_slope
	var corner := Vector3(centre.x - size.x / 2.0, lowest, centre.y - size.y / 2.0)
	ways.filter_baking_aabb = AABB(corner, Vector3(size.x, highest - lowest, size.y))
	return ways


func _gather_solids(ways: NavigationMesh, solids: NavigationMeshSourceGeometryData3D) -> void:
	var doors := _doors_to_burst_through()
	var layers := doors.map(func(door: PhysicsBody3D) -> int: return door.collision_layer)
	for door in doors:
		door.collision_layer = 0
	NavigationServer3D.parse_source_geometry_data(ways, solids, get_parent())
	for i in doors.size():
		doors[i].collision_layer = layers[i]

	# The land is not made of nodes, so it has to be added by hand.
	for land: Terrain3D in get_parent().find_children("*", "Terrain3D"):
		solids.add_faces(land.generate_nav_mesh_source_geometry(ways.filter_baking_aabb, false), Transform3D.IDENTITY)


func _doors_to_burst_through() -> Array[PhysicsBody3D]:
	var doors: Array[PhysicsBody3D] = []
	for openable: Openable in get_parent().find_children("*", "Openable", true, false):
		if openable.aliens_can_open and not openable.locked:
			doors.append_array(openable.panels())
	return doors


func _on_explored(ways: NavigationMesh) -> void:
	navigation_mesh = ways
	mapped.emit()
