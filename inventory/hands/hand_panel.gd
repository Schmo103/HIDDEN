class_name HandPanel
extends PanelContainer
## One hand on the screen: a picture of what it holds, how many and how full.

@onready var _picture: TextureRect = $Picture
@onready var _count: Label = $Count
@onready var _charge: ProgressBar = $Charge

var _stack: ItemStack


func show_hand(hand: HandSlot, active_hand: HandSlot) -> void:
	_stack = hand.held()
	var is_active := hand == active_hand or (_stack != null and _stack == active_hand.held())
	theme_type_variation = &"ActiveHand" if is_active else &"Hand"
	# An item for both hands is dimmed in the hand that only helps.
	_picture.modulate.a = 1.0 if _stack in hand.stacks else 0.35
	_picture.texture = _stack.item.icon if _stack else null
	_count.text = str(_stack.count) if _stack and _stack.count > 1 else ""
	show_charge()


func show_charge() -> void:
	_charge.visible = _stack != null and _stack.charge < 1.0
	if _charge.visible:
		_charge.value = _stack.charge
