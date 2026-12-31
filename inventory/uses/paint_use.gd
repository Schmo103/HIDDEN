@tool
class_name PaintUse
extends ItemUse
## Leaves a mark on a wall or floor for the others to find.

## A scene whose +Y side points away from the surface, such as a Decal.
@export var mark: PackedScene
@export_range(1, 100) var portions := 20


func problem(_stack: ItemStack, hands: Hands) -> String:
	return "Look at a wall or floor nearby" if hands.surface_ahead().is_empty() else ""


func apply(stack: ItemStack, hands: Hands) -> void:
	var surface := hands.surface_ahead()
	var painted: Node3D = mark.instantiate()
	hands.world().add_child(painted)
	painted.global_position = surface.position
	painted.global_basis = _upright_on(surface.normal, hands.view.global_basis)
	hands.inventory.use_up(stack, 1.0 / portions)


## Lies flat on the surface with its top pointing up, as seen by the painter.
func _upright_on(normal: Vector3, seen: Basis) -> Basis:
	var right := seen.x.slide(normal).normalized()
	return Basis(right, normal, right.cross(normal))
