@tool
extends MapPage

var _tool: BuildTool

@onready var _title: Label = $Building/Title
@onready var _done: Button = $Building/Done
@onready var _floors: VBoxContainer = $Floors
@onready var _level: OptionButton = $Floors/Level/Choice
@onready var _height: SpinBox = $Floors/Level/Height
@onready var _modes: ModeBar = $Modes
@onready var _finishes: VBoxContainer = $Finishes
@onready var _inside: FinishPicker = $Finishes/Inside
@onready var _outside: FinishPicker = $Finishes/Outside
@onready var _floor: FinishPicker = $Finishes/Floor
@onready var _ceiling: FinishPicker = $Finishes/Ceiling
@onready var _levels_land: CheckBox = $LevelsLand
@onready var _stairs: VBoxContainer = $Stairs
@onready var _stairs_width: SliderRow = $Stairs/Width
@onready var _stairs_turn: CheckBox = $Stairs/TurnBack
@onready var _stairs_finish: FinishPicker = $Stairs/Finish
@onready var _openings: Palette = $Openings
@onready var _library: HBoxContainer = $Library
@onready var _library_name: LineEdit = $Library/Name
@onready var _spare_room: Control = $SpareRoom


func make_tool() -> MapTool:
	_tool = BuildTool.new(session)
	_tool.building_changed.connect(_show_building)
	return _tool


func _ready() -> void:
	_modes.chosen.connect(_choose_mode)
	_done.pressed.connect(_finish_building)
	_level.item_selected.connect(func(index: int) -> void: _tool.choose_level(_level.get_item_id(index)))
	_height.value_changed.connect(func(value: float) -> void: _tool.set_floor_height(value))
	$Floors/Buttons/Add.pressed.connect(func() -> void: _tool.add_floor())
	$Floors/Buttons/Copy.pressed.connect(func() -> void: _tool.copy_floor())
	$Floors/Buttons/Roof.pressed.connect(func() -> void: _tool.add_roof(load(MapLibrary.FLOOR_FINISHES + "/roof.tres")))
	$Floors/Buttons/Remove.pressed.connect(func() -> void: _tool.remove_floor())
	for picker: FinishPicker in [_inside, _outside, _floor, _ceiling, _stairs_finish]:
		picker.changed.connect(func(_finish: Finish) -> void: _use_settings())
	_levels_land.toggled.connect(func(is_on: bool) -> void: _tool.levels_land = is_on)
	_stairs_width.changed.connect(func(_value: float) -> void: _use_settings())
	_stairs_turn.toggled.connect(func(_is_on: bool) -> void: _use_settings())
	_openings.picked.connect(func(items: Array[LibraryItem]) -> void:
		_tool.opening = items[0] if not items.is_empty() else null)
	$Library/Save.pressed.connect(_save_to_library)


func open() -> void:
	for picker: FinishPicker in [_inside, _outside, _floor, _ceiling, _stairs_finish]:
		if picker.finish() == null:
			picker.fill(thumbnails)
	_openings.thumbnails = thumbnails
	_openings.fill(MapLibrary.openings())
	_use_settings()
	_choose_mode(_tool.mode)
	_show_building()


func _choose_mode(mode: int) -> void:
	_tool.mode = mode as BuildTool.Mode
	_modes.select(mode)
	_finishes.visible = mode in [BuildTool.Mode.ROOM, BuildTool.Mode.WALL, BuildTool.Mode.FLOOR, BuildTool.Mode.PAINT]
	_outside.visible = mode != BuildTool.Mode.WALL
	_floor.visible = mode != BuildTool.Mode.WALL
	_ceiling.visible = mode != BuildTool.Mode.WALL
	_inside.visible = mode != BuildTool.Mode.FLOOR
	_levels_land.visible = mode == BuildTool.Mode.ROOM
	_stairs.visible = mode == BuildTool.Mode.STAIRS
	_openings.visible = mode == BuildTool.Mode.OPENING
	_spare_room.visible = not _openings.visible
	session.update_hint()


func _use_settings() -> void:
	var drafter := _tool.drafter
	drafter.inside = _inside.finish()
	drafter.outside = _outside.finish()
	drafter.floor_finish = _floor.finish()
	drafter.ceiling = _ceiling.finish()
	_tool.stairs_finish = _stairs_finish.finish()
	_tool.rail_finish = load(MapLibrary.WALL_FINISHES + "/shutter.tres")
	_tool.stairs_width = _stairs_width.value
	_tool.stairs_turn_back = _stairs_turn.button_pressed
	_tool.refresh_piece()


func _show_building() -> void:
	var building := _tool.building
	_title.text = building.name if building else "New building"
	_done.visible = building != null and building != session.root
	_floors.visible = building != null
	_library.visible = building != null
	if building == null:
		return
	if not _library_name.has_focus():
		_library_name.text = String(building.name).capitalize()
	_level.clear()
	var all := building.floors()
	# The highest floor comes first, as in a lift.
	for i in range(all.size() - 1, -1, -1):
		_level.add_item(String(all[i].name).capitalize(), i)
	_level.select(_level.get_item_index(_tool.level))
	if _tool.storey():
		_height.set_value_no_signal(_tool.storey().height)


func _finish_building() -> void:
	_tool.building = null
	session.update_hint()


func _save_to_library() -> void:
	var label := _library_name.text.strip_edges()
	if not label.is_valid_filename():
		session.hint_changed.emit("Give the building a name first.")
		return
	session.hint_changed.emit("Saving. A big building takes a few minutes.")
	await get_tree().process_frame
	await get_tree().process_frame
	var path := _tool.save_to_library(label)
	session.hint_changed.emit("Saved as %s. The Place tool has it now." % path if path else "The building could not be saved.")
