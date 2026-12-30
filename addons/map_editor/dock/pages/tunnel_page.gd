@tool
extends MapPage

var _tool: TunnelTool
var _kits: Array[Resource] = []

@onready var _kit_modes: ModeBar = $Kits
@onready var _depth: SliderRow = $Depth
@onready var _hides_land: CheckBox = $HidesLand
@onready var _palette: Palette = $Palette


func make_tool() -> MapTool:
	_tool = TunnelTool.new(session)
	return _tool


func _enter_tree() -> void:
	_kits = MapLibrary.resources(MapLibrary.KITS_FOLDER)
	var labels := PackedStringArray()
	for kit: PieceKit in _kits:
		labels.append(kit.label)
	($Kits as ModeBar).labels = labels


func _ready() -> void:
	_kit_modes.chosen.connect(_choose_kit)
	_depth.changed.connect(func(value: float) -> void: _tool.depth = value)
	_hides_land.toggled.connect(func(is_on: bool) -> void: _tool.hides_land = is_on)
	_palette.picked.connect(func(items: Array[LibraryItem]) -> void:
		_tool.piece_path = items[0].path if not items.is_empty() else ""
		session.update_hint())


func open() -> void:
	_palette.thumbnails = thumbnails
	_choose_kit(maxi(_kits.find(_tool.kit), 0))


func _process(_delta: float) -> void:
	if _tool and _tool.piece_path.is_empty():
		_palette.release()


func _choose_kit(index: int) -> void:
	var kit: PieceKit = _kits[index]
	_kit_modes.select(index)
	if _tool.kit != kit:
		_tool.piece_path = ""
		_tool.kit = kit
	_depth.value = _tool.depth
	_hides_land.visible = kit.is_underground
	_palette.fill(MapLibrary.pieces(kit))
	if session.tool == _tool:
		_tool.enter()
