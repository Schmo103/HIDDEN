@tool
class_name MapFiles
extends RefCounted
## Makes new maps. Each map has a folder of its own with its scene, its land and its plants.

const FOLDER := "res://maps"
const TEMPLATE := "res://map/new_map.tscn"
const LAND_FOLDER := "land"
const SIZES: Array[int] = [512, 1024, 2048]

enum Shape { VALLEY, HILLS, FLAT }


static func path_for(label: String) -> String:
	var folder := label.strip_edges().to_snake_case()
	return FOLDER.path_join(folder).path_join(folder + ".tscn")


## Says what is wrong with a name, or "" when it is fine.
static func problem_with(label: String) -> String:
	if label.strip_edges().is_empty():
		return "Give the map a name."
	if not label.strip_edges().is_valid_filename():
		return "A name cannot have : / \\ ? * \" | % < > in it."
	if FileAccess.file_exists(path_for(label)):
		return "There is a map with this name already."
	return ""


## Builds and saves a new map. `helper` is any node in the editor's tree, because the land engine only
## works inside a tree. Returns the path of the map, or "" when it could not be saved.
static func create(label: String, size: int, shape: LandShape, helper: Node) -> String:
	var path := path_for(label)
	var land_folder := path.get_base_dir().path_join(LAND_FOLDER)
	DirAccess.make_dir_recursive_absolute(land_folder)
	var map: GameMap = load(TEMPLATE).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	map.scene_file_path = ""
	map.name = label.to_pascal_case()
	var land: Terrain3D = map.get_node(^"Land")
	land.set_clipmap_target(map)
	# A world of its own, so that the map does not show up in the editor while it is made.
	var workshop := SubViewport.new()
	workshop.own_world_3d = true
	workshop.render_target_update_mode = SubViewport.UPDATE_DISABLED
	workshop.add_child(map)
	helper.add_child(workshop)
	await helper.get_tree().process_frame
	await helper.get_tree().process_frame

	shape.apply_to(land, size)
	var start: Node3D = map.get_node(^"PlayerStart")
	start.position.y = land.data.get_height(start.position) + 0.1
	land.data.save_directory(land_folder)
	land.data_directory = land_folder

	land.set_clipmap_target(null)
	workshop.remove_child(map)
	workshop.queue_free()
	var scene := PackedScene.new()
	scene.pack(map)
	var error := ResourceSaver.save(scene, path)
	map.queue_free()
	EditorInterface.get_resource_filesystem().scan()
	return path if error == OK else ""


static func shape_of(kind: Shape, random_seed: int) -> LandShape:
	var shape := LandShape.new()
	shape.random_seed = random_seed
	match kind:
		Shape.HILLS:
			shape.mountain_height = 0.0
			shape.hill_height = 30.0
			shape.flat_middle = 0.1
		Shape.FLAT:
			shape.mountain_height = 0.0
			shape.hill_height = 0.0
	return shape
