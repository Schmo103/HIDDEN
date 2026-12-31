class_name WoundRow
extends VBoxContainer
## One injury on the health screen, with a button for each thing that can still be done about it.

signal care_chosen(wound: Wound, care: WoundKind.Care)

@export var button_scene: PackedScene

var wound: Wound

@onready var _name: Label = %WoundName
@onready var _state: Label = %State
@onready var _buttons: Container = %Buttons


func _process(_delta: float) -> void:
	_state.text = _describe_state()


## Fills the row. `tools` holds the carried stack to use for each kind of care, or null.
func show_wound(shown: Wound, part: BodyPart, tools: Dictionary[int, ItemStack]) -> void:
	wound = shown
	_name.text = "%s   %s" % [part.label, wound.kind.name.to_lower()]
	_state.text = _describe_state()
	for care in tools:
		if wound.is_missing(care):
			_add_button(care, tools[care])
	_buttons.visible = _buttons.get_child_count() > 0


func _add_button(care: int, stack: ItemStack) -> void:
	var button: Button = button_scene.instantiate()
	button.text = WoundKind.CARE_NAMES[care]
	button.disabled = stack == null
	if stack:
		button.icon = stack.item.icon
		button.tooltip_text = "Uses %s" % stack.item.name.to_lower()
	else:
		button.tooltip_text = "You carry nothing for this"
	button.pressed.connect(func() -> void: care_chosen.emit(wound, care))
	_buttons.add_child(button)


func _describe_state() -> String:
	var states := PackedStringArray()
	if wound.bleeding() > 0.0:
		states.append("bleeding")
	if wound.is_infected:
		states.append("infected")
	if wound.missing_care() == 0:
		states.append("healing, %d%% left" % ceili(wound.severity * 100.0))
	elif states.is_empty():
		states.append("needs care")
	var text := ", ".join(states)
	return text.left(1).to_upper() + text.substr(1)
