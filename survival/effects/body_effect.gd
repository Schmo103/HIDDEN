@abstract
class_name BodyEffect
extends Resource
## What an item does to the Body of whoever uses it.

## What using it is called, for example "Eat".
@export var verb := "Use"
@export_range(0.0, 20.0, 0.1, "suffix:s") var seconds := 2.0


## True when it would do any good now.
@abstract func helps(body: Body) -> bool


@abstract func apply(body: Body) -> void
