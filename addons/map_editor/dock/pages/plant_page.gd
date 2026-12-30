@tool
extends MapPage

var _tool: PlantTool

@onready var _palette: Palette = $Palette
@onready var _size: SliderRow = $Size
@onready var _density: SliderRow = $Density
@onready var _clears_all: CheckBox = $ClearsAll
@onready var _seed: SpinBox = $Rules/Seed
@onready var _grow: Button = $Rules/Grow
@onready var _remove_all: Button = $Rules/RemoveAll


func make_tool() -> MapTool:
	_tool = PlantTool.new(session)
	return _tool


func _ready() -> void:
	_palette.picked.connect(_pick)
	_size.changed.connect(func(value: float) -> void: _tool.size = value)
	_density.changed.connect(func(value: float) -> void: _tool.density = value / 100.0)
	_clears_all.toggled.connect(func(is_on: bool) -> void: _tool.clears_all_kinds = is_on)
	_grow.pressed.connect(func() -> void: _tool.grow(int(_seed.value)))
	_remove_all.pressed.connect(func() -> void: _tool.remove_all())
	_show_buttons()


func open() -> void:
	_size.value = _tool.size
	_density.value = _tool.density * 100.0
	_palette.thumbnails = thumbnails
	_palette.fill(items_of(MapLibrary.PLANT_KINDS))


func _process(_delta: float) -> void:
	if _tool and is_visible_in_tree() and not is_equal_approx(_size.value, _tool.size):
		_size.value = _tool.size


func _pick(items: Array[LibraryItem]) -> void:
	_tool.kinds.assign(items.map(func(item: LibraryItem) -> Resource: return item.content))
	_show_buttons()
	session.update_hint()


func _show_buttons() -> void:
	_grow.disabled = _tool == null or _tool.kinds.is_empty()
	_remove_all.disabled = _grow.disabled
