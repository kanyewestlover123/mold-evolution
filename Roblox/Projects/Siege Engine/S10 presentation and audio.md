---
tags: [roblox, throw-seeds, milestone, ui, animation]
---
# S10 presentation and audio

Built after Selim explicitly started [[2026-11-16 S10 sounds and popups visual handoff]]. [[S10 visual quality direction]] and the three newly supplied videos in [[References]] guide the pass. Integrated in the usual game/place, awaiting Selim's playtest.

## Presentation changes

- `PopupQueue.lua` and `PopupPresentation.lua`: one temporary message surface for Notices, announcements, quest/new-zone rewards, shop/Store feedback, sales and level-ups. Actual rewards take priority; repeat hints merge and expire. The pending queue is capped at 24, keeping higher priorities on overload. It hides during menus/reveals, preserving display time. Entering training parks world notices and lets level-ups through; exiting restores waiting messages. Upgrade actions continue to request the server purchase.
- The top lane temporarily replaces quest/weather/boost/lucky status instead of overlapping it. Persistent status returns afterwards. Weather and boost timers are compact; weather author and queued-rain information remain in the text. One lane serializes all temporary banners, so there is no simultaneous competing toast.
- `UiKit.navigation`: four separate menu positions; phone landscape uses a horizontal row above movement controls. Fixed Store/My Plants sharing a position. `SoundSettings.client.lua` adds a 44px saved sound toggle that waits for server-confirmed `SoundOn`, sends `SetSound`, and clears busy scenes. Menu buttons play a quiet click.
- The original TFFA pill/gradient/marker stays. Live +0–+20 uses `LaunchMath.meterValue`, and the accepted release flash uses `Shot.meterValue`. Claude's top PERFECT window and the first two guaranteed starter PERFECTs are preserved.
- Carry yields once to training or throwing, hides both geometry and original-enabled effects, then restores the plant/effects. It does not reset the trainer joints every frame. The planting prompt yields to training too.
- Config rarity budgets make common reveals quieter (4 rays, 2 motes) and scale to the existing bounded rare payoff (12 rays, 6 motes), with differentiated sparkle counts. `PlantModels` records conservative crown width; reveal camera fitting now respects both height and width in portrait. Original models, map, garden capacity, rolls, rewards and all server behavior remain intact.
- Six public sound assets with restrained master gain and distinct rarity levels; see [[S10 sound palette]]. No ambient loop. Sound assets prewarm once; Claude's cue planning/timing is unchanged.

## Files and tuning

Config: `Sounds`, `PopupArt`, `RevealArt.RarityEffects`, existing `ProgressArt.QuestTop`.
Shared: `PlantModels`, `UiKit`, `PopupQueue`, `PopupPresentation`.
Clients: `CarryPresentation`, `CritterUi`, `LaunchClient`, `ProgressUi`, `ShopUi`, `StoreUi`, `TrainingUi`, `WeatherClient`, `SoundClient`, new `SoundSettings`.
Gameplay integration includes Claude's `SoundCues`, `SoundServer`, LaunchMath/LaunchServer result field, saved sound setting, Sold message, training while holding and wording. Server files exactly match Claude b5a601b. No gameplay authoring by Codex.

## Checks and limitations

26 offline suites passed, including gameplay, all model stages/mutations, arm/hold lifecycle, menus and UI; focused suites were rerun after final relevant edits. New S10 visual checks cover burst priority/retention, stale/merged hints, overload, menu/reveal pause, training entry/exit, sound request/confirmation, actual notification producers, four viewports (320×568, 390×844, 844×390, 1440×900), separate navigation rectangles, wrapped text and upgrade requests. Carry tests cover effect restoration and no repeated pose reset. Rojo build and map bake passed. Canonical S10 gameplay/client/compile checks passed after integration.

Normal saved-place verification: all 50 embedded sources match canonical source; all 17,041 pre-existing map parts retain name, transform, size and colour. Offline phone and landscape images are indexed in [[References]]; they approximate fonts and geometry, and are not Studio screenshots.

Studio capture failed twice after supported recovery: `window capture timed out: timed out waiting on channel`. No live Studio appearance, audio playback, native hotbar/animation/physics, network timing, real purchases or phone performance is claimed. New screenshots/reference videos do not establish implementation quality. S9 retest remains pending. No Figma/Blender asset replacement was required for these runtime UI/effect/framing corrections; there is no blanket model/map redesign in this pass.

Codex/integration: 0bd01e0; gameplay merge 1792603, including Claude b5a601b. 32 verified Git paths applied to canonical source. Backup/originals/reversible patch: Codex game `build/s10-before-integration`. Place SHA256: 5AB2FB17A054C4C6CDCC3F8D15706A5D33CBCC8662DF159C3DA0476F3D7C58F1.

## Selim's playtest

1. Close the older open Studio copy without saving over this update. Reopen the usual `Projects/Siege Engine/SiegeEngine.rbxl` and press Play.
2. Check phone portrait and landscape: Seed Shop, Index, My Plants, Store and Sound are separate; quest, weather, boost, lucky and reward messages take turns without covering controls. Trigger sales, upgrades and quests together; open a menu/reveal mid-message, then return. Rewards should resume instead of piling up.
3. After a new player's first two guaranteed PERFECT throws, release in early green (GREAT), then at +20 near the top (PERFECT). Accepted flash, arm release and sound should agree. Check skip, another throw and respawn.
4. Hold a plant and train. Its model/aura should hide, trainer arms should keep moving, and STOP/jump should restore the plant. Level-ups should remain readable.
5. Listen to throw/landing/growth/reward, plant/sell, buy/upgrade and training. Common sounds should be gentle; rare rewards larger. Turn Sound OFF, rejoin, and confirm it stays off. Test phone speakers/headphones and first-load timing.
6. Check a broad/tall rare or mutated plant reveal and hand delivery. Crown/feet/name/odds should fit, and effects should clear after skip. Retest S9 Equip/hotbar and +1 Seed too.

Stop for Selim's playtest. No assistant contact, main merge, push, Roblox publication or next milestone.
