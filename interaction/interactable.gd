class_name Interactable
extends Node
## Makes the body or area it is a child of usable. Connect its signals to whatever should happen.

## Someone pressed the interact key while looking at it.
signal used(by: Node3D)
## Someone started or stopped looking at it.
signal aimed_at(is_aimed_at: bool)
## Someone ran into it at full speed.
signal rammed(by: Node3D)

## What pressing the key does, for example "Open".
@export var prompt := "Use"
## How long the key has to be held down. 0 works at once.
@export_range(0.0, 20.0, 0.1, "suffix:s") var hold_seconds := 0.0


## The words on the screen for somebody who looks at it.
func prompt_for(_by: Node3D) -> String:
	return prompt


## How long this person has to hold the key.
func seconds_for(_by: Node3D) -> float:
	return hold_seconds


## What it sounds like while they hold the key. Null is silent.
func work_sound_for(_by: Node3D) -> SoundDef:
	return null


## False when they can only read the prompt, for example because they lack a tool.
func can_use(_by: Node3D) -> bool:
	return true


func use(by: Node3D) -> void:
	used.emit(by)


## Returns the Interactable of a body or area, or null when it has none.
static func of(object: Node) -> Interactable:
	if object:
		for child in object.get_children():
			if child is Interactable:
				return child
	return null
