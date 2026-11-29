---
tags: [roblox, throw-seeds, milestone]
---
# S5 Seed Shop and seed stands

Status: gameplay and visuals integrated on 2026-11-15 into the usual game and SiegeEngine.rbxl. Claude gameplay `68f3a23`, combined Codex/integration `4d7dcf5`. Awaiting Selim’s playtest.
[[Throw Seeds for Plants]] · [[S4 Garden]] · handoff: [[2026-11-15 S5 seed shop visual handoff]]

## What's built (gameplay)
- **Seed stands at the throw spot.** There's one stand for each of the 5 seeds, in a row right of the walkway beside the throw strip, across from the Sell stall. Each has its seed on top, a price ring and a price label. The crates and flowers that stood there moved a few studs back.
- **Using a stand.** Walk up and press the prompt. A seed you own gets equipped. A seed you can afford gets bought and equipped. Otherwise it tells you the price. Anyone can use any stand, since the throw spot is shared.
- **Next seed.** The server always knows which seed comes after your best one, so the visual stage can point at that stand.
- **Seed Shop odds.** There's one shared formula for the odds each seed gives in each zone, for every plant and every rarity. It's the same maths the real roll uses, so the shop can't show different odds from what actually happens. It covers a normal throw at the start of a zone and the "up to" case: a Perfect throw at the end of the zone.
- The old Seed Shop stall and the pedestal on your plot still work as before.
- Numbers to tune: `Config.Seeds` (prices, luck), `Config.SeedStands` (where the row stands, spacing, size, prompt distance, dimming) and `Config.SeedShop` (odds display).

## Visual stage built (Codex)
Studded wooden stands, per-player dimming/status/prompts, yellow next-seed marker and ring, nearby seed motion and response feedback. All five shop seeds show real normal/up-to rarity odds with a zone selector. Selim also requested the vault GUI references across all existing UI; shared headers/buttons, My Plants, training, HUD, notices/cards and throw/place hints now follow that style. Phone text/button spacing is improved. See [[S5 seed shop presentation]] and [[2026-11-15 S5 visuals and UI integrated]].

Thirteen suites, Rojo build and full map bake pass. All 31 embedded sources match. Offline stand and UI layouts were inspected; Studio capture timed out, so native prompts, final live appearance and phone smoothness await playtest.

## What to test (after the visual stage is combined)
1. At the throw strip, can you see all 5 seed stands with their prices?
2. With little money, press a locked stand: does it tell you the price and leave your money alone?
3. Earn $60, press the Sprouty Seed stand: is it bought, equipped, and is your next throw the Sprouty Seed?
4. Press the Basic Seed stand: does it switch back for free?
5. Open the Seed Shop: does every seed show its odds, and do better seeds show better odds?
6. The big question: is the next seed always visible and something you want?

## Playtest results
Waiting for Selim’s playtest. Also test My Plants actions and sell confirmation, training/STOP/2x, HUD, throw meter, reveal and welcome-back/notice cards in a phone-sized view. S6 and sounds remain stopped.
