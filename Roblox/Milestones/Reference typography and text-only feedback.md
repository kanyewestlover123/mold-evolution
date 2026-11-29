---
tags: [roblox, throw-seeds, milestone]
---
# Reference typography and text-only feedback

Selim requested the attached clip's text/text-box styling and text-only training level-ups and similar feedback. His follow-up explicitly requires **TFFA for rising luck**, overriding the new clip for that presentation. [[References/References]] stores both references.

Implemented in Codex `44d9861`, combined through Git into integration/s3-review `480a1fc`, canonical source and the usual SiegeEngine.rbxl. Waiting for Selim's playtest.

- UI and floating effect typography uses a single Config.UI.TextFont token (GothamBlack), heavy compact lettering and dark outlines. Shared labels have configured size limits.
- PopupPresentation now shows floating coloured title/white detail words for all existing shop, sell, quest, level-up, notice and purchase hooks. Optional upgrade actions retain a real button. Existing queue priorities, cinematic/menu pausing and training-safe behavior are retained.
- Training XP/level numbers have no background panel. STOP and 2x boost targets remain interactive controls. Passive quest, weather and server-boost text lose their surrounding boxes; the small quest progress line remains.
- Rising luck uses TFFA's pale translucent rounded field, a changing number colour, smaller LUCK caption, broad translucent zone strip, restrained number bumps and a late serrated red treatment with green number. Existing continuous distance-based luck calculation, server rolls and timing are unchanged. Late treatment starts at the configured 10X for this game's shorter six-zone progression.
- Menu/button stud styling remains from the prior requested pass. No server scripts, gameplay, map geometry, sounds or publication changed.

## Checked

All scripts compile; general math/pacing checks pass. Existing S10 shared-notification/four-viewport checks, S14 reward emote checks, S9 hotbar checks and S6 trainer visual checks pass. Rojo build passes. Saved-place roundtrip verifies all 55 source units and all 25,455 existing map parts, including names, transforms, colours and materials.

Observed the actual game through FFmpeg after native capture returned `window capture timed out`. Saw the new passive quest text, notification with no plate, actual training reps and a real training level-up, text-only XP/level progress, and a real throw's continuously rising luck 1.13X -> 2.76X and reveal. The first throw attempt stayed in training; the next stayed aiming; the separate final Fire request produced the recorded flight. Those intermediate captures are diagnostic, not flight verification. The manually queued notification recording is a visual check only; the later training clip captures a real server level-up. High-luck late banner, portrait/native phone performance and all menu long-text edge cases still require playtesting. Pre-existing sound asset-type failures appeared and were left alone.

## Files and recovery

Config.lua: shared text and FlightHud presentation tuning. UiKit.lua: font/size constraints. PopupPresentation.lua: transparent notification container and semantic title colour. TrainingUi/ProgressUi/WeatherClient/StoreUi: passive backgrounds removed. LaunchClient: TFFA luck styling. Hud/CritterUi/LaunchVisuals/PenClient/Juice: shared font token.

`tools/text_style_place.luau` retains existing place content while updating source and checks its roundtrip. `tools/text_style_integrate.py` checks originals, backs up and applies the Git delta. Recovery snapshot, originals, patch and manifest are in Codex game `build/text-style-before-integration`.

Normal-place SHA256: `C89992363ECB36BFA82646CF9F496A473B1F788A6102CED6D2A5BD27D87A64E8`.

## Selim's test

1. Close the older open place without saving over the updated file. Reopen your usual SiegeEngine.rbxl and press Play.
2. Train to a level-up: check floating words, XP numbers, STOP and 2x target.
3. Throw: check continuously rising luck, zone strip and the later red banner on a long/high-luck throw.
4. Sell/buy and finish a quest: check text-only feedback. Check menus and portrait/landscape phone text.

No next milestone, assistant contact, main merge, push or Roblox publication.
