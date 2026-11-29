---
tags: [roblox, throw-seeds, milestone]
---
# S6 Training rework

Part of [[Throw Seeds for Plants]]. Visual handoff: [[2026-11-15 S6 training visual handoff]].

## What was built (gameplay, 2026-11-15)
- The crank stations are now **Seed Toss Trainers**: Acorn, Pinecone, Coconut, Pumpkin and Giant Melon Toss, giving 1 / 3 / 8 / 20 / 50 XP per rep.
- Leveling matches Throw Food For Animals: the first level needs 5 XP, with about 2 reps a second (up to 3 at high power).
- 2x bubbles every 3 to 5 seconds. The boost lasts 3 seconds, and tapping another one restarts the 3 seconds instead of making 4x.
- Like TFFA's pull-up bar, there's one trainer per plot that upgrades where it stands. There's no row of greyed-out trainers.
- Every number is in `Config.lua` (`CrankStations`, `Crank`, `Training`).

## Selim decisions
- 2x for 3 s, never 4x, more frequent bubbles, faster training with bigger jumps, TFFA in-place upgrades (2026-11-15).
- The 4th zone (Tropic Jungle) should take about 15 minutes (2026-11-15). Levels now need 5, 9, 13, 17… XP (`Config.Crank.XpPerLevel` = 4). Pacing check: Berry Forest 2 min, Cactus Desert ~9, Tropic Jungle ~15, Frost Peaks ~26, Lava ~80.

## What to test (after Codex's visual stage is combined)
- Training levels up about every 2 to 3 seconds at the start.
- A 2x bubble shows up every few seconds; 2x lasts 3 seconds and never shows 4x.
- Each trainer upgrade makes the XP pops bigger and your throws visibly longer.
- There are no locked trainers in the training area; the next one's price floats next to yours.

## Visual stage integrated (2026-11-15)

Selim authorized Codex to start. [[S6 trainer presentation]] and [[2026-11-15 S6 visuals integrated]] record the five seed/dummy tiers, Rep-synced throws, pooled flight/impact effects, gold-ring upgrade signs, Throw Power UI and refreshed 2x countdown. Combined into the normal game/place through Git at 1485f69. Fourteen checks and Rojo build/map bake pass. Offline model render inspected; Studio/phone playtest still needed. No S7 or sounds.

## Playtest results
Selim reported the dummy too close and the character not visibly throwing with the seed. Correction `3fe9359` integrated; awaiting retest. See [[S6 training distance and throw fix]].

Latest feedback: character floats. [[S6 grounded training correction]] removes vertical hold/entry lift and torso lean; integrated, awaiting Selim retest.

Selim: **S6 passed** (2026-11-15).
