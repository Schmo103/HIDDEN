@tool
class_name SprayUse
extends ItemUse
## Blows something out in front, such as the fog of a fire extinguisher.

## What comes out. It has to remove itself.
@export var cloud: PackedScene
@export_range(0.1, 5.0, 0.1, "suffix:m") var distance := 1.6
@export_range(1, 100) var portions := 10


func apply(stack: ItemStack, hands: Hands) -> void:
	var puff: Node3D = cloud.instantiate()
	hands.world().add_child(puff)
	puff.global_position = hands.point_ahead(distance)
	hands.inventory.use_up(stack, 1.0 / portions)
