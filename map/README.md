# Maps

The parts a map is made of. They build themselves from a few numbers, in the editor and in the game.
The [map editor](../addons/map_editor/README.md) makes them, and you can change them in the Inspector.

A map is a scene with a `GameMap` at its root and one node for each layer:

| Layer | Holds |
| --- | --- |
| `Land` | the ground, drawn by Terrain3D. Its files are in the map's `land/` folder |
| `Plants` | one `PlantLayer` for each kind, drawn in chunks. Its files are in `plants/` |
| `Roads` | `MapRoad`, a path that the road follows |
| `Buildings` | finished buildings, and `MapBuilding` for those drawn in the map |
| `Tunnels` | `TunnelRoute`, which makes everything inside it dark |
| `Props` | everything else |

A `MapBuilding` holds a `MapFloor` for each storey, and each of those holds `Slabs`, `Walls`, `Stairs`
and `Inside`. A door, window or vent under a `MapWall` cuts its own hole. Walls close at corners, floors
open for stairs, and storeys stack by themselves.

`LandShape` and the rules in each `PlantKind` make land and forests from a seed. They do not need the
editor, so the game can use them to make maps by itself later.

Walls and floors follow the rules in [optimization](../optimization/README.md): they bring their own
occluders, and buildings saved to the library get their far model.

`land/land.gdshader` is Terrain3D's shader with the painted light of the game.
Terrain3D itself is in `addons/terrain_3d` (version 1.1.0, MIT license), with only the Windows and Linux
files kept. Its own editor panel is switched off, because the map editor takes its place.
