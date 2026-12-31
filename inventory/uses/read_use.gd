@tool
class_name ReadUse
extends ItemUse
## Shows text on the screen: a page to read, or a voice on a radio.

@export var title := ""
@export_multiline var text := ""


func apply(_stack: ItemStack, hands: Hands) -> void:
	hands.reader.show_text(title, text)
