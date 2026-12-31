@tool
class_name LiftButton
extends Area3D
## A button that lights up while its lift is on the way, and glows while someone aims at it.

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
@export var aimed_material: Material
@export var click: SoundDef

var _is_aimed_at := false

@onready var _model: MeshInstance3D = $Model
@onready var _label: Label3D = $Label
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		_interactable.used.connect(_on_used)
		_interactable.aimed_at.connect(_on_aimed_at)


func _refresh() -> void:
	_label.text = text
	if is_lit:
		_model.material_override = lit_material
	else:
		_model.material_override = aimed_material if _is_aimed_at else unlit_material
	if text:
		_interactable.prompt = "Ground floor" if text == "G" else "Floor %s" % text


func _on_used(_by: Node3D) -> void:
	Sounds.play(click, global_position, self)
	pressed.emit()


func _on_aimed_at(is_aimed_at: bool) -> void:
	_is_aimed_at = is_aimed_at
	_refresh()
