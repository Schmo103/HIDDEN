class_name BodyFigure
extends Control
## A figure seen from the front, with one BodyPartShape for each BodyPart. Click a part to choose it.

## Null when no part is chosen any more.
signal chosen(part: BodyPart)

var body: Body

## Collected once, because tooltips also become children for as long as they show.
var _shapes: Array[BodyPartShape] = []
var _chosen: BodyPartShape
var _hovered: BodyPartShape


func _ready() -> void:
	_shapes.assign(get_children())
	mouse_exited.connect(_hover.bind(null))


func refresh() -> void:
	for shape in _shapes:
		shape.show_part(body.part(shape.name))


## Lets go of the chosen part.
func clear() -> void:
	_chosen = null
	_update_edges()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover(_shape_at(event.position))
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var shape := _shape_at(event.position)
		_chosen = null if shape == _chosen else shape
		_update_edges()
		chosen.emit(body.part(_chosen.name) if _chosen else null)


func _hover(shape: BodyPartShape) -> void:
	_hovered = shape
	tooltip_text = body.part(shape.name).label if shape else ""
	_update_edges()


func _update_edges() -> void:
	for shape in _shapes:
		shape.is_pointed_at = shape == _hovered or shape == _chosen


func _shape_at(point: Vector2) -> BodyPartShape:
	for shape in _shapes:
		if shape.has_point(point):
			return shape
	return null
