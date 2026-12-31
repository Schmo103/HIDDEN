class_name BodyPart
extends Node
## A part of a Body that can be hurt. The figure on the health screen has a shape with the same name.

enum Limb { NONE, ARM, LEG }

@export var label := "Chest"
## Wounds on a leg slow the character down.
@export var limb := Limb.NONE

var wounds: Array[Wound] = []


## 0 when it is fine, and 1 when it could not be worse.
func pain() -> float:
	var total := 0.0
	for wound in wounds:
		total += wound.severity * (wound.kind.damage + wound.kind.bleeding) / 40.0
	return clampf(total, 0.0, 1.0)


func hindrance() -> float:
	var total := 0.0
	for wound in wounds:
		total += wound.hindrance()
	return total


func is_bleeding() -> bool:
	return wounds.any(func(wound: Wound) -> bool: return wound.bleeding() > 0.0)


## True when it is hurt and nothing more can be done for it.
func is_cared_for() -> bool:
	return not wounds.is_empty() and wounds.all(
		func(wound: Wound) -> bool: return wound.missing_care() == 0)
