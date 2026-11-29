---
tags: [roblox, throw-seeds, handoff]
---
# Circular 2x training bubble restored

Selim reported that 2× had become a square and asked for a circle. TrainingUi already rounded the face, but UiKit.bevel added a rectangular lip over it. Removed that bubble-only bevel and set its UICorner to a half-size radius. The countdown ring and existing reward/tap behavior remain intact. No server changes.

Verified in actual Studio training with FFmpeg: circular gold 2x XP bubble, circular white timer border, training and level-up feedback still running. Image: [[References/Images/S14/2026-11-16 circular 2x bubble.jpg]]. Compile/general checks, existing S14 reward-handler checks and Rojo build pass. Saved-place roundtrip verifies 55 matching sources and all 25,455 map parts unchanged in geometry, color and material.

Codex `da5f759`; integration/s3-review `a32d6de`; applied through checked Git patch to canonical source and the usual SiegeEngine.rbxl. Place SHA256 `AFC8ECE882704AB93D7641C745EAAB665AF6AEECF9EF5998792854EFA92F209F`. Original place and patch/manifest: Codex game `build/bubble-circle-before-integration`.

Studio Play stopped; temporary command cleared. Reopen the usual place fresh without saving the older open copy over it. Check a circular bubble appears during training and tapping it still awards the server-confirmed boost. Stop for Selim playtest; no other assistant contact, push, main merge, publication or next milestone.
