@tool
extends MapPage

const GRIDS: Array[float] = [0.0, 0.25, 0.5, 1.0, 2.0, 4.0]
const TURNS: Array[float] = [90.0, 45.0, 15.0, 5.0]

var _tool: PlaceTool

@onready var _palette: Palette = $Palette
@onready var _grid: OptionButton = $Snapping/Grid
@onready var _turn: OptionButton = $Snapping/Turn
@onready var _neighbours: CheckBox = $Options/Neighbours
@onready var _random: CheckBox = $Options/Random
@onready var _leans: CheckBox = $Options/Leans
@onready var _levels: CheckBox = $Options/Levels


func make_tool() -> MapTool:
	_tool = PlaceTool.new(session)
	return _tool


func _ready() -> void:
	for grid in GRIDS:
		_grid.add_item("No grid" if grid == 0.0 else "Grid %s m" % String.num(grid))
	for turn in TURNS:
		_turn.add_item("Turn by %d°" % turn)
	_turn.select(1)
	_palette.picked.connect(func(items: Array[LibraryItem]) -> void:
		_tool.item = items[0] if not items.is_empty() else null
		session.update_hint())
	_grid.item_selected.connect(func(index: int) -> void: _tool.grid = GRIDS[index])
	_turn.item_selected.connect(func(index: int) -> void: _tool.turn_step = TURNS[index])
	_neighbours.toggled.connect(func(is_on: bool) -> void: _tool.snaps_to_neighbours = is_on)
	_random.toggled.connect(func(is_on: bool) -> void: _tool.turns_randomly = is_on)
	_leans.toggled.connect(func(is_on: bool) -> void: _tool.leans_with_slope = is_on)
	_levels.toggled.connect(func(is_on: bool) -> void: _tool.levels_land = is_on)


func open() -> void:
	_palette.thumbnails = thumbnails
	_palette.fill(MapLibrary.scenes())


## Esc puts the piece away, and then nothing is chosen in the palette either.
func _process(_delta: float) -> void:
	if _tool and _tool.item == null:
		_palette.release()
