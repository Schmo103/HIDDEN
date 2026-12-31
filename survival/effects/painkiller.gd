class_name Painkiller
extends BodyEffect
## Makes wounds get less in the way for a while. It does not heal them.

@export_range(0.5, 60.0, 0.5, "suffix:min") var minutes := 6.0


func helps(body: Body) -> bool:
	return is_zero_approx(body.numb_minutes) and not body.all_wounds().is_empty()


func apply(body: Body) -> void:
	body.numb_minutes = minutes
