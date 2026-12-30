@tool
extends MapPage

var _tool: RoadTool

@onready var _palette: Palette = $Palette
@onready var _curved: CheckBox = $Curved
@onready var _levels: CheckBox = $Levels
@onready var _border: SliderRow = $Border
@onready var _level_selected: Button = $LevelSelected


func make_tool() -> MapTool:
	_tool = RoadTool.new(session)
	return _tool


func _ready() -> void:
	_palette.picked.connect(func(items: Array[LibraryItem]) -> void:
		_tool.style = items[0].content if not items.is_empty() else null)
	_curved.toggled.connect(func(is_on: bool) -> void: _tool.is_curved = is_on)
	_levels.toggled.connect(func(is_on: bool) -> void: _tool.levels_land = is_on)
	_border.changed.connect(func(value: float) -> void: _tool.border = value)
	_level_selected.pressed.connect(func() -> void: _tool.level_selected())


func open() -> void:
	_border.value = _tool.border
	_palette.thumbnails = thumbnails
	_palette.fill(items_of(MapLibrary.ROAD_STYLES))
	if _tool.style == null:
		_palette.select_first()
