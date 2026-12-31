# Aliens

What aliens think. Their bodies are in `samples/aliens/`, and the `Listener` there is the first basic unit.
Drop its scene into a map that has an `AlienTerritory`, and it roams and hunts by itself. New maps have one.

| Part of the Listener | Does |
| --- | --- |
| `Listener` | the body: walks, stares, stoops below low ceilings, opens its cloak. It decides nothing |
| `Senses` | hears `Sounds.noise_made` and sees people, and remembers the last clue |
| `Brain` | picks one of its children: the first one from the top that wants to happen |
| `Navigation` | Godot's own path finding |
| `Sounds` | steps and voice. The recordings are in `sound/library/aliens/` |
| `DebugLabel` | shows what it is thinking while debug mode (F1) is on. F2 takes all aliens out of the game |

## What it does

1. **Hunt:** it sees somebody, runs at them and strikes. In debug mode strikes do no harm.
2. **Investigate:** it heard something or lost sight of somebody. It freezes, turns its head, goes there,
   searches around and gives up. A new noise draws it away, so a thrown bottle works as bait.
3. **Roam:** it wanders around the place where it started and stops to listen.

Everything is a number in the Inspector of those nodes. How far a sound carries is `noise_m` in its
`SoundDef`, times `sharpness` in `Senses`. Walls cut that down. Crouching carries least, sprinting most.

## AlienTerritory

Works out where aliens can walk when the game starts, so nothing has to be baked after changing a map.
Its box has to cover the part of the map where aliens should be. Aliens climb stairs too, but some of the
highest floors of the towers are out of their reach for now. The box ends just below the ground, so
sewers and bunkers are safe. Vents are too tight for them. They burst through doors, but a locked door
stops them. `aliens_can_open` on a door decides which ones.

## Adding things

- **Something new to do:** a script that extends `AlienBehaviour`, as a child of `Brain`. Its place in the
  list is its urgency. Orders from the alien team fit between Investigate and Roam.
- **Another kind of alien:** give its body the same parts, with other numbers.
- **A new door:** turn on `aliens_can_open`, unless it hides a secret route.
