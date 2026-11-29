---
tags: [roblox, throw-seeds]
---
# Store and luck popups code (2026-11-18)

Part of [[Store and luck popups 2026-11-18]]. The code lives in the worktree `Codex/Roblox-collaboration/Claude/Projects/Siege Engine/src`.

- `ReplicatedStorage/ShopLook.lua` (new): draws the TFFA shop look. Window (charcoal body, orange title bar, red X), section pills, gradient cards with a diagonal shine, green Robux buttons, round emoji icons, dark ODDS pills, live seed pictures and sparkles (four-point stars drawn from shapes; the font has no star glyph). No studs. Every colour and size comes from `Config.ShopLook`.
- `StarterPlayerScripts/StoreUi.client.lua` (rebuilt): the Store. Featured lucky throws (500x / 3 x 100x / 100x), Boosts, Gamepasses, the odds page, the seed pack results, and the "Next throw: 500x LUCK" and server luck lines. Lays itself out again when the screen width changes. Opens on an offer's odds when the player attribute `StoreOddsKey` is set.
- `StarterPlayerScripts/LuckOffers.client.lua` (new): the two small luck cards (TFFA "NEW FOOD UNLOCKED!" shape), each closing itself after `PopupSeconds`. Watches the server's `ThrowState`: Idle to Aiming shows the throw card (top-right corner, sized to stay clear of the power bar, compact on phones), Aiming to Idle (left without throwing) shows the leave card (top right, beside the right-hand buttons).
- `ServerScriptService/MonetizationServer.lua`: products `MegaLuckThrow` (player attribute and save field `MegaLuckThrows`) and `LuckyThrowBundle` (adds 3 to `LuckyThrows`). `ThrowBoost` uses a 500x throw first and now also returns the LUCK used.
- `ServerScriptService/LaunchServer.lua`: the "Shot" message carries `luckyLuck` (500, 100 or 0).
- `ReplicatedStorage/Config.lua`: `Config.Monetization` (new products, `MegaLuck`, `MegaLuckThrowsPerPurchase`, `LuckyBundleThrows`), `Config.LuckOffers`, `Config.ShopLook`.
- Tests: `tools/luck_offers_test.luau` (new), `tools/s9_test.luau` and `tools/s9_visual_test.luau` (updated), `tools/s5_ui_test.luau` (knows the ShopLook module).

See also [[Config]], [[LaunchServer]].
