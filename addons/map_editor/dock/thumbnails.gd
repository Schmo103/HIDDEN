@tool
class_name Thumbnails
extends SubViewport
## Draws small pictures for the palettes, one at a time so that the editor stays quick. They are kept
## in the editor's cache folder and drawn again when their file changes.

const FOLDER := "map_thumbnails"
const FROM := Vector3(0.65, 0.5, 1.0)
const FRAMES_TO_DRAW := 3

## Files whose picture is not drawn yet, each with everyone who asked for it.
var _waiting: Dictionary[String, Array] = {}
var _items: Dictionary[String, LibraryItem] = {}
var _ready_made: Dictionary[String, Texture2D] = {}
var _is_drawing := false

@onready var _camera: Camera3D = $Camera
@onready var _stage: Node3D = $Stage


## Calls `use` with the picture, now or as soon as it is drawn.
func request(item: LibraryItem, use: Callable) -> void:
	var file := item.file()
	if not _ready_made.has(file) and FileAccess.file_exists(_cache_path(file)):
		_ready_made[file] = ImageTexture.create_from_image(Image.load_from_file(_cache_path(file)))
	if _ready_made.has(file):
		use.call(_ready_made[file])
		return
	_waiting.get_or_add(file, []).append(use)
	_items[file] = item
	if not _is_drawing:
		_draw_waiting()


## Forgets who asked, for a palette that shows something else now.
func forget_waiting() -> void:
	_waiting.clear()


func _draw_waiting() -> void:
	_is_drawing = true
	while not _waiting.is_empty() and is_inside_tree():
		var file: String = _waiting.keys()[0]
		var users := _waiting[file]
		_waiting.erase(file)
		var picture := await _draw(_items[file])
		_ready_made[file] = picture
		for use: Callable in users:
			if use.is_valid():
				use.call(picture)
	_is_drawing = false


func _draw(item: LibraryItem) -> Texture2D:
	var model := item.make_model()
	_stage.add_child(model)
	_look_at(MeshBounds.of(model), item.content is Finish)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in FRAMES_TO_DRAW:
		await RenderingServer.frame_post_draw
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var image := get_texture().get_image()
	model.queue_free()
	var path := _cache_path(item.file())
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	image.save_png(path)
	return ImageTexture.create_from_image(image)


func _look_at(box: AABB, is_flat: bool) -> void:
	var middle := box.get_center()
	var direction := Vector3.BACK if is_flat else FROM.normalized()
	var distance := maxf(box.size.length(), 0.1)
	_camera.look_at_from_position(middle + direction * distance, middle)
	_camera.near = distance * 0.01
	_camera.far = distance * 3.0
	if is_flat:
		_camera.size = box.size.x
		return
	# As close as possible while every corner stays in the picture.
	var reach := 0.0
	for i in 8:
		var corner := _camera.global_transform.affine_inverse() * box.get_endpoint(i)
		reach = maxf(reach, maxf(absf(corner.x), absf(corner.y)))
	_camera.size = reach * 2.1


func _cache_path(file: String) -> String:
	var name_in_cache := "%s-%d.png" % [file.md5_text(), FileAccess.get_modified_time(file)]
	return EditorInterface.get_editor_paths().get_cache_dir().path_join(FOLDER).path_join(name_in_cache)
