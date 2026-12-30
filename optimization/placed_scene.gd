@tool
class_name PlacedScene
extends RefCounted
## Tells the editor apart from the scene being edited and the finished scenes placed in it.
##
## What a script changes inside a placed scene is never saved, so distance hiding and shadows can work
## there while editing. The scene that is open has to stay exactly as it was made.


## True when the inside of this node comes from a scene placed in another scene.
static func holds(node: Node) -> bool:
	# Parts that a script builds have no owner. They belong to whatever holds them.
	while node.owner == null and node.scene_file_path.is_empty() and node.get_parent():
		node = node.get_parent()
	var scene := node if not node.scene_file_path.is_empty() else node.owner
	# With Editable Children on, changes inside a placed scene are saved after all.
	return scene != null and scene.owner != null and not scene.owner.is_editable_instance(scene)


## True in the editor for the root of a scene that is placed somewhere in the scene being edited.
## Never true for the scene that is open itself, whatever order the editor loads things in.
static func is_piece_of_open_scene(piece: Node) -> bool:
	if not Engine.is_editor_hint() or piece.scene_file_path.is_empty():
		return false
	var open_scene := piece.get_tree().edited_scene_root
	return (open_scene != null and open_scene.is_ancestor_of(piece)
		and not open_scene.is_editable_instance(piece))
