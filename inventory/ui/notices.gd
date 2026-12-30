class_name Notices
extends VBoxContainer
## Short messages about what was picked up, or why it was not. They fade out by themselves.

@export var inventory: Inventory
@export_range(0.5, 10.0, 0.1, "suffix:s") var seconds_shown := 2.5
@export_range(1, 12) var most_at_once := 6

const FADE_SECONDS := 0.5


func _ready() -> void:
	inventory.taken.connect(_on_taken)
	inventory.refused.connect(add)


func add(text: String) -> void:
	if get_child_count() >= most_at_once:
		get_child(0).free()
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(label)
	var tween := label.create_tween()
	tween.tween_interval(seconds_shown)
	tween.tween_property(label, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(label.queue_free)


func _on_taken(item: ItemData, count: int) -> void:
	add("+%d   %s" % [count, item.name])
