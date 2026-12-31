@tool
class_name LightUse
extends ItemUse
## Switches a light in the hand on and off. It uses up the battery.

@export_range(1.0, 600.0, 1.0, "suffix:min") var battery_minutes := 40.0


func problem(stack: ItemStack, _hands: Hands) -> String:
	return "" if stack.charge > ItemStack.EMPTY else "The batteries are empty"


func apply(stack: ItemStack, hands: Hands) -> void:
	stack.is_on = not stack.is_on
	hands.inventory.changed.emit()


## Called all the time while it is on and in a hand.
func burn(stack: ItemStack, delta: float, hands: Hands) -> void:
	stack.charge = maxf(stack.charge - delta / (battery_minutes * 60.0), 0.0)
	if stack.charge < ItemStack.EMPTY:
		stack.is_on = false
		hands.inventory.changed.emit()
