@tool
class_name PieceKit
extends Resource
## Pieces that snap together end to end. Save new ones in the kits folder and the Tunnels tool
## offers them.

@export var label := ""
## All scenes in this folder are pieces of the kit.
@export_dir var folder := ""
## How far below the land the first piece goes.
@export_range(0.0, 50.0, 0.5, "suffix:m") var depth := 6.5
## Kits below the ground get a TunnelRoute, which makes them dark.
@export var is_underground := true
