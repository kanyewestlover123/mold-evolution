---
tags: [roblox, throw-seeds, milestone]
---
# Pre-S6 training view and shop cleanup

Selim requested a separate TFFA-style training view, jump to exit, garden box removal, and a simple Seed Shop with no odds or hub seed displays. This is a correction before S6, not authorization to start S6.

Implemented in Codex `263bf0c`, integrated through Git into integration/s3-review `c2ae9da`, the normal vault source and SiegeEngine.rbxl.

- `TrainingView.lua`: local rigid position/orientation hold at the existing StandSpot, no joystick movement, noncolliding moving station decoration, close side/rear camera with portrait framing. Preserves native jump input. Cleans constraints and restores movement, rotation, collision and camera. Camera does not replace a reward reveal.
- `TrainingUi.client.lua`: starts/retries the view after server Training, jump and STOP release immediately and send the existing StopTraining action. Restores on server stop, character removal/death and replaces the view when the station upgrades. Server still owns ring validation, XP, boosts and AFK. Ring size unchanged.
- `PenClient.client.lua`: no longer builds GardenBoxes. Existing server slot layout and wandering remain. `Config.GardenArt.SoilTop=0` puts plants on grass.
- `ShopUi.client.lua`: seed model, name and buy/equip button. Removed odds, zone selector, explanatory text, tier/luck stats and next-seed badges.
- `MapBuilder.lua`: no shared hub SeedStands. SeedStands client retired to a no-op. Existing plot shops and next-seed plot pedestals remain; ShopServer safely handles an absent hub model. Server code is unchanged.
- Tuning: training camera/hold numbers in Config.InteractionArt; shop spacing in Config.SeedShopArt.

Reference checked: [[Throw Food For Animals - Gameplay 2026-11-13.mp4]] at 0:40. See [[References]] for an extracted frame and the updated phone shop layout. Layout image is an offline approximation and does not render the seed viewports.

Checks passed: compilation/general maths, headless shop/UI at four viewport sizes with jump StopTraining request, TrainingView lifecycle at all five station tiers, actual ShopServer purchase/equip regression and 200,000 roll consistency checks, garden gameplay/income, and 720 R6/R15/upgraded-arm reach samples. Rojo build/full map bake pass. Final saved-place check: 32 sources match canonical source, all 16,969 remaining map parts retain name/transform/size/color. Only the 55 requested hub stand parts were removed from the saved map. Live physics, native phone jump and camera appearance require Selim's playtest; no Studio playtest is claimed.

Backup, patch, original changed files and SHA manifest: Codex game `build/pre-s6-before-integration`. Normal place SHA256: `89541C04CE409F75A18C6901F0A3BAE78D8DCECDB1AA9BC52A60A7F8B80483E3`.

## Playtest
1. Close the older open Studio copy without saving it over the updated file. Reopen the usual SiegeEngine.rbxl and press Play.
2. Enter your crank ring. Confirm the camera frames you and the wheel, cranking continues, and joystick/keyboard movement cannot push you away. Tap a 2x bubble.
3. Press Space or the phone jump button. Confirm normal movement/camera return. Walk off then back on the ring to restart. Check STOP too, then reset your character and retrain. If upgrading, check the view survives the station replacement.
4. Check plants walk on grass without boxes. Place/pick up plants and check income.
5. Open your plot Seed Shop, buy an affordable seed and equip an owned one. Confirm there are no odds/zone/stat sections and no shared hub displays.

No assistant contact, publication, main merge, push, sounds or S6. Await Selim's playtest.

## Horizontal shop follow-up

Selim requested side scrolling. Seed cards now form one horizontal swipe row in a compact panel; no vertical seed list. Config.SeedShopArt.CardWidth and PanelMaxHeight control sizing. Codex `ef3bd75`; integrated through Git. UI tests verify horizontal layout/canvas/scroll direction and phone dimensions; offline layout inspected. Saved place still has 32 matching sources and 16,969 preserved parts. Final SHA256: `2F51176DB926BD209B0699DF15C7722AD8167A4D1DCD0DDF7A5B3A7BE5AD8810`. Earlier hash above is superseded. Backups: Codex game build/pre-s6-before-horizontal. Test swiping left/right and buying/equipping from the plot shop.
