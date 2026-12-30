class_name DetailLevel
extends Resource
## How far away one kind of thing stays visible. Shared by every DetailGroup that uses it,
## so changing furniture.tres changes all the furniture in the game.

## Nothing in the group is drawn beyond this distance from the camera.
@export_range(1.0, 1000.0, 1.0, "or_greater", "suffix:m") var view_distance := 60.0:
	set(value):
		view_distance = value
		emit_changed()

## Extra distance before something hides again, so it never flickers at the edge.
@export_range(0.0, 20.0, 0.5, "or_greater", "suffix:m") var margin := 3.0:
	set(value):
		margin = value
		emit_changed()

## Turn off for clutter too small for its shadow to be missed.
@export var casts_shadows := true:
	set(value):
		casts_shadows = value
		emit_changed()
