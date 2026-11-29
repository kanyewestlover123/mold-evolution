---
tags: [roblox, throw-seeds, handoff, milestone]
---
# S8 visuals integrated for playtest

Selim started S8 on 2026-11-15. Claude gameplay 81ff9f8 and Codex visuals 4fea4c4 + 6b2cd01 are combined through Git into codex/visuals and integration/s3-review at 6b2cd01, canonical source and the usual SiegeEngine.rbxl. S7 passed per the home/milestone record. See [[S8 quest and Index presentation]] for source map, contracts and detailed checks.

Built quest/progress/reward bar, ground chevrons, 42-plant zone-grouped Index with model previews and unknown silhouettes, left navigation, queued quest/zone notifications, supplied Divine+ announcement text and readable reordered leaderboards. Busy states clear overlays during throwing/training/reveal and prevent menu taps reaching the world. Server results, rewards, stores and earlier gameplay preserved. Removed hub seed stands resolve visually to the player's existing Seed Shop; no gameplay blocker to relay.

18 relevant suites, Rojo build and map bake pass. Final canonical S8 gameplay/UI/compilation checks pass. Four viewport sizes, queued bursts, live Index changes, guide cleanup and server announcement order/text are checked headlessly. Final place: 42 matching sources; all 17,035 non-board map parts preserved; six board parts updated. SHA256: 1F7EA1814BFCF87E841C41C21160C69B8B2BE24EB828E541C081CC997D357B5A. Backup/patch: Codex game build/s8-before-integration.

Studio capture failed after activation: `window capture timed out: timed out waiting on channel`. Live visuals/physics, phone performance and actual global leaderboard storage remain unverified. Studio has an older normal place open. No assistant contacted; no main merge, push, Roblox publication, S9 or sounds.

## Selim playtest
1. Close the older open Studio place without saving it over the update. Open the usual Projects/Siege Engine/SiegeEngine.rbxl fresh and press Play.
2. Check the top quest, reward and yellow arrows. With a new save, throw once, plant it and follow the next goals. Each completion should pay once and show its own queued popup. Existing saves can start at a later quest.
3. Open Index from the left. Found plants show their real models; others are dark silhouettes with ???. Swipe down through six zones. Discover a new plant, reopen and check Found X/42 updates. Close with X; verify shop/My Plants and throwing still work.
4. Reach Berry Forest for the first time: NEW ZONE REACHED! should show after the throw/reveal. During weather, check the quest and weather text do not cover one another. Check arrows/nav clear the throw meter and training controls.
5. Walk to the back cliff. Check LONGEST THROW, MOST PLANTS and RICHEST fill with your test player's name within about a minute. Divine/Prismatic results should use “grew a” announcements with both mutations when applicable.
6. Check portrait/landscape readability, scrolling and smoothness on a phone. Main question: is there always something to chase?

Stop for Selim's playtest.
