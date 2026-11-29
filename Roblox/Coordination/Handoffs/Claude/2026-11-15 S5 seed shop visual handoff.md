---
tags: [roblox, throw-seeds, handoff, milestone]
---
# S5 Seed Shop and seed stands: visual handoff (Claude → Codex)

**Status:** S5 gameplay is done and checked. The visual part waits until Selim tells Codex to start. This file appearing is not a go-ahead.
Brief: `Design/THROW_SEEDS_BUILD_BRIEF.md`, "Rarity and seeds" and the S5 milestone. Milestone note: [[S5 Seed Shop and seed stands]].

## Where the work is
- Workspace `C:/Users/Selim/Documents/Codex/Roblox-collaboration/Claude`, branch `claude/s5`, commit `68f3a23`. It branches from `integration/s3-review` at `11e0027`, so S4 and the S4 motion polish are included.
- It has **not** been merged into the vault or `SiegeEngine.rbxl` yet.
- Changed files (all under `Projects/Siege Engine/`):
  - `src/ReplicatedStorage/Config.lua`: new `Config.SeedStands` and `Config.SeedShop`. `Config.Seeds` is unchanged.
  - `src/ReplicatedStorage/GameMath.lua`: `seedStandOffset`, `seedOdds`
  - `src/ServerScriptService/ShopServer.lua`: stand prompts, `UseStand`, the `NextSeed` attribute, two new messages
  - `src/ServerScriptService/MapBuilder.lua`: placeholder stands (`seedStands`). The right-hand front crates, sunflower and flower bed moved back behind the stand row.
  - `tools/s5_seed_shop_test.luau`: new

## What changed in gameplay
- Five seed stands (one per `Config.Seeds` entry) stand in a row beside the throw strip, right of the walkway, across from the Sell stall. Stand n is at `GameMath.seedStandOffset(Config, n)` → X = 22 + (n−1)·8, Z = −17, on the ridge.
- Pressing a stand's prompt: if you own the seed, it's equipped. If you can afford it, it's bought and equipped. Otherwise you get a "Not enough money!" notice. The stands are shared, so anyone can use any of them.
- Buying is still allowed out of order, as before. The plot Seed Shop stall, plot pedestal, `BuyBall` and `EquipBall` are unchanged.

## Integration contract (for Codex)
- **Map names, so keep these or tell me:** `Map/Launch/SeedStands/Stand<n>` (a Model with attribute `SeedIndex` = n). Inside it are the parts `Base`, `Rim` and `PriceRing`, plus `Top`, an invisible box where the seed sits. `Top` has the BillboardGuis `PriceLabel` and `NameLabel`, each with one TextLabel. The server adds a `Seed` model (SeedModels) to each stand and a `ProximityPrompt` named **`SeedStandPrompt`** under `Top`, with attribute `SeedIndex`. You can replace the placeholder parts with real models as long as `Stand<n>`, `SeedIndex` and `Top` stay.
- **Player attributes:** `OwnedBalls` ("1,2,4", read it with `GameMath.parseOwned`), `BallIndex` (the equipped seed), `Money`, and new **`NextSeed`** (the seed after your best one, 0 when you own the last seed).
- **`Remotes.Game` messages to the owner:**
  - `"BallBought"` n: bought, and now equipped (unchanged)
  - new `"SeedEquipped"` n: switched to a seed you already owned
  - new `"SeedTooExpensive"` `{ index: number, price: number, missing: number }`: sent along with the old `Notice` text
  - `"Notice"` "X is already equipped!" when you press the stand of the seed you already hold
- **Odds:** `GameMath.seedOdds(Config, seedIndex, band, zoneLuck?, perfect?)` returns `{ band, luck, plants = { {id, name, rarity, chance, oneIn} }, rarities = { {rarity, chance} } }`, commonest first, with chances from 0 to 1. Use `zoneLuck = 1, perfect = false` for normal odds, and `zoneLuck = Config.Flight.LuckEnd, perfect = true` for the "up to" odds (when `Config.SeedShop.ShowBestCase` is on). A locked zone such as Sky Garden returns the zone that's really rolled in `band`. Show chances below `Config.SeedShop.MinShownChance` as "<0.01%". Mutations are rolled separately and aren't part of these numbers.
  ```lua
  local o = GameMath.seedOdds(Config, 3, 2)          -- Golden Seed, Berry Forest
  for _, r in o.rarities do print(r.rarity, string.format("%.1f%%", r.chance * 100)) end
  ```

## Visual work still missing (Codex)
1. **Real stand models** at the placeholder spots, matching the voxel style. Keep the seeds clearly visible from the throw strip.
2. **Per-player stand state, drawn on the client** (the stands are shared, so the server can't dim them for one player): seeds you can't afford dimmed (`Config.SeedStands.LockedDim`) with the price ring; affordable ones lit with "BUY!"; owned ones marked "OWNED"; the equipped one "EQUIPPED". Rewrite each `SeedStandPrompt`'s ActionText on the client to "Buy $X" / "Equip" / "Equipped".
3. **Make the next seed (`NextSeed`) stand out**, for example a bounce, arrow or brighter ring, so "the next seed is always visible and wanted".
4. **Seed Shop menu with odds** (`ShopUi.client.lua`): for each seed, show its chance per rarity for a zone. The default could be the zone of the player's best throw, with arrows to switch zones. Add the "up to" line, and a short note that LUCK and Perfect throws raise the odds. The brief says "Show odds for every seed in the Seed Shop."
5. React to `SeedEquipped`, `SeedTooExpensive` and `BallBought` (a small toast or pop on the stand). Optional: open the Seed Shop on `SeedTooExpensive`.
6. Optional from the UI list: an equipped-seed button at the bottom with a swap arrow. Send `"EquipBall"` with the next owned seed; no server change is needed.

## Gameplay that must stay as it is
- The server decides every purchase and equip. The client only asks (stand prompt, `BuyBall`, `EquipBall`) and draws.
- Don't compute odds any other way. Always use `GameMath.seedOdds`, so the shop matches the real roll.
- The 0.4 s action cooldown (`Config.UI.ActionCooldown`) covers stand presses too, so a double tap buys once.

## Checks run (all pass)
- `lune run tools/s5_seed_shop_test.luau`, 34 checks:
  - Seed tiers: prices and luck rise with each seed.
  - Odds: they add up to 100% for every seed in every zone and use exactly the roll's weights. Better seeds always raise the rarest chance and lower the commonest. The "up to" odds are never worse than the normal ones. The locked-zone fallback works, and 200,000 real rolls match the shown odds.
  - Stands on the real built map: names, positions, and they stay clear of the walkway, throw strip, plots and Sell stall.
  - The real ShopServer: equipped, too-poor, buy, equip, double press, skipping tiers, NextSeed 0, bad input, the old remote buttons and old saves.
- `check.luau`, `hand_delivery_test`, `s2_test`, `s3_rolls_test`, `s3_models_test`, `s4_garden_test`, `s4_visual_test`, `throwanim_test`, `launch_cleanup_test`, `interaction_pose_test`, `pacing`: all pass.
- Rojo build and the full map bake pass. I scanned the baked map: nothing else stands in the stand row any more.
- **Not checked:** Studio or phone playtest. Real `ProximityPromptService` firing runs only in Roblox; it was checked here with a stand-in service.

## Suggested Current state update (Codex keeps that file)
"S5 gameplay done on claude/s5 68f3a23 (seed stands at the throw strip, stand buy/equip, NextSeed, shared seed odds). Waiting for Selim to start the Codex visual stage; then combine and playtest."
