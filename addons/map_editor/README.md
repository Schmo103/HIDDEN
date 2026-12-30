# Map Editor

The **Map** panel on the left side of the Godot editor. It makes and edits maps in the 3D view.
Everything it makes is a normal node in a normal scene, so you can also select it, move it and change
it in the Inspector. Ctrl+Z undoes every step.

## Start

1. Press **New map**, give it a name, a size and a shape. It is saved in `maps/<name>/`.
2. Choose a tool. The box at the bottom of the panel says what the mouse and keys do right now.
3. Move the camera with the right mouse button as always. Esc puts the tool away.
4. Press F6 to walk through the map from its `PlayerStart`.

**Open** works on every map, and on `samples/showcase/sample_valley.tscn`, the demo map with every asset.
Big buildings show only their outside while you edit a map, because their thousands of parts made the
editor freeze. Open the building's own scene to work inside it. Playing the map shows everything.

| Tool | What it does |
| --- | --- |
| Land | Raise, lower, smooth, flatten, ramps, paint, holes, and more or less land |
| Plants | Plant or clear with a brush, or grow the whole map by rules from a seed |
| Place | Every building, prop, piece of furniture and creature, with pictures and a search |
| Build | Draw your own buildings: rooms, walls, floors, stairs, doors, windows, holes, paint |
| Roads | Draw a road point by point. The land is levelled under it |
| Tunnels | Sewers, bunkers and vents that snap together at their open ends |

Keys: `[` `]` brush size, `R` turn, `Q` `E` lower and lift, `X` remove, Page Up and Page Down change
the floor of a building.

## Adding things

New files show up in the panel by themselves.

| To add | Save it in |
| --- | --- |
| Something to place | a scene anywhere in `samples/` |
| A wall or floor finish | a `Finish` in `map/buildings/finishes/` |
| A plant | a `PlantKind` in `map/plants/kinds/` |
| A road | a `RoadStyle` in `map/roads/styles/` |
| A set of tunnel pieces | a `PieceKit` in `addons/map_editor/kits/` |
| Your own building | press **Save to library** in the Build tool |

Tunnel pieces need no setup: the open ends are found by looking at the model. A piece has its origin
on its middle line, at one end or in the centre of a junction.

## How it is built

- `core/` is shared by all tools: the session (scene, undo, layers), mouse picking, the preview, and the
  bridge to Terrain3D. `quiet_buildings.gd` keeps outlines out of placed buildings.
- `tools/` has one script for each tool. A tool only gets the mouse and the keys.
- `dock/` is the panel, made of scenes: one page for each tool in `dock/pages/`.

What the tools make lives in `map/` and works without this add-on.
