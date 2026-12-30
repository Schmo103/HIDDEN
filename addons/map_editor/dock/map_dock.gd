@tool
class_name MapDock
extends VBoxContainer
## The Map panel: files at the top, the six tools below them, then the settings of the chosen tool,
## and at the bottom what the mouse does right now.

var _session: MapSession
var _pages: Array[MapPage] = []
var _tools: Array[MapTool] = []

@onready var _title: Label = $Header/Title
@onready var _tool_bar: ModeBar = $Tools
@onready var _page_holder: ScrollContainer = $Pages
@onready var _start: VBoxContainer = $Pages/Holder/Start
@onready var _hint: Label = $Hint/Text
@onready var _new_dialog: NewMapDialog = $NewMap
@onready var _open_dialog: EditorFileDialog = $OpenMap


## Called before the panel enters the tree.
func setup(session: MapSession) -> void:
	_session = session


func _ready() -> void:
	# Nothing to do while the panel itself is being edited as a scene.
	if _session == null:
		return
	for page: MapPage in $Pages/Holder.find_children("*", "MapPage", false, false):
		page.session = _session
		page.thumbnails = $Thumbnails
		_pages.append(page)
		_tools.append(page.make_tool())
	_tool_bar.chosen.connect(_choose_tool)
	_session.scene_opened.connect(_show_scene)
	_session.tool_changed.connect(_show_tool)
	_session.hint_changed.connect(_show_hint)
	for button: Button in [$Header/New, $Pages/Holder/Start/New]:
		button.pressed.connect(_new_dialog.ask)
	for button: Button in [$Header/Open, $Pages/Holder/Start/Open]:
		button.pressed.connect(func() -> void: _open_dialog.popup_file_dialog())
	$Header/Save.pressed.connect(func() -> void: EditorInterface.save_scene())
	_open_dialog.file_selected.connect(_open)
	_new_dialog.made.connect(_open)
	$Header/New.icon = get_theme_icon(&"New", &"EditorIcons")
	$Header/Open.icon = get_theme_icon(&"Load", &"EditorIcons")
	$Header/Save.icon = get_theme_icon(&"Save", &"EditorIcons")
	_show_scene()


func _open(path: String) -> void:
	EditorInterface.open_scene_from_path(path)
	EditorInterface.set_main_screen_editor("3D")


## A click on the tool in use puts it away.
func _choose_tool(index: int) -> void:
	var next := _tools[index]
	if _session.tool == next:
		_session.choose_tool(null)
		return
	EditorInterface.set_main_screen_editor("3D")
	_session.choose_tool(next)
	if _session.tool:
		_pages[index].open()


func _show_scene() -> void:
	var map := _session.map
	_title.text = String(map.name).capitalize() if map else "No map open"
	$Header/Save.disabled = _session.root == null
	_tool_bar.visible = _session.root != null
	_show_tool(null)


func _show_tool(tool: MapTool) -> void:
	var index := _tools.find(tool)
	_tool_bar.select(index)
	for i in _pages.size():
		_pages[i].visible = i == index
	_start.visible = index < 0
	if tool == null:
		_show_hint("Choose a tool. Esc puts it away again." if _session.root else "")


func _show_hint(text: String) -> void:
	_hint.text = text
	$Hint.visible = not text.is_empty()
