@tool
class_name MapBuilding
extends DetailGroup
## A building made of MapFloor nodes, stacked in the order they have in the scene tree.
## Draw it with the Build tool of the map editor, or change its parts in the Inspector.
##
## Set Level and Far Model like on any other building once it is finished. "Save to library" does it.


func _ready() -> void:
	arrange()
	if not Engine.is_editor_hint() and level:
		super()


func floors() -> Array[MapFloor]:
	var found: Array[MapFloor] = []
	found.assign(find_children("*", "MapFloor", false, false))
	return found


## Stacks the floors and fits their parts together.
func arrange() -> void:
	var y := 0.0
	var openings: Array[Rect2] = []
	for storey in floors():
		storey.position = Vector3(0.0, y, 0.0)
		storey.refresh(openings)
		openings = storey.stair_openings() if storey.is_node_ready() else openings
		y += storey.height


## Arranges at the end of the frame, after everything else has been added or removed.
func queue_arrange() -> void:
	arrange.call_deferred()


## The height of a floor's walls: up to the underside of the floor above it.
func wall_height(storey: MapFloor) -> float:
	return storey.height - storey.slab_thickness()
