class_name HealthScreen
extends Control
## The screen on which a player checks their body, takes care of wounds, eats and drinks.
## It only shows the Body and asks it to change. The player can keep walking meanwhile.

signal task_started(sound: SoundDef)
signal task_stopped

@export var body: Body
@export var row_scene: PackedScene
@export var button_scene: PackedScene

@onready var _bars: StatBars = %Bars
@onready var _figure: BodyFigure = %Figure
@onready var _title: Label = %WoundsTitle
@onready var _rows: Container = %Rows
@onready var _no_wounds: Label = %NoWounds
@onready var _food: Container = %Food
@onready var _no_food: Label = %NoFood
@onready var _condition: Label = %Condition
@onready var _task_name: Label = %TaskName
@onready var _task_bar: ProgressBar = %TaskBar

## Only the wounds of this part are listed. Null lists them all.
var _chosen_part: BodyPart

## What happens when the current task is finished. Not valid when there is none.
var _task := Callable()
var _task_stack: ItemStack
var _task_seconds := 0.0
var _seconds_busy := 0.0


func _ready() -> void:
	hide()
	_bars.body = body
	_figure.body = body
	_figure.chosen.connect(_on_part_chosen)
	body.wounds_changed.connect(_refresh)
	body.inventory.changed.connect(_refresh)


func open() -> void:
	show()
	_refresh()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	_stop_task()
	_figure.clear()
	_chosen_part = null
	hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if not visible:
		return
	_condition.text = _describe_condition()
	if _task.is_valid():
		_seconds_busy += delta
		_task_bar.value = _seconds_busy / _task_seconds
		if _seconds_busy >= _task_seconds:
			_finish_task()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("health_screen") and not body.is_dead:
		if visible:
			close()
		else:
			open()
	elif visible and (event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel")):
		close()
	else:
		return
	get_viewport().set_input_as_handled()


func _refresh() -> void:
	if not visible:
		return
	if _task.is_valid() and _task_stack not in body.inventory.all_stacks():
		_stop_task()
	_figure.refresh()
	_list_wounds()
	_list_food()


func _list_wounds() -> void:
	_clear(_rows)
	var tools := _find_tools()
	for part in body.parts:
		if _chosen_part and part != _chosen_part:
			continue
		for wound in part.wounds:
			var row: WoundRow = row_scene.instantiate()
			_rows.add_child(row)
			row.show_wound(wound, part, tools)
			row.care_chosen.connect(_start_treating)
	_title.text = _chosen_part.label if _chosen_part else "Injuries"
	_no_wounds.visible = _rows.get_child_count() == 0


## Lists what is carried that can be eaten, drunk or swallowed.
func _list_food() -> void:
	_clear(_food)
	var listed: Array[ItemData] = []
	for stack in body.inventory.all_stacks():
		var effect := stack.item.effect
		if effect == null or effect is Treatment or stack.item in listed:
			continue
		listed.append(stack.item)
		var button: Button = button_scene.instantiate()
		button.text = stack.item.name
		button.icon = stack.item.icon
		button.tooltip_text = "%s. %s" % [effect.verb, stack.item.description]
		button.pressed.connect(_start_using.bind(stack))
		_food.add_child(button)
	_no_food.visible = listed.is_empty()


## The carried stack to use for each kind of care. Null where nothing carried will do.
func _find_tools() -> Dictionary[int, ItemStack]:
	var tools: Dictionary[int, ItemStack] = {}
	for care: int in WoundKind.CARE_NAMES:
		tools[care] = null
		for stack in body.inventory.all_stacks():
			var treatment := stack.item.effect as Treatment
			if treatment and treatment.care & care and _is_simpler(stack, tools[care]):
				tools[care] = stack
	return tools


## Something made for one job goes before a first aid box, and what works quickly before the rest.
func _is_simpler(stack: ItemStack, than: ItemStack) -> bool:
	if than == null:
		return true
	var a: Treatment = stack.item.effect
	var b: Treatment = than.item.effect
	return a.care < b.care or (a.care == b.care and a.seconds < b.seconds)


func _start_treating(wound: Wound, care: WoundKind.Care) -> void:
	var stack := _find_tools()[care]
	if stack:
		var task := "%s with %s" % [WoundKind.CARE_NAMES[care], stack.item.name.to_lower()]
		_start_task(task, stack.item.effect.seconds, stack, body.treat.bind(wound, care, stack))


func _start_using(stack: ItemStack) -> void:
	if not body.can_use(stack.item):
		body.felt.emit("You do not need that now")
		return
	var task := "%s %s" % [stack.item.effect.verb, stack.item.name.to_lower()]
	_start_task(task, stack.item.effect.seconds, stack, body.use.bind(stack))


func _start_task(task_name: String, seconds: float, stack: ItemStack, task: Callable) -> void:
	_task = task
	_task_stack = stack
	_task_seconds = seconds
	_seconds_busy = 0.0
	_task_name.text = task_name
	_task_bar.modulate.a = 1.0
	task_started.emit(stack.item.effect.sound)


func _finish_task() -> void:
	var task := _task
	_stop_task()
	task.call()


func _stop_task() -> void:
	if _task.is_valid():
		task_stopped.emit()
	_task = Callable()
	_task_name.text = ""
	# Transparent instead of hidden, so that the panel keeps its size.
	_task_bar.modulate.a = 0.0


func _describe_condition() -> String:
	var lines := PackedStringArray()
	if DebugMode.is_on:
		lines.append("Debug mode is on, so nothing can happen to you. F1 turns it off.")
	if body.bleeding() > 0.0:
		lines.append("Losing blood")
	if is_zero_approx(body.food):
		lines.append("Starving")
	if is_zero_approx(body.water):
		lines.append("Dying of thirst")
	if body.is_exhausted:
		lines.append("Out of breath")
	if body.speed_factor() < 1.0:
		lines.append("Limping, %d%% slower" % roundi((1.0 - body.speed_factor()) * 100.0))
	if body.numb_minutes > 0.0:
		lines.append("Painkillers work for %d more min" % ceili(body.numb_minutes))
	return "You feel fine" if lines.is_empty() else "\n".join(lines)


func _clear(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _on_part_chosen(part: BodyPart) -> void:
	_chosen_part = part
	_refresh()
