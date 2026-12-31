class_name Breakable
extends ToolTask
## Lets the prop it is a child of be broken down for parts by holding the interact key.
## The parts go into the inventory, and whatever does not fit lands on the floor.

## Name used in the prompt, for example "Pry apart sofa".
@export var label := "furniture"
## What it is made of, and how many of each. A rough tool leaves fewer.
@export var parts: Dictionary[ItemData, int] = {}
## What is kept inside. All of it comes out, whatever the tool.
@export var contents: Dictionary[ItemData, int] = {}
## The node to remove. Leave empty for the body this is a child of.
@export var prop: Node3D

## Stamina that the work takes.
const EFFORT := 12.0


func _ready() -> void:
	prompt = "Break down %s" % label
	if prop == null:
		prop = get_parent()
	used.connect(_on_used)


func _subject() -> String:
	return label


func _describe(way: ToolWay) -> String:
	if way.recovered == 1.0:
		return super(way)
	return "%s   (saves %d%%)" % [super(way), roundi(way.recovered * 100.0)]


func _on_used(by: Node3D) -> void:
	var inventory := Inventory.of(by)
	if inventory == null or prop.is_queued_for_deletion():
		return
	var way := way_for(by)
	var body := Body.of(by)
	if body:
		body.spend_stamina(EFFORT)
	Sounds.play(Surface.of(get_parent()).broken, prop.global_position, get_parent())
	LooseProp.wake_props_on(get_parent())
	prop.queue_free()
	inventory.take_parts(contents, 1.0, prop.global_position)
	inventory.take_parts(parts, way.recovered if way else 1.0, prop.global_position)
