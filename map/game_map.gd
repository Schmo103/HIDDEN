@tool
class_name GameMap
extends Node3D
## The root of every map. A map is an ordinary scene: open it, move things, save it.
## New ones are copies of new_map.tscn, made with the New button of the map editor.

@onready var land: Terrain3D = $Land
@onready var plants: Node3D = $Plants
@onready var roads: Node3D = $Roads
@onready var buildings: Node3D = $Buildings
@onready var tunnels: Node3D = $Tunnels
@onready var props: Node3D = $Props


## The height of the land, or 0 where there is none.
func land_height(at: Vector3) -> float:
	var height := land.data.get_height(at)
	return 0.0 if is_nan(height) else height
