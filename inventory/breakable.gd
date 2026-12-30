class_name Breakable
extends Interactable
## Lets the prop it is a child of be broken down for parts by holding the interact key.
## The parts go into the inventory, and whatever does not fit lands on the floor.

## Name used in the prompt, for example "Break down sofa".
@export var label := "furniture"
## What it is made of, and how many of each.
@export var parts: Dictionary[ItemData, int] = {}
## The node to remove. Leave empty for the body this is a child of.
@export var prop: Node3D

const SPILL_HEIGHT := 0.4
const SPILL_RADIUS := 0.25


func _ready() -> void:
	prompt = "Break down %s" % label
	if prop == null:
		prop = get_parent()
	used.connect(_on_used)


func _on_used(by: Node3D) -> void:
	var inventory := Inventory.of(by)
	if inventory == null or prop.is_queued_for_deletion():
		return
	LooseProp.wake_props_on(get_parent())
	prop.queue_free()
	for item in parts:
		var stack := ItemStack.new(item, parts[item])
		stack.count -= inventory.take(stack)
		if stack.count > 0:
			_spill(stack)


func _spill(stack: ItemStack) -> void:
	var offset := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * SPILL_RADIUS
	Collectable.spawn(stack, prop.get_parent(), prop.global_position + offset + Vector3.UP * SPILL_HEIGHT)
