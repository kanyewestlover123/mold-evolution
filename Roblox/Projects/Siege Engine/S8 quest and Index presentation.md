---
tags: [roblox, throw-seeds, milestone]
---
# S8 quest and Index presentation

Part of [[Throw Seeds for Plants]] and [[S8 Index, quests, leaderboards, server messages]]. Selim explicitly said “start s8” on 2026-11-15. Integrated 2026-11-16; awaiting his normal-place playtest. Gameplay handoff: [[2026-11-15 S8 index quests leaderboards visual handoff]]. Result: [[2026-11-16 S8 visuals integrated]].

## Built
- Top-centre quest strip reads server QuestText/Progress/Goal/Reward. Single-step goals omit numbers; counted goals show progress. It clears throwing, training, carrying and menus, and sits below active weather.
- Fixed pool of 12 yellow ground chevrons, two non-colliding parts each, raycast onto the ground every 0.12 seconds. Targets resolve per-player; arrows hide during throwing, training, carrying and menus. Arrival hides them. No server progression or navigation decisions are changed.
- Left column: Seed Shop, Index, My Plants. Each has a 48px-high touch target. Menus close each other and mark UiBusy so taps cannot throw/place through them. Rebirth belongs to S9 and is not added.
- Index groups the 42 unlocked plants by zone and rarity. Found entries show real voxel plants; missing entries show dark silhouettes and ???. Header and zone counts update from replicated Index data. Preview models exist only while open. Layout uses 2–7 columns according to available width and vertical scrolling.
- Quest rewards and own-player NEW ZONE REACHED! notifications use a FIFO that pauses during busy presentation. Shop unlocks and Divine+ announcements share the notification lane. Server announcements use the supplied text and retain mutation names and queue order.
- Boards are ordered LONGEST THROW / MOST PLANTS / RICHEST. Long names use a readable fixed font and truncate at the end; server row names, board IDs, stats and stores are preserved.

## Source map
All source paths below are under Projects/Siege Engine in the vault and assigned Codex checkout.
- src/ReplicatedStorage/ProgressPresentation.lua: ordered Index groups, responsive column count, guide targets and visibility.
- src/StarterPlayerScripts/ProgressUi.client.lua: quest strip, Index and queued reward/new-zone feedback.
- src/StarterPlayerScripts/GuideClient.client.lua: bounded local ground-chevron pool and cleanup.
- Config.lua: ProgressArt contains presentation dimensions, times, guide distances/colours and preview settings. Existing Config.Quests owns rewards/goals; clients never award anything.
- CritterUi.client.lua / ShopUi.client.lua: left navigation, menu exclusion, busy state and notification lane coordination. Existing shop, inventory and reveal behavior stays.
- LaunchClient.client.lua: publishes only local ThrowPresentationBusy from its existing phase to clear S8 overlays during aiming/flight/landing. No throw or camera calculations change.
- MapBuilder.lua: readable leaderboard name typography. Six existing board parts are replaced in the saved place to apply the new order/titles; other saved geometry is retained.
- tools/s8_visual_test.luau: executes real client builders with stand-in Roblox services. tools/s8_update_place.luau: validates old source, replaces scripts and board models, then verifies the serialized place. tools/render_s8_ui.py: approximate offline layout rendering, without viewport-model rendering, not a Studio screenshot.

## Integration and checks
Claude gameplay 81ff9f8 + Codex 4fea4c4 / 6b2cd01 are combined through Git on codex/visuals and integration/s3-review at 6b2cd01. 23 changed game paths were checked against f7e5d35 before applying the Git delta to the canonical vault. Original instructions and unrelated working changes were left alone.

18 relevant suites pass, including S8 gameplay (72 checks), actual S8 UI across 320x568, 390x844, 844x390 and 1440x900, discovery updates/silhouettes, menu busy/exclusion, FIFO rewards, own-player zone filtering, announcement text/order, guide target resolution, ground placement, pool bounds and cleanup. Existing S2–S7, throw/carry/training and compilation/math/pacing regressions pass. Rojo build and map bake pass. Final canonical S8 gameplay/client/compilation checks also pass.

The normal saved place contains 42 matching sources (six added). All 17,035 map parts outside the six board parts retain their name, transform, size and colour. No map reskin or rebuild was applied over the existing saved world. SHA256: 1F7EA1814BFCF87E841C41C21160C69B8B2BE24EB828E541C081CC997D357B5A.

Backups and reversible patches: C:/Users/Selim/Documents/Codex/Roblox-collaboration/Codex/Projects/Siege Engine/build/s8-before-integration. Offline layouts: canonical game build/s8-checks. Canonical final test logs are in build/s8-final-*.log.

## Contract adjustment and limits
The handoff's SeedStands target refers to hub stands removed in the accepted pre-S6 cleanup. The visual resolver uses that stand if present, otherwise the player's existing Plot<n>/BallShop. No server contract change or gameplay blocker is required.

Studio was minimized; after restoring it, capture failed with `window capture timed out: timed out waiting on channel`. No live Play test was performed. Native viewport appearance, scrolling, ground physics, phone smoothness and real cross-server leaderboard storage need Selim's playtest. The inherited pacing simulation excludes quest rewards. Real global boards need the published game; Studio only combines live test players. No publication is authorized.

Stop for Selim. No assistant contact, main merge, push, Roblox publication, S9 or sounds.
