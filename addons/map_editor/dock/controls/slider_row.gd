@tool
class_name SliderRow
extends HBoxContainer
## A name, a slider and its number in one line.

signal changed(value: float)

@export var label := "Size":
	set(value):
		label = value
		if is_node_ready():
			_name.text = value
@export var smallest := 0.0
@export var largest := 100.0
@export var step := 1.0
@export var suffix := ""
## Gives small values more room on the slider.
@export var is_exponential := false
@export var value := 0.0:
	set(new_value):
		value = new_value
		if is_node_ready():
			_slider.set_value_no_signal(value)
			_number.set_value_no_signal(value)

@onready var _name: Label = $Name
@onready var _slider: HSlider = $Slider
@onready var _number: SpinBox = $Number


func _ready() -> void:
	_name.text = label
	for control: Range in [_slider, _number]:
		control.min_value = smallest
		control.max_value = largest
		control.step = step
		control.value_changed.connect(_change)
	_slider.exp_edit = is_exponential
	_number.suffix = suffix
	value = value


func _change(new_value: float) -> void:
	value = new_value
	changed.emit(new_value)
