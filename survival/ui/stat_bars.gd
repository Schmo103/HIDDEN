class_name StatBars
extends VBoxContainer
## The bars for health, food, water and stamina.

@export var show_captions := false

## The Body they show. Whatever screen they are on sets it.
var body: Body:
	set(value):
		body = value
		for bar: StatBar in get_children():
			bar.body = body


func _ready() -> void:
	for bar: StatBar in get_children():
		bar.show_caption(show_captions)
