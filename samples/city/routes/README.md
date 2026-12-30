# Secret routes

Ways through the city that are not doors and stairs, from easiest to hardest to find. Each kit is made of
pieces that snap end to end. A straight piece starts at its origin and runs along its own -Z.

| Kit | Pieces | Size | How to get in |
| --- | --- | --- | --- |
| Vents, `../vents/` | duct, corner, tee, cross, drop, shaft, port, frame | 0.9 m inside, 1 m cubes | `vent_port` in a wall, or a `vent_cupboard`. Crawl with C |
| Sewer, `../sewer/` | straight, corner, tee, cross, end | 5 m wide, 8 m junctions | `street_24m_manhole`, then `sewer_shaft` down to `sewer_manhole_4m` |
| Bunker, `../bunker/` | corridor, junctions, rooms, blast door | 3 m wide, 4 m junctions, 8 m rooms | `sewer_end_secret`, or a locked `LiftLanding` |

The routes themselves are the scenes in this folder. The sample valley places one of each under
`SecretRoutes`, 6.5 m and 15.5 m below the street.

- A wall with a vent needs a hole: use the `_vent` walls in `../kit/walls/`.
- Ducts stay hidden in every room: only the grates show. `../kit/ceilings/` has the lowered ceilings that
  cover them, with an opening for each grate, and `../vent_fittings/vent_casing.tscn` hides the shaft in a
  fan room. They hang below the normal ceiling, so storeys and stairs keep their height.
- `../vents/` holds only pieces that snap together, because the Tunnels tool of the map editor offers all of them.
  The fan, the cupboards and the steps are in `../vent_fittings/`.
- `vent_step` shifts a duct 84 cm sideways as it comes out of a wall.
- A port that leads nowhere gets a `vent_louvre` on the outside.
- Lay the kit pieces of a tunnel on render layer 3, which the sun ignores. They already are.
- Give every underground route an `Area3D` on physics layer 5, "Underground". While the camera is in it,
  `LightingRig` switches off the sun and the haze of the valley.

## Vents inside buildings

| Scene | What it is |
| --- | --- |
| `../apartment_block/flats/flat_vents.tscn` | The vents of one flat: a trunk from side to side, grates into every room, a cupboard in the hall to climb up |
| `../tower_retract/floors/floor_vents.tscn` | A ring around the core of a tower floor, with drops into the rooms and a cupboard behind the core |
| `../apartment_block/apartment_vents.tscn` | Joins the flats and the fan rooms, and closes the ends that lead nowhere |
| `../apartment_block/fan_room.tscn` | The space above the entrance hall with a `vent_fan`. Only on storeys that are joined to the vents |
| `alley_vent.tscn` | The shaft between the apartment block and the tower |

`Spinner` turns the blades of the fan. Its speed is in the Inspector, and `is_on` lets the fan run down.
Pipes for machine rooms and tunnels are in `../pipes/`.
