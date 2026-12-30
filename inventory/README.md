# Inventory

Every loose thing in the game is either picked up or broken down for parts. What a character carries
lies in grids, where each item covers the cells of its own shape.

| Folder | What is in it |
| --- | --- |
| `items/` | One resource per item, grouped by kind, with its icon. Parts, supplies and bags also have their scene here |
| `inventory/` | The rules: `Inventory`, `InventoryGrid`, `ItemStack` and the two nodes for props |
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

## Things that break down

Add a `Breakable` node to the body of the prop. Set the label, how long the key is held (`hold_seconds`)
and the parts it gives. Parts that do not fit in the inventory land on the floor.

## Carrying

Put an `Inventory` node under a character and point `hands` at the camera. The pocket size and the weight
limits are in its Inspector. Above the comfortable weight the character gets slower, and nothing can be
picked up beyond the maximum. A bag keeps its contents when it is dropped.

## Not breakable yet

Signs, awnings, ducts, downpipes, roof plant, the radio mast and the water tank belong to buildings,
so they wait for building destruction.

## Playing online

Not synced yet. Every change goes through `take()`, `move()` and `drop()` on `Inventory`, and through the
`used` signal of `Collectable` and `Breakable`. The host should run those and send the result.
