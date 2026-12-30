@tool
class_name NewMapDialog
extends ConfirmationDialog
## Asks for a name, a size and a shape, and makes the map.

signal made(path: String)

const SHAPES: PackedStringArray = ["Valley inside mountains", "Rolling hills", "Flat"]

@onready var _name: LineEdit = $Form/Name
@onready var _size: OptionButton = $Form/Size
@onready var _shape: OptionButton = $Form/Shape
@onready var _seed: SpinBox = $Form/Seed
@onready var _problem: Label = $Form/Problem


func _ready() -> void:
	for size in MapFiles.SIZES:
		_size.add_item("%d x %d m" % [size, size])
	_size.select(1)
	for shape in SHAPES:
		_shape.add_item(shape)
	_name.text_changed.connect(func(_text: String) -> void: _check())
	register_text_enter(_name)
	confirmed.connect(_make)


func ask() -> void:
	_name.text = ""
	_check()
	popup_centered()
	_name.grab_focus()


func _check() -> void:
	var problem := MapFiles.problem_with(_name.text)
	_problem.text = problem
	get_ok_button().disabled = not problem.is_empty()


func _make() -> void:
	var shape := MapFiles.shape_of(_shape.selected as MapFiles.Shape, int(_seed.value))
	var path: String = await MapFiles.create(_name.text, MapFiles.SIZES[_size.selected], shape, get_parent())
	if not path.is_empty():
		made.emit(path)
