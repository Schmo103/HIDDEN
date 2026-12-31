class_name ItemModel
extends Node3D
## Only the look of an item, without physics, for in somebody's hand.


## Makes one that hangs from its grip, turned the way the item is held.
static func of(item: ItemData) -> ItemModel:
	var model := ItemModel.new()
	var scene: Node3D = load(item.scene).instantiate()
	var bounds := bounds_of(scene)
	var turn := Basis.from_euler(item.hold_angle * PI / 180.0)
	model.transform = Transform3D(turn, turn * -(bounds.position + bounds.size * item.grip))
	for mesh in _meshes_of(scene):
		var look := MeshInstance3D.new()
		look.mesh = mesh.mesh
		look.transform = mesh.transform
		look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		model.add_child(look)
	scene.free()
	return model


## The box around everything that can be seen of a prop, in its own space.
static func bounds_of(prop: Node3D) -> AABB:
	var bounds := AABB()
	for mesh in _meshes_of(prop):
		var box := mesh.transform * mesh.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	return bounds


static func _meshes_of(prop: Node3D) -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	for child in prop.get_children():
		if child is MeshInstance3D:
			meshes.append(child)
	return meshes
