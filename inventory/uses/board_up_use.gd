@tool
class_name BoardUpUse
extends ItemUse
## Nails boards across a shut door, so that only somebody with the right tool gets through.

## The boards, with a Fastening in them.
@export_file("*.tscn") var boards := ""
@export_range(1, 20) var amount := 2
@export var nails: ItemData
@export_range(1, 50) var nail_count := 8


func problem(stack: ItemStack, hands: Hands) -> String:
	var door := _door_ahead(hands)
	if door == null:
		return "Look at a door to board it up"
	if door.is_open():
		return "Shut the door first"
	if door.locked:
		return "It cannot be opened as it is"
	if stack.count < amount:
		return "This takes %d %s" % [amount, stack.item.name.to_lower()]
	if hands.inventory.count_of(nails) < nail_count:
		return "This takes %d %s" % [nail_count, nails.name.to_lower()]
	if not hands.inventory.has_tool(Tool.Kind.HAMMER):
		return "This takes a hammer"
	return ""


func apply(stack: ItemStack, hands: Hands) -> void:
	var door := _door_ahead(hands)
	var leaf: Node3D = hands.interactor.get_collider()
	var placed: Node3D = load(boards).instantiate()
	var fastening: Fastening = placed.get_node("Fastening")
	fastening.cover = door
	leaf.add_child(placed)
	placed.global_transform = _against(door, hands)
	# On the leaf itself, above its own Interactable, so that it is what people find there.
	fastening.reparent(leaf)
	leaf.move_child(fastening, 0)
	for i in amount:
		hands.inventory.use_up(stack)
	hands.inventory.spend(nails, nail_count)


func _door_ahead(hands: Hands) -> Door:
	var leaf := hands.interactor.get_collider() as Node
	return leaf.get_parent() as Door if leaf else null


## On the side of the door where the carpenter stands.
func _against(door: Door, hands: Hands) -> Transform3D:
	if door.to_local(hands.view.global_position).z >= 0.0:
		return door.global_transform
	return door.global_transform.rotated_local(Vector3.UP, PI)
