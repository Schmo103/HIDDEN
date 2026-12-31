class_name WoundKind
extends Resource
## One sort of injury: how bad it is, what it needs and how long it takes to heal.
## The numbers are for the worst case. A lighter wound counts for less.

## What can be done for a wound. An item can offer several of these.
enum Care { BANDAGE = 1, CLEAN = 2, STITCHES = 4, SPLINT = 8 }

const CARE_NAMES: Dictionary[int, String] = {
	Care.STITCHES: "Stitch",
	Care.CLEAN: "Clean",
	Care.SPLINT: "Splint",
	Care.BANDAGE: "Bandage",
}

@export var name := "Wound"
## Heard at the moment it happens, such as a bone that breaks. Most wounds have none.
@export var sound: SoundDef
## Health lost at the moment it happens.
@export_range(0.0, 100.0, 0.5) var damage := 10.0
## Health lost through bleeding, until it is closed.
@export_range(0.0, 60.0, 0.5, "suffix:per min") var bleeding := 0.0
## Everything it needs before it heals properly.
@export_flags("Bandage:1", "Clean:2", "Stitches:4", "Splint:8") var needs := 0
## Time to heal once it has all of that.
@export_range(0.5, 120.0, 0.5, "suffix:min") var healing_minutes := 5.0
## How much it gets in the way. On a leg this is the part of the walking speed that is lost.
@export_range(0.0, 1.0, 0.05) var hindrance := 0.0
