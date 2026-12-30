@tool
class_name DetailGroup
extends Node3D
## Hides every mesh and light below it once the camera is far enough away.
##
## Only drawing is affected: collision, scripts and interaction keep working on hidden things.
## Nodes added while the game runs join the group by themselves, and removed ones need no cleanup.
## A DetailGroup inside another one looks after its own nodes.
##
## In the editor a building placed in another scene is only its far model. Its insides are not even
## loaded, because Godot looks at every node of a scene on many edits, and thousands of them freeze it.
## The game, and the building's own scene, have everything.

@export var level: DetailLevel

## Optional simple model that stands in for the whole group beyond the view distance.
## It shows the group undamaged, so call drop_far_model() when that stops being true.
@export var far_model: FarModel

## Lights dim over this last part of the view distance instead of switching off.
const LIGHT_FADE_PART := 0.25

var _far_model_dropped := false
var _is_only_far_model := false


func _enter_tree() -> void:
	if far_model and PlacedScene.is_piece_of_open_scene(self):
		_keep_only_far_model()


func _ready() -> void:
	if Engine.is_editor_hint() and (_is_only_far_model or not PlacedScene.holds(self)):
		return
	if level == null:
		push_warning("%s has no DetailLevel, so it is always drawn." % get_path())
		return
	level.changed.connect(refresh)
	refresh()


## Applies the level to everything in the group again.
func refresh() -> void:
	if far_model:
		far_model.visibility_range_begin = level.view_distance
		far_model.visibility_range_begin_margin = level.margin
	_adopt_children(self)


## Removes the far model for good. The group itself is then drawn at any distance.
func drop_far_model() -> void:
	if far_model == null:
		return
	var old_model := far_model
	far_model = null
	_far_model_dropped = true
	refresh()
	old_model.queue_free()


## Safe for the open scene: Godot saves a placed scene as a link to its file, never the parts inside.
func _keep_only_far_model() -> void:
	_is_only_far_model = true
	far_model.visibility_range_begin = 0.0
	for part in get_children():
		# What was added to the building in the open scene has another owner, and stays.
		if part != far_model and part.owner == self:
			part.free()


func _adopt_children(parent: Node) -> void:
	if not parent.child_entered_tree.is_connected(_adopt):
		parent.child_entered_tree.connect(_adopt)
	# Walls and roads of the map editor keep the meshes they make as internal children.
	for child in parent.get_children(true):
		_adopt(child)


func _adopt(node: Node) -> void:
	if node is DetailGroup or node is FarModel:
		return
	if node is GeometryInstance3D:
		_apply_to_geometry(node)
	elif node is Light3D:
		_apply_to_light(node)
	_adopt_children(node)


func _apply_to_geometry(geometry: GeometryInstance3D) -> void:
	if far_model:
		geometry.visibility_parent = geometry.get_path_to(far_model)
	elif _far_model_dropped:
		geometry.visibility_parent = NodePath()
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
