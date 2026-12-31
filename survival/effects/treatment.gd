class_name Treatment
extends BodyEffect
## Something that takes care of a wound. One use gives one kind of care.

@export_flags("Bandage:1", "Clean:2", "Stitches:4", "Splint:8") var care := 0


func helps(body: Body) -> bool:
	return body.worst_wound(care) != null


## Gives the most urgent wound the first thing it needs.
func apply(body: Body) -> void:
	var wound := body.worst_wound(care)
	for each: int in WoundKind.CARE_NAMES:
		if care & each and wound.is_missing(each):
			body.give_care(wound, each)
			return
