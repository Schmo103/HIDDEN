# Inventory

Every loose thing in the game is either picked up or broken down for parts. What a character carries
lies in grids, where each item covers the cells of its own shape.

| Folder | What is in it |
| --- | --- |
| `items/` | One resource per item, grouped by kind, with its icon. Parts, supplies and bags also have their scene here |
| `inventory/` | The rules: `Inventory`, `InventoryGrid`, `ItemStack` and the two nodes for props |
| `inventory/hands/` | The two hands: what the keys do, what is seen in front of the camera and at the bottom of the screen |
| `inventory/uses/` | One small script for every kind of thing that a click can do with an item |
| `items/effects/` | Scenes that uses put in the world: boards, a rope, fog, a painted mark |
| `inventory/ui/` | The screen. Colours, fonts and the cell size are in `theme.tres` |
| `inventory/icon_studio/` | Makes the icons |

## Adding an item

1. Make the scene that lies in the world, with `LooseProp` on its root. Set the mass.
2. Create an `ItemData` resource in `items/`, or a `BagData` for something worn on the back. Fill in the
   name and weight, choose the scene, and draw the shape with one line per row:

   ```
   XX
   .X
   .X
   ```
3. Open `icon_studio/icon_studio.tscn`, choose the item and press **Bake icon**. Change the item's
   Icon Angle and bake again until it looks right.
4. Add a `Collectable` node to the scene and give it the item. Set `count` for several at once.

## Hands

Items are held in the left hand, the right hand, or both (`two_handed`). One of the hands is active, and its
item is the active item.

| Key | What it does |
| --- | --- |
| 1, 2, X or the mouse wheel | Choose the active hand |
| Click | Use the active item, hold for things that take a while |
| Right click | Throw it |
| Q | Put it down, upright on whatever you look at |
| G | Put it away |
| F | Torch on or off, from the bag if needed |
| E, on something that needs a tool | Use the tool, or take it out of the bag first. Either hand will do |
| 1 or 2 in the inventory | Take the item under the mouse in that hand |

Tools go to a free hand when picked up. So does anything that fits nowhere else.

In the Inspector of an item, under **In The Hands**: `two_handed`, `tools` and `tool_speed` for what it can do
with E, `use` for what a click does, and `grip` and `hold_angle` for how it looks in the hand.

A new kind of use is a script in `uses/` that extends `ItemUse`: `problem()` says why it cannot be used now,
and `apply()` does it. `Inventory.use_up()` takes part of the item's `charge`, for batteries and portions.

## Things that break down

Add a `Breakable` node to the body of the prop. Set the label, how long the key is held (`hold_seconds`),
the parts it gives, the `contents` that were kept inside, and the `job` that says which tools work. The jobs
are listed in `interaction/tools/README.md`. Parts that do not fit in the inventory land on the floor.

What a prop sounds like comes from the `Surface` on its body. See `sound/README.md`.

## Carrying

Put an `Inventory` node under a character and point `view` at the camera. The pocket size and the weight
limits are in its Inspector. Above the comfortable weight the character gets slower, and nothing can be
picked up beyond the maximum. A bag keeps its contents when it is dropped.

## Not breakable yet

Signs, awnings, ducts, downpipes, roof plant, the radio mast and the water tank belong to buildings,
so they wait for building destruction.

## Playing online

Not synced yet. Every change goes through `take()`, `move()`, `hold()`, `use_up()` and `drop()` on `Inventory`, and through the
`used` signal of `Collectable` and `Breakable`. The host should run those and send the result.
