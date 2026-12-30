@tool
class_name Palette
extends VBoxContainer
## Pictures to choose from, with a search field, and a list of categories when there are several.

signal picked(items: Array[LibraryItem])

const EVERYTHING := "Everything"
const LINE_LENGTH := 10

@export var picks_several := false
## Leave this on for long lists only.
@export var has_search := true

var thumbnails: Thumbnails

var _items: Array[LibraryItem] = []
var _picked: Array[LibraryItem] = []

@onready var _filter: HBoxContainer = $Filter
@onready var _search: LineEdit = $Filter/Search
@onready var _category: OptionButton = $Filter/Category
@onready var _list: ItemList = $List


func _ready() -> void:
	_filter.visible = has_search
	_list.select_mode = ItemList.SELECT_MULTI if picks_several else ItemList.SELECT_SINGLE
	_search.text_changed.connect(func(_text: String) -> void: _show_items())
	_category.item_selected.connect(func(_index: int) -> void: _show_items())
	_list.item_selected.connect(func(_index: int) -> void: _pick())
	_list.multi_selected.connect(func(_index: int, _is_selected: bool) -> void: _pick.call_deferred())


func fill(items: Array[LibraryItem]) -> void:
	_items = items
	var categories: Array[String] = []
	for item in items:
		if item.category not in categories:
			categories.append(item.category)
	var was := _category.get_item_text(_category.selected) if _category.selected >= 0 else ""
	_category.clear()
	_category.add_item(EVERYTHING)
	for category in categories:
		_category.add_item(category)
		if category == was:
			_category.select(_category.item_count - 1)
	_category.visible = categories.size() > 1
	if was.is_empty() and categories.size() > 1:
		_category.select(1)
	_show_items()


## Selects nothing, for when the tool puts its piece away.
func release() -> void:
	_picked.clear()
	_list.deselect_all()


func select_first() -> void:
	if _list.item_count > 0:
		_list.select(0)
		_pick()


func _show_items() -> void:
	_list.clear()
	var wanted := _search.text.strip_edges().to_lower()
	var category := _category.get_item_text(_category.selected)
	for item in _items:
		var fits := category == EVERYTHING or item.category == category
		# A search looks through all categories.
		if not wanted.is_empty():
			fits = wanted in item.label.to_lower() or wanted in item.category.to_lower()
		if not fits:
			continue
		var index := _list.add_item(_in_two_lines(item.label))
		_list.set_item_metadata(index, item)
		_list.set_item_tooltip(index, item.label)
		if item in _picked:
			_list.select(index, false)
	_draw_pictures()


## Breaks a long name at the space closest to its middle.
func _in_two_lines(text: String) -> String:
	if text.length() <= LINE_LENGTH:
		return text
	var best := -1
	for i in text.length():
		if text[i] == " " and (best < 0 or absi(i * 2 - text.length()) < absi(best * 2 - text.length())):
			best = i
	return text if best < 0 else text.left(best) + "\n" + text.substr(best + 1)


func _draw_pictures() -> void:
	if thumbnails == null:
		return
	for index in _list.item_count:
		var item: LibraryItem = _list.get_item_metadata(index)
		thumbnails.request(item, _show_picture.bind(item))


func _show_picture(picture: Texture2D, item: LibraryItem) -> void:
	for index in _list.item_count:
		if _list.get_item_metadata(index) == item:
			_list.set_item_icon(index, picture)
			return


func _pick() -> void:
	_picked.clear()
	for index in _list.get_selected_items():
		_picked.append(_list.get_item_metadata(index))
	picked.emit(_picked)
