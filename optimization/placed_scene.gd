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
