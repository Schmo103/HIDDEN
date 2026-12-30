@tool
class_name ModeBar
extends GridContainer
## A block of buttons of which one is pressed.

signal chosen(index: int)

@export var labels: PackedStringArray
@export var tooltips: PackedStringArray
@export var icons: Array[Texture2D] = []

var _group := ButtonGroup.new()


func _ready() -> void:
	for i in labels.size():
		var button := Button.new()
		button.text = labels[i]
		button.toggle_mode = true
		button.button_group = _group
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_text = true
		if i < tooltips.size():
			button.tooltip_text = tooltips[i]
		if i < icons.size():
			button.icon = icons[i]
		button.pressed.connect(func() -> void: chosen.emit(i))
		add_child(button, false, Node.INTERNAL_MODE_FRONT)


## Shows a button as pressed without telling anyone. -1 releases all of them.
func select(index: int) -> void:
	for button: Button in _group.get_buttons():
		button.set_pressed_no_signal(button.get_index(true) == index)
