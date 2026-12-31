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

@export_group("In the hands")
## Keeps both hands busy.
@export var two_handed := false
## The jobs it can be used for by holding E.
@export var tools: Array[Tool.Kind] = []
## How fast it works. A power drill is quicker than a screwdriver, and a pipe is a poor crowbar.
@export_range(0.1, 5.0, 0.05) var tool_speed := 1.0
## What working with it sounds like, when that differs from other tools of its kind.
@export var work_sound: SoundDef
## What a click does while it is the active item.
@export var use: ItemUse
## Where the hand holds the model, as a part of its size. The middle is (0.5, 0.5, 0.5).
@export var grip := Vector3(0.5, 0.5, 0.5)
## How the model is turned in the hand.
@export_custom(PROPERTY_HINT_NONE, "suffix:°") var hold_angle := Vector3.ZERO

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


## Tools go straight to a free hand when they are picked up.
func is_tool() -> bool:
	return not tools.is_empty() or use is LightUse


## How it handles, in one or two short sentences.
func handling() -> String:
	var sentences: Array[String] = ["Both hands." if two_handed else "One hand."]
	if not tools.is_empty():
		sentences.append("Works as %s." % Tool.list(tools, "and"))
	if use:
		sentences.append("Click: %s." % use.verb.to_lower())
	return " ".join(sentences)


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
