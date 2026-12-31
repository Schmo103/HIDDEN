class_name HurtVignette
extends TextureRect
## Red edges around the view. They flash with a blow, and stay when health is low.

@export var body: Body
## A blow of this much flashes at full strength.
@export_range(1.0, 100.0, 1.0) var heavy_blow := 30.0
@export_range(0.1, 5.0, 0.1, "suffix:s") var fade_seconds := 1.2
## Below this much health the edges stay red.
@export_range(0.0, 100.0, 1.0) var low_health := 40.0

var _flash := 0.0


func _ready() -> void:
	body.struck.connect(_on_struck)


func _process(delta: float) -> void:
	_flash = move_toward(_flash, 0.0, delta / fade_seconds)
	var lasting := clampf(1.0 - body.health / low_health, 0.0, 1.0) * 0.8
	modulate.a = maxf(_flash, lasting)


func _on_struck(damage: float) -> void:
	_flash = clampf(maxf(_flash, damage / heavy_blow), 0.25, 1.0)
