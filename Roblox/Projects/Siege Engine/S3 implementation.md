---
tags: [roblox, throw-seeds, milestone]
---
# S3 implementation

[[S3 Plants and rarity]] · [[S3 plant roster and interfaces]] · [[Config]] · [[GameMath]] · [[Critters]]

Ready for Selim's Studio playtest, 2026-11-15. The normal `SiegeEngine.rbxl` was rebuilt with the map and updated scripts. No main merge, push or publication.

## Where each part lives

- `src/ReplicatedStorage/Config.lua`: 49 new plants, seven per zone; eight rarity colors; 25 lookup-only legacy animals; bounded roll tuning in `Rolls`; voxel silhouettes/crowns in `PlantArt`. Sky Garden stays locked. Prices, odds, income, sizes and luck tuning remain configurable here.
- `src/ReplicatedStorage/GameMath.lua`: legacy species lookup and Mythic alias; seed × Perfect × stopping-zone luck; finite bounded weighting, locked-zone exclusion and safe zone fallback. Existing mutation behavior is retained.
- `src/ServerScriptService/LaunchServer.lua`: computes stopping distance and roll luck on the server. The reviewed S2 correction also blocks another throw while a reward is Held and makes reveal skip deliver once.
- `src/ServerScriptService/CritterServer.lua`: reviewed S2 hand correction, persisted Held reward and delayed/skip/respawn delivery, duplicate guards and existing full-inventory auto-sale. New rolls use plants; saved animals retain their identity/income.
- `src/ReplicatedStorage/PlantModels.lua`: three growth stages, full species silhouette/crown, eyes, existing mutation paint, welded massless parts and real height metadata.
- `src/ReplicatedStorage/CritterModels.lua`: Shape=Plant delegates to the same full awake plant for carrying and garden; legacy animals retain their existing models.
- `src/StarterPlayerScripts/CritterUi.client.lua`: the reveal stays at the seed's stopping point, shows the rarity/name card, and returns the camera. Server owns delivery. Skip and respawn clean up the reveal.
- `src/StarterPlayerScripts/PenClient.client.lua`: existing income label uses actual plant height plus `PlantArt.IncomeTagGap`, keeping it above tall crowns. No S4 garden redesign.
- `tools/build_plant_art.cjs`: historical one-time geometry generator. Do not regenerate over edited Config.PlantArt; runtime authority is Config.
- `tools/s3_models_test.luau`: builds all 49 species, stages and existing mutations; checks unique geometry pairs, collision flags, welds, height, part count and shared carry adapter; exports actual geometry to build/plant-gallery.json.
- `tools/render_plant_geometry.cjs`: offline depth-buffer gallery with final colors, fitted within cells. Does not simulate Studio lighting or stud surfaces. See [[References]].
- `tools/s3_rolls_test.luau`: catalog/rarity/legacy compatibility, boundaries, locked Sky, every seed, finite normalized weights, monotonic rarity-or-better chance, strongest luck and sampled results.
- `tools/check.luau`: compilation, game formulas and existing pacing; old Goat sample counter now measures Honeywheel.
- `tools/hand_delivery_test.luau`: behavioral S2 hand delivery, skip, respawn/rejoin, duplicate guards, inventory edge cases and placement/selling.
- `tools/s2_test.luau`: landing/growth regression checks, updated to expect hand delivery.
- `tools/bake.luau`: builds the existing map and validates all plant variants through the same shared module adapter before saving the place.

## Validation and limits

Codex reran general checks (including pacing), S3 rolls, S3 models, hand delivery, S2 and throw-animation checks on the combined candidate: all passed. All 49 models have at most 45 BaseParts. The normal vault Rojo build and map bake passed. One Claude read-only review passed for visuals/shared adapter; one Codex read-only review passed for Claude's continuation. Codex also inspected the preserved catalog changes: legacy definitions/incomes retained, no legacy animals in new rolls, distance/seed/Perfect luck decided server-side.

No Studio session or phone performance test was run by Codex. Seven Sky plants are prepared, but the map still has six zones and Sky cannot roll. Existing menu styling and later milestones are unchanged in scope. Existing mutation visuals remain; S7 weather/mutations and sounds are not implemented.

## Playtest

1. Reopen the usual `Projects/Siege Engine/SiegeEngine.rbxl` from this vault and press Play. Reopening avoids testing an older unsaved Studio window.
2. Throw a seed. Check sprout → bud → full plant, readable name/rarity, visible face, and camera return.
3. Confirm the reward goes into your hands. Carry it home, place it, and check the same appearance and readable income label.
4. Try tapping to skip a reveal, then reset your character during another reveal. No stuck camera or duplicate plant.
5. Where reachable, check several zones/seeds and phone-sized screens. Old saved animals should remain and still earn income. Sky remains locked.

Stop here for Selim's playtest. No S4 until authorized.

## 2026-11-15 playtest fixes

S3 reopened after missing growth creatures, bad throw motion, and stuck movement after hand delivery. PlantModels now positions full models with PivotTo before parenting. LaunchClient always destroys the completed throw hold. ThrowAnimation uses Transform at PreSimulation on both joint types and preserves walking while aiming. Added actual Ready-handler and whole-model-placement regressions; expanded avatar animation checks. Integrated and rebuilt the usual place; Studio visual retest remains required. Details: [[2026-11-15 S3 playtest fixes]].

