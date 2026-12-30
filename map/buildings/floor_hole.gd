@tool
class_name FloorHole
extends Marker3D
## Cuts a rectangle out of the floor it lies on, for a lift shaft, a hatch or a broken floor.

@export var size := Vector2(2.0, 2.0):
	set(value):
		size = value
		gizmo_extents = minf(size.x, size.y) / 2.0
		changed.emit()

signal changed


## The hole seen from above, in the space of the floor.
func area() -> Rect2:
	return Rect2(position.x - size.x / 2.0, position.z - size.y / 2.0, size.x, size.y)
