---
tags: [roblox, throw-seeds, milestone, visuals]
---
# S10 visual finish

Selim explicitly requested a broader finish using Figma, Blender and the supplied TFFA references, then emphasized powerful reward/progress feedback and distinctive rare seed effects. This continues S10; it does not change game balance or approve publication.

## What connects

- `assets/s10/S10 block garden.blend`: authored cuboid models for all five seeds, blossom trees, sunflower boxes, a seed monument and plant details. `blocks.json` preserves their exact unscaled coordinates; the shipped tables are in `Config.VisualFinish.Assets`. Roblox constructs native studded Parts from those tables, so no mesh upload or external asset permission is required.
- [[SeedModels]] uses the authored geometry everywhere it is already called: hand, flight, seed shop and stands. Cosmic has a rotating segmented ring. The Seed Shop animates its previews only while open.
- `SeedEffects.lua`: fixed geometric comet segments and satellites per seed tier; custom high-rarity rotating reveal shards. Flight geometry hides before release and after impact and is owned by the seed for existing cleanup. `CritterUi` uses cut-paper diamond confetti instead of its default-texture sparkle bursts. Rare garden plants have three geometric orbit diamonds.
- [[MapBuilder]] adds idempotent `Polish(Config,map)`, used in future map builds and the normal saved place. Adds 314 noncolliding decorative pieces and refines 78 original tree canopy sizes. Gameplay markers, positions, fences, pads, spawns and paths remain intact.
- [[ThrowAnimation]] reads sparse degree-valued art overrides from `Config.Launch.Slash.Poses`. The overarm arc, crouch and asymmetric follow-through change; the release key/time and server results do not. [[PlantModels]] adds brows, smile tips, leaf veins and roots; four foot/toe pieces articulate alongside two leaf arms. [[PenClient]] uses a staggered step with a smaller body bob.
- [[UiKit]] shares a lime/charcoal/cream frame palette, pressed/hover states and cleaner dark text. The existing magenta Seed Shop remains magenta. Store offers have real 3D seed previews, full-width titles and larger phone rows. Training XP text pulses; reveal names resolve from left to right. Audio keeps the existing six verified assets and trigger clock, with a stronger rarity and upgrade mix and quieter routine notices.

Figma design: [S10 visual finish](https://www.figma.com/design/VTlSQSaEhkpcqxHO0S8S9D). Editable native vectors/text/frames, semantic color variables and reusable action instances. Fredoka One matches the game. It is a design specification; the Roblox scripts are the implementation. Reference image prices were corrected to Config values. No Figma AI media credits used.

## Verification and limitations

Existing offline suites plus the new `s10_finish_test.luau` cover source compilation, balance, purchases, carry/flight cleanup, UI at four viewports, configured R6/R15/new-joint throws, every plant/mutation and fixed geometric effects. See the final handoff for the exact run and integration result.

Blender renders of actual exported Roblox geometry and approximate UI renders are inspection aids, not Studio screenshots. Live Studio capture failed twice with a capture-channel timeout. Live physics, camera feel, sound permissions/mix and phone frame rate still need Selim's normal-place playtest. S9 hotbar/+1 Seed retest is still open. Real product IDs are still unset; this is not release approval.

## Playtest

1. Close any older open Studio copy without saving it over the new file. Reopen the usual `SiegeEngine.rbxl` and press Play.
2. Try every seed, especially Crystal and Cosmic: inspect hand/preview/flight silhouettes, orbit and comet wake, impact and skip cleanup.
3. Inspect the hub, blossom accents, tree canopies, stalls and gardens. Walk and train while holding; confirm controls and grounding.
4. Compare a common and high-rarity reveal: readable actual name, odds and income, diamond payoff, framing, skip and restoration.
5. Open every menu on phone portrait/landscape; check swiping, Store text/actions, XP feedback and sound mute/rejoin. Retest S9's hotbar and extra plant.

Related: [[S10 visual quality direction]], [[S10 presentation and audio]], [[S10 Polish and sounds]], [[References]], [[Current state]].
