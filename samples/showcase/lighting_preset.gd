@tool
class_name LightingPreset
extends Resource
## One time of day. Edit day.tres or night.tres in the Inspector to change the mood.

@export var sky: Material
@export var sun_rotation := Vector3(-18.0, 215.0, 0.0)
@export var sun_colour := Color.WHITE
@export var sun_energy := 2.0
@export var shadow_colour := Color(0.5, 0.5, 0.7)
@export var shadow_light := 0.6
@export var fog_colour := Color(0.8, 0.8, 0.9)
@export var fog_density := 0.002
@export var mist_density := 0.0
@export var lamps_on := false
@export var exposure := 1.0
## What the open air sounds like.
@export var ambience: Ambience
