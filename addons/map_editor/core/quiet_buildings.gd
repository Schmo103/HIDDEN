@tool
class_name QuietBuildings
extends EditorNode3DGizmoPlugin
## Keeps the insides of placed scenes free of outlines and icons. A big building has thousands of
## collision shapes, occluders and lamps, and Godot draws lines around each of them, through the walls
## and at any distance. In the sample valley that was more than nine tenths of all drawing.
##
## The scene that is open keeps its outlines, so open a building, or turn on Editable Children, to see them.

## Godot asks every gizmo plugin about each node before it draws the node's outlines.
## This one never draws anything. It uses the question to notice the nodes that should be quiet.
var _waiting: Array[Node3D] = []


func _get_gizmo_name() -> String:
	return "Quiet Buildings"


func _is_selectable_when_hidden() -> bool:
	return false


func _has_gizmo(node: Node3D) -> bool:
	if PlacedScene.holds(node) and not _is_own_piece(node) and not _is_clickable(node):
		if _waiting.is_empty():
			_clear_waiting.call_deferred()
		_waiting.append(node)
	return false


func _clear_waiting() -> void:
	for node in _waiting:
		if is_instance_valid(node):
			node.clear_gizmos()
	_waiting.clear()


## A placed scene can still show the outline of its own root, such as a lamp.
func _is_own_piece(node: Node3D) -> bool:
	return node.owner == EditorInterface.get_edited_scene_root()


## Models have no outline, and Godot needs their gizmo to find what the mouse clicks on.
func _is_clickable(node: Node3D) -> bool:
	return node is GeometryInstance3D
