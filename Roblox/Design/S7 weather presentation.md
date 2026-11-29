---
tags: [roblox, throw-seeds, milestone, visuals]
---
# S7 weather presentation

Part of [[Throw Seeds for Plants]] and [[S7 Mutations and weather]]. Implements [[2026-11-15 S7 mutations and weather visual handoff]] after Selim said “s7 handoff done, finish”.

## Built
- Persistent studded event banner with two readable lines: event/countdown, then the exact throw invitation. Server time drives the countdown; Workspace Weather/WeatherEnds support late joins and expiry.
- Camera-local, collision-free rain streaks and cloud slabs; soft blue sky for Rain, heavier cloud tint with brief soft lightning for Thunderstorm, purple sky and moving shooting stars for Meteor Shower. Daytime stays unchanged. Scene uses at most 43 parts, reused during an event and destroyed on transitions/end. No sounds or gameplay strikes.
- TFFA reference-based reveal: outlined luck text above large whole-result odds, appearing only at the existing card beat. Tier zero omits the luck label. Tier size/color follows server luckTier/luckText. Both mutation names appear above the plant-name card, including BIG + SHOCKED. Server mutation names show Gold and Big while saved IDs remain unchanged.
- Weather effects shared by reveal, garden and carried plants: Wet sheen/droplets/mist, Shocked sparks/outline, Starry twinkles/outline. Gold/Rainbow/Big remain compatible. Garden emitters stop past the configured distance. A single presentation call in CritterServer forwards the saved weather to the carry model; no decisions or save behavior changed.
- My Plants shows both mutation names and the server SellPrice attribute, with a weather-aware fallback. Announcements use display names and stacked weather text.

## Source map
All paths under Projects/Siege Engine:
- src/ReplicatedStorage/WeatherScene.lua: bounded event geometry and camera-local movement.
- src/StarterPlayerScripts/WeatherClient.client.lua: banner, attribute lifecycle, atmosphere/tint restoration and cleanup.
- src/ReplicatedStorage/Config.lua: WeatherArt, MutationArt, LuckArt presentation tuning; Claude's Weather/Mutations/LuckLabels gameplay tuning preserved.
- PlantModels.lua and CritterModels.lua: optional weather argument and idempotent shared weather appearance.
- PenClient.client.lua: weather models, income-tag color and particle distance cutoff.
- CritterUi.client.lua: final-beat luck/odds, stacked display names, inventory prices.
- CritterServer.lua: visual carry adapter now passes GameMath.mutation(Config, rec.w).
- tools/s7_visual_test.luau, s7_models_test.luau: actual weather client/card construction, model combinations. s5_ui_test exports its existing headless harness. render_s7_ui.py renders actual instantiated UI approximately, not Roblox screenshots.
- tools/s7_update_place.luau: verifies the existing normal-place scripts, updates sources and checks exact map-part roundtrip. No map replacements for S7.

## Validation and integration
17 relevant suites passed: compilation/general/pacing; S2; S3 rolls/models; S4 garden/visuals; S5 shop/UI; S6 visuals; training view; hand delivery; interaction poses; launch cleanup; throw animation; S7 gameplay, visuals and models.

S7 model check built 1,764 combinations (49 plants, 4 base states, 3 weather mutations, 3 stages) plus full carry adapters. Maximum 48 BaseParts, under the existing phone budget. Weather client check executes late joins, all transitions, countdown expiry, unknown event handling, atmosphere restoration, bounded geometry and destruction. Card construction checked all 5 luck-tier states across 320x568, 390x844, 844x390 and 1440x900, and inventory stacked names/server price. Offline phone/landscape UI inspected; split the banner into two lines for readability.

Rojo build and map bake pass. Integrated through Git: Claude f3fd68c -> Codex fe51e9b; Codex visuals 525b6fe; integration/s3-review 1c5ebee + f7e5d35. All 20 changed game paths checked against base 982573f before applying the Git patch to the canonical vault. Final normal place has 36 matching script sources and all 17,041 previous map parts retain name/transform/size/color. Place SHA256: C223CC68DC62636BAA78670946810D1E4505205C2CF67081E38CD378E5EC0AC9.

Backup, prior changed source files, patch and hashes: Codex game build/s7-before-integration. Existing unrelated AGENTS.md/CLAUDE.md/docs/COLLABORATION.md edits were left alone in both worktrees. No push, main merge, publication, other-assistant contact, S8 or sounds.

## Limits and playtest
Studio was available, but native window capture failed twice with `window capture timed out: timed out waiting on channel`. No live inputs/test or Studio save was performed. Actual rendering, outdoor readability, native particles, physics and phone frame rate await Selim. Open Studio fresh so the already-open older copy cannot overwrite the update.

See [[2026-11-15 S7 visuals integrated]] for the short normal-place playtest. S7 implementation is ready; milestone acceptance waits for Selim.
