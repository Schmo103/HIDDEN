extends VBoxContainer
## The two hands at the bottom of the screen, and what the keys do with the active item.

@export var inventory: Inventory

@onready var _left: HandPanel = $Slots/Left
@onready var _right: HandPanel = $Slots/Right
@onready var _name: Label = $Name
@onready var _keys: Label = $Keys


func _ready() -> void:
	inventory.changed.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	_left.show_charge()
	_right.show_charge()


func _refresh() -> void:
	var active := inventory.active_item()
	_left.show_hand(inventory.left_hand, inventory.active_hand)
	_right.show_hand(inventory.right_hand, inventory.active_hand)
	_name.text = active.item.name if active else ""
	_keys.text = _describe_keys(active) if active else ""


func _describe_keys(stack: ItemStack) -> String:
	var keys := "Right click  Throw     Q  Put down     G  Put away"
	if stack.item.use:
		keys = "Click  %s     %s" % [stack.item.use.verb, keys]
	return keys
