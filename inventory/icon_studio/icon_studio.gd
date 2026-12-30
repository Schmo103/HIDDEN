@tool
class_name IconStudio
extends Node
## Takes the picture an item has in the inventory. Open icon_studio.tscn, choose an item and press Bake.
## Change the item's Icon Angle to see it from another side.

@export var item: ItemData
@export_tool_button("Bake icon", "Image") var bake_action := bake

@onready var _viewport: SubViewport = $Viewport
@onready var _camera: Camera3D = $Viewport/Camera
@onready var _stand: Node3D = $Viewport/Stand

const PIXELS_PER_CELL := 96


## Saves the picture next to the item, under the same name, and gives it to the item.
func bake() -> void:
	if item == null or item.scene.is_empty():
		push_warning("Choose an item that has a scene first.")
		return
	var path := item.resource_path.get_basename() + ".png"
	(await photograph(item)).save_png(path)
	# Looked up by name, because exported games do not have it.
	var files: Node = Engine.get_singleton("EditorInterface").get_resource_filesystem()
	files.update_file(path)
	files.reimport_files([path])
	item.icon = load(path)
	ResourceSaver.save(item)


## Photographs the item's model, as large as fits in its shape.
func photograph(subject: ItemData) -> Image:
	var model: Node3D = load(subject.scene).instantiate()
	_stand.add_child(model)
	model.transform = Transform3D.IDENTITY
	_stand.basis = _look(subject.icon_angle)
	_frame(model)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 3:
		await RenderingServer.frame_post_draw
	var photo := _viewport.get_texture().get_image()
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	model.free()
	return _fit(photo, subject.size() * PIXELS_PER_CELL)


func _look(angle: Vector3) -> Basis:
	var radians := angle * PI / 180.0
	return Basis(Vector3.BACK, radians.z) * Basis(Vector3.RIGHT, radians.x) * Basis(Vector3.UP, radians.y)


## Points the camera at the middle of the model and takes all of it in.
func _frame(model: Node3D) -> void:
	var bounds := AABB()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.global_transform * mesh.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	_camera.size = bounds.size.length()
	_camera.position = bounds.get_center() + Vector3.BACK * 5.0


## Cuts off the empty edges and centres the rest in a picture of the wanted size.
func _fit(photo: Image, wanted: Vector2i) -> Image:
	photo.convert(Image.FORMAT_RGBA8)
	var subject := photo.get_region(photo.get_used_rect())
	var scale := minf(float(wanted.x) / subject.get_width(), float(wanted.y) / subject.get_height())
	var scaled := Vector2i((Vector2(subject.get_size()) * scale).round()).clamp(Vector2i.ONE, wanted)
	subject.resize(scaled.x, scaled.y, Image.INTERPOLATE_LANCZOS)
	var picture := Image.create_empty(wanted.x, wanted.y, false, Image.FORMAT_RGBA8)
	picture.blit_rect(subject, Rect2i(Vector2i.ZERO, scaled), (wanted - scaled) / 2)
	return picture
