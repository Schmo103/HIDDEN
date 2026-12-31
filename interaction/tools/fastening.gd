class_name Fastening
extends ToolTask
## Keeps an Openable shut until somebody undoes it: the screws of a grate, or boards across a door.
## Put it on the body that moves, above that body's own Interactable, so that it is found first.

## What it keeps shut.
@export var cover: Openable
## Whoever is on the inside does it this way, without a tool. Leave empty if there is no inside.
@export var way_from_inside: ToolWay
## Points to the outside, as seen from the cover.
@export var outside := Vector3.BACK
## Whether undoing it also opens the cover.
@export var opens_cover := true
## Handed over when it is undone. Force leaves less of it.
@export var parts: Dictionary[ItemData, int] = {}
## Falls down in place of a cover that was torn off.
@export var torn_off: PackedScene
## Heard when it comes loose, unless the cover is torn off.
@export var undone: SoundDef
## Disappears together with the fastening. Optional.
@export var model: Node3D

## Height of a person's middle. Somebody on top of a lid has their feet right at it.
const MIDDLE := Vector3(0.0, 0.9, 0.0)


func _ready() -> void:
	cover.locked = true
	used.connect(_on_used)


func way_for(by: Node3D) -> ToolWay:
	if way_from_inside and cover.to_local(by.global_position + MIDDLE).dot(outside) < 0.0:
		return way_from_inside
	return super(by)


func _subject() -> String:
	return cover.label


func _on_used(by: Node3D) -> void:
	if is_queued_for_deletion():
		return
	var way := way_for(by)
	Inventory.of(by).take_parts(parts, way.recovered, get_parent().global_position)
	cover.locked = false
	var leaf: Node3D = get_parent()
	if way.breaks and torn_off:
		Sounds.play(Surface.of(leaf).broken, leaf.global_position, leaf)
		_tear_off()
	elif opens_cover:
		cover.open(by)
	if not way.breaks:
		Sounds.play(undone, leaf.global_position, leaf)
	if model:
		model.queue_free()
	queue_free()


## Pulled off or kicked out, the wreck always lands on the outside.
func _tear_off() -> void:
	var leaf: Node3D = get_parent()
	var wreck: LooseProp = torn_off.instantiate()
	cover.get_parent().add_child(wreck)
	wreck.global_transform = leaf.global_transform
	cover.remove_panels()
	wreck.wake()
	wreck.linear_velocity = cover.global_basis * outside
