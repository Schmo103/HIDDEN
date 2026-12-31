class_name SurvivalHud
extends VBoxContainer
## The corner of the screen with the stat bars. In debug mode it says so instead.

@export var body: Body

@onready var _debug_note: Label = $DebugNote
@onready var _plate: Control = $Plate
@onready var _bars: StatBars = $Plate/Bars
@onready var _injuries: Label = $Injuries


func _ready() -> void:
	_bars.body = body
	DebugMode.switched.connect(_refresh.unbind(1))
	DebugMode.enemies_switched.connect(_refresh)
	body.wounds_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var count := body.all_wounds().size()
	_debug_note.visible = DebugMode.is_on
	_debug_note.text = "Debug mode: survival is off   F1 turns it on\nEnemies are %s   F2 turns them %s" % (
		["on", "off"] if DebugMode.enemies_on else ["off", "on"])
	_plate.visible = not DebugMode.is_on
	_injuries.visible = count > 0
	_injuries.text = "%d %s%s   H" % [
		count,
		"injury" if count == 1 else "injuries",
		", bleeding" if body.bleeding() > 0.0 else "",
	]
