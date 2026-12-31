@tool
class_name Finish
extends Resource
## What a wall, floor or ceiling is covered with. Drop new ones into the finishes folder and the
## map editor offers them.

@export var label := ""
@export var material: Material
@export var tint := Color.WHITE
## What it is made of, for footsteps. Only the top of a floor counts. Empty is stone.
@export var surface: Surface
## Metres that one repeat of the texture covers.
@export var tile_size := Vector2(4.0, 4.0)
## For wallpaper and panelling: stretch one repeat from floor to ceiling.
@export var fits_wall_height := false
