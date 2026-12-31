class_name Surface
extends PhysicsMaterial
## What something is made of, and what that sounds like: to walk on, to land on, to knock over and to
## take apart. Set it on a body under Physics Material Override. A body without one is stone.

const DEFAULT := "res://sound/surfaces/stone.tres"

@export_group("Underfoot")
@export var step: SoundDef
@export var crawl: SoundDef
@export var landing: SoundDef

@export_group("As a thing")
## It falls over, hits something or gets thrown.
@export var hit: SoundDef
## It is broken down for parts or torn off.
@export var broken: SoundDef

@export_group("All around")
## What a tight space with walls of this sounds like. Only a vent has one so far.
@export var ambience_within: Ambience


## What a body is made of.
static func of(body: Node) -> Surface:
	var found: Surface = null
	if body is StaticBody3D or body is RigidBody3D:
		found = body.physics_material_override as Surface
	return found if found else load(DEFAULT)
