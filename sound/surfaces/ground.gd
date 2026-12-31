class_name Ground
extends Resource
## Finds out what somebody is standing on. ground.tres says what the land's textures are made of,
## in the same order as in map/land/surfaces.tres.

const SETTINGS := "res://sound/surfaces/ground.tres"
const SOLID_LAYERS := 0b101
const WATER_LAYER := 32
const ABOVE := 0.3
const BELOW := 0.6

@export var land: Array[Surface] = []
@export var water: Surface


## The Surface below the feet of a character, or null when there is nothing there.
static func below(character: CollisionObject3D) -> Surface:
	var ground: Ground = load(SETTINGS)
	var feet := character.global_position
	var space := character.get_world_3d().direct_space_state
	if ground._is_in_water(space, feet):
		return ground.water
	var query := PhysicsRayQueryParameters3D.create(
		feet + Vector3.UP * ABOVE, feet + Vector3.DOWN * BELOW, SOLID_LAYERS, [character.get_rid()])
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return null
	if hit.collider is Terrain3D:
		return ground._surface_of_land(hit.collider, hit.position)
	return Surface.of(hit.collider)


func _is_in_water(space: PhysicsDirectSpaceState3D, feet: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = feet + Vector3.UP * 0.05
	query.collision_mask = WATER_LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	return not space.intersect_point(query, 1).is_empty()


## The texture that shows the most there.
func _surface_of_land(terrain: Terrain3D, at: Vector3) -> Surface:
	var texture := terrain.data.get_texture_id(at)
	if is_nan(texture.x):
		return Surface.of(null)
	var id := int(texture.x if texture.z < 0.5 else texture.y)
	return land[id] if id < land.size() else Surface.of(null)
