---
tags: [roblox, throw-seeds, visuals, blender]
---
# S11 Blender world and plant models

2026-11-16. Selim liked the S10 visual changes and asked for every model to be made in Blender, like the seed models. This round covers the world models and the plant bodies. UI in Figma is waiting on the Figma connector (see below).

Code: branch `claude/s10-feel`, commit `078e205`, in the Claude collaboration folder. Not merged, not pushed.

## What was built in Blender

- **World models** (`tools/s11_blender_world.py` → `assets/s11/S11 world models.blend`): Seed Shop stall (seed jars, sacks, potted sprouts, scalloped awning), Sell shop (coin stacks, scale, money bags, produce crate), fence posts with caps, crate, seed sack, hub oak tree, tall berry tree, snowy pine, flowering cactus, palm, jungle tree with vines, berry bush, mesa, ice spikes, lava rock, sunflowers, edged flower bed.
- **Trainers**: platform with corner posts and a seed basket, a straw target dummy (rope bands, burlap head, stitched mouth, headband in the trainer's colour) and one thrown seed per tier: acorn, pinecone, coconut, pumpkin, melon.
- **Plant bodies** (`tools/s11_blender_plants.py` → `assets/s11/S11 plant bodies.blend`): every plant used to stand on the same green stem. Now the body follows the kind: **Sprout** (flowers), **Pot** (cacti and succulents in a clay pot), **Trunk** (trees and fruit trees on bark), **Bush** (berries and fruit on a leafy body), **Stalk** (mushrooms and fluffy plants). Heads, crowns, faces, mutations and weather looks are unchanged.

![[S11 Blender world models.png]]
![[S11 Blender plant gallery.png]]
![[S11 live plant bodies.jpg]]

## How it connects

- Blender writes exact block data (`world.json`, `plant_bodies.json`); `tools/s11_export_world.py` turns world data into `WorldArtData.lua`. Roblox builds native studded Parts from it, so nothing needs uploading.
- `WorldArt.lua` builds a model from that data. [[MapBuilder]] uses it for stalls, trees, zone props, fences, crates, sacks and trainers.
- [[PlantModels]] picks the body from `Config.PlantBodies.Kinds`.
- Parts the game needs keep their names: stall `Floor`, `CounterTop`, `Sign`; trainer `Platform`, `Axle`, `StandSpot`, dummy pieces starting `Target`, seed pieces starting `Seed`; plant arms and feet still wave and step.

## Settings ([[Config]])

- `Config.WorldArt`: `Enabled` (false = old blocks), `ScaleJitter` (size variety), `TurnProps` (random facing), `StallMinHeight`.
- `Config.PlantBodies`: `Enabled`, and `Kinds` (which body each plant kind uses; change one line to move a plant to another body).

## Checked

- All 26 offline test files pass.
- Live in Studio (Play): fence posts, trainer (platform, acorn, dummy), garden Seed Shop stall, Sell shop and hub trees all build with no errors. A temporary lineup of 16 plants showed all five bodies; it was removed and the place file was not saved.
- Not yet checked live: zone props deep in the valley (palms, pines, ice, lava), trainer tiers 2 to 5 after upgrading, a training rep hitting the new dummy, and phone frame rate with the extra parts.

## Still to do

- **UI in Figma**: the Figma connector isn't connected in Claude yet. Once Selim connects it, redo the menus following all the GUI references.
- More Blender passes if wanted: leaderboard boards, garden gate and name sign, Expand Garden sign, throw strip and zone signs, clouds.

## Playtest

1. In Studio, open the Rojo plugin and connect (it syncs from the Claude folder), then press Play.
2. Walk around your garden: fence posts, trainer, Seed Shop stall. Walk to the Sell shop.
3. Train a few reps: does the seed fly and the dummy shake as before?
4. Buy the next trainer when you can and check the new seed (pinecone).
5. Throw seeds into later zones and look at the props there.
6. Grow a few plants and check the new bodies in your hand, in the reveal and walking in the garden.

Related: [[S10 visual finish]], [[S10 rejection and feel correction]], [[References]].
