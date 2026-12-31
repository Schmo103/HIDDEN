extends Camera3D
## Switches the sample valley between walking around and a fly camera.
## V changes mode, N switches day and night. While flying, number keys and left/right jump
## between ../Views.

@export var speed := 5.0
@export var fast_speed := 20.0
@export var player: Player
@export var views: Node3D
@export var lighting: LightingRig
@export var day: LightingPreset
@export var night: LightingPreset
@export var stats: Label

const WALK_HELP := "WASD move   Shift sprint   Ctrl crouch   C crawl   Space jump   E interact   Tab inventory   H health\n1 / 2 or wheel choose hand   F torch   Esc free mouse"
const FLY_HELP := "right mouse + WASD/QE fly   1-9 or left/right change view"

var _view_index := 0


func _ready() -> void:
	# The ink lines read the depth buffer, which came out empty with MSAA in testing. FXAA works.
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	set_flying(false)


func _process(delta: float) -> void:
	stats.text = "%s\nV walk/fly   N day/night" % (FLY_HELP if current else WALK_HELP)
	if not current or not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return
	var move := Vector3(
		_axis(KEY_A, KEY_D),
		_axis(KEY_Q, KEY_E),
		_axis(KEY_W, KEY_S),
	)
	position += basis * move * delta * (fast_speed if Input.is_key_pressed(KEY_SHIFT) else speed)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and current and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotation.y -= event.relative.x * 0.003
		rotation.x = clampf(rotation.x - event.relative.y * 0.003, -1.5, 1.5)
	elif event is InputEventKey and event.pressed and not event.echo:
		_handle_key(event.keycode)


func set_flying(flying: bool) -> void:
	player.set_active(not flying)
	if flying:
		global_transform = player.camera.global_transform
		make_current()


func go_to(index: int) -> void:
	if not current:
		set_flying(true)
	_view_index = posmod(index, views.get_child_count())
	var view: Camera3D = views.get_child(_view_index)
	global_transform = view.global_transform
	fov = view.fov


func set_night(is_night: bool) -> void:
	lighting.preset = night if is_night else day


func _handle_key(key: Key) -> void:
	match key:
		KEY_V:
			set_flying(not current)
		KEY_N:
			set_night(lighting.preset == day)
		KEY_LEFT:
			go_to(_view_index - 1)
		KEY_RIGHT:
			go_to(_view_index + 1)
		_:
			if current and key >= KEY_1 and key <= KEY_9:
				go_to(key - KEY_1)


func _axis(negative: Key, positive: Key) -> float:
	return float(Input.is_key_pressed(positive)) - float(Input.is_key_pressed(negative))
