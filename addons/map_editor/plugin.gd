@tool
extends EditorPlugin
## Shows the Map dock and hands the mouse and keyboard of the 3D view to the chosen tool.

const DOCK_SCENE := preload("dock/map_dock.tscn")

var _session: MapSession
var _dock: MapDock
var _editor_dock: EditorDock
var _quiet_buildings := QuietBuildings.new()


func _enter_tree() -> void:
	add_node_3d_gizmo_plugin(_quiet_buildings)
	_session = MapSession.new()
	_session.name = "MapSession"
	_session.setup(get_undo_redo())
	add_child(_session)

	_dock = DOCK_SCENE.instantiate()
	_dock.setup(_session)
	_editor_dock = EditorDock.new()
	_editor_dock.title = "Map"
	_editor_dock.default_slot = EditorDock.DOCK_SLOT_LEFT_UL
	_editor_dock.add_child(_dock)
	add_dock(_editor_dock)

	scene_changed.connect(_session.open_scene)
	_session.open_scene(EditorInterface.get_edited_scene_root())
	set_input_event_forwarding_always_enabled()


func _exit_tree() -> void:
	remove_node_3d_gizmo_plugin(_quiet_buildings)
	_session.choose_tool(null)
	remove_dock(_editor_dock)
	_editor_dock.queue_free()


## Godot calls this before it saves. Nothing that a tool hides may stay hidden in the file.
func _apply_changes() -> void:
	_session.show_hidden()
	_session.save_plants()


func _forward_3d_gui_input(camera: Camera3D, event: InputEvent) -> int:
	return AFTER_GUI_INPUT_STOP if _session.handle_input(camera, event) else AFTER_GUI_INPUT_PASS
