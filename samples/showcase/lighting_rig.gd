@tool
class_name LightingRig
extends Node3D
## Applies a LightingPreset to the sun, sky, fog and street lamps.
##
## Below the city there is no sun or fog. A place counts as below when it is inside an Area3D on
## physics layer 5, "Underground". Without the sun, its shadows of everything above are not drawn.

const UNDERGROUND_LAYER := 16

@export var preset: LightingPreset:
	set(value):
		preset = value
		if is_node_ready():
			apply()

@onready var sun: DirectionalLight3D = $Sun
@onready var world: WorldEnvironment = $World

var _is_below := false


func _ready() -> void:
	apply()
	set_physics_process(not Engine.is_editor_hint())


func _physics_process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera and _is_underground(camera.global_position) != _is_below:
		_is_below = not _is_below
		apply()


func apply() -> void:
	if preset == null:
		return
	sun.rotation_degrees = preset.sun_rotation
	sun.light_color = preset.sun_colour
	sun.light_energy = preset.sun_energy
	sun.visible = not _is_below

	var environment := world.environment
	environment.sky.sky_material = preset.sky
	environment.ambient_light_color = preset.shadow_colour
	environment.ambient_light_energy = preset.shadow_light
	environment.fog_light_color = preset.fog_colour
	environment.fog_enabled = not _is_below
	environment.fog_density = preset.fog_density
	environment.volumetric_fog_enabled = preset.mist_density > 0.0 and not _is_below
	environment.volumetric_fog_density = preset.mist_density
	environment.tonemap_exposure = preset.exposure

	if not Engine.is_editor_hint():
		Sounds.outdoors = preset.ambience

	for lamp: Light3D in get_tree().get_nodes_in_group("lamps"):
		lamp.visible = preset.lamps_on


func _is_underground(point: Vector3) -> bool:
	var query := PhysicsPointQueryParameters3D.new()
	query.position = point
	query.collision_mask = UNDERGROUND_LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	return not get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()
