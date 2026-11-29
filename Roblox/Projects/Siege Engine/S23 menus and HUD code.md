# S23 menus and HUD code

#roblox #throw-seeds

Milestone: [[S23 Every menu and the HUD]]. Code lives in the worktree `Codex/Roblox-collaboration/Claude/Projects/Siege Engine/` (branch `claude/s17-twenty-zones`).

## Numbers to tune (all in `Config.lua`)

- `Config.Player.WalkSpeed` (22): the server sets it on every character.
- `Config.HudArt`: zone strip size, how fast money rolls (`MoneyRollRate`), the red spend colour, income count-up, and the Welcome back card (`OfflineCountSeconds`, `OfflineCoins`, `WelcomeWidth/Height/Header`, `CollectText`).
- `Config.TrainingBar`: the TFFA-style training bar: height, gap under STOP, track and blue fill colours, fill speed, width share and limits.
- `Config.SeedShopArt`: idle motion per seed (`Idle`), trail dots, NEXT! glow and hop, ODDS button and chip sizes.
- `Config.ProgressArt`: Index tabs, banner, spin speed, COMPLETE! stamp, quest pill fill and celebration, which quest kinds show "3/7".
- `Config.PopupArt`: toast stamp-in, shine and icons.
- `Config.Quests`: the full chain to zone 20 (`Version = 2`, `OldLength = 26`) and the repeat quests.

## Server (decides everything)

- `QuestServer`: new quest kinds Discover, CompleteZone, Zones, Perfect; publishes `QuestKind`; moves old players past step 26 onto the new list once (`QuestVersion`); tracks `PerfectStreak` from real throws.
- `CritterServer`: when a new plant completes its zone, sends `zoneComplete` and sets `ZonesComplete`.
- `LaunchServer`: tells the quest system whether a throw was Perfect.
- `Main.server.lua`: walk speed.
- `GameMath`: `zonePlantCount`, `zoneProgress`, the new quest values and rewards.

## Client (only shows things)

- `Hud.client.lua`: money roll, red spend float, income count-up, zone strip ("🌻 Zone N/20" only).
- `ShopUi.client.lua` + `SeedShopPresentation.lua` + `SeedLooks.lua` + `SeedModels.lua`: seed looks, idles, trails, NEXT!, odds browser.
- `ProgressUi.client.lua`: Index tabs, banner, spinning plants, stamp; quest pill celebration; ZONE COMPLETE! and NEW ZONE DISCOVERED! toasts.
- `PopupPresentation.lua`: toast stamp-in, shine, icon.
- `CritterUi.client.lua`: Welcome back card on `UiKit.panel` with COLLECT and `Hype.coinsTo` into the money counter.
- `TrainingUi.client.lua`: the level bar under STOP (`LevelBar` with `LevelText` and `CountText`).

## Tests

- `tools/s23_test.luau`: walk speed, seed looks, odds maths, the quest chain through the real QuestServer, Index, HUD, Welcome back and the training bar.
- `tools/s23_index_sim.luau`: simulates many players to see when "find" quests and zone completion happen.
- `tools/ui_check/s23_specs.py` (+ `s23_theme.json`): writes roblox-ui specs for the Welcome back card, the training bar and the zone strip at 640×360, using the game's real sizes. Run `python tools/ui_check/s23_specs.py`, then the skill's `verify_ui.py tools/ui_check/S23*.json`. Keep the numbers in the spec in step with Config if those parts change.
- Updated because S23 changed what they check: s8_test, s8_visual_test, s10_finish_test, s10_visual_test.
