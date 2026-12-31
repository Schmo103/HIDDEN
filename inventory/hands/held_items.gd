class_name HeldItems
extends Node3D
## Shows what is in the hands, in front of the camera. It is small and close by, which looks the
## same as full size at arm's length but does not poke through walls.

@export var inventory: Inventory
@export var hold_bar: HoldBar
## Shines while a torch in one of the hands is on.
@export var torch: Light3D

## How far an item dips when it is taken out or put away.
const DIP := 0.35
const DIP_SPEED := 6.0
const WORK_SWAY := 0.035
const WORK_PACE := 14.0

@onready var _left: Marker3D = $Left
@onready var _right: Marker3D = $Right
@onready var _both: Marker3D = $Both
@onready var _rest: Dictionary[Marker3D, Vector3] = {
	_left: _left.position, _right: _right.position, _both: _both.position,
}

var _shown: Dictionary[Marker3D, ItemData] = {}
var _time := 0.0


func _ready() -> void:
	inventory.changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	_time += delta
	for marker in _rest:
		var goal := _rest[marker]
		if hold_bar.is_busy():
			goal.z -= (0.5 + 0.5 * sin(_time * WORK_PACE)) * WORK_SWAY
		marker.position = marker.position.lerp(goal, 1.0 - exp(-DIP_SPEED * delta))


func _refresh() -> void:
	var left := inventory.left_hand.held()
	var right := inventory.right_hand.held()
	var is_for_both := left != null and left == right
	_show_in(_both, left if is_for_both else null)
	_show_in(_left, null if is_for_both else left)
	_show_in(_right, null if is_for_both else right)
	torch.visible = inventory.held().any(func(stack: ItemStack) -> bool: return stack.is_on)


func _show_in(marker: Marker3D, stack: ItemStack) -> void:
	var item := stack.item if stack else null
	if item == _shown.get(marker):
		return
	_shown[marker] = item
	for model in marker.get_children():
		model.queue_free()
	if item:
		marker.add_child(ItemModel.of(item))
		marker.position = _rest[marker] + Vector3.DOWN * DIP
