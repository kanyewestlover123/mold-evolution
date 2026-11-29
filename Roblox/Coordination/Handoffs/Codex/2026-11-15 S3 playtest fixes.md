---
tags: [roblox, throw-seeds, milestone, playtest]
---
# S3 playtest fixes — 2026-11-15

Selim reopened S3 during voice playtesting: no plant/animal appeared after the seed sprouted, the throw animation looked wrong compared with the supplied gameplay reference, and the character could not leave the throw strip after the reward reached their hands while the rest of the game kept running. He requested an update when fixes are ready and left the voice session. Scope is S3 fixes only.

Codex changes in its own codex/visuals workspace:
- LaunchClient: Ready destroys the throw hold and restores jump/rotation, aiming pose and camera. Idle also clears a leftover hold before checking cards/carrying, and a growth reveal releases the hold while retaining its own camera.
- PlantModels: position complete models with PivotTo, including the first placement below the landing point before parenting. This avoids depending on live weld assembly propagation to move visible geometry.
- ThrowAnimation: apply procedural joint poses through native Transform at PreSimulation for both Motor6D and AnimationConstraint. The throw replaces the default Animator pose, and bind frames/rig attachments stay unchanged. While walking on the pad, only the arms use the ready pose; the rest of the body keeps its locomotion animation. Existing pose design and release timing remain.
- Tests: execute the actual Ready handler and hold helpers; check whole-model placement at distant landing coordinates for all 49 species, stages and mutations; check default animation transform clearing. Lune's missing native PivotTo is supplied only in the test runtime.

Checked the 2026-11-13 reference video's throw at 13.7–14.8 seconds. The saved normal place matched all 26 canonical script sources before changes. No server logic, roll odds, saves or economy changes.

Checks passed in Codex: launch_cleanup_test, throwanim_test (R6, R15 and AnimationConstraint), s3_models_test (49 models; maximum 45 parts), s2_test, check (compilation and general checks), hand_delivery_test, git diff --check, Rojo scripts build.

Live verification limitation: Studio window capture timed out twice, including one recovery attempt. No Studio runtime, visual match, phone performance or user acceptance is claimed. The geometry fix addresses an identified placement weakness; the original missing-reveal report still needs a live retest.

Partner review: one Claude read-only review confirmed plant placement and hold cleanup, and found a blocking gap in the initial animation change for AnimationConstraint rigs. Focused correction now uses native Transform for both joint types, without writing rig attachments. The review's walking observation was also addressed and tested. Throw tests rerun: R15, R6 and upgraded joints pass; spin remains continuous, bind frames remain unchanged, Animator pose is replaced, and walking locomotion is retained. Compilation/general checks pass after correction. No second automatic review round; final correction was locally checked, not independently re-reviewed.

Implementation follows [Roblox's AnimationConstraint guidance](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint): use Transform at PreSimulation and preserve rig attachments.

Integration: Codex 239212f8adc2059bd76a1031233075b428680ea7; integration/s3-review 23929803ac25a2b602f344df42d30b348fd74d96. All eight changed game paths matched the old integration before applying the Git delta, then matched the final candidate after applying. Normal-vault Rojo build and map bake pass. All 26 embedded scripts match canonical source. Place SHA256: 9D710B5F8843ACAB6E48B74DE47BEAC893CB153874DFC48B7299536DFDDF59CE. Original place (99130782...) is backed up at C:/Users/Selim/Documents/Codex/2026-11-15/new-realtime-voice-chat/S3-fix-backup/SiegeEngine.before-fixes.rbxl. Full review JSON is saved beside this handoff. No main merge, GitHub push, Roblox publication, coordinator worker activation or next milestone.

## Retest in the normal place
1. Stop Play, reopen the usual Projects/Siege Engine/SiegeEngine.rbxl, then press Play.
2. Throw and let the full reveal finish: see sprout, bud, full plant, eyes/jump and name/rarity.
3. After the reward arrives in hand, walk off the strip, jump, and place it in the garden.
4. Try another throw and skip its reveal. Confirm normal movement and camera return.
5. Check the spin and overarm motion against the reference. Report whether it still needs pose/camera tuning.

[[S3 Plants and rarity]] · [[S3 implementation]] · [[Throw Seeds for Plants]]

## 15:20 — restored fixes inside open Studio

Selim reported that nothing changed. The normal place had been resaved at 15:14 with the three older scripts (ThrowAnimation, PlantModels, LaunchClient); all other script sources matched canonical source. Preserved that save as S3-fix-backup/SiegeEngine.resaved-1514.rbxl in the voice-chat workspace. Source fixes in the canonical vault and Git were intact.

Screenshot capture still failed, but Studio accessibility worked. Prepared a source-only command for the three fixed scripts, with an edit-mode assertion and undo waypoints. Selim clicked Run; Studio output confirmed S3_FIXES_APPLIED_239212f. Saved the open place with Ctrl+S at 15:20. Deserialized the saved file and verified all 26 embedded scripts against canonical source. No map rebuild or replacement in this recovery; existing Studio content preserved. Current saved-place SHA256: C329475E5B91B58280EA3F64A94AFD0BF3D485640B18257C18E14B502753D9F8. Command bar cleared afterwards. Runtime/visual retest remains pending.
