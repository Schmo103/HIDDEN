# Survival

Keeps a character alive, or not: health, food, water and stamina, and the wounds on each part of the body.

| Folder | What is in it |
| --- | --- |
| `survival/` | The rules: `Body` with its `BodyPart` nodes, `Wound`, and `FallDamage` |
| `survival/wounds/` | One resource per kind of wound: its damage, bleeding, care and healing time |
| `survival/effects/` | What an item does to the body: `Nourishment`, `Treatment` and `Painkiller` |
| `survival/ui/` | The health screen, the bars in the corner, the red edges and the death screen |
| `debug/` | The debug switch |

## Debug mode

F1 switches it, and F2 takes all enemies out while it is on. While it is on, nobody gets hungry, tired or hurt, and turning it on heals everything.
The game starts with it on. To change that, open `debug/debug_mode.tscn` and untick **Is On**.

## Changing the balance

- **Hunger, thirst, stamina and healing:** the `Body` node in `body.tscn`.
- **Falls:** the `FallDamage` node in `fall_damage.tscn`. It lists which wounds a fall causes from which
  height, where they land and when they are at their worst.
- **A kind of wound:** its file in `wounds/`. The numbers are for the worst case.
- **Food and medicine:** the item's file in `items/`, under Survival.

## Adding things

- **A wound:** make a `WoundKind` in `wounds/`. To cause it, call
  `body.hurt(body.part(&"LeftHand"), kind, severity)`. `Body.of(character)` finds the body.
- **Food or medicine:** give the item an `effect` and, for more than one portion, `uses`. Set its `use`
  to a `BodyUse` too, so that a click works while it is in the hand.
- **A body part:** add a `BodyPart` to `body.tscn`, and a shape with the same name to `ui/body_figure.tscn`.

## Wounds

Every wound needs some care: a bandage, cleaning, stitches or a splint. Until it has all of that it heals
slowly, or not at all when it is the stitches or the splint that are missing. A dirty wound gets infected
after six minutes. Health only comes back while nothing bleeds and there is enough food and water.

## Playing online

Not synced yet. Everything goes through `hurt()`, `use()` and `treat()` on `Body`. The host should run
those and send the result.
