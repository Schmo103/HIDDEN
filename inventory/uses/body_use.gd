@tool
class_name BodyUse
extends ItemUse
## Eats, drinks or applies the item. What that does is in the item itself, under Survival > Effect.


func problem(stack: ItemStack, hands: Hands) -> String:
	return "" if Body.of(hands.user).can_use(stack.item) else "You do not need that now"


func seconds_for(stack: ItemStack, _hands: Hands) -> float:
	return stack.item.effect.seconds


func work_sound_for(stack: ItemStack, _hands: Hands) -> SoundDef:
	return stack.item.effect.sound


func apply(stack: ItemStack, hands: Hands) -> void:
	Body.of(hands.user).use(stack)
