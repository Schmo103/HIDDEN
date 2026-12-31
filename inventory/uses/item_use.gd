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
## Heard once it is done.
@export var sound: SoundDef
## Goes on while the button is held down.
@export var work_sound: SoundDef


## Why it cannot be used right now, to show to the player. Empty when it can.
func problem(_stack: ItemStack, _hands: Hands) -> String:
	return ""


func seconds_for(_stack: ItemStack, _hands: Hands) -> float:
	return seconds


func work_sound_for(_stack: ItemStack, _hands: Hands) -> SoundDef:
	return work_sound


@abstract func apply(stack: ItemStack, hands: Hands) -> void
