---
tags: [roblox, siege-engine, throw-seeds]
---
# LaunchMath

> [!info] S1: removed the slingshot pull and the curve into a castle. Added `bandEnd`, `zoneLuck` (the LUCK number at a distance: 1.00X at each zone line up to 3.00X at its end) and the `MaxFlightSeconds` cap in `flightDuration`.

File: `src/ReplicatedStorage/LaunchMath.lua`. The launch formulas, shared by the server and every phone so they always agree. Part of [[Siege Engine]], built in [[M2 The launch]].

| Formula | What it does |
| --- | --- |
| `markerAt` | Where the meter marker is after some seconds: starts at the bottom, goes up and down at a fixed speed (`Config.Launch.MeterCycleSeconds` per round trip). |
| `zoneAt` | Which zone a marker spot is in (Red, Orange, Yellow, Green, or Perfect for the gold band). |
| `maxRange` | Max range in studs = `RangeBase` + Crank Power x `RangePerPower` (60 + CP x 2.5). |
| `pullDistance` | How far back the band is pulled for a Crank Power. |
| `bandAt` | Which band a landing distance is in (0 = short of Farmland). |
| `flightDuration`, `progressAt` | How long the flight takes and where the ball is along the arc (even pace, no slow motion). The server uses the same numbers to know when the ball lands. |
| `apex`, `arcPoint` | The arc's height and the point on it. |

All the numbers come from [[Config]] (`Config.Crank` and `Config.Launch`). `tools/check.luau` tests these formulas against the brief (see [[Setup and tools]]).

## M3: curving into a castle

`shotPoint` flies the normal arc toward where the ball would have landed, and bends more and more toward the castle as it goes, ending exactly on it. The server and the phones both use it, so the ball you see is where the server says it is. See [[Castles]].
