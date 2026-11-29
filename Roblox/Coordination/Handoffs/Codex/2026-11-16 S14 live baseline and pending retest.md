---
tags: [roblox, throw-seeds, handoff]
---
# S14 live baseline and pending retest

Status: **incomplete; candidate corrections isolated, awaiting live retest.** Selim authorized start and required actual in-game observation before changes. FFmpeg gdigrab works; native screenshot capture times out. Recorded the existing R15/R6 emotes and carry/training conflicts in the normal place before correcting them. See [[S14 character emotes]] and [[References]].

Workspace: `C:/Users/Selim/Documents/Codex/Roblox-collaboration/Codex`, branch `codex/visuals`. Imported Claude's supplied S10–S14 dependencies through a Git diff against c5e8ea0, including Juice's untracked source, as `90ea472`. Claude's workspace and unrelated Codex changes were not edited. S14 source delta is six client/config files plus tests/build tools; server files remain identical to Claude's supplied snapshot.

Changes: ThrowAnimation.IsEmoting; carry follows animated palms instead of overwriting arms; trainer pauses cosmetic toss during emotes; training level-up Cheer; second seed-buy Pump; reveal Cheer after camera return; R6 full upward hop with shallow crouch; outward raised shoulders; speed zero disables; end frames reset exactly and throws take priority. Config.Emotes adds TrainingCheerSpeed and PlantNearDistance. No server relay added.

Checks: compile, Rojo build, authored map serialization pass (55 exact sources, 25,455 parts). 24/25 existing suites pass; new s14_emote_ui_test passes. Pre-existing s7_visual_test still fails in its extracted reveal harness. Animation regression covers all three emotes on R6/R15 and Cheer on upgraded joints, priority, restoration, Aim, disabled settings. Carry/trainer tests cover yielding and resumption.

**Not integrated or playtest-ready.** Need corrected live recording, real reward-event/throw/camera checks, then Git integration and normal-place rebuild. Rojo server is the Codex project's `rojo serve default.project.json --port 34872`; old processes 16724/16808 were stopped. One active server; coordinator untouched. Studio stopped Play; temporary command bar cleared. It currently shows Rojo's old-connection error: click Okay, then Connect localhost:34872. Automated clicking fails with `coordinate input geometry is unavailable`; fresh native capture still times out. Selim was asked for that click. Continue through FFmpeg captures, and never substitute headless results for live validation.

Candidate: Codex game `build/s14-candidate.rbxl` (internal build only). Test record: `build/s14-test-results.json` (existing-suite run before the new UI suite). Build explicitly loads WorldArt dependencies; the older tools/bake.luau silently falls back to primitive scenery outside Studio and should not be used for S11+ authored map output without equivalent module loading.

No other assistant contacted; no main merge, push or Roblox publication. No gameplay source corrections by Codex. Multiplayer emote visibility remains a separate gameplay request for Selim to relay if desired.
