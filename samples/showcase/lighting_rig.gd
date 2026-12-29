@tool
class_name LightingRig
extends Node3D
## Applies a LightingPreset to the sun, sky, fog and street lamps.

@export var preset: LightingPreset:
	set(value):
		preset = value
		if is_node_ready():
			apply()

@onready var sun: DirectionalLight3D = $Sun
@onready var world: WorldEnvironment = $World


func _ready() -> void:
	apply()


func apply() -> void:
	if preset == null:
		return
	sun.rotation_degrees = preset.sun_rotation
	sun.light_color = preset.sun_colour
	sun.light_energy = preset.sun_energy

	var environment := world.environment
	environment.sky.sky_material = preset.sky
	environment.ambient_light_color = preset.shadow_colour
	environment.ambient_light_energy = preset.shadow_light
	environment.fog_light_color = preset.fog_colour
	environment.fog_density = preset.fog_density
	environment.volumetric_fog_enabled = preset.mist_density > 0.0
	environment.volumetric_fog_density = preset.mist_density
	environment.tonemap_exposure = preset.exposure

	for lamp: Light3D in get_tree().get_nodes_in_group("lamps"):
		lamp.visible = preset.lamps_on
