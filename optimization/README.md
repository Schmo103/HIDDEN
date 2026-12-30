# Optimization

Only draws what the player can see, in as much detail as they can see it. None of it changes
collision or gameplay, so anything hidden can still be walked on, opened or destroyed.

| What is skipped | How | Where |
| --- | --- | --- |
| Behind the camera | Godot does this by itself | nothing to set up |
| Behind a wall | `OccluderInstance3D` box inside each solid wall and floor | kit pieces in `samples/city/kit/` |
| Small things far away | Visibility Range on the mesh | each prop's scene |
| Whole buildings far away | `DetailGroup` swaps in a `FarModel`, a baked copy of the outside | root of each building |
| Sun shadows of indoor things | `IndoorGroup`, until the camera is in or beside the room | root of each room or flat |
| Small on screen | Godot's own mesh LOD, made on import | every imported model |

`levels/building.tres` sets the distance at which every building in the game swaps.

## Adding things

- **A prop:** set Visibility Range > End on its mesh. Collision stays on.
- **A solid wall or floor:** add an occluder box a little smaller than the wall. Never cover a window or a door.
- **A room:** attach `indoor_group.gd` to its root node.
- **A building:** attach `detail_group.gd` to the root and give it `building.tres`. Add a `FarModel` node,
  set Source to the outside of the building, press **Bake**, and set it as the root's Far Model.
  Bake again whenever the outside changes.
- **To check a building's occluders:** add an `OccluderCheck` node to it and press **Check**. It lists
  boxes that stick out of their wall, which make things vanish. Remove the node afterwards.

## In the editor

A building with a `FarModel` that is placed in a map is only that model in the editor. Godot goes through
every node of a scene on many edits, and the thousands inside a building made each of them freeze.
Open the building's own scene to work inside it. The game always has everything, and the map's file does
not change. Turn on Editable Children, save, and reopen the map to load the inside of one building.

Other placed scenes drop far details and indoor shadows. The scene that is open shows everything.
`PlacedScene` tells them apart.

## Things that change during the game

- Nodes added to a building join its `DetailGroup` by themselves.
- When a building is damaged, call `drop_far_model()` on its root, since the baked copy shows it whole.
- Occluders are children of their wall, so destroying the wall removes its occluder too.

## Measuring

`render_stats.gd` on a `Label` shows frame times, draw calls and triangles. In the sample valley, F3
hides it and F4 turns occlusion culling off and on.
