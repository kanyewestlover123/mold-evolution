---
tags: [roblox, throw-seeds, milestone, visuals]
---
# S5 seed shop presentation

[[Throw Seeds for Plants]] · [[S5 Seed Shop and seed stands]] · [[References]]

Selim authorized S5 from Claude's visual handoff, then requested the vault GUI references be applied to all existing UI. This is one visual stage, with no S6 gameplay or sounds.

## What changed

- `MapBuilder.lua`: five studded wooden planter stands with soil, coloured rims, corner caps and square price rings. Keeps `Stand<n>`, `SeedIndex`, `Top`, labels and prompt contracts. Existing crates and flowers move behind the row as in Claude's S5.
- `SeedStands.client.lua`: each player sees their own LOCKED, BUY!, OWNED and EQUIPPED states; unaffordable seeds dim; prompts show Buy/Equip/Equipped. A yellow next-seed badge/ring and slightly raised moving seed draw attention to `NextSeed`. One throttled loop animates only nearby seeds. Server messages add brief stand feedback, including missing money.
- `SeedShopPresentation.lua`: read-only display state and percentage formatting. Uses `GameMath.seedOdds` for every normal/best-case rarity line. Locked zone fallback and `ShowBestCase` are respected; odds below the configured threshold display with `<`.
- `ShopUi.client.lua`: zone arrows, best-throw zone default, all five seed previews, rarity odds with NORMAL and UP TO columns, a short luck explanation, next-seed emphasis, full-width buy/equip buttons and server-result feedback. Existing plot shop entry and remote requests stay intact.
- `UiKit.lua` and `Config.UI`: image 2's faint studs on solid sky-blue headers, image 3's flat colours and darker lower button edge, heavy full outlines, consistent modest corners. Existing Fredoka text and drawn icons remain. No neon/glass assets.
- `CritterUi.client.lua`: matching headers/buttons, announcements/offline card styling, garden placement hint and Plants button. My Plants rows give names their own area and put 48px Pick Up/Place/Sell buttons underneath. Toolbar labels and full-width Equip Best fit phones. Sell retains the second-tap confirmation.
- `TrainingUi.client.lua`: flat STOP, studded green XP fill, gold 2x badge, boost timer moved above controls to stay on-screen. Timings, XP, boosts and crank animation are unchanged.
- `Hud.client.lua`: flat outlined cash/power trays, hidden during training and flight so they don't overlap the controls on phones.
- `LaunchClient.client.lua`: flat timing-zone bands retain the exact configured boundaries and marker logic; matching throw hint. Flight, reveal timing and camera logic remain unchanged. The Studio tour button inherits the shared style.

Presentation tuning lives in `Config.SeedShopArt` and `Config.UI`. Existing seed prices/luck, odds, income, growth/flight/training times and action cooldown are unchanged by Codex. Claude's gameplay integration is `68f3a23`.

## Self-checks

`check`, `s5_seed_shop_test`, `s5_ui_test`, `s2_test`, `s3_models_test`, `s3_rolls_test`, `s4_garden_test`, `s4_visual_test`, `hand_delivery_test`, `throwanim_test`, `launch_cleanup_test`, `interaction_pose_test`, and `pacing` pass. S5 gameplay includes 200,000 sampled real rolls and stand buy/equip checks. UI tests execute the real builders with stand-in services, cover all 35 seed/zone views, ownership states, requests, next-marker/dimming updates, zone switching, sell confirmation, training HUD visibility and four viewport sizes (320x568, 390x844, 844x390, 1440x900).

Rojo build and full map bake pass. `s4_polish_place.luau` validates the existing normal-place sources before replacing them and adding the two new scripts. `s5_update_place.luau` preserves saved geometry, adding 55 stand parts and moving only the 43 verified decoration parts behind the row. It checks the serialized result. No whole-map replacement.

Offline previews are generated from real model geometry and instantiated headless UI, with approximate type and unrendered UI viewports. They are not Studio screenshots. Studio activation succeeded but screenshot capture failed with `window capture timed out: timed out waiting on channel`, so live UI appearance, native prompts and phone performance remain unverified.

## Playtest

Open the usual `SiegeEngine.rbxl` fresh, then press Play. Check the next seed is easy to spot from the throw strip; buy Sprouty for $60, equip Basic for free, and try a seed you cannot afford. Confirm owned/equipped/next states update. Open the Seed Shop, switch zones, compare all five seeds and scroll to buy/equip. Check My Plants, Pick Up/Place/Sell confirmation, Equip Best, training STOP/2x/level-up, cash/power HUD, throw meter and reveal/offline/notice screens in a phone-sized view. No next milestone starts until Selim approves.
