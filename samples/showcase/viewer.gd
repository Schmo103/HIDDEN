extends Camera3D
## Fly camera for looking at the samples.
## Number keys jump to the views under ../Views. Right mouse + WASD/QE flies. N switches day and night.

@export var speed := 5.0
@export var fast_speed := 20.0
@export var views: Node3D
@export var lighting: LightingRig
@export var day: LightingPreset
@export var night: LightingPreset
@export var stats: Label


func _ready() -> void:
	# The ink lines read the depth buffer, which came out empty with MSAA in testing. FXAA works.
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	go_to(0)


func _process(delta: float) -> void:
	stats.text = "%d fps   %d draw calls   %.2f M triangles\n1-%d views   right mouse + WASD/QE fly   N day/night" % [
		Engine.get_frames_per_second(),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6,
		views.get_child_count(),
	]
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return
	var move := Vector3(
		_axis(KEY_A, KEY_D),
		_axis(KEY_Q, KEY_E),
		_axis(KEY_W, KEY_S),
	)
	position += basis * move * delta * (fast_speed if Input.is_key_pressed(KEY_SHIFT) else speed)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		rotation.y -= event.relative.x * 0.003
		rotation.x = clampf(rotation.x - event.relative.y * 0.003, -1.5, 1.5)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_N:
			set_night(lighting.preset == day)
		else:
			go_to(event.keycode - KEY_1)


func go_to(index: int) -> void:
	if index < 0 or index >= views.get_child_count():
		return
	var view: Camera3D = views.get_child(index)
	global_transform = view.global_transform
	fov = view.fov


func set_night(is_night: bool) -> void:
	lighting.preset = night if is_night else day


func _axis(negative: Key, positive: Key) -> float:
	return float(Input.is_key_pressed(positive)) - float(Input.is_key_pressed(negative))
