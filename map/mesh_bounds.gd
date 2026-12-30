class_name MeshBounds
extends RefCounted
## Measures scenes, so nothing about their size has to be written down anywhere.


## The box around every visible mesh below a node, in the space of that node.
static func of(root: Node3D) -> AABB:
	var boxes: Array[AABB] = []
	_collect(root, Transform3D.IDENTITY, boxes)
	if boxes.is_empty():
		return AABB()
	var bounds := boxes[0]
	for box in boxes:
		bounds = bounds.merge(box)
	return bounds


static func _collect(node: Node, to_root: Transform3D, boxes: Array[AABB]) -> void:
	if node is VisualInstance3D and (node is MeshInstance3D or node is MultiMeshInstance3D):
		var box: AABB = node.get_aabb()
		if box.size != Vector3.ZERO:
			boxes.append(to_root * box)
	for child in node.get_children(true):
		var child_to_root := to_root
		if child is Node3D:
			if not child.visible:
				continue
			child_to_root = to_root * child.transform
		_collect(child, child_to_root, boxes)
