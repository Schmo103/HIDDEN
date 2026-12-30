class_name LooseProp
extends RigidBody3D
## A prop that can be bumped, knocked over and pushed around.
##
## It starts frozen, which costs nothing and keeps it exactly where it was placed. The first touch
## wakes it, together with whatever stands on it. For online play only awake props have to be shared.

const PROP_LAYER := 4
## Things resting this close above a prop count as standing on it.
const RESTING_GAP := 0.08


func _ready() -> void:
	freeze = true
	body_entered.connect(_on_body_entered)


## Lets physics move it from now on.
func wake() -> void:
	if not freeze:
		return
	freeze = false
	contact_monitor = true
	max_contacts_reported = 6
	wake_props_on(self)


## Pushes it towards a velocity, as hard as somebody with this mass can.
func shove(velocity: Vector3, pusher_mass: float, at: Vector3) -> void:
	wake()
	var share := pusher_mass / (pusher_mass + mass)
	var missing := velocity * share * share - linear_velocity.project(velocity.normalized())
	if missing.dot(velocity) <= 0.0:
		return
	# Light things tip over where they are hit. Heavy ones slide, as if pushed at their middle.
	var middle := to_global(center_of_mass)
	at.y = lerpf(at.y, middle.y, clampf(mass / pusher_mass, 0.0, 1.0))
	apply_impulse(missing * mass, at - global_position)


## Wakes everything that stands on a body, for example because the body is about to disappear.
static func wake_props_on(body: CollisionObject3D) -> void:
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = PROP_LAYER
	query.exclude = [body.get_rid()]
	for owner_id in body.get_shape_owners():
		query.shape = body.shape_owner_get_shape(owner_id, 0)
		query.transform = body.global_transform * body.shape_owner_get_transform(owner_id)
		query.transform.origin.y += RESTING_GAP
		for hit in body.get_world_3d().direct_space_state.intersect_shape(query):
			if hit.collider is LooseProp and hit.collider.global_position.y > body.global_position.y + 0.02:
				hit.collider.wake()


func _on_body_entered(body: Node) -> void:
	if body is LooseProp:
		body.wake()
