---
tags: [roblox, throw-seeds, milestone]
---
# S6 training distance and throw fix

Selim's playtest feedback: increase distance between player and dummy; the seed flies but the character does not visibly throw, making training look wonky. This supersedes the earlier S6-awaiting-first-playtest status. S6 is not accepted yet.

Integrated Codex/integration commit `3fe9359` into the canonical source and normal SiegeEngine.rbxl through Git. Seven changed paths were checked against `1485f69` before applying the patch. Backup: Codex game `build/s6-motion-fix-backup`.

## Changes

- Dummy center now sits 7 studs behind the station center rather than 2.5 times tier scale. Player-to-dummy gap is 11.2 to 13.3 studs. Player spot, server training ring and XP stay unchanged. Fixed dummy offset keeps larger tiers clear of the garden's front fence.
- Replaced the small hand nudge with an overhead wind-up, fast forward delivery and down/forward follow-through, plus R15 torso anticipation. Both arms use this shared path. Held seed follows the solved palm center, then flies from the held position, retaining pooled flight/impact effects.
- InteractionPose returns solved hand positions for R6, R15 and upgraded joints. It also recognizes custom joint names through the connected limb. Carry behavior still uses the existing reach interface; return values are optional. Bind frames remain intact and cleanup resets joint Transform.
- Tuning: Config.TrainerArt TargetBack, WindBack/Height, ReleaseForward/Height, FollowForward/Height, WindPhase, RecoverPhase, BodyLean.
- Files: Config.lua, InteractionPose.lua, TrainerMotion.lua, MapBuilder.lua, TrainingUi.client.lua, interaction_pose_test.luau, s6_visual_test.luau.

## Verification

PASS compilation/general/pacing, S6 five-tier repeated motion/reset and spacing, solved-palm seed attachment, >2.5-stud wind-up, 960 arm samples across R6/R15/upgraded/custom-name rigs, training camera/control restoration, UI construction/interactions/countdown, and hand-delivery regression. Rojo build/map bake pass. Source updater verified all 17,041 prior world parts; trainer/sign replacement preserved all 16,892 other map parts. Final place has 33 matching script sources. SHA256 `CF9C44DFD5170EBA5FA86A9EC8CEC06A2911648B45A39A7F70C3FAB04203A978`.

![[S6 spaced trainer geometry.png]]
Offline geometry QA only. Character animation and camera feel still require Selim's Studio playtest. No live Studio verification or connection used.

## Retest

Open the usual SiegeEngine.rbxl fresh without saving the older Studio copy over it. Press Play, walk onto training, check the larger gap and visible overhead/forward arm throw with seed release. Check a higher tier if affordable, phone framing, STOP/jump and re-entry. Gameplay pacing, prices and rings are preserved. Await Selim; no S7 or sounds.
