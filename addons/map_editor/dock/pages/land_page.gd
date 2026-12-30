@tool
extends MapPage

var _tool: LandTool

@onready var _shape_modes: ModeBar = $ShapeModes
@onready var _square_modes: ModeBar = $SquareModes
@onready var _size: SliderRow = $Size
@onready var _strength: SliderRow = $Strength
@onready var _brushes: ModeBar = $Brushes
@onready var _paint: VBoxContainer = $Paint
@onready var _surfaces: ItemList = $Paint/Surfaces
@onready var _soft: CheckBox = $Paint/Soft


func make_tool() -> MapTool:
	_tool = LandTool.new(session)
	return _tool


func _ready() -> void:
	_shape_modes.chosen.connect(_choose_mode)
	_square_modes.chosen.connect(func(index: int) -> void: _choose_mode(index + LandTool.Mode.CUT_HOLE))
	_size.changed.connect(func(value: float) -> void: _tool.size = value)
	_strength.changed.connect(func(value: float) -> void: _tool.strength = value)
	_brushes.chosen.connect(func(index: int) -> void: _tool.brush = index as LandEditor.Brush)
	_soft.toggled.connect(func(is_on: bool) -> void: _tool.soft_paint = is_on)
	_surfaces.item_selected.connect(func(index: int) -> void: _tool.surface = _surfaces.get_item_metadata(index))


func open() -> void:
	_brushes.select(_tool.brush)
	_size.value = _tool.size
	_strength.value = _tool.strength
	_fill_surfaces()
	_show_mode()


## The [ and ] keys change the brush size too.
func _process(_delta: float) -> void:
	if _tool and is_visible_in_tree() and not is_equal_approx(_size.value, _tool.size):
		_size.value = _tool.size


func _choose_mode(mode: int) -> void:
	_tool.mode = mode as LandTool.Mode
	_tool.cancel()
	_show_mode()
	session.update_hint()


func _show_mode() -> void:
	var mode := _tool.mode
	_shape_modes.select(mode if mode < LandTool.Mode.CUT_HOLE else -1)
	_square_modes.select(mode - LandTool.Mode.CUT_HOLE)
	var is_brush := mode < LandTool.Mode.ADD_LAND
	_size.visible = is_brush
	_brushes.visible = mode < LandTool.Mode.CUT_HOLE
	_strength.visible = mode < LandTool.Mode.RAMP or mode == LandTool.Mode.PAINT and _tool.soft_paint
	_paint.visible = mode == LandTool.Mode.PAINT


func _fill_surfaces() -> void:
	_surfaces.clear()
	if session.map == null:
		return
	var assets := session.land().assets
	_surfaces.add_item("Automatic")
	_surfaces.set_item_metadata(0, LandTool.AUTOMATIC)
	_surfaces.set_item_icon(0, assets.get_texture_asset(0).albedo_texture)
	_surfaces.set_item_tooltip(0, "Grass on level land and rock on slopes")
	for id in assets.get_texture_count():
		var surface := assets.get_texture_asset(id)
		var index := _surfaces.add_item(surface.name, surface.albedo_texture)
		_surfaces.set_item_metadata(index, id)
	for index in _surfaces.item_count:
		if _surfaces.get_item_metadata(index) == _tool.surface:
			_surfaces.select(index)
