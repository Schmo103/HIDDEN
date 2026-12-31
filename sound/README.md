# Sound

Everything the game can be heard doing. All recordings are real ones, made by people: see `CREDITS.md`.

**To listen to all of them, open `sound_board.tscn` and press F6.**

| Folder | What is in it |
| --- | --- |
| `library/` | The sounds. Every `SoundDef` file, such as `steps/wood.tres`, sits next to a folder with its recordings |
| `surfaces/` | What things are made of: how they sound to walk on, knock over and break |
| `doors/` | One `OpeningSounds` for each kind of door, lid and hatch |
| `ambience/` | What places sound like: day, night, inside, vent, sewer, bunker |
| `character/` | What a player can be heard doing. `character_sounds.tscn` is part of the player |
| `buses.tres` | The mixer. Open it in the Audio panel at the bottom of the editor. The Ambience fader sets how loud all surroundings are |

## Changing a sound

- **Another recording:** drop a `.wav` or `.ogg` in the sound's folder, or delete one. All files in there take turns.
- **Louder, higher, further:** open its `.tres` in `library/`. `range_m` is how far players hear it.
  `noise_m` is how far away it gives somebody away to things that hunt by ear.
- **A new sound:** make a folder with recordings, and a new `SoundDef` next to it that points to the folder.

## Giving something a sound

| Thing | What to do |
| --- | --- |
| A new prop, floor or wall | Set **Physics Material Override** on its body to a file from `surfaces/`. Without one it is stone |
| A floor or road in the map editor | Its `Finish` has a `surface` |
| A new door | Choose its `sounds` from `doors/` |
| A machine that hums | Add a `LoopingSound` node where the hum comes from, and set `def` |
| A tool or a way to use it | `sound` on the `ToolWay` in `interaction/tools/jobs/`, or `work_sound` on the item |
| Something to eat, read or use | `sound` on the item's Effect or Use |
| A special place | Add a `SoundZone` with a `CollisionShape3D`, and set its `ambience` |
| Water to wade through | An `Area3D` on physics layer 6, "Water", with its top at the surface |
| Anything else, in code | `Sounds.play(sound, global_position, self)` |

## How it is heard

- **Walls:** every wall, floor or shut door between a sound and the listener makes it quieter and duller.
- **Places:** `Surroundings` feels out the space around the listener four times a second. It works out by itself
  whether they are outside, in a room or in a vent, how big the space is and how much it echoes. New buildings
  need nothing. Sewers and bunkers have a `SoundZone`.
- **Footsteps** follow the stride and the ground. Crouching is much quieter than walking, and sprinting is loudest.
- **Falling things** sound as hard as they hit, and heavy ones sound deeper.

## For aliens that listen

`Sounds.noise_made(at, reach, maker)` is sent for every noise that could give somebody away. `reach` is how many
metres away it can be heard, and already counts sneaking and how hard something fell. The [aliens](../aliens/README.md)
hunt by it.

## Playing online

Nothing has to be sent. Every player's game makes the sounds of what it sees happen. Other players need a
`CharacterSounds` of their own, which follows the same signals.
