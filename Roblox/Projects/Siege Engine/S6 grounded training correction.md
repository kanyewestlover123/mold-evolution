---
tags: [roblox, throw-seeds, milestone]
---
# S6 grounded training correction

Selim reported that the character floats after the preceding throw correction. S6 remains unaccepted. Intent: keep feet on the ground with a visible arm throw and retain the larger dummy distance.

Found TrainingView.start raised HumanoidRootPart by 0.5 studs each entry, then rigid AlignPosition held all axes at that height, even during falling or station replacement. Changed to non-rigid world-axis per-axis alignment with MaxAxesForce Y=0, applied at center of mass. X/Z stay held; gravity and Humanoid floor contact own Y. Entry preserves current Y, and camera framing follows actual root Y as the character settles. Removed the training torso-lean call and set BodyLean=0; arm wind-up/release and 11.2–13.3-stud dummy distance remain. No changes to server training, ring, XP or prices.

Files: TrainingView.lua, Config.lua, TrainingUi.client.lua, tools/training_view_test.luau. Commit `982573f` integrated through Git from base 3fe9359. Backup/patch: Codex game build/s6-grounded-backup. Final normal-place SHA256 `8F8E0F4F0148D1DEEF486393352752489FE713D33C95FD42122E1F86AB2A5133`.

PASS: five-tier training lifecycle including vertical force zero, no entry lift, five repeated entries per tier without accumulating height, grounding-following camera frame, control/camera restoration, S6 motion/spacing/seed attachment, 960 rig reach samples, UI checks and compilation/general math/pacing. Rojo build and map bake pass. All 33 final saved script sources match; all 17,041 existing world parts preserved exactly. Reference for force-limit settings: [Roblox AlignPosition documentation](https://create.roblox.com/docs/reference/engine/classes/AlignPosition).

Attempted live inspection with the computer-use skill: Studio was minimized; after activation screen capture failed with `window capture timed out: timed out waiting on channel`. No Studio edits, save or live animation verification occurred. Native physics and visible throwing still require Selim's retest.

Retest: reopen usual SiegeEngine.rbxl fresh without saving the older Studio copy over it; Play; walk onto training and check feet remain on ground while arms throw; STOP/jump and re-enter repeatedly; upgrade if affordable and check no rising. Stop for Selim's result. No S7, sounds, assistant contact, push, main merge or publication.
