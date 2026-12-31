class_name StatBar
extends HBoxContainer
## One bar that follows a number of a Body from 0 to 100, such as its water. Belongs in StatBars.

## Name of the variable in Body.
@export_enum("health", "food", "water", "stamina") var stat := "health"
@export var icon: Texture2D
@export var colour := Color.WHITE
@export var caption := ""

## Below this the icon blinks.
const LOW := 25.0
const BLINKS_PER_SECOND := 1.5

## Set by StatBars.
var body: Body

@onready var _icon: TextureRect = $Icon
@onready var _caption: Label = $Caption
@onready var _bar: ProgressBar = $Bar


func _ready() -> void:
	_icon.texture = icon
	_icon.modulate = colour
	_bar.self_modulate = colour
	_caption.text = caption


func show_caption(is_shown: bool) -> void:
	_caption.visible = is_shown


func _process(_delta: float) -> void:
	if body == null:
		return
	_bar.value = body.get(stat)
	var phase := Time.get_ticks_msec() / 1000.0 * BLINKS_PER_SECOND * TAU
	_icon.self_modulate.a = 0.6 + 0.4 * cos(phase) if _bar.value < LOW else 1.0
