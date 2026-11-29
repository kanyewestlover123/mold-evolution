---
tags: [roblox, siege-engine, throw-seeds]
---
# MapBuilder

> [!info] S1 (Throw Seeds): no slingshot (the pad has a white throw line, a `ThrowSpot` marker and two seed sacks). The six zones are repainted from `Config.Bands`: each has its own ground, cliff colours (`CliffTop`, `CliffDirt`), label colour and a list of props used in turn (sunflowers, fences, flower beds, tall berry trees, berry bushes, cacti, mesas, palms, jungle trees, waterfalls, snowy pines, ice spikes, lava rocks, lava pools). Lava Gardens also gets lava rivers (`LavaRivers`). The pedestal shows seeds. See [[S1 Strip and reskin]].

> [!info] S1 fix (2026-11-14): the fence along the ridge edge is gone. In its place the orange and yellow **throw strip** runs the whole width of the valley edge (`PadZone` is now the whole strip, `ThrowStripDepth` deep), with a white throw line along the front and a seed sack at each end. The model is still called `LaunchPad` so nothing else breaks. The invisible wall still stops anyone falling off.

File: `src/ServerScriptService/MapBuilder.lua`. Builds the whole of World 1 (Green Valley) out of blocks, using the sizes and colours in [[Config]]. Part of [[Siege Engine]], built in [[M1 Map and art kit]].

`Main` (in ServerScriptService) runs it every time the game starts. The **Rebuild Map** button in Studio runs it in the editor.

## What it makes (all inside Workspace > Map)

| Folder | Contents |
| --- | --- |
| Ridge | Checkered grass on the ridge, dirt underneath, fence along the edge with a gap at the launch pad, an invisible wall so players can't fall off |
| Launch | Shared by everyone: the orange/yellow launch pad (`PadZone`), the one slingshot, and the one Sell stall (red awning) |
| Plots | Plot1 to Plot6, facing the walkway. Each has a front yard with the owner's crank station on its glowing ring, the red UPGRADE banner over it, the Ball Shop stall and the pedestal with the dimmed Iron Ball and its price; then the fenced pen with a gate and "Empty Plot" sign |
| Spawn | Spawn point at the back of the walkway, facing the valley |
| Leaderboards | Most Critters, Top Money, Biggest Hit on the back cliff (empty until M5) |
| Valley | Checkered ground coloured per zone, white line and floating name at the start of each zone (Farmland starts at the ridge edge, so it has no line and its name floats 60 studs out), wooden distance signs every 100 studs on both walls ("100" to "5400", A1), decorations along the sides about every 70 studs (hay, trees, cacti, snowy pines, lava rocks, cloud puffs) |
| Cliffs | Stepped dirt cliffs with grass tops and trees around the whole map |
| Sky | Blocky white clouds |

It also sets sunny lighting, and deletes the default Baseplate and SpawnLocation that a new Studio place starts with.

M4: `MapBuilder.SetStation(plot, n)` swaps a plot's crank station and UPGRADE banner for station n, and `MapBuilder.SetPedestal(plot, n)` puts ball n on the pedestal. ShopServer calls these when the owner joins, upgrades, buys a ball or leaves. See [[Balls and training]].

## Layout

Compact, like Throw Food For Animals (changed after the M2 playtest):

- A 30-stud walkway runs from the spawn (back) to the shared launch pad (front, middle of the valley edge).
- 6 plots (6 players per server). Plots 1 to 3 line the left of the walkway, 4 to 6 the right, Plot1 and Plot4 nearest the valley. Each plot is 44 studs along the walkway and 54 deep (18 yard + 34 pen).
- The hub is 138 studs wide and 200 deep. The valley is the same 138 wide.
- The Sell stall sits in the front area, left of the walkway, near the launch pad.
- The ridge edge is at Z = 0. Since Addendum 1 the valley runs out to Z = 5,500, 20 studs below the ridge.
- Zones start at 0, 400, 1,000, 1,800, 2,800 and 4,000 studs (A1).

## Streaming (Addendum 1)

Roblox streaming is on (set in `default.project.json`), so each phone only loads the map near its player. These are **Persistent** models, always loaded on every phone: Ridge, Launch, Spawn, Leaderboards, each Plot, and each zone's line and name (`Valley > Bands > Farmland` ...). The ground tiles, cliffs, props, signs and clouds stream in and out. During a throw, LaunchVisuals asks for the map around the landing spot and just ahead of the ball (see [[Launch client scripts]]). The whole map is about 4,400 parts.

## Hooks for later milestones

- Each plot has `PlotId` and `OwnerUserId` attributes and a `Pen > PenArea` (where critters walk, M3).
- M3 added to each pen: `GateSpot` (where critters run in), a hidden `PenFullSign` over the gate, and the `ExpandSign` on the front fence (its `Price` label is filled in per owner). Sign position: `Config.Map.ExpandSignAcross`.
- `Launch > PadZone` is the shared launch pad (M2).
- Each plot's `CrankStation` has a `StandSpot` and a `StationIndex`; its `UpgradeBanner` has `NextIndex` and text labels `Title`, `NextName`, `NextXp` (M4 swaps the station and updates the banner per owner).
- The slingshot base has `TipLeft`, `TipRight` and `PouchRest` attachments for the pull-back (M2).
- Each band folder has `Start` and `End` attributes (M2 landing, M3 castles).
- Each leaderboard has `Row1` to `Row10` with `Rank`, `Name` and `Value` labels (filled in M5).

## Playtest 4 rebuild (2026-11-14)

The ground was rebuilt to match the reference videos. See [[S1 Strip and reskin]] for the full list.

- **Terrain kit.** Every piece of ground is a "level": a dirt body with a checkered top. `buildTerrain` lists the sections from back to front (back cliff, hub, each zone, far end) and builds each one. Where one level is higher than its neighbour, `cliffFace` adds two-tone dirt blocks and stepped grass teeth.
- **Checker trick.** One slab in the first colour, with thin tiles of the second colour on every other square. Half the parts of a tile-by-tile checker. The thin tiles can't be bumped into.
- **Valley:** channel, middle ledge, top level. Sizes in `Config.Map` (`ChannelHalf`, `LedgeWidth`, `LedgeHeight`, `TopHeight`); a zone can set its own `ChannelHalf` / `LedgeWidth`.
- **Props in four lanes** on each side: `Scatter` (tiny, all over the channel floor), `Props` (channel edges), `Ledge`, `Top`. Each zone lists its own in `Config.Bands`.
- **Hub:** `Map.Ridge` (ground and side steps), `Map.HubDecor` (trees, bushes, flowers, crates). 4 plots.
- **Stalls** scale their height with their size now.
- About 17,000 parts (was 5,200).
