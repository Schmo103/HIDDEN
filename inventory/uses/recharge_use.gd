@tool
class_name RechargeUse
extends ItemUse
## Fresh batteries for the emptiest torch that is carried.

const ALMOST_FULL := 0.95


func problem(_stack: ItemStack, hands: Hands) -> String:
	var torch := _emptiest_torch(hands.inventory)
	if torch == null:
		return "Nothing here takes batteries"
	return "" if torch.charge < ALMOST_FULL else "%s is still full" % torch.item.name


func apply(stack: ItemStack, hands: Hands) -> void:
	_emptiest_torch(hands.inventory).charge = 1.0
	hands.inventory.use_up(stack)


func _emptiest_torch(inventory: Inventory) -> ItemStack:
	var emptiest: ItemStack = null
	for stack in inventory.all_stacks():
		if stack.item.use is LightUse and (emptiest == null or stack.charge < emptiest.charge):
			emptiest = stack
	return emptiest
