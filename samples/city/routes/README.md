# Secret routes

Ways through the city that are not doors and stairs, from easiest to hardest to find. Each kit is made of
pieces that snap end to end. A straight piece starts at its origin and runs along its own -Z.

| Kit | Pieces | Size | How to get in |
| --- | --- | --- | --- |
| Vents, `../vents/` | duct, corner, tee, cross, drop, shaft, port, frame | 0.9 m inside, 1 m cubes | `vent_port` in a wall, or a `vent_drop` in a ceiling: open the grate, jump and climb in. Crawl with C |
| Sewer, `../sewer/` | straight, corner, tee, cross, end | 5 m wide, 8 m junctions | `street_24m_manhole`, then `sewer_shaft` down to `sewer_manhole_4m` |
| Bunker, `../bunker/` | corridor, junctions, rooms, blast door | 3 m wide, 4 m junctions, 8 m rooms | `sewer_end_secret`, or a locked `LiftLanding` |

The routes themselves are the scenes in this folder. The sample valley places one of each under
`Tunnels`, 6.5 m and 15.5 m below the street.

- A wall with a vent needs a hole: use the `_vent` walls in `../kit/walls/`.
- Ducts stay hidden in every room: only the grates show. The storeys of a tower are 5 m apart: 3.65 m of room,
  then a layer for the vents above the ceiling. Use the `_tall` walls and the `_vents` ceilings of the kit.
- The low halls, kitchens and bathrooms of the flats have the lowered ceilings of `../kit/ceilings/` instead.
  `../vent_fittings/vent_casing.tscn` hides the shaft in a fan room.
- A grate in a ceiling or a wall lets a player climb in once it is open. `ClimbOpening` does that.
- `../vent_fittings/vent_exit.tscn` leads a duct out through an outside wall. The wall needs a `_vent` version.
- `../vents/` holds only pieces that snap together, because the Tunnels tool of the map editor offers all of them.
  The fan, the exit and the steps are in `../vent_fittings/`.
- `vent_step` shifts a duct 84 cm sideways as it comes out of a wall.
- A port that leads nowhere gets a `vent_louvre` on the outside.
- Lay the kit pieces of a tunnel on render layer 3, which the sun ignores. They already are.
- Give every underground route an `Area3D` on physics layer 5, "Underground". While the camera is in it,
  `LightingRig` switches off the sun and the haze of the valley.

## Vents inside buildings

| Scene | What it is |
| --- | --- |
| `../apartment_block/flats/flat_vents.tscn` | The vents of one flat: a trunk from side to side, grates into every room, with a grate in the hall to climb up through |
| `../tower_retract/floors/floor_vents.tscn` | A ring around the core of a tower floor, with drops into the rooms and a grate in the stairwell |
| `../apartment_block/apartment_vents.tscn` | Joins the flats and the fan rooms, leads outside through the end walls, and closes the ends that lead nowhere |
| `../apartment_block/fan_room.tscn` | The space above the entrance hall with a `vent_fan`. Only on storeys that are joined to the vents |
| `alley_vent.tscn` | The shaft between the apartment block and the tower |

`Spinner` turns the blades of the fan. Its speed is in the Inspector, and `is_on` lets the fan run down.
Pipes for machine rooms and tunnels are in `../pipes/`.
