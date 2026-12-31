class_name Ambience
extends Resource
## What a kind of place sounds like: what always goes on there, and what happens now and then.

## These play all the time, without a place they come from.
@export var beds: Array[SoundDef] = []
## Now and then one of these is heard from somewhere around the listener.
@export var details: Array[SoundDef] = []
## Shortest and longest time between two details, in seconds.
@export var seconds_between := Vector2(8.0, 30.0)
## How much a place like this echoes. A bigger space echoes more.
@export_range(0.0, 1.0, 0.01) var echo := 0.2
## How much of the open air can still be heard there.
@export_range(0.0, 1.0, 0.01) var outdoors_heard := 0.0
