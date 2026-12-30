# Optimization

Only draws what the player can see, in as much detail as they can see it. None of it changes
collision or gameplay, so anything hidden can still be walked on, opened or destroyed.

| What | How | Where |
| --- | --- | --- |
| Behind the camera | Skipped by Godot | nothing to set up |
| Behind a wall | `OccluderInstance3D` boxes inside solid walls and floors, kept under an `OccluderGroup` | building scenes |
| Too far to notice | `DetailGroup` hides everything below it, at the distance in its `DetailLevel` | buildings, rooms, furniture |
| Far buildings | `FarModel`, a baked copy without the rooms | building scenes |
| Small on screen | Godot's own mesh LOD, made on import | every imported model |

Change a distance for the whole game in `levels/`: `building.tres`, `furniture.tres`, `clutter.tres`.

## Adding a building

1. Attach `detail_group.gd` to the root node and give it `building.tres`.
2. Add a `FarModel` node, set Source to the building's meshes, and press **Bake**. Then set it as the
   root's Far Model.
3. Add an `OccluderGroup` with a box inside each solid floor and wall, one node per floor. Press
   **Check** to find boxes that stick out. A box over a window or a doorway makes things vanish.
4. Put furniture under its own `DetailGroup` with `furniture.tres`.

Bake and check again whenever the building's shape changes.

## Things that change during the game

- Added nodes join their `DetailGroup` by themselves.
- When a building is damaged, call `drop_far_model()` on its root, since the baked copy shows it whole.
- When a wall or floor is destroyed, free its occluder too. Otherwise it keeps hiding what is behind it.

## Measuring

`render_stats.gd` on a `Label` shows frame times and triangle counts. In the sample valley, F3 hides it
and F4 turns occlusion culling off and on.
