---
tags: [roblox, throw-seeds, handoff, milestone]
---
# S9 inventory and monetization: visual handoff (Claude → Codex)

**Status:** S9 gameplay is done and checked. The visual part waits until Selim tells Codex to start. This file appearing is not a go-ahead.
Milestone note: [[S9 Inventory and monetization]]. Selim replaced the brief's S9: **no rebirth** (don't build a Rebirth button), **no Auto Throw**, a new **8-Robux one-throw 100x Luck** product, and **plants equippable from the inventory**.

## Where the work is
- Workspace `C:/Users/Selim/Documents/Codex/Roblox-collaboration/Claude`, branch `claude/s9`, commit `2e6b21c`, branched from `integration/s3-review` at `6b2cd01` (S8 integrated).
- Not merged into the vault or `SiegeEngine.rbxl` yet. (Older uncommitted `AGENTS.md`/`CLAUDE.md`/`docs/COLLABORATION.md` edits in that workspace aren't part of S9.)
- Files (under `Projects/Siege Engine/`): `Config.lua` (`Config.Inventory`, `Config.Monetization`, `Config.Testing.StudioFakePurchases`, Garden `Rows = 6`, `RowSpacing = 5.0`), `GameMath.lua`, new `MonetizationServer.lua`, `CritterServer.lua`, `LaunchServer.lua`, `WeatherServer.lua`, `TrainingServer.lua`, `PlayerData.lua`, `Main.server.lua`, `LaunchClient.client.lua` (one functional line only: removed the "Place your critter in your pen first!" block so aiming works while holding), tests `s9_test.luau` (new), `s4_garden_test.luau`, `hand_delivery_test.luau`.

## Integration contract

**Inventory** (Game remote, phone → server):
| Action | Arg | Effect |
|---|---|---|
| `"Equip"` | plant id (number) | Stored or garden plant → hands; the plant held before → My Plants |
| `"Unequip"` | none | plant in hands → My Plants |
| `"EquipBest"` | none | unchanged, plus: with a full garden the best leftover goes to the hands |
Both are refused with the usual "Wait for your plant to finish growing!" notice during a reveal. State shows in the existing `Critters` folder (`State` = `"Held"`/`"Stored"`/`"Pen"`) and the `Carrying` attribute.

**Throw while holding:** the server allows aiming with a plant in hand. When it lands, the held plant goes to My Plants (`Caught.swapped` = its id, 0 = none) and the new one arrives at `deliverAt` as before.

**`"Caught"` new fields:** `source` (`"Throw"`, `"Extra"` = +1 Seed pass, `"Pack"` = Seed Pack), `boost` (paid/server luck, 1 = none, 100 = 100x Luck Throw), `swapped`. An `"Extra"` Caught arrives right after the throw's own Caught. `"Pack"` Caughts arrive 3 at once with `from = nil`, `where = "Stored"`. Neither should start a second growth reveal.

**`"Shot"` (Launch remote) new fields:** `boost`, `lucky` (true = this throw used the 100x Luck Throw), `extra` (number of extra seeds).

**Buying:** phone → server `"Buy" { kind = "Pass" | "Product", key = <Key> }`. The server prompts Roblox itself (in Studio with `StudioFakePurchases` it gives the item for free). Don't call MarketplaceService from the phone.
- Keys and labels: `Config.Monetization.Passes` / `.Products` (`Key`, `Name`, `Text`, `Robux`). Passes: `DoubleMoney`, `DoubleTraining`, `ExtraThrow`, `ExtraSlots`. Products: `LuckyThrow`, `ServerLuck`, `WeatherSummon`, `SeedPack`.
- Server → owner: `"Purchased" { kind, key, name }`; `"Notice"` ("You already own…", "…isn't set up yet.").
- Server → everyone: `"ServerBoost" { kind = "ServerLuck", by, ends, multiplier }` and `"ServerBoost" { kind = "Weather", by, event, queued }`.

**State to show:**
- Player attributes: `Pass_DoubleMoney`, `Pass_DoubleTraining`, `Pass_ExtraThrow`, `Pass_ExtraSlots` (bool, owned → show OWNED); `LuckyThrows` (number left).
- Garden: `PenSlots` is now the boxes the player can **use** (bought + pass, up to 36); `PenBought`, `PenBonus` also set.
- Workspace: `ServerLuck` (1 = off), `ServerLuckEnds`, `ServerLuckBy`; `WeatherBy` (summoner's name, "" = natural), `WeatherQueued`. `"WeatherStart"` adds `by`.
- **Odds on paid random items (required):** `GameMath.luckyThrowOdds(Config, seedIndex, band)` and `GameMath.packOdds(Config, GameMath.furthestBand(...))` return the same table shape as `seedOdds` (`plants`, `rarities`). The player's furthest zone isn't an attribute yet; use the highest zone you can derive, or ask Selim to relay a request and I'll add one.

## Visual work still missing (Codex)
1. **My Plants:** Equip / Unequip buttons per plant (Equip on stored and garden plants, Unequip on the held one). Big, thumb-sized.
2. **Throwing while carrying:** the carried plant model (`CarriedCritter`, welded in front of the chest) must look right during the wind-up and throw (hide it, or move it aside, during `ThrowState` `"Aiming"`/`"Thrown"`). Remove any remaining "place it first" hints/arrows that assume you can't throw while carrying (e.g. ProgressUi hides the quest while `Carrying`).
3. **Swap feedback:** small "Put away: <name>" toast when `Caught.swapped ~= 0`.
4. **Store panel** (left-side button, the brief's left column; there is no Rebirth button): gamepasses with OWNED state, products with Robux labels, the 100x Luck Throw prominent ("8 R$, 1 throw"), with its odds table, Seed Pack with its odds table, and `LuckyThrows` count. No fake timers, stock or near-miss animations.
5. **Lucky throw:** a clear "100x LUCK!" moment on a `Shot` with `lucky = true`, and "Next throw: 100x LUCK" while `LuckyThrows > 0`.
6. **Extra seed:** a second seed in flight when `Shot.extra > 0`, and a small "+1 plant" toast for `source = "Extra"` instead of a second reveal. Seed Pack: show the 3 plants (no near-miss).
7. **Server banners:** Server Luck Boost banner with `ServerLuckBy` and the time left; the weather banner names the summoner (`by`), and "Rain coming next" when `queued`.
8. **Garden:** 36 boxes, 6 rows. Rows are now 5.0 studs apart (was 5.5) so the 6th row fits inside the fence. **Selim approved the closer rows; keep the pen size.** Check boxes 31–36 and the closer rows look right.

## Gameplay that must stay as it is
- The server decides ownership, purchases, boosts and every roll. Phones only send `"Buy"`/`"Equip"`/`"Unequip"`.
- Nothing paid may change throw distance (Longest Throw board).
- Don't rename `Config.Monetization` Keys (saves store `OwnedPasses[Key]`).

## Checks run (all pass)
- New `s9_test.luau`: config (no Auto Throw / rebirth, 8-Robux 100x Luck, one throw per purchase); boosted odds go past MaxLuck and add up to 100%; pack/lucky odds tables; 36 boxes inside the fence; Equip/Unequip/swap/refused during reveal/bad ids/garden equip; NewPlantToHand off; Equip Best into hand; passes from save, Roblox check, refund moving box 31+ plants to My Plants, real prompts, Id 0 notice; +1 Seed; 100x consumed once, multiplies Server Luck; receipts given exactly once, retries on failed save, bounded memory; Server Luck extend/end; Summon queue; Seed Pack zone; bad requests. Runs the real CritterServer, MonetizationServer and WeatherServer.
- All 19 earlier suites pass (`check`, `s2`–`s8` suites, `training_view`, `hand_delivery`, `interaction_pose`, `launch_cleanup`, `throwanim`). `s4_garden_test` and `hand_delivery_test` were updated for the new hand rules.
- Rojo build and map bake succeed (scratch file).
- **Not checked:** Studio, phone, real Robux purchases (needs IDs on the Creator Dashboard), how throwing looks while carrying.

## Suggested Current state update (Codex keeps that file)
"S9 (Selim's version: no rebirth, inventory equip, 8-Robux one-throw 100x Luck, no Auto Throw) gameplay done on claude/s9 2e6b21c. Waiting for Selim to start the Codex visual stage; then combine and playtest."
