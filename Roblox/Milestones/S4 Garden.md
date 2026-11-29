---
tags: [roblox, throw-seeds, milestone]
---
# S4 Garden

Status: passed Selim's playtest on 2026-11-15. Requested visual follow-up is integrated and awaiting its own playtest; see [[S4 motion and suspense polish]]. [[S4 garden presentation]] · [[2026-11-15 S4 visuals integrated]]
[[Throw Seeds for Plants]] · [[S3 Plants and rarity]] · handoff: [[2026-11-15 S4 garden visual handoff]]

## What's built (gameplay)
- The pen is now the garden. Every plant stands in its own planter box. Boxes 1–6 are the front row by the gate; bought boxes fill rows further back, up to 30.
- Planting goes into the free box nearest where you tap (or stand). My Plants: Pick Up, Place, Sell, Equip Best all respect the boxes.
- New gardens start with 6 boxes. Older saves keep what they had, and nothing is lost.
- Income per second, offline earnings (up to 4 hours), selling and buying more boxes all work as before.
- Settings to tune: `Config.Pen` (StartSlots 6, ExpandSlots, prices, MaxSlots) and `Config.Garden` (box layout).

## Built in the visual stage
Owned numbered wooden planter boxes plus the next locked pair, fixed-position plants with gentle bob, income labels, rarity outlines and sparse sparkles, Plants/My Plants and garden sign wording, offline welcome-back card. Queued S3 polish adds leaf-arm wake motion, stage bursts, anticipation motes, camera fitting/orbit, adaptive card and continue text. All nine relevant checks and build/bake pass. Live appearance and phone smoothness need Selim’s playtest.

## What to test (after the visual stage is combined)
1. Throw, carry the plant home, tap a box: does it go into that box?
2. Fill all 6 boxes. Does the 7th get "Garden full"?
3. Buy more boxes at the Expand sign. Do 2 new boxes appear and work?
4. My Plants: Pick Up, Place, Sell, Equip Best. Do the plants end up in sensible boxes?
5. Does money come in every second? Leave for a few minutes, rejoin: do you get "You earned $X while away!"?
6. Does the garden look good with 6 plants?

## Playtest results
Selim confirmed S4 passed (2026-11-15). He then requested the visual follow-up recorded in [[S4 motion and suspense polish]], including an explicit choice for plants to walk around the garden. Follow-up playtest pending; S5 not started.
