---
tags: [roblox, throw-seeds, milestone]
---
# S9 inventory and Store presentation

Part of [[S9 Inventory and monetization]] and [[Throw Seeds for Plants]]. Implemented on Selim's “start s9” instruction, 2026-11-16. His revised scope replaces the brief: no rebirth, no Auto Throw, inventory equip and an 8-Robux one-throw 100x Luck product.

## Built
- My Plants gives every plant Equip or Unequip. Stored/garden plants can be held, and a held plant can go back to storage. Sell confirmation and Equip Best remain.
- CarryPresentation hides the chest plant and yields both arms during Aiming/Thrown, then restores it on cancellation/finish. The server still owns inventory and swap timing. Swap feedback names the plant put away.
- Left-side Store uses existing studded panels, outlined Fredoka text and large green purchase buttons. 100x Luck is first, with the price and one-throw duration. All four passes show OWNED from server attributes. All four products use the server Buy contract. No Rebirth or Auto Throw control.
- View odds opens inside the same Store. Lucky Throw shows per-plant probabilities for the equipped seed, selected zone, Normal + zone start or Perfect + zone end, and current server luck. Seed Pack shows per-plant odds for the furthest zone derived from BestThrow. This is a presentation inference permitted by the handoff; BandsCleared is not replicated. Probabilities use shared GameMath, with a separate-mutation disclosure.
- LuckyThrows count and next-throw label; Shot.lucky supplies the 100x LUCK moment. Shot.extra adds one parallel seed model, with replacement/respawn/expiry cleanup. Extra rewards queue a +1 plant notice; full inventory reports a sale. Extra/Pack Caught messages never start a second growth reveal.
- Seed Pack results show the three actual awarded plant models, mutations, rarity and storage/sale state in a scrolling result panel. No near-miss or reroll animation.
- Server Luck banner names the buyer and uses the real expiry. Weather names the summoner and only shows Rain coming next when WeatherQueued > 0. Quest/weather/status placement accounts for the boost banner. Carrying no longer suppresses the server quest or ground guide.
- The approved six-row, 36-slot garden uses the gameplay Config. No pen resizing or saved map replacement.

## Source map and contracts
Under Projects/Siege Engine: `StoreUi.client.lua` is the new Store/results/status client; `CritterUi.client.lua` handles Equip/Unequip, swap notices and the extra/pack reveal guard; `CarryPresentation.client.lua` yields throw arms; `LaunchVisuals.client.lua` draws the extra seed; `WeatherClient.client.lua`, `ProgressUi.client.lua` and `ProgressPresentation.lua` handle banner/quest changes. Presentation tuning is `Config.StoreArt`. Server sources come unchanged from Claude's S9 commit.

Clients send Game `Buy {kind, key}`, `Equip id`, `Unequip id`. Server Purchased/Caught/Shot events and Pass_*, LuckyThrows, ServerLuck* and Weather* attributes supply displayed outcomes. No MarketplaceService purchase logic or roll decisions moved onto phones.

## Checks and integration
22 suites pass: check, S2, S3 rolls/models, S4 garden/visual, S5 shop/UI, S6 visual, S7 gameplay/models/visual, S8 gameplay/visual, S9 gameplay/visual/motion, training view, hand delivery, interaction pose, launch cleanup and throw animation. New tests execute real clients against replicated state/events: owned/request paths, paid odds, 4 viewport sizes, result previews, busy/menu cleanup, carry hide/restore and parallel seed cleanup. Weather tests cover summoner and both queued/nonqueued states. Garden checks cover all 36 home slots inside the unchanged fence.

Rojo build and map bake pass. Normal-place updater verifies 44 saved sources and preserves all 17,041 map parts by name, transform, size and colour. The canonical S9 gameplay/client/compile checks pass again after integration. Offline 320x568 Store and odds layouts inspected; these are approximations, not Roblox renders. See [[References]].

Gameplay: Claude `2e6b21c`, combined in Codex as `96310ea`. Visuals `efef9ce`; offline renderer `3820dbe`. Integration branch `integration/s3-review` ends at `b1e012a`; Codex `codex/visuals` at `3820dbe`. All 27 changed game paths were checked against S8 before the Git patch was applied. Backup/originals/patch: Codex game `build/s9-before-integration`. Final usual-place SHA256: 4592A5D0627AD8AACC3474A031E1503C8C306105FD268C04D210BCE274DE3B76.

Studio capture failed twice: `window capture timed out: timed out waiting on channel`. No live play, real Robux purchase, phone performance or physics validation is claimed. The older normal place remains open in Studio. Close without saving and reopen the updated usual file. Product IDs remain 0; Studio purchases are free test grants. Real IDs/prices need setup before publication, as described in the milestone note.

No gameplay blocker to relay. No assistant contacted, main merge, GitHub push, publication, sounds or S10. S8's earlier pending playtest status is not treated as acceptance. Stop for Selim's S9 playtest.
