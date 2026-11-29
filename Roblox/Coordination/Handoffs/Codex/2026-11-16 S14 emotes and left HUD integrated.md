---
tags: [roblox, throw-seeds, handoff]
---
# S14 emotes and left HUD integrated

Status: implemented and integrated after live Studio checks; **awaiting Selim's playtest**. Supersedes [[2026-11-16 S14 live baseline and pending retest]]. Selim also reported the cash/power HUD incorrectly shifted right; that correction is included.

Codex commits: `90ea472` (Claude dependencies), `9c935c0` (S14 corrections), `1b1fe29` (live carry verification, local pose ownership, left HUD), `56f86b8` (checked integration). Integration branch `integration/s3-review` at `deb44e8`. Canonical game receives only the checked 83-path Git delta. Original source baselines matched before applying; integrated files match Codex after normalization. No main merge, push, publication or assistant contact.

Changed client presentation: ThrowAnimation, CarryPresentation, CritterUi, TrainingUi, ShopUi, Hud and Config. Cheer/Plant/Pump return cleanly to Aim/Off; throws take priority. R6 has the full upward hop with shallow crouches. Raised arms spread outward. Local VisualEmoteToken shares arm ownership across client contexts, clears on finish/throw/Stop, and never decides server results. Carry follows animated palms; training pauses cosmetic tosses, then resumes. Reveal waits for the server's held model before Cheer, after camera return. Missing purchase and level-up hooks are present. Config.Emotes includes speeds, placement distance and delivery wait. HotbarArt controls compact left-side stats; low viewports use a row so the stats clear navigation. All gameplay/server source is identical to Claude's supplied snapshot.

Live evidence through FFmpeg: R6/R15 all emotes; actual throw/reveal/hand delivery and camera return; actual training level-up Cheer and resumed toss; final close preview with a temporary carried plant visibly raised above the character then restored to normal carry; left cash/power HUD. See [[References]]. The final carry ownership fix was tested with a local temporary model; the full real reward/skip path needs Selim's final playtest. Real sale/purchase/placement hooks were checked headlessly, not through full live shopping. Native phone controls and performance remain unverified. Existing sound asset-type failures were observed and left outside S14 scope.

Checks: compile, Rojo build, authored map build and saved-place serialization pass. 55 sources match; 25,455 authored map BaseParts preserved in roundtrip. Full suite run 24/26: pre-existing s7_visual_test excerpt harness fails; known intermittent hand_delivery_test failed that run and passed its focused rerun. Animation/carry/HUD/reward-handler checks pass on the final source. No claim of all tests green.

Usual place SHA256: `A3A3D5BC7F2C1CAD603068220729F5C7350350374EB4BFDB8130EF01F6FF1FC4`. Original place services/settings retained; authored Map and code units updated. Backup, originals, patch and manifest: Codex game `build/s14-before-integration`. Build scripts use the actual WorldArt dependencies; the old standalone bake fallback is not suitable for authored S11 scenery without this loading setup.

Studio is stopped in edit mode and temporary command bar cleared. **Close the older open place without saving over the rebuilt file, then reopen the usual SiegeEngine.rbxl.** Test: left cash/power at normal and phone sizes; full throw/reveal/skip and held-plant Cheer; place/sell/buy emotes; level-up Cheer, resumed training and jump/Stop exit. One Rojo server serves Codex on localhost:34872. Coordinator remains untouched. Emotes are still local; multiplayer relay needs a separate gameplay request carried by Selim.

Stop here for Selim's playtest. See [[S14 character emotes]].
