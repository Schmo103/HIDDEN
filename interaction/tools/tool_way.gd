class_name ToolWay
extends Resource
## One way to do a ToolJob: with which tool, how fast, and how much of the thing survives it.

@export var tool := Tool.Kind.SCREWDRIVER
## What the prompt says, for example "Unscrew".
@export var verb := "Take apart"
## Compared with the time the thing itself asks for. 2 takes twice as long.
@export_range(0.1, 5.0, 0.05) var time := 1.0
## Part of the materials that is left over. A crowbar bends what a screwdriver leaves whole.
@export_range(0.0, 1.0, 0.05) var recovered := 1.0
## What the work sounds like. A tool can have a sound of its own, such as a power drill.
@export var sound: SoundDef
## Forces it: whatever was kept shut this way is torn off and never shuts again.
@export var breaks := false
