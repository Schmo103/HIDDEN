class_name InventoryScreen
extends Control
## The screen in which a player looks through and rearranges what they carry.
## It only shows the Inventory and asks it to change. The player can keep walking meanwhile.

signal opened
signal closed

@export var inventory: Inventory

@onready var _panel: Control = %Panel
@onready var _back_view: GridView = %BackView
@onready var _pockets_view: GridView = %PocketsView
@onready var _bag_view: GridView = %BagView
@onready var _left_view: HandView = %LeftView
@onready var _right_view: HandView = %RightView
@onready var _bag_title: Label = %BagTitle
@onready var _no_bag: Control = %NoBag
@onready var _weight_text: Label = %WeightText
@onready var _weight_bar: ProgressBar = %WeightBar
@onready var _weight_effect: Label = %WeightEffect
@onready var _details: Control = %Details
@onready var _details_name: Label = %DetailsName
@onready var _details_weight: Label = %DetailsWeight
@onready var _details_text: Label = %DetailsText
@onready var _details_handling: Label = %DetailsHandling
@onready var _held_view: ItemView = %HeldView

var _hovered: ItemStack

## What is being dragged. It stays in its grid until it is let go somewhere.
var _held: ItemStack
var _held_count := 0
var _held_turns := 0
## Where it was grabbed, in cells from its top left corner.
var _grab := Vector2.ZERO


func _ready() -> void:
	hide()
	inventory.changed.connect(_refresh)


func open() -> void:
	_refresh()
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	opened.emit()


func close() -> void:
	if visible:
		closed.emit()
	_let_go()
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		if visible:
			close()
		else:
			open()
	elif visible and (event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel")):
		close()
	elif visible and event.is_action_pressed("rotate_item"):
		_rotate_held()
	elif visible and event.is_action_pressed("drop_item"):
		_drop_hovered()
	elif visible and event.is_action_pressed("left_hand"):
		_hold_hovered(inventory.left_hand)
	elif visible and event.is_action_pressed("right_hand"):
		_hold_hovered(inventory.right_hand)
	else:
		return
	get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_update_mouse(event.position)
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if not event.pressed:
			_release(event.position)
		elif event.shift_pressed and _hovered:
			inventory.move_across(_hovered)
		else:
			_grab_at(event.position, event.button_index == MOUSE_BUTTON_RIGHT)
	accept_event()


func _grab_at(point: Vector2, half: bool) -> void:
	var view := _view_at(point)
	var stack := view.stack_under(point) if view else null
	if stack == null or _held:
		return
	_held = stack
	_held_count = ceili(stack.count / 2.0) if half else stack.count
	_held_turns = stack.turns
	_grab = view.to_cells(point) - Vector2(stack.cell)
	_held_view.stack = stack
	_held_view.show_as(_held_count, _held_turns)
	_held_view.show()
	view.view_of(stack).modulate.a = 0.3
	_update_mouse(point)


func _release(point: Vector2) -> void:
	if _held == null:
		return
	var stack := _held
	var count := _held_count
	var turns := _held_turns
	var view := _view_at(point)
	var cell := _landing_cell(view, point) if view else Vector2i.ZERO
	_let_go()
	if view:
		inventory.move(stack, count, view.grid, cell, turns)
	elif not _panel.get_global_rect().has_point(point):
		inventory.drop(stack, count)


func _let_go() -> void:
	if _held:
		var view := _view_of(inventory.grid_of(_held))
		if view:
			view.view_of(_held).modulate.a = 1.0
	_held = null
	_held_view.hide()
	_clear_marks()


func _rotate_held() -> void:
	if _held == null:
		return
	var height := _held.item.size(_held_turns).y
	_grab = Vector2(height - _grab.y, _grab.x)
	_held_turns = (_held_turns + 1) % 4
	_held_view.show_as(_held_count, _held_turns)
	_update_mouse(get_local_mouse_position())


func _drop_hovered() -> void:
	if _hovered and _held == null:
		inventory.drop(_hovered)


func _hold_hovered(hand: HandSlot) -> void:
	if _hovered and _held == null:
		inventory.hold(_hovered, hand)


func _update_mouse(point: Vector2) -> void:
	_clear_marks()
	if _held == null:
		_hover(_stack_at(point))
		return
	_held_view.position = point - _grab * _back_view.cell_size()
	var view := _view_at(point)
	if view == null:
		_held_view.plate = &"plate"
		return
	var cell := _landing_cell(view, point)
	var is_free := inventory.can_move(_held, _held_count, view.grid, cell, _held_turns)
	_held_view.plate = &"plate_free" if is_free else &"plate_blocked"
	var cells := _held.item.cells(_held_turns)
	for i in cells.size():
		cells[i] += cell
	view.mark(cells, is_free)


func _hover(stack: ItemStack) -> void:
	_hovered = stack
	for view in _grid_views():
		for item_view: ItemView in view.get_children():
			item_view.plate = &"plate_hover" if stack and item_view.stack == stack else &"plate"
	# Transparent instead of hidden, so that the panel keeps its size.
	_details.modulate.a = 1.0 if stack else 0.0
	if stack:
		_details_name.text = stack.item.name
		_details_weight.text = _describe_weight(stack)
		_details_text.text = stack.item.description
		_details_handling.text = stack.item.handling()


func _refresh() -> void:
	if _held and inventory.grid_of(_held) == null:
		_let_go()
	var bag := inventory.worn_bag()
	_left_view.grid = inventory.left_hand
	_right_view.grid = inventory.right_hand
	_back_view.grid = inventory.back
	_pockets_view.grid = inventory.pockets
	_bag_view.grid = bag.contents if bag else null
	_bag_view.visible = bag != null
	_no_bag.visible = bag == null
	_bag_title.text = bag.item.name if bag else "No bag"
	_refresh_weight()
	_hover(_stack_at(get_local_mouse_position()))


func _refresh_weight() -> void:
	var slowdown := roundi((1.0 - inventory.speed_factor()) * 100.0)
	_weight_text.text = "%.1f / %.0f kg" % [inventory.weight(), inventory.max_weight]
	_weight_bar.max_value = inventory.max_weight
	_weight_bar.value = inventory.weight()
	_weight_bar.theme_type_variation = &"HeavyBar" if slowdown > 0 else &""
	_weight_effect.text = "%d%% slower" % slowdown if slowdown > 0 else "Not slowed down"


func _describe_weight(stack: ItemStack) -> String:
	if stack.charge < 1.0:
		return "%.2f kg   %d%% left" % [stack.weight(), ceili(stack.charge * 100.0)]
	if stack.count > 1:
		return "%.2f kg   %d x %.2f kg" % [stack.weight(), stack.count, stack.item.weight]
	return "%.2f kg" % stack.weight()


## The top left cell the held item would get, when the mouse is here.
func _landing_cell(view: GridView, point: Vector2) -> Vector2i:
	return Vector2i((view.to_cells(point) - _grab).round())


func _stack_at(point: Vector2) -> ItemStack:
	var view := _view_at(point)
	return view.stack_under(point) if view else null


func _view_at(point: Vector2) -> GridView:
	for view in _grid_views():
		if view.is_visible_in_tree() and view.get_global_rect().has_point(point):
			return view
	return null


func _view_of(grid: InventoryGrid) -> GridView:
	for view in _grid_views():
		if grid and view.grid == grid:
			return view
	return null


func _clear_marks() -> void:
	for view in _grid_views():
		view.mark([], true)


func _grid_views() -> Array[GridView]:
	return [_left_view, _right_view, _back_view, _bag_view, _pockets_view]
