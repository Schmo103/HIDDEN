@tool
class_name WearUse
extends ItemUse
## Puts a bag on the back.


func problem(_stack: ItemStack, hands: Hands) -> String:
	return "You already wear a bag" if hands.inventory.worn_bag() else ""


func apply(stack: ItemStack, hands: Hands) -> void:
	hands.inventory.move(stack, 1, hands.inventory.back, Vector2i.ZERO, 0)
