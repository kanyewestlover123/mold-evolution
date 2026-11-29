---
tags: [roblox, throw-seeds, milestone]
---
# S7 Mutations and weather

Part of [[Throw Seeds for Plants]]. Visual handoff: [[2026-11-15 S7 mutations and weather visual handoff]].

## What was built (gameplay, 2026-11-15)
- **Mutations** now follow the brief: Big x2 (1 in 10), Gold x10 (1 in 100), Rainbow x25 (1 in 1,000). A plant gets at most one of these, so Gold and Rainbow never stack.
- **Weather events** for the whole server: Rain, Thunderstorm or Meteor Shower every 20 to 30 minutes, lasting 3 minutes. During one, each plant has a 1 in 4 chance of that event's mutation: Wet x2, Shocked x15 or Starry x30. It stacks on top of Big/Gold/Rainbow (Big + Shocked = x30).
- Rain comes most often and Meteor Shower least (weights 3 / 2 / 1), because Starry is the strongest.
- A seed thrown at the end of an event still counts if it stops up to 8 seconds after the event ends.
- **Luck labels**, like TFFA's "INSANE LUCK! 1 in 220" card: LUCKY! from 1 in 10, SUPER LUCKY! from 1 in 30, MEGA LUCKY! from 1 in 80, INSANE LUCK! from 1 in 200. The odds include the mutation, so a 1 in 5 plant that comes out Gold shows "1 in 500".
- **In Studio only**, weather comes fast so you can test it: the first event 20 seconds after Play, then one every 60 to 90 seconds, each lasting 60 seconds. The real game uses the 20 to 30 minute timings.
- Every number is in `Config.lua`: `Config.Mutations`, `Config.Weather`, `Config.LuckLabels`.

## Selim decisions
- One any-throw mutation plus one weather mutation, multiplying together (2026-11-15).
- Starting chances: Big 1 in 10, Gold 1 in 100, Rainbow 1 in 1,000, weather mutation 1 in 4 during its event (2026-11-15).
- Add TFFA-style luck labels (Lucky, Super Lucky, Mega Lucky, Insane Luck) to make each throw suspenseful (2026-11-15). The TFFA reference only shows "INSANE LUCK!" at 1 in 220; the other thresholds are Claude's guess and can be changed in Config.

## Notes
- Gold, Big and Rainbow now earn the brief's multipliers. Plants you already own with Golden (was x3) or Rainbow (was x8) get the new, higher income. Giant (was x5) becomes Big at x2. On average a throw earns about the same as before (about x1.2), so pacing hasn't changed.
- Saved names stay "Golden" and "Giant" so old plants keep their mutation; the card shows "Gold" and "Big".

## What to test (after Codex's visual stage is combined)
- Press Play in Studio and wait about 20 seconds: a weather banner appears ("RAIN! Throw now for Wet plants!") and the sky changes.
- Throw during the event: about 1 in 4 plants should come out Wet / Shocked / Starry, with the tag on the card and their $/s multiplied.
- When it ends, the sky clears and no more weather plants grow.
- Rare throws show the luck label above "1 in N". Gold plants should usually show MEGA LUCKY! or INSANE LUCK!.
- The main question: **does a weather event make you want to throw right now?**

## Playtest results
Passed (Selim, 2026-11-15: "s7 passed").

## Visual stage integrated (2026-11-15)

Weather banner/countdown, sunny weather scenes, final-beat TFFA luck/odds, stacked mutation labels and shared reveal/carry/garden appearance are in the normal place. My Plants uses the authoritative weather sell price. See [[S7 weather presentation]] and [[2026-11-15 S7 visuals integrated]] for source, checks, limits and final playtest steps. 17 suites, Rojo/map bake pass; 36 sources match and all 17,041 map parts are preserved. Studio capture timed out, so acceptance still waits for Selim's playtest. No S8 or sounds.
