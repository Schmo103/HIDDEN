@tool
@abstract
class_name ItemUse
extends Resource
## What a click does with the active item. Every kind of use is a small script in this folder, and
## an item gets one in its Inspector, under In The Hands > Use.

## Shown next to the item, for example "Eat".
@export var verb := "Use"
## How long the button has to be held down. 0 works at once.
@export_range(0.0, 20.0, 0.1, "suffix:s") var seconds := 0.0


## Why it cannot be used right now, to show to the player. Empty when it can.
func problem(_stack: ItemStack, _hands: Hands) -> String:
	return ""


func seconds_for(_stack: ItemStack, _hands: Hands) -> float:
	return seconds


@abstract func apply(stack: ItemStack, hands: Hands) -> void
