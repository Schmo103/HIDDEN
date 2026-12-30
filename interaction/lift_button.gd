@tool
class_name LiftButton
extends Area3D
## A button that lights up while its lift is on the way.

signal pressed

@export var text := "":
	set(value):
		text = value
		if is_node_ready():
			_refresh()
@export var is_lit := false:
	set(value):
		is_lit = value
		if is_node_ready():
			_refresh()
@export var unlit_material: Material
@export var lit_material: Material

@onready var _model: MeshInstance3D = $Model
@onready var _label: Label3D = $Label
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		_interactable.used.connect(func(_by: Node3D) -> void: pressed.emit())


func _refresh() -> void:
	_label.text = text
	_model.material_override = lit_material if is_lit else unlit_material
	if text:
		_interactable.prompt = "Floor %s" % text
