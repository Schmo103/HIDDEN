@abstract
class_name ToolTask
extends Interactable
## An Interactable that takes the right tool. Holding E does the job with whatever tool is in the
## hands. When that tool is still in a bag, E takes it out first.

## Which tools work. Leave empty for something that anybody can do with bare hands.
@export var job: ToolJob


func prompt_for(by: Node3D) -> String:
	if job == null:
		return prompt
	var way := way_for(by)
	if way:
		return _describe(way)
	var put_away := _tool_put_away(by)
	if put_away:
		return "Take out %s" % put_away.item.name.to_lower()
	return "%s needs %s" % [_subject().capitalize(), job.needed()]


func seconds_for(by: Node3D) -> float:
	var way := way_for(by)
	if job == null:
		return hold_seconds
	return hold_seconds * way.time / Inventory.of(by).tool_speed(way.tool) if way else 0.0


func work_sound_for(by: Node3D) -> SoundDef:
	var way := way_for(by)
	return Inventory.of(by).work_sound(way) if way else null


func can_use(by: Node3D) -> bool:
	return job == null or way_for(by) != null or _tool_put_away(by) != null


func use(by: Node3D) -> void:
	if job == null or way_for(by):
		used.emit(by)
	elif _tool_put_away(by):
		Inventory.of(by).hold(_tool_put_away(by))


## How somebody would do it now, or null when they cannot, or when it takes no tools at all.
func way_for(by: Node3D) -> ToolWay:
	var inventory := Inventory.of(by)
	return job.way_for(inventory) if job and inventory else null


## Name of the thing, for the prompt.
@abstract func _subject() -> String


func _describe(way: ToolWay) -> String:
	return "%s %s" % [way.verb, _subject()]


func _tool_put_away(by: Node3D) -> ItemStack:
	var inventory := Inventory.of(by)
	return job.tool_put_away(inventory) if inventory else null
