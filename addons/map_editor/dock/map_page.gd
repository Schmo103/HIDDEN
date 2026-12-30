@tool
class_name MapPage
extends VBoxContainer
## The settings of one tool.

var session: MapSession
var thumbnails: Thumbnails


## Makes the tool this page belongs to.
func make_tool() -> MapTool:
	return null


## The page comes into view. Lists are filled here, so new files show up without a restart.
func open() -> void:
	pass


static func items_of(folder: String) -> Array[LibraryItem]:
	var items: Array[LibraryItem] = []
	for resource in MapLibrary.resources(folder):
		items.append(LibraryItem.from_resource(resource))
	return items
