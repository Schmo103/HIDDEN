class_name Collectable
extends Interactable
## Lets the loose prop it is a child of be picked up and put in an Inventory.

@export var item: ItemData
@export_range(1, 200) var count := 1

## What lies here. Differs from item and count when a player dropped it.
var stack: ItemStack


## Puts a stack in the world as a loose prop that falls to the floor.
static func spawn(new_stack: ItemStack, parent: Node, at: Vector3) -> LooseProp:
	var prop: LooseProp = load(new_stack.item.scene).instantiate()
	(Interactable.of(prop) as Collectable).stack = new_stack
	prop.position = parent.global_transform.affine_inverse() * at if parent is Node3D else at
	prop.rotation.y = randf() * TAU
	parent.add_child(prop, true)
	prop.wake()
	return prop


func _ready() -> void:
	if stack == null:
		stack = ItemStack.new(item, count)
	used.connect(_on_used)
	_update_prompt()


func _on_used(by: Node3D) -> void:
	var inventory := Inventory.of(by)
	if inventory == null:
		return
	stack.count -= inventory.take(stack)
	if stack.count > 0:
		_update_prompt()
		return
	LooseProp.wake_props_on(get_parent())
	get_parent().queue_free()


func _update_prompt() -> void:
	prompt = "Take %s" % stack.item.name
	if stack.count > 1:
		prompt += " x%d" % stack.count
