@tool
class_name MapLibrary
extends RefCounted
## Everything that can be placed, found by looking through folders. A new scene in one of them shows
## up by itself.

const KITS_FOLDER := "res://addons/map_editor/kits"
const WALL_FINISHES := "res://map/buildings/finishes/walls"
const FLOOR_FINISHES := "res://map/buildings/finishes/floors"
const ROAD_STYLES := "res://map/roads/styles"
const PLANT_KINDS := "res://map/plants/kinds"
const OPENING_FOLDERS: Array[String] = [
	"res://samples/city/kit/doors", "res://samples/city/kit/windows", "res://samples/city/vents"]
## Buildings drawn with the Build tool are saved here.
const OWN_BUILDINGS := "res://map/buildings/library"

const SCENE_FOLDERS: Array[String] = [OWN_BUILDINGS, "res://samples"]
const LEFT_OUT: Array[String] = ["showcase", "player", "materials", "sewer", "bunker", "vents", "meshes"]
## Halves of other scenes.
const LEFT_OUT_NAMES: Array[String] = ["door_leaf", "tower_far"]
const BUILDINGS := "Buildings"


static func scenes() -> Array[LibraryItem]:
	var items: Array[LibraryItem] = []
	for folder in SCENE_FOLDERS:
		if DirAccess.dir_exists_absolute(folder):
			_scan(folder, items)
	items.sort_custom(func(a: LibraryItem, b: LibraryItem) -> bool:
		if a.category == b.category:
			return a.label.naturalnocasecmp_to(b.label) < 0
		if BUILDINGS in [a.category, b.category]:
			return a.category == BUILDINGS
		return a.category < b.category)
	return items


## Doors, windows and vent ports for the walls of custom buildings.
static func openings() -> Array[LibraryItem]:
	var items: Array[LibraryItem] = []
	for folder in OPENING_FOLDERS:
		for file in DirAccess.get_files_at(folder):
			var is_vent_part := folder.ends_with("vents") and not file.begins_with("vent_port")
			if file.ends_with(".tscn") and not _is_left_out(file) and not is_vent_part:
				items.append(_item(folder.path_join(file)))
	return items


static func pieces(kit: PieceKit) -> Array[LibraryItem]:
	var items: Array[LibraryItem] = []
	for file in DirAccess.get_files_at(kit.folder):
		if file.ends_with(".tscn"):
			var item := _item(kit.folder.path_join(file))
			# Every piece starts with the name of its kit, which the panel shows already.
			item.label = item.label.trim_prefix(kit.label.trim_suffix("s") + " ")
			items.append(item)
	return items


## All resources of a folder, such as finishes, plant kinds and road styles.
static func resources(folder: String) -> Array[Resource]:
	var found: Array[Resource] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".tres"):
			found.append(load(folder.path_join(file)))
	return found


static func _scan(folder: String, items: Array[LibraryItem]) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".tscn") and not _is_left_out(file):
			items.append(_item(folder.path_join(file)))
	for inner in DirAccess.get_directories_at(folder):
		if inner not in LEFT_OUT:
			_scan(folder.path_join(inner), items)


static func _item(path: String) -> LibraryItem:
	var item := LibraryItem.new()
	item.path = path
	item.label = path.get_file().get_basename().capitalize()
	var folder := path.get_base_dir()
	# A folder made for one scene and its parts counts as part of the folder above.
	if FileAccess.file_exists(folder.path_join(folder.get_file() + ".tscn")):
		folder = folder.get_base_dir()
	var folder_name := folder.get_file()
	item.is_building = folder == OWN_BUILDINGS or folder_name in ["city", "routes"]
	item.category = BUILDINGS if folder == OWN_BUILDINGS or folder_name == "city" else folder_name.capitalize()
	return item


static func _is_left_out(file: String) -> bool:
	return LEFT_OUT_NAMES.any(func(part: String) -> bool: return file.begins_with(part))
