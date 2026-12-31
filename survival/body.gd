class_name Body
extends Node
## Health, food, water and stamina of a character, and the wounds on each part of the body.
## Add body.tscn under the character. The parts are its children.
##
## In debug mode nothing here changes, so nobody else has to check for that. For online play the
## host can run hurt(), use() and treat(), and tell everybody the result.

## The wounds changed: a new one, a treated one or a healed one.
signal wounds_changed
## Health was lost at once, rather than bit by bit.
signal struck(damage: float)
signal wounded(wound: Wound)
## Something to tell the player.
signal felt(message: String)
signal died
signal revived

const FULL := 100.0
const SECONDS_PER_MINUTE := 60.0

## Where food and medicine come from.
@export var inventory: Inventory

@export_group("Food and water")
@export_range(1.0, 240.0, 1.0, "suffix:min") var minutes_until_starving := 45.0
@export_range(1.0, 240.0, 1.0, "suffix:min") var minutes_until_parched := 30.0
## Sprinting uses up food and water this much faster.
@export_range(1.0, 5.0, 0.1) var sprint_appetite := 2.0
## Health lost with no food left at all.
@export_range(0.0, 60.0, 0.5, "suffix:per min") var starving_damage := 4.0
## Health lost with no water left at all.
@export_range(0.0, 60.0, 0.5, "suffix:per min") var parched_damage := 8.0

@export_group("Stamina")
@export_range(1.0, 120.0, 1.0, "suffix:s") var seconds_of_sprinting := 18.0
@export_range(1.0, 120.0, 1.0, "suffix:s") var seconds_to_catch_breath := 9.0
## Rest before stamina starts to come back.
@export_range(0.0, 10.0, 0.1, "suffix:s") var rest_before_recovery := 1.0
@export_range(0.0, 100.0, 1.0) var jump_cost := 7.0
## Someone who ran out has to get back to this before sprinting again.
@export_range(0.0, 100.0, 1.0) var second_wind := 25.0
## How much of the recovery is left for someone who is starving or parched.
@export_range(0.0, 1.0, 0.05) var weak_recovery := 0.35

@export_group("Healing")
## Health regained while fed and not bleeding.
@export_range(0.0, 60.0, 0.5, "suffix:per min") var recovery := 4.0
## Below this much food or water, health does not come back.
@export_range(0.0, 100.0, 1.0) var enough_to_recover := 25.0
## Part of the walking speed that is always left, however bad the legs are.
@export_range(0.1, 1.0, 0.05) var slowest_speed := 0.3
## What painkillers leave of the hindrance.
@export_range(0.0, 1.0, 0.05) var numbed_hindrance := 0.4

var health := FULL
var food := FULL:
	set(value):
		_warn_when_low(food, value, "You are getting hungry", "You are starving")
		food = clampf(value, 0.0, FULL)
var water := FULL:
	set(value):
		_warn_when_low(water, value, "You are getting thirsty", "You need water now")
		water = clampf(value, 0.0, FULL)
var stamina := FULL
var is_exhausted := false
var is_dead := false
## Minutes for which painkillers still work.
var numb_minutes := 0.0

var parts: Array[BodyPart] = []

var _is_sprinting := false
var _seconds_rested := 0.0


func _ready() -> void:
	parts.assign(find_children("*", "BodyPart"))
	DebugMode.switched.connect(_on_debug_mode_switched)


func _physics_process(delta: float) -> void:
	advance(delta)


## Returns the Body of a character, or null when it has none.
static func of(character: Node) -> Body:
	if character:
		for child in character.get_children():
			if child is Body:
				return child
	return null


## Lets time pass.
func advance(seconds: float) -> void:
	if DebugMode.is_on or is_dead:
		return
	var minutes := seconds / SECONDS_PER_MINUTE
	_get_hungry(minutes)
	_update_stamina(seconds)
	_advance_wounds(minutes)
	numb_minutes = maxf(numb_minutes - minutes, 0.0)
	_change_health(_health_per_minute() * minutes)


## Hurts one part, for example body.hurt(body.part(&"LeftHand"), CUT, 0.5).
func hurt(where: BodyPart, kind: WoundKind, severity := 1.0) -> void:
	if DebugMode.is_on or is_dead:
		return
	var wound := Wound.new(kind, severity)
	where.wounds.append(wound)
	wounded.emit(wound)
	felt.emit("%s: %s" % [where.label, kind.name.to_lower()])
	wounds_changed.emit()
	lose_health(kind.damage * wound.severity)


## Takes health away at once.
func lose_health(amount: float) -> void:
	if DebugMode.is_on or is_dead:
		return
	struck.emit(amount)
	_change_health(-amount)


func part(part_name: StringName) -> BodyPart:
	return get_node(NodePath(part_name))


## True when an item would do any good right now.
func can_use(item: ItemData) -> bool:
	return item.effect != null and not is_dead and item.effect.helps(self)


## Eats, drinks or applies a carried item where it helps the most.
func use(stack: ItemStack) -> bool:
	if not can_use(stack.item):
		return false
	stack.item.effect.apply(self)
	_use_up(stack)
	return true


## Gives one kind of care to one wound, with a carried item that offers it.
func treat(wound: Wound, care: WoundKind.Care, stack: ItemStack) -> bool:
	var treatment := stack.item.effect as Treatment
	if treatment == null or not treatment.care & care or not wound.is_missing(care):
		return false
	give_care(wound, care)
	_use_up(stack)
	return true


func give_care(wound: Wound, care: int) -> void:
	wound.treat(care)
	wounds_changed.emit()


## The wound that needs any of this care the most, or null when none does.
func worst_wound(care: int) -> Wound:
	var worst: Wound = null
	for wound in all_wounds():
		if wound.is_missing(care) and (worst == null or _urgency(wound) > _urgency(worst)):
			worst = wound
	return worst


func all_wounds() -> Array[Wound]:
	var all: Array[Wound] = []
	for each in parts:
		all.append_array(each.wounds)
	return all


## Health lost per minute through all wounds together.
func bleeding() -> float:
	return _sum(func(wound: Wound) -> float: return wound.bleeding())


## Tires the character. Returns false, and takes nothing, when they are too tired for it.
func spend_stamina(amount: float) -> bool:
	if DebugMode.is_on:
		return true
	if is_exhausted:
		return false
	stamina = maxf(stamina - amount, 0.0)
	is_exhausted = is_zero_approx(stamina)
	_seconds_rested = 0.0
	return true


func can_sprint() -> bool:
	return not is_exhausted


## Has to be called for every physics frame in which the character sprints.
func sprint() -> void:
	_is_sprinting = true


## 1 on healthy legs, and less when they are hurt.
func speed_factor() -> float:
	var hindrance := 0.0
	for each in parts:
		if each.limb == BodyPart.Limb.LEG:
			hindrance += each.hindrance()
	if numb_minutes > 0.0:
		hindrance *= numbed_hindrance
	return maxf(1.0 - hindrance, slowest_speed)


## Makes everything as good as new.
func restore() -> void:
	for each in parts:
		each.wounds.clear()
	health = FULL
	food = FULL
	water = FULL
	stamina = FULL
	is_exhausted = false
	numb_minutes = 0.0
	wounds_changed.emit()
	if is_dead:
		is_dead = false
		revived.emit()


func _get_hungry(minutes: float) -> void:
	var appetite := sprint_appetite if _is_sprinting else 1.0
	food -= FULL / minutes_until_starving * minutes * appetite
	water -= FULL / minutes_until_parched * minutes * appetite


func _update_stamina(seconds: float) -> void:
	if _is_sprinting:
		# A heavy load makes sprinting harder.
		spend_stamina(FULL / seconds_of_sprinting * seconds / inventory.speed_factor())
		_is_sprinting = false
		return
	_seconds_rested += seconds
	if _seconds_rested < rest_before_recovery:
		return
	var strength := lerpf(weak_recovery, 1.0, minf(food, water) / FULL)
	stamina = minf(stamina + FULL / seconds_to_catch_breath * seconds * strength, FULL)
	if stamina >= second_wind:
		is_exhausted = false


func _advance_wounds(minutes: float) -> void:
	for each in parts:
		for wound: Wound in each.wounds.duplicate():
			if wound.advance(minutes):
				felt.emit("%s: the %s is infected" % [each.label, wound.kind.name.to_lower()])
				wounds_changed.emit()
			if is_zero_approx(wound.severity):
				each.wounds.erase(wound)
				wounds_changed.emit()


func _health_per_minute() -> float:
	var loss := _sum(func(wound: Wound) -> float: return wound.damage_per_minute())
	if is_zero_approx(food):
		loss += starving_damage
	if is_zero_approx(water):
		loss += parched_damage
	if is_zero_approx(loss) and minf(food, water) >= enough_to_recover:
		return recovery
	return -loss


func _change_health(amount: float) -> void:
	health = clampf(health + amount, 0.0, FULL)
	if is_zero_approx(health) and not is_dead:
		is_dead = true
		died.emit()


func _use_up(stack: ItemStack) -> void:
	inventory.use_up(stack, 1.0 / stack.item.uses)


func _urgency(wound: Wound) -> float:
	return wound.damage_per_minute() + wound.severity


func _sum(value: Callable) -> float:
	var total := 0.0
	for wound in all_wounds():
		total += value.call(wound)
	return total


func _warn_when_low(before: float, after: float, low: String, empty: String) -> void:
	if before > 0.0 and after <= 0.0:
		felt.emit(empty)
	elif before >= enough_to_recover and after < enough_to_recover:
		felt.emit(low)


func _on_debug_mode_switched(on: bool) -> void:
	if on:
		restore()
