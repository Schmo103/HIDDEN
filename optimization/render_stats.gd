class_name RenderStats
extends Label
## Shows what the graphics card is drawing. F3 hides it, F4 turns occlusion culling off and on to compare.

const LAYOUT := "%d fps   processor %.1f ms   graphics card %.1f ms
%d objects   %d draw calls   %.2f million triangles
Occlusion culling %s (F4)   F3 hides this"

@onready var _viewport := get_viewport()


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(_viewport.get_viewport_rid(), true)


func _process(_delta: float) -> void:
	var id := _viewport.get_viewport_rid()
	text = LAYOUT % [
		Engine.get_frames_per_second(),
		RenderingServer.viewport_get_measured_render_time_cpu(id) + RenderingServer.get_frame_setup_time_cpu(),
		RenderingServer.viewport_get_measured_render_time_gpu(id),
		_total(Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
		_total(Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		_total(Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1_000_000.0,
		"on" if _viewport.use_occlusion_culling else "off",
	]


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match event.keycode:
		KEY_F3:
			visible = not visible
		KEY_F4:
			_viewport.use_occlusion_culling = not _viewport.use_occlusion_culling


## Adds up the camera's view and the shadow maps.
func _total(info: Viewport.RenderInfo) -> int:
	return (
		_viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, info)
		+ _viewport.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, info)
	)
