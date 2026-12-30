@tool
class_name LiftLanding
extends Node3D
## The doors and call button of a lift on one floor. Line it up with a Lift, at any height, and
## the lift stops there.

signal called(landing: LiftLanding)

const GROUP := &"lift_landings"

## Shown on the buttons, for example "B1". Leave empty to let the lift number it by its height.
@export var floor_name := ""
## The lift will not go here until somebody calls it from this side, which unlocks it for good.
## Use it for secret floors.
@export var locked := false

@onready var doors: SlidingDoor = $Doors
@onready var call_button: LiftButton = $CallButton
@onready var indicator: Label3D = $Indicator


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group(GROUP)
	call_button.pressed.connect(_on_call_button_pressed)


func _on_call_button_pressed() -> void:
	locked = false
	called.emit(self)
