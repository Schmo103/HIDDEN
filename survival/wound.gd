class_name Wound
extends RefCounted
## One injury on a BodyPart. It gets lighter until it is gone.

## A wound that needs cleaning and does not get it goes bad after this long.
const MINUTES_TO_INFECTION := 6.0
const INFECTION_DAMAGE_PER_MINUTE := 3.0
## Healing speed while something it needs is missing. Without stitches or a splint it does not heal.
const NEGLECTED_HEALING := 0.25
## What still seeps through a bandage when the wound should have been stitched.
const SEEPING := 0.25
## What a splint leaves of the hindrance.
const SPLINTED_HINDRANCE := 0.5

var kind: WoundKind
## 1 is the worst case, and at 0 it has healed.
var severity: float
## The kinds of care it has had, as WoundKind.Care flags.
var care := 0
var is_infected := false

var _minutes_dirty := 0.0


func _init(of_kind: WoundKind, how_bad: float) -> void:
	kind = of_kind
	severity = clampf(how_bad, 0.05, 1.0)


## The care it still needs, as WoundKind.Care flags.
func missing_care() -> int:
	return kind.needs & ~care


func is_missing(wanted: int) -> bool:
	return missing_care() & wanted != 0


## Health lost per minute through bleeding.
func bleeding() -> float:
	var flow := kind.bleeding * severity
	if is_missing(WoundKind.Care.STITCHES):
		return flow * SEEPING if care & WoundKind.Care.BANDAGE else flow
	return flow if care & (WoundKind.Care.BANDAGE | WoundKind.Care.STITCHES) == 0 else 0.0


## Health lost per minute in total.
func damage_per_minute() -> float:
	return bleeding() + (INFECTION_DAMAGE_PER_MINUTE if is_infected else 0.0)


func hindrance() -> float:
	var relief := SPLINTED_HINDRANCE if care & WoundKind.Care.SPLINT else 1.0
	return kind.hindrance * severity * relief


func treat(with_care: int) -> void:
	care |= with_care & kind.needs
	if not is_missing(WoundKind.Care.CLEAN):
		is_infected = false


## Lets time pass. Returns true at the moment it gets infected.
func advance(minutes: float) -> bool:
	severity = maxf(severity - minutes / kind.healing_minutes * _healing_speed(), 0.0)
	if is_infected or not is_missing(WoundKind.Care.CLEAN):
		return false
	_minutes_dirty += minutes
	is_infected = _minutes_dirty >= MINUTES_TO_INFECTION
	return is_infected


func _healing_speed() -> float:
	if is_infected or is_missing(WoundKind.Care.STITCHES | WoundKind.Care.SPLINT):
		return 0.0
	return NEGLECTED_HEALING if missing_care() else 1.0
