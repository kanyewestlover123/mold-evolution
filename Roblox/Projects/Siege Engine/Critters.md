---
tags: [roblox, siege-engine, throw-seeds]
---
# Critters

Critters, carrying, the pen, income and the My Critters panel. Part of [[Siege Engine]], built in [[M3 Castles and critters]] and reworked after playtest 1. Numbers in [[Config]] under `Config.Critters`, `Config.Rarities`, `Config.Mutations`, `Config.WreckingBalls` (Luck), `Config.CritterRelease`, `Config.Pen` and `Config.Income`.

## Catching (copied from Throw Food For Animals)

1. A shot smashes a band's castle. The server rolls a critter from **that band**. Each critter has an `Odds` weight; your **ball's Luck** boosts the rarer ones (Luck 2: one rarity step up is twice as likely, two steps four times...).
2. It rolls a mutation: Rainbow (8x income, 1%), Giant (5x, 2%, twice as big), Golden (3x, 4%).
3. The critter **pops out** where the castle stood. The camera sits low and close in front of it and slowly pulls back while it bounces.
4. Its rarity and "1 in X" odds show at the top, its **name types in** at the bottom with a sparkle burst, then its income, a tilted "NEW!" on a first catch, and "tap to continue".
5. Tap: **white flash**, and you're standing at your pen's gate, **carrying the critter** in your arms (everyone sees it).
6. "Place your critter" shows at the top and a yellow marker floats over your pen. Walk in: **TAP TO PLACE!** shows under you. Tap a spot on the pen floor and the critter hops down there (tap anywhere else and it goes where you stand) and starts wandering. "+$X/s" floats up. (Changed during M5 at the owner's request: there used to be a PLACE button.)
7. You can't fire again while carrying one. Stepping on the launch pad says "Place your critter first!".
8. Mythic catches post a banner for the whole server with your name.

## Farmland odds with each ball (1 in X)

| Ball (Luck) | Chick | Piglet | Cow | Goat |
| --- | --- | --- | --- | --- |
| Rusty (1) | 2 | 3 | 8 | 39 |
| Iron (1.5) | 2 | 3 | 6 | 19 |
| Spiked (2) | 2 | 4 | 5 | 12 |
| Fire (3) | 3 | 4 | 4 | 6 |
| Frost (5) | 4 | 6 | 3 | 3 |
| Titan (8) | 7 | 10 | 3 | 2 |

(`lune run tools/check.luau` prints this table again after any change.)

## Roster (25)

| Band | Critters (rarity, income per second) |
| --- | --- |
| Farmland | Chick (Common, $1), Piglet (Common, $2), Cow (Uncommon, $4), Goat (Rare, $8) |
| Forest | Deer (Uncommon, $12), Fox (Uncommon, $16), Owl (Rare, $28), Bear (Epic, $60) |
| Desert | Meerkat (Rare, $120), Camel (Rare, $180), Scorpion (Epic, $300), Sand Snake (Epic, $450) |
| Snow | Penguin (Rare, $1K), Seal (Epic, $1.5K), Polar Bear (Epic, $2.2K), Yeti (Legendary, $4K) |
| Volcano | Lava Salamander (Epic, $9K), Magma Crab (Epic, $13K), Fire Golem (Legendary, $22K), Phoenix (Mythic, $50K) |
| Cloud | Cloud Sheep (Legendary, $90K), Cloud Bunny (Legendary, $120K), Thunder Bird (Legendary, $180K), Star Pony (Mythic, $300K), Sky Dragon (Mythic, $600K) |

Incomes are first guesses.

## The pen

- 10 slots to start. If it's full when you tap to place: "Pen full!" (also shown over your gate while you carry one). Pick one up in Animals, sell one, or expand.
- The yellow **Expand Pen** sign buys +2 slots: $150, $330, $730, $1.6K... (x2.2 each time, up to 30).
- Critters wander and hop with a "$X/s" tag. Rainbow ones cycle colours. Everyone sees everyone's pen.

## Income

- Paid every second for each critter in your pen. Carried critters don't earn yet.
- Keeps running while you're away, up to 4 hours ("Welcome back!" card). Needs saving (see [[PlayerData]]).

## My Critters panel

- The orange **Animals** button (paw) or the **Sell stall** opens it.
- Top: "Pen 3/10", income per second, **Equip Best** (your best earners go into the pen; a full pen swaps its worst ones out. The one in your hands counts too: it goes in if it's one of the best, otherwise it's picked up, so your hands are free. Changed during M5 at the owner's request.)
- One row per critter: name, rarity, income, where it is (In your hands, In pen, Picked up), **Pick Up** / **Place**, and **Sell** (two taps). The critter in your hands only has Sell; to place it, walk into your pen and tap, or press Equip Best.
- 60 critters at most; a catch past that is sold straight away.

## The parts

> S3: [[S3 implementation]] documents the current plant models, shared carry/garden appearance and hand-delivery reveal. The reward now goes into the hands rather than automatically into the garden. Older animal/castle descriptions are historical.

| File | Runs on | What it does |
| --- | --- | --- |
| `src/ServerScriptService/CritterServer.lua` | Server | Rolls with luck, the carried critter in your arms, tap to place, the pen rules, income, offline earnings, panel actions. |
| `src/ServerScriptService/Pose.lua` | Server | Arms forward, shared by holding the slingshot band and carrying a critter. |
| `src/StarterPlayerScripts/CritterUi.client.lua` | Phone | The reveal, white flash and trip home, "Place your critter", the pen marker, "TAP TO PLACE!", the Animals panel, welcome back, banners. |
| `src/StarterPlayerScripts/PenClient.client.lua` | Phone | Draws every pen's critters, starting where they were placed. |
| `src/ReplicatedStorage/CritterModels.lua` | Both | Builds a blocky critter from its Config line. |

## Reveal camera stays out of walls (2026-11-19)

Found while recording shorts: a full-power throw lands 12 studs from the end cliff of zone 20, and from luck level 3 the reveal camera swings up to 137 degrees round the plant. It swung into that cliff, so the screen showed the inside of the wall instead of the plant.

Fix in `CritterUi.client.lua` (the growth reveal camera, `clearEye`): every frame it checks the line from the plant to the camera spot. If something solid and visible is in the way it first **swings round less** (stopping before the wall), then **tilts up over the wall**, and only as a last resort **moves in** to just in front of it. The swing never grows back once a wall stops it, so the camera doesn't flicker. See-through and non-solid parts (effects, glass) are ignored, and so are the reveal itself and players. Nothing changes for reveals in open ground.

The numbers are in [[Config]] under `Config.Growth`: `CameraWallSteps` (6), `CameraWallLift` (1.1 radians, about 63 degrees), `CameraWallGap` (3 studs).

Tested in Studio with a full-power throw (Galaxy forced, reveal level 4, saving off): the HUGE Galaxy Cradle of Life showed in full against the end cliff.

## History

- M3 (first build): rolls weighted by castle size, the run home with a glowing trail, a full-screen spinning card, waiting at the gate when full, first-catch pen camera. Replaced after playtest 1 (brief section 11d).
