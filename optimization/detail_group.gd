class_name DetailGroup
extends Node3D
## Hides every mesh and light below it once the camera is far enough away.
##
## Only drawing is affected: collision, scripts and interaction keep working on hidden things.
## Nodes added while the game runs join the group by themselves, and removed ones need no cleanup.
## A DetailGroup inside another one looks after its own nodes.

@export var level: DetailLevel

## Optional simple model that stands in for the whole group beyond the view distance.
## When the real thing is damaged, free this node and the group is drawn at any distance.
@export var far_model: GeometryInstance3D

## Lights dim over this last part of the view distance instead of switching off.
const LIGHT_FADE_PART := 0.25


func _ready() -> void:
	if level == null:
		push_warning("%s has no DetailLevel, so it is always drawn." % get_path())
		return
	level.changed.connect(refresh)
	refresh()


## Applies the level to everything in the group again.
func refresh() -> void:
	if is_instance_valid(far_model):
		far_model.visibility_range_begin = level.view_distance
		far_model.visibility_range_begin_margin = level.margin
	_adopt_children(self)


func _adopt_children(parent: Node) -> void:
	if not parent.child_entered_tree.is_connected(_adopt):
		parent.child_entered_tree.connect(_adopt)
	for child in parent.get_children():
		_adopt(child)


func _adopt(node: Node) -> void:
	if node is DetailGroup or node == far_model:
		return
	if node is GeometryInstance3D:
		_apply_to_geometry(node)
	elif node is Light3D:
		_apply_to_light(node)
	_adopt_children(node)


func _apply_to_geometry(geometry: GeometryInstance3D) -> void:
	if is_instance_valid(far_model):
		geometry.visibility_parent = geometry.get_path_to(far_model)
	else:
		geometry.visibility_range_end = level.view_distance
		geometry.visibility_range_end_margin = level.margin
	if not level.casts_shadows:
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _apply_to_light(light: Light3D) -> void:
	if light is DirectionalLight3D:
		return
	light.distance_fade_enabled = true
	light.distance_fade_length = level.view_distance * LIGHT_FADE_PART
	light.distance_fade_begin = level.view_distance - light.distance_fade_length
	light.distance_fade_shadow = light.distance_fade_begin
