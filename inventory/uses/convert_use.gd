@tool
class_name ConvertUse
extends ItemUse
## Turns the item into something else, such as a telephone into electronics or cloth into bandages.

## How many of the item it takes.
@export_range(1, 50) var amount := 1
@export var gives: Dictionary[ItemData, int] = {}
## The tool for it, which may be in a bag. Leave empty when bare hands will do.
@export var job: ToolJob


func problem(stack: ItemStack, hands: Hands) -> String:
	if stack.count < amount:
		return "This takes %d %s" % [amount, stack.item.name.to_lower()]
	if job and job.way_with_anything_carried(hands.inventory) == null:
		return "This takes %s" % job.needed()
	return ""


func seconds_for(_stack: ItemStack, hands: Hands) -> float:
	return seconds * job.way_with_anything_carried(hands.inventory).time if job else seconds


func work_sound_for(_stack: ItemStack, hands: Hands) -> SoundDef:
	return hands.inventory.work_sound(job.way_with_anything_carried(hands.inventory)) if job else work_sound


func apply(stack: ItemStack, hands: Hands) -> void:
	var share := job.way_with_anything_carried(hands.inventory).recovered if job else 1.0
	for i in amount:
		hands.inventory.use_up(stack)
	hands.inventory.take_parts(gives, share, hands.feet_ahead())
