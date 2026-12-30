@tool
class_name MapPointer
extends RefCounted
## Where the mouse points in the 3D view, and what lies there.

var from: Vector3
var direction: Vector3
## False when the mouse points at the sky.
var has_hit := false
var position: Vector3
var normal := Vector3.UP
## The mesh that was hit, or null for the land.
var node: Node3D

var ctrl := false
var shift := false


## Where the mouse crosses a level plane, or null when it does not.
func on_level(height: float) -> Variant:
	return Plane(Vector3.UP, height).intersects_ray(from, direction)
