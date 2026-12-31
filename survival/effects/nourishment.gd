class_name Nourishment
extends BodyEffect
## Something to eat or drink.

## Out of 100.
@export_range(0.0, 100.0, 1.0) var food := 0.0
## Out of 100. Below zero it makes thirsty.
@export_range(-50.0, 100.0, 1.0) var water := 0.0

## So that nothing is wasted on someone who is nearly full.
const ROOM_NEEDED := 5.0


func helps(body: Body) -> bool:
	return (
		food > 0.0 and body.food < Body.FULL - ROOM_NEEDED
		or water > 0.0 and body.water < Body.FULL - ROOM_NEEDED
	)


func apply(body: Body) -> void:
	body.food += food
	body.water += water
