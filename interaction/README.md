# Interaction

Small parts that make things in the world usable. Drop them onto any scene; nothing needs a manager.

| To make | Use | How |
| --- | --- | --- |
| Something the player can use | `Interactable` | Add as a child of its body, connect `used`. `rammed` tells when somebody sprints into it, `aimed_at` when somebody looks at it. Set `hold_seconds` for things that take a while |
| Something to pick up, or break down for parts | `Collectable`, `Breakable` | See `inventory/README.md` |
| Something that takes a tool, or is screwed or nailed shut | `ToolTask`, `Fastening` | See `tools/README.md` |
| A hinged door, grate, hatch or lid | `Door` | Root of the scene, with an `AnimatableBody3D` child named `Leaf`. Optional `SecondLeaf` |
| A sliding or blast door | `SlidingDoor` | Same as `Door`, set `slide` |
| Furniture that gets knocked over | `LooseProp` | Script on a `RigidBody3D` root. It costs nothing until something touches it |
| A ladder | `Ladder` | `Area3D` around the rungs, which are on its -Z side. Stacked ladders climb as one |
| A vent or hatch to climb up into | `ClimbOpening` | `Area3D` just below the lip, with the grate as its `cover`. Works while that is open |
| A lift | `Lift` and `LiftLanding` | See below |

`Door` and `SlidingDoor` share `Openable`: `locked`, `openness` (preview it in the editor), `seconds_to_open`,
and the signals `opened` and `closed`.

## Lifts

Put one `lift.tscn` where the car should run. Put a `lift_landing.tscn` on every floor it should stop at,
exactly above or below the lift. The lift finds its landings by itself, so any number of floors at any
height works. Tick `locked` on a landing to make it a secret floor: the lift only goes there after
somebody has called it from that side.

## The player

`Interactor` is the ray on the camera that finds an `Interactable` and shows its prompt. `BodyPusher`
shoves loose props and rams doors.

## Physics layers

1 World, 2 Characters, 3 Loose props, 4 Buttons, 5 Underground.

## Playing online

Only a little has to be sent: an `Openable`'s `goal`, a `Lift`'s `calls` and `car` height, and the
transform of the loose props that are awake. The host decides and everybody else plays it back.
