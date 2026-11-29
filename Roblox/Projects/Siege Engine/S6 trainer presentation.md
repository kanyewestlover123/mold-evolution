---
tags: [roblox, throw-seeds, milestone]
---
# S6 trainer presentation

Part of [[Throw Seeds for Plants]] and [[S6 Training rework]]. Selim authorized the S6 visual stage on 2026-11-15, asking for cool models, animations and effects, and notification if a connection was needed. No new connection was needed. Gameplay contract: [[2026-11-15 S6 training visual handoff]].

## Built

One Seed Toss Trainer per plot, upgraded in place. Five original studded seed silhouettes: capped acorn, layered pinecone, pale-sided coconut, ribbed pumpkin and striped giant melon. The straw/wood dummy has a square bullseye, eyes, eyebrows, mouth, tier-colored headband and sprout. Both seed and dummy grow with the existing tier Scale. Ring radii, Platform and internal station names stay compatible.

Two-hand wind-up, right-arm follow-through, spinning arced seed flight, cream speed streaks, dummy recoil and radial wood/gold chips. Owner animation restarts on each server Rep; other trainees use a cosmetic loop at their replicated power's rep interval. One seed, three streaks and eight chips are reused per active trainer. Distant motion is culled at 160 studs. Stop, character replacement, trainer replacement and player removal restore model/arm poses.

Floating gold price, next trainer name and XP/rep above a gold ground ring beside the trainer. The invisible Cloth anchor retains the server UpgradePrompt. No extra locked trainers. Existing NEW EQUIPMENT popup reads the new names from Config.

HUD uses an acorn/leaf power icon. Training bar and level-up say Throw Power. XP pops replace the prior pop and finish within 0.28 seconds. Server attributes drive a fixed 2x XP countdown; refreshing BoostEnds restarts the three-second display. No client reward decisions, gameplay retuning or sounds.

## Code

- `src/ReplicatedStorage/TrainerMotion.lua`: reusable local model motion and cleanup.
- `src/ReplicatedStorage/Config.lua`, `TrainerArt`: presentation palette, scale, phase timings, reach, arc, streaks, chips and culling.
- `src/ServerScriptService/MapBuilder.lua`: trainer meshes and gold upgrade signs only; gameplay scripts untouched by visual work.
- `src/StarterPlayerScripts/TrainingUi.client.lua`: Rep-driven cycles, arm posing, Throw Power text, bounded XP pops and 2x countdown.
- `src/StarterPlayerScripts/Hud.client.lua`: power icon.
- `tools/s6_visual_test.luau`, `render_s6_trainers.cjs`: five-tier lifecycle and offline geometry inspection.
- `tools/s5_ui_test.luau`: added module registration, countdown refresh/expiry, bounded XP pop and level-up checks.
- `tools/s6_update_place.luau`: saved-map update restricted to trainer/sign models, with script and geometry verification.

![[S6 trainer geometry.png]]
Offline geometry QA, not a Studio screenshot. Stud textures, character motion and engine lighting are not represented.

## Checks and delivery

Codex visuals `1485f69`; authorized gameplay `f72abf7` + `521ea80`, merged through `dd8bdc2`. Integration branch fast-forwarded to `1485f69`. Fourteen changed game paths were checked against integration base `0493e82`, applied to the canonical game through Git, then compared with integration source.

PASS: compilation/general math/pacing, S2, S3 rolls, S3 models, S4 garden, S4 visuals, S5 seed shop, UI construction/interactions on four viewport sizes, training view lifecycle, hand delivery, R6/R15/upgraded arm reach, launch cleanup, throw animation, and S6 visuals (20 cycles per tier, bounded instances and reset). Rojo build and map bake pass.

Final normal SiegeEngine.rbxl: 33 matching embedded script sources, 76 old trainer/sign parts replaced by 148, all 16,892 other map parts preserved exactly. SHA256: `7E63CEC97CBC687255C3DFC92F3EC734716821D66A7BF1F360812B0AF30E7DAC`. Backup and reversible patch: Codex game `build/s6-before-integration`.

Live Studio/phone appearance, native jump/physics, multiplayer replication timing and frame rate remain unverified. Selim's playtest is required. No assistant contact, push, main merge, publication, sounds or S7.
