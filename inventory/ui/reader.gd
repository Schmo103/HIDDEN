class_name Reader
extends Control
## Shows a page of text until the player clicks or presses a key.

@onready var _title: Label = %Title
@onready var _text: Label = %Text


func _ready() -> void:
	hide()


func show_text(title: String, text: String) -> void:
	_title.text = title
	_text.text = text
	show()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	for action: StringName in [&"use_item", &"interact", &"ui_cancel"]:
		if event.is_action_pressed(action):
			hide()
			get_viewport().set_input_as_handled()
			return
