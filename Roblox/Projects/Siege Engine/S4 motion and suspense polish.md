---
tags: [roblox, throw-seeds, milestone, visuals]
---
# S4 motion and suspense polish

[[Throw Seeds for Plants]] · [[S4 Garden]] · [[References]] · [[2026-11-15 S4 motion polish integrated]]

## Request and acceptance
Selim confirmed “s4 passed” on 2026-11-15, then requested crank-wheel use animation, active garden plants, convincing plant holding after a throw, and more exciting flight/reveal inspired by TFFA. When asked about garden behavior, he explicitly chose “Walk around the garden.” This overrides the earlier stationary garden art direction. S4 gameplay stays accepted; this follow-up visual pass awaits playtest. No S5 or sounds.

## Implementation
- `InteractionPose.lua`: shared client world-target arm solver. R15 and upgraded AnimationConstraint rigs bend at elbows to reach actual palm targets; R6 rotates its rigid arms toward the target. Writes Transform after Animator, preserving joint bind frames and rig attachments. Joint lookups are cached. `interaction_pose_test.luau` checks 720 target samples, unchanged bind frames and cleanup using forward kinematics; R6 checks direction because it has no elbow.
- `TrainingUi.client.lua`: retains the server's Training and power/rep timing. Turns the wheel and animates both arms toward the visible moving grip, with a connecting crank shaft. Handle motion stays within avatar reach rather than following the oversized wheel rim. Restores original wheel/handle geometry and arm transforms on stop; supports replacement stations and respawn.
- `CarryPresentation.client.lua`: draws the server's existing CarriedCritter closer to the torso, limits display height, and poses both hands at its lower sides with a gentle rock. Runs for every player's carried model on each client. Restores its local display overrides when carrying ends. The server still owns delivery, the actual model, inventory and planting. No server files changed.
- `PenClient.client.lua`: plants walk and hop around their own garden, turn toward nearby visitors while resting, and wave their leaf arms. Targets stay inside the garden fence with a size-aware margin. PlaceAt/Slot remain the server-owned home position and capacity record; planting, Pick Up, Equip Best, money and saving are unchanged. Boxes remain as home positions. Clients may show different wander paths; no gameplay depends on them.
- `LaunchClient.client.lua`: lower/closer chase, exact seed-following translation to prevent camera lag on fast long throws, gentle bank/FOV motion and zone-crossing kick. Fourteen pooled radial speed lines stay around screen edges and hide outside flight. Luck values and rolls retain their accepted server calculation.
- `CritterUi.client.lua`: holds the bud until wake-up, adds suspense text, contracting motes and increasing anticipation motion, then opens the full plant with a ground-ray burst. Actual awarded name fills from underscores in two passes over 0.95 seconds, followed by income and a sparkle/name pop. Existing server reveal/delivery clock, skip and respawn cleanup remain intact.
- `PlantModels.lua`: documentation clarifies that both reveal and garden use the existing leaf articulation.

All new tuning lives in Config: InteractionArt, FlightArt, GardenArt and RevealArt. Old server timings, prices, rolls, income and slot rules are preserved. No sounds, uploaded animations, plugins, new accounts or other-assistant contact.

## Reference inspection
Rechecked sampled frames of `Throw Food For Animals - Gameplay 2026-11-14.mp4` at 1, 3, 5, 7, 9, 11, 13 and 15 seconds. Saved [[S4 followup TFFA review.jpg]]. The reference shows low chase, zone/luck emphasis, food close-up, and an incomplete animal name resolving into the reward. Adapted to sunny plant creatures; its dark environment/black cut were not copied. Existing longer-video timing notes remain in [[References]].

## Verification and integration
Codex commit `a300f5c`, integrated through Git as `11e0027` on integration/s3-review. Applied only the 10 game-file delta to the normal vault after checking all 27 prior canonical sources against the integration base. No main merge, push or publication.

All ten suites passed: check, s4_garden_test, s4_visual_test, s2_test, s3_models_test, s3_rolls_test, hand_delivery_test, throwanim_test, launch_cleanup_test, interaction_pose_test. Final compilation and IK checks also passed in integration. Rojo build passed. `s4_polish_place.luau` validated all old embedded scripts before replacement; the saved candidate has 29 sources equal to source files. All 16,969 existing map parts retain name, transform, size and color. Canonical place equals the verified candidate byte-for-byte.

Normal-place SHA256: `F6A5A736F28A4D6B724247EA2B5326FD2C83DC6C6CB6DD44FC6FF4F7BD0A2912`.
Backup and reversible Git delta: `C:/Users/Selim/Documents/Codex/Roblox-collaboration/Codex/Projects/Siege Engine/build/s4-polish-backup`.

Studio was displaying `SiegeEngine_AutoRecovery_1.rbxl`. Its window was minimized; after activation, screenshot capture timed out. No live visual match, runtime verification or phone smoothness is claimed. Do not save an older open place over the updated file; open the normal file fresh. No gameplay/interface blocker for Claude.

## Selim's playtest
1. Open the normal SiegeEngine.rbxl fresh and press Play. Walk to the crank: check hands moving with its handle, STOP, walking away and an upgraded station.
2. Throw: check low chase, speed lines, zone transitions where reachable, suspense, full plant/name payoff, then clear camera/movement return. Try a full reveal and a skip.
3. Walk while carrying: the plant should sit between both hands. Plant it, Pick Up again, then Sell; arms should release properly. Include a large or mutated plant if available.
4. Place several plants and wait: check wandering, hopping and leaf waves, that they remain inside your garden, and that Pick Up/Equip Best/box capacity still work.
5. Repeat in a phone-sized view for names, buttons and smoothness. Report any hand gap or clipping with the avatar/station/plant involved.

Stop here for Selim's playtest. Do not start S5 automatically.
