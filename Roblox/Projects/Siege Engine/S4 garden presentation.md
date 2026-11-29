---
tags: [roblox, throw-seeds, milestone, visuals]
---
# S4 garden presentation

[[S4 Garden]] · [[S3 Plants and rarity]] · [[2026-11-15 S4 visuals integrated]] · [[Throw Seeds for Plants]]

Selim authorized S4 on 2026-11-15. Scope includes the queued S3 reveal polish recorded in [[Current state]]. The existing brief and [[References]] provide the approved design direction. Gameplay handoff: [[2026-11-15 S4 garden visual handoff]].

## Parts
- `GardenModels.lua`: six-part studded wooden planter with soil, green numbered plate, and a muted locked variant. No collision, touch or query hitboxes. Shared server layout determines all positions.
- `PenClient.client.lua`: draws each owner's bought boxes and the next expansion pair, refreshes when ownership or slot attributes change, removes plants outside the camera distance, keeps plants at the latest server PlaceAt, faces the gate and bobs gently. Existing income labels clear each actual crown. Rare and higher plants get an occluded rarity outline and sparse nearby-only sparkles. Legacy animal models and saved identities are preserved.
- `Config.lua`: GardenArt holds presentation settings; RevealArt holds the new choreography settings. Existing server prices, box layout and Growth timeline are preserved. Most Plants board text replaces Most Critters.
- `PlantModels.lua`: two leaf arms are tagged. Only the local reveal converts those two welds to movable joints; carry and garden models keep rigid welds. Pop scaling also scales the animation rest positions.
- `CritterUi.client.lua`: stage bursts, orbiting seed motes, wake-up leaf lift, settling sway, short soft payoff flash, smoothed camera height and a small orbit. Camera distance fits the silhouette to viewport aspect. Reward card height adapts to short screens; continue text stays below it. Existing skip/respawn cleanup and hand delivery remain. Plants sprout icon, My Plants wording and the missing offline welcome-back card are included.
- `MapBuilder.lua`: Expand Garden and Garden full sign text, preserving server lookup names.
- `s4_visual_test.luau`: all 60 owned/locked planter variants at rotated world positions, box footprint/flags, no placement drift, two animated arms on every plant, pop-scale positions and return to rest.
- `s4_update_place.luau`: verifies every old saved script against canonical source before replacing it, adds GardenModels, updates sign labels, and preserves the normal place's existing map.

## Visual reference decisions
Rechecked sampled frames from all five new clips plus both animal gameplay recordings. Adapted anticipation orbit, staged escalation, synchronized payoff and reward hold to sunny blocky plant creatures. Used the frog's close framing and the bat's silhouette/readable motion as presentation references. No claim of a newly implemented animal approach/eating cycle. No sounds or later milestone work.

The two reveal leaf joints use [Roblox Weld C0 behavior](https://github.com/Roblox/creator-docs/blob/main/content/en-us/reference/engine/classes/Weld.yaml). Geometry remains the accepted 49-species roster, at most 45 parts per plant.

## Validation and limits
All nine suites pass: check, s4_garden_test, s4_visual_test, s2_test, s3_models_test, s3_rolls_test, hand_delivery_test, throwanim_test, launch_cleanup_test. Rojo scripts build and full map bake pass. All 27 sources embedded in the normal place match canonical source. All 16,969 existing map BaseParts retain their names, transforms, sizes and colors. Thirteen sign labels were renamed.

Lune warns about an unsupported Terrain.VoxelGridAssetContentMap field while reading the original file. The game uses block geometry; the original place backup is retained. The saved geometry and script checks pass, but these checks do not verify every Roblox property.

Studio screenshot capture timed out and accessibility click geometry was unavailable. No live visual match, complete runtime playtest, phone performance or Selim acceptance is claimed. The reveal camera, sparse effects, and welcome-back screen still need the normal-place playtest. No other assistant was contacted.
