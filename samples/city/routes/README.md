# Secret routes

Ways through the city that are not doors and stairs, from easiest to hardest to find. Each kit is made of
pieces that snap end to end. A straight piece starts at its origin and runs along its own -Z.

| Kit | Pieces | Size | How to get in |
| --- | --- | --- | --- |
| Vents, `../vents/` | duct, corner, tee, drop, shaft, port | 0.9 m inside, 1 m cubes | `vent_port` in a wall. Crawl with C |
| Sewer, `../sewer/` | straight, corner, tee, cross, end | 5 m wide, 8 m junctions | `street_24m_manhole`, then `sewer_shaft` down to `sewer_manhole_4m` |
| Bunker, `../bunker/` | corridor, junctions, rooms, blast door | 3 m wide, 4 m junctions, 8 m rooms | `sewer_end_secret`, or a locked `LiftLanding` |

The routes themselves are the scenes in this folder. The sample valley places one of each under
`SecretRoutes`, 6.5 m and 15.5 m below the street.

- A wall with a vent needs a hole: use the `_vent` walls in `../kit/walls/`.
- A port that leads nowhere gets a `vent_louvre` on the outside.
- Lay the kit pieces of a tunnel on render layer 3, which the sun ignores. They already are.
- Give every underground route an `Area3D` on physics layer 5, "Underground". While the camera is in it,
  `LightingRig` switches off the sun and the haze of the valley.
