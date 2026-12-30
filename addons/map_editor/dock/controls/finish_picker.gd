@tool
class_name FinishPicker
extends HBoxContainer
## A name and a list of finishes with their pictures.

signal changed(finish: Finish)

const PICTURE_WIDTH := 28

@export var label := ""
@export_dir var folder := ""
## The file name of the finish to start with.
@export var first_choice := ""

var _finishes: Array[Resource] = []
var _choice := OptionButton.new()


func _ready() -> void:
	var title := Label.new()
	title.text = label
	title.custom_minimum_size.x = 84
	add_child(title, false, Node.INTERNAL_MODE_FRONT)
	_choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice.clip_text = true
	_choice.item_selected.connect(func(_index: int) -> void: changed.emit(finish()))
	add_child(_choice, false, Node.INTERNAL_MODE_FRONT)


func fill(thumbnails: Thumbnails) -> void:
	_finishes = MapLibrary.resources(folder)
	_choice.clear()
	_choice.get_popup().add_theme_constant_override(&"icon_max_width", PICTURE_WIDTH)
	_choice.add_theme_constant_override(&"icon_max_width", PICTURE_WIDTH)
	for i in _finishes.size():
		_choice.add_item(_finishes[i].label)
		if _finishes[i].resource_path.get_file().get_basename() == first_choice:
			_choice.select(i)
		thumbnails.request(LibraryItem.from_resource(_finishes[i]), func(picture: Texture2D) -> void:
			if i < _choice.item_count:
				_choice.set_item_icon(i, picture))


func finish() -> Finish:
	return _finishes[_choice.selected] if _choice.selected >= 0 else null
