---
tags: [roblox, siege-engine, throw-seeds]
---
# GameMath

> S3: see [[S3 implementation]]. Rolls now use server seed × Perfect × stopping-zone luck with configurable bounds and locked-Sky exclusion. Legacy animals and Mythic rarity names still resolve for saved records. Old castle descriptions below are historical.

> [!info] S1: the castle functions are gone. `shotLuck` and `nextBall` now use `Config.Seeds`.

File: `src/ReplicatedStorage/GameMath.lua`. The M3 formulas, shared by the server and every phone so both always agree. Part of [[Siege Engine]], built in [[M3 Castles and critters]]. Like [[LaunchMath]] for the launch.

- Where each band's castle stands and where the ball hits it (one castle per band since the M3 playtest, no HP).
- A shot's luck (the ball's Luck, times the Perfect bonus).
- Critter rolls (band + castle size weights, then mutations), income, sell price, Expand Pen price.
- M4: Crank Power per level, XP needed per level, adding XP (several levels at once), seconds per rep, the Crank Power needed to reach a zone, the "next" ball and station.

`tools/check.luau` tests these against the brief (`lune run tools/check.luau`), including 20,000 test rolls.
