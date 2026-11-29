---
tags: [roblox, throw-seeds, s15]
---
# S15 cool pass (2026-11-17)

Selim asked for every part of the game to feel much cooler, using the TFFA videos as the standard. He named five problems: the throw felt flat, the hub needed polish, the ground was too bright, the My Plants panel didn't look like TFFA's, and the power bar wasn't clean. He also asked for text that moves like TFFA's, and for every change to be checked live. Each change below was watched in real Studio Play (FFmpeg recordings and screenshots) before it was kept.

Branch: `claude/s15-cool`, commits `2b6683b` and `b4e853f` (Claude worktree). Not yet in the vault source or the usual saved place.

## What changed

**Power bar** (`LaunchClient`, `Config.Launch.Meter`)
- A fully round pill with a smooth green → yellow → orange → red fade, a few thin dark segment lines, a soft shine stripe, and a white pill marker with a "+N" beside it. The old flat timing bands are gone.
- After you tap, it shrinks away with a little snap. When aiming starts, it pops in.

**Throw text**
- PERFECT! (or the zone word) is now small and rises and fades, like TFFA's. It is no longer a big stamp.
- "+20 POWER" floats up and off the marker.
- The luck counter only appears when the camera cuts to the seed.

**Flight** (`Config.FlightArt`, `Config.FlightHud`, S15 block at the end of Config)
- The camera sits above and behind the seed and looks down at it, like TFFA's. Before, it was flat at horizon height.
- The luck number is much smaller. The zone name sits in a short strip with soft, faded ends; before, a dark bar ran across the whole screen.
- The seed's trail is a thin tapered streak. Before, it fanned out into a big grey cone in front of the camera.
- Fewer, fainter speed streaks, and a softer whole-screen flash when crossing a zone.
- The floating zone names over the lane hide while a seed is flying and come back when you aim.

**Reveal** (`CritterUi`, `Config.RevealCut`, `Config.Growth`)
- A quick dip to black cuts to a low camera that pushes in on the plant (before, it pulled back). A soft green vignette sits at the screen edges until the card shows.
- Letters type in tight, TFFA-style.
- The flight luck counter is hidden during the reveal, so it no longer overlaps "1 IN X". The dirt patch is off (`Launch.DirtPatch = false`).

**My Plants panel** (`CritterUi`, `Config.PlantsPanel`)
- Laid out like TFFA's "My Animals": a tall panel on the right with a "2/6" count pill in the header and "IN YOUR GARDEN x/y" under it.
- One row per plant: picture, mutation tag in its colour, name, $/s, and EQUIP and SELL buttons stacked on the right.
- A wide orange EQUIP BEST bar runs along the bottom, and the panel slides in from the right.
- Buttons are 46 px tall, so they're easy to hit with a thumb on a phone.

**Hub and world**
- Ground is a deeper, purer green with a clearer checker. The light is softer and less washed out (`Config.Colors`, `Config.Lighting`).
- Fences are warm tan with chunky posts like TFFA's pens (`Colors.FenceWood`, `Colors.FencePost`, `WorldArtData.FencePost`).
- Leaderboards are bright blue, and the first header is sky blue instead of purple.
- The SELL sign and the THROW marker are smaller, and THROW is now a small yellow diamond.
- Seed shop and trainer labels only show when you're near them (`Map.PedestalLabelDistance`, `Map.TrainerLabelDistance`).
- The trainer's UPGRADE ring used to sit right in front of the Expand Garden sign. It now has its own spot on the far side of the trainer, past its target (`Map.UpgradeAcross`, `Map.UpgradeIn`).
- The "Equipped:" text shows for 2 seconds after you switch, then fades. Before, it was a box that stayed on screen.

## Checks
- `tools/check.luau`: all checks pass.
- 25 of 26 test suites pass (`hand_delivery_test` sometimes fails on timing and passes on a rerun, as before S15). I updated three tests to match the new design: the panel's button text, the reveal camera pushing in, and the panel's mutation tag.
- `s7_visual_test` still fails because it checks an older reveal-card layout. It failed before S15 too (see [[Current state]] for S14).

## Tuning
Every number is in `Config.lua`. Most of the S15 values are in the block just above `return Config` at the end of the file, and the rest are in `Config.PlantsPanel`, `Config.RevealCut` and `Config.Launch.Meter`.

See [[S15 Cool pass]] and [[2026-11-17 S15 cool pass handoff]].
