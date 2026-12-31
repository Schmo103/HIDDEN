class_name DeathScreen
extends Control
## Covers the view when the player dies. For now they can start again right away.

@export var body: Body

@onready var _again: Button = %Again


func _ready() -> void:
	hide()
	body.died.connect(_on_died)
	body.revived.connect(_on_revived)
	_again.pressed.connect(body.restore)


func _on_died() -> void:
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_revived() -> void:
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
