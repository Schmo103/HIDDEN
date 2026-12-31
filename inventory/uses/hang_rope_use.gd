@tool
class_name HangRopeUse
extends ItemUse
## Hangs a rope over the edge in front of the feet, to climb down and up again.

## A HangingRope.
@export_file("*.tscn") var rope := ""

const NEAREST := 0.2
const FURTHEST := 1.3
const STEP := 0.1
## Anything lower than this is a step, not an edge.
const LEAST_DEPTH := 1.8


func problem(_stack: ItemStack, hands: Hands) -> String:
	return "Stand at the edge of a drop" if _find_edge(hands).is_empty() else ""


func apply(stack: ItemStack, hands: Hands) -> void:
	var edge := _find_edge(hands)
	var hung: HangingRope = load(rope).instantiate()
	hung.length = edge.depth
	hands.world().add_child(hung)
	hung.global_position = edge.position - hands.user.global_basis.z * HangingRope.CLEARANCE
	hung.global_rotation.y = hands.user.global_rotation.y + PI
	hands.inventory.use_up(stack)


## Feels its way forward for the first point without a floor. Returns where that is and how deep.
func _find_edge(hands: Hands) -> Dictionary:
	var feet := hands.user.global_position
	var forward := -hands.user.global_basis.z
	var reach := NEAREST
	while reach <= FURTHEST:
		var point := feet + forward * reach
		var above := point + Vector3.UP * 0.5
		if not hands.cast(feet + Vector3.UP * 0.5, above).is_empty():
			return {}
		if hands.cast(above, point + Vector3.DOWN * LEAST_DEPTH).is_empty():
			var floor_below := hands.cast(above, point + Vector3.DOWN * HangingRope.LONGEST)
			var depth := HangingRope.LONGEST if floor_below.is_empty() else feet.y - floor_below.position.y as float
			return { position = point, depth = depth }
		reach += STEP
	return {}
