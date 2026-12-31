@tool
class_name ItemData
extends Resource
## What one kind of item is: its name, weight, shape in the inventory and model in the world.

@export var name := "Item"
@export_multiline var description := ""
## Weight of a single one.
@export_range(0.01, 100.0, 0.01, "suffix:kg") var weight := 1.0
## How many share one place in the inventory.
@export_range(1, 200) var max_stack := 1
## The cells it covers, drawn with one line per row. X is a cell and a dot is empty.
@export_multiline var shape := "X":
	set(value):
		shape = value
		_cells = _read_shape(value)
## Picture that fills the shape. The icon studio makes it from the scene.
@export var icon: Texture2D
## How the model is turned for that picture: tipped forward, turned around, rolled sideways.
@export_custom(PROPERTY_HINT_NONE, "suffix:°") var icon_angle := Vector3(20.0, -30.0, 0.0)
## The scene that lies in the world, with a Collectable in it.
@export_file("*.tscn") var scene := ""

@export_group("Survival")
## What it does to the body when it is eaten or applied. Empty for most items.
@export var effect: BodyEffect
## How often one of these can be used before it is gone.
@export_range(1, 100) var uses := 1

var _cells: Array[Vector2i] = [Vector2i.ZERO]


## The covered cells after a number of clockwise quarter turns. The top left of the shape is (0, 0).
func cells(turns := 0) -> Array[Vector2i]:
	var turned := _cells.duplicate()
	for turn in posmod(turns, 4):
		var height := _bounds(turned).y
		for i in turned.size():
			turned[i] = Vector2i(height - 1 - turned[i].y, turned[i].x)
	return turned


## Columns and rows it needs after a number of quarter turns.
func size(turns := 0) -> Vector2i:
	return _bounds(cells(turns))


static func _bounds(of_cells: Array[Vector2i]) -> Vector2i:
	var bounds := Vector2i.ZERO
	for cell in of_cells:
		bounds = bounds.max(cell + Vector2i.ONE)
	return bounds


static func _read_shape(drawing: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var rows := drawing.strip_edges().split("\n")
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x].to_upper() == "X":
				found.append(Vector2i(x, y))
	if found.is_empty():
		found.append(Vector2i.ZERO)
	return found
