---
tags: [roblox, throw-seeds, milestone]
---
# Seed shop TFFA height and palette integrated

Selim confirmed the pre-S6 changes passed, then requested a taller seed shop and the TFFA reference colours. Implemented Codex `e6c5e25` and integrated through Git into the normal vault game and SiegeEngine.rbxl. No S6 started.

Reference: existing TFFA 2026-11-13 recording, 1:05. Tall light-grey cards, magenta header, charcoal framing, white outlined names, green buy/equip actions, red unaffordable action and grey Equipped state with lime selection outline. Existing sideways scrolling is retained. Preview fills the middle of each tall card; action stays at the bottom. No odds or extra stats added. Palette changes are scoped to the Seed Shop.

Files: Config.lua (SeedShopArt palette and dimensions, panel max height 560), ShopUi.client.lua (responsive tall cards, large transparent model viewports and scoped palette), s5_ui_test.luau (existing UI checks also verify tall cards/usable preview at four viewport sizes and theme). Other menus and all gameplay are unchanged.

Checks passed: real UI construction, purchase/equip requests, horizontal row/canvas, no odds/zone/stats, four viewport sizes including phone landscape; seed cards remain over 200px high and previews at least 96px. Offline phone layout inspected. Saved place verification: all 32 script sources match, all 16,969 map parts retain name/transform/size/color. Native appearance and swiping await Selim's playtest. No Studio runtime claim.

Normal place SHA256: `73B07EE66CEC7158009B179D9B0D189519B49C1CBCCD324DB2225AA45D73DE9D`. Backup, original files and Git patch: Codex game build/seed-shop-tffa-backup.

Test: reopen the usual SiegeEngine.rbxl fresh without saving an older open copy over it. Press Play, open the plot Seed Shop, check the taller grey/magenta theme and large seed models, swipe both ways, buy/equip, then check phone portrait/landscape. Stop for Selim's test. No assistant contact, push, main merge, publication or sounds.
