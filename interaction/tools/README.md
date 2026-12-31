# Tools

What takes which tool. Nothing here is code to change: open a file in `jobs/` and edit it in the Inspector.

| Part | What it is |
| --- | --- |
| `Tool.Kind` | The kinds of tool: screwdriver, crowbar, hammer, wrench, axe, saw, knife and bare hands |
| `ToolJob` | One file in `jobs/`: all the ways to do something, best one first |
| `ToolWay` | One of those ways: the tool, the word in the prompt, how long it takes, how much survives and what it sounds like |
| `ToolTask` | Base of everything that takes a tool. Finds the tool in the hands, or takes it out of a bag |
| `Breakable` | Breaks down for parts. See `inventory/README.md` |
| `Fastening` | Keeps an `Openable` shut: the screws of a grate, the weight of a manhole, boards on a door |

| Job | Used by | Tools, and the share of the parts they save |
| --- | --- | --- |
| `timber` | Beds, dressers, tables, shelves, sofas | Screwdriver 100% (slow), crowbar 75%, saw 75%, hammer 50%, axe 50% (fast) |
| `machine` | Computers, TVs, fridges, lamps, office chairs | Screwdriver 100%, crowbar 50% |
| `steel` | Lockers, steel shelves, bunk beds, stoves, drums | Wrench 100%, crowbar 50% |
| `plumbing` | Toilets, basins, baths, gas meters | Wrench 100%, hammer 50%, crowbar 50% |
| `fabric` | Curtains, rugs, futons, sandbags | Knife 100%, bare hands 75% (slow) |
| `crate` | Supply crates | Crowbar 100%, hammer 75%, axe 50% |
| `screwed_grate` | Vent grates | Screwdriver, or a crowbar that tears the grate off for good |
| `heavy_lid` | Manholes | Crowbar |
| `nailed_boards` | Boarded-up doors | Crowbar, hammer, axe |
| `flatten` | Pots and kettles in the hand | Hammer |

Food and supplies inside a prop (`contents`) always come out whole.

## Making something take a tool

- A prop: choose a `job` on its `Breakable`. Without one, bare hands are enough.
- Something that opens: add a `Fastening` to the body that moves, above its `Interactable`. Set `cover` to the
  door and choose the `job`. `way_from_inside` lets people who are already inside out without a tool.
