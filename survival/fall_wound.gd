class_name FallWound
extends Resource
## One injury that a fall can cause.

@export var kind: WoundKind
## Names of BodyPart nodes. One of them gets it, at random.
@export var where: Array[StringName] = []
## Falls lower than this do not cause it.
@export_range(0.0, 30.0, 0.5, "suffix:m") var from_height := 3.0
## At this height it is as bad as it gets.
@export_range(0.0, 30.0, 0.5, "suffix:m") var worst_height := 8.0


## How bad it is after a fall, from 0 to 1.
func severity(height: float) -> float:
	if height < from_height:
		return 0.0
	return clampf(remap(height, from_height, worst_height, 0.3, 1.0), 0.3, 1.0)
