---
tags: [roblox, throw-seeds, milestone]
---
# S10 Polish and sounds

## Failed Selim's playtest (2026-11-16)

S10 rejected for overall feel, UI complexity/palette, throw/reveal/training quality and hub presentation. Trainer upgrading is reported broken. Seed models are explicitly praised and must be preserved. Plant rarity tiers must never be displayed, including Index; mutation names remain. See [[S10 rejection and feel correction]] for the full feedback, evidence and inspection limitations, and [[2026-11-16 S10 rejection gameplay blockers]] for Selim's manual handoff. No correction implemented this session: live Studio and Chrome screenshots timed out, and Selim requires visual inspection before changes. The normal place hash is unchanged. Previous readiness records below are historical, not acceptance.

## S10 authored visual finish integrated; awaiting playtest (2026-11-16)

Selim explicitly requested finishing S10 with Figma and Blender, then emphasized unsatisfying seed models, wonky map presentation, custom rare effects, exaggerated reward/progress presentation, attractive text and powerful matching sounds. The expanded visual pass is integrated through Git: Codex `99699c2` + `c5e8ea0`; integration/s3-review `85cfeb4` + `4bc648f`. Normal source and the usual SiegeEngine.rbxl include it. This supersedes the earlier S10 feedback/audio-only readiness record below; it is not user playtest acceptance or release approval.

Built five Blender-authored seeds, rotating Cosmic ring, fixed geometric comet/satellite flight effects, custom reveal confetti and rare shards, three-diamond rare garden auras, 314 noncolliding scenery pieces, 78 refined tree canopy sizes, plant face/root/leaf details and staggered root steps, revised configured overarm poses, animated Seed Shop previews, matching Figma UI specification, cleaner shared text/frames and phone Store offers, XP pulse and a stronger tiered sound mix. Existing reward odds, prices, release times and gameplay remain unchanged. Only MapBuilder changed under ServerScriptService, for decoration. No assistant contacted.

25 offline suites passed across the pass after the reported defects were corrected; configured R6/R15/new-joint animation, four-viewport UI, all 1,764 stacked plant variants, carry/hotbar/extra-seed cleanup and fixed geometric effects checked. Compile/math checks, Rojo build and fresh map bake pass. Canonical reruns: compile, S10 gameplay/visual/final-art and S9 hotbar UI pass. Saved normal place verifies all 51 sources match canonical and all 17,355 world parts survive roundtrip. Of the original map parts, only 78 canopy sizes change; positions/colors/names retained. Source delta checked against the previous integration on all 31 paths before applying. Backup/patch/manifest: Codex game `build/s10-finish-before-integration`.

Blender outputs and actual-geometry renders inspected; Figma screenshot checked and text/price issues corrected. Studio capture failed twice (`FrameArrived timed out: timed out waiting on channel`, then `window capture timed out: timed out waiting on channel`). Live camera/physics/audio/phone performance remains unverified. S9 retest and real product ID setup remain open. No push, main merge, publication or next milestone.

Normal place SHA256 `073A05BA4A1A01D1BC8DD96413CD2AB3407D5BAD55C05721FC1740F502576860`. Close the older open Studio place without saving over the update; reopen the usual place fresh. Test five seeds/Cosmic FX, map/garden motion, common versus high-rarity reveal/skip, phone menus, +20 meter, training/holding, sound/mute/rejoin and S9 hotbar/+1 Seed. See [[S10 visual finish]], [[2026-11-16 S10 authored visual finish integrated]] and [[S10 visual quality direction]]. Stop for Selim's playtest.


Part of [[Throw Seeds for Plants]]. Visual handoff: [[2026-11-16 S10 sounds and popups visual handoff]].

## Selim's scope (2026-11-16)
- Claude sets up every sound trigger and puts the sound settings in Config. Codex picks the actual sounds.
- Friction from playtests: the popups are too much and don't fit together. That's screen layout, so Codex fixes it. Claude fixed outdated popup wording.
- The S9 retest hasn't happened yet. S10 is built on top of it anyway.

## What was built (gameplay, 2026-11-16)
- **Sound triggers for everything that happens:** aiming, throwing, PERFECT, the seed flying and landing, new best, new zone, each growth stage, the card (bigger sound for rarer plants), lucky / new plant / mutation, plant in your hands, planting, selling, welcome back, buying and equipping seeds, not enough money, trainer upgrades, training, level up, 2x bubbles, quests, server messages, weather, boosts, purchases, Seed Packs and plain messages. Reveal sounds are timed to the plant on screen.
- **No noise:** each sound has a cooldown, at most 8 play at once, the card plays at most one extra sting, and your own "X grew a DIVINE…" message doesn't play before your reveal.
- **Sound on/off**, saved with your progress. Codex adds the button.
- **Selling** now tells your screen how much you got, for its sound and a "+$" popup.
- **Popup wording:** no more "planter boxes", "critter" or "pen". Holding a plant on a trainer now says "Hands full! Put your plant away to train."
- **Training while holding a plant** now works (your choice, 2026-11-16). To go back to the old rule, set `AllowWhileHolding = false` in `Config.Training`.
- **PERFECT is now the last second** (your request): only releasing at the very top of the meter counts. An earlier green hit is GREAT!. The meter has a new number from +0 to +20, and it shows +20 exactly when the throw will be PERFECT. The window is about as long as before, just moved to the top. To make it easier or harder, change `From` in `Config.Launch.Perfect` (lower = easier).
- Every sound setting is in `Config.lua` → `Config.Sounds`. Each sound has an `Id` (0 = silent), `Volume`, `Speed` (pitch) and `Cooldown`.

## Your Roblox steps
None yet. Until Codex picks the sounds, every Id is 0, so the game is still silent. That's expected.
Later, to swap a sound yourself: in Studio open **Toolbox → Audio**, find a sound, right-click it → **Copy Asset ID**, then paste the number over the `0` next to that sound's name in `Config.lua` → `Config.Sounds`.

## What to test (after Codex's stage is combined)
- Throw a seed: you hear the throw, the landing, each growth stage and the card. A rare plant sounds bigger than a common one.
- Get a lucky, new or mutated plant: one extra sting, not a pile of sounds.
- Sell a plant, plant one, buy a seed, upgrade a trainer, level up, pop a 2x bubble: each one has a sound.
- Turn sounds off, leave and rejoin: still off.
- Hold a plant and step on a trainer: it trains, and the plant doesn't look broken in your hands.
- Throw on an early green: GREAT!, not PERFECT. Throw right at the top (+20): PERFECT. Try it on phone and PC.
- Popups no longer pile up or overlap, on phone and PC.
- Main question: **does it feel finished and satisfying, without being noisy?**

## Checks run
New `tools/s10_test.luau` (60+ checks) and all 23 earlier suites pass; every script compiles; Rojo build succeeds. Not checked: Studio, real audio, phone. Branch `claude/s10`, commits `7c8ad66` + `7317590` + `b5a601b`.

## Codex visuals/audio integrated, 2026-11-16

Selim explicitly started the stage. [[S10 presentation and audio]] and [[2026-11-16 S10 visuals and audio integrated]] record the changes and playtest. Normal source and usual SiegeEngine.rbxl now include the shared popup lane, phone navigation/status fixes, saved sound toggle and six-asset palette, exact +20 feedback, training carry restoration, rarity budgets and crown-width framing. Three new reference videos were archived and inspected during the pass. Earlier “no sounds yet” steps above are superseded by this integration.

26 offline suites, focused reruns, Rojo/map bake and final canonical S10 gameplay/client/compile checks passed. 50 matching saved sources and 17,041 preserved map parts. Studio capture failed twice; audible/live visual quality and phone performance are unverified. S10 remains awaiting Selim's playtest; S9 retest remains pending. Reopen the normal place fresh. Follow the six plain playtest steps in [[S10 presentation and audio]].
