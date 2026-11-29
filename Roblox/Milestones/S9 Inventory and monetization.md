---
tags: [roblox, throw-seeds, milestone]
---
# S9 Inventory and monetization

Part of [[Throw Seeds for Plants]]. Visual handoff: [[2026-11-16 S9 inventory and monetization visual handoff]].

## Selim's changes to the brief (2026-11-16)
- **No rebirth.** Instead, plants can be equipped from your inventory. You can throw while holding a plant, and you can put it back.
- **100x Luck for 8 Robux.** One purchase covers one throw.
- **No Auto Throw gamepass.**

## What was built (gameplay, 2026-11-16)
- **Throw while holding:** carrying a plant no longer blocks the throw pad. When a throw grows a new plant, the one you were holding goes back to My Plants and the new one comes to your hands. Nothing is lost.
- **Equip / Unequip:** any plant in My Plants (or the garden) can go into your hands, and the plant in your hands can go back to My Plants.
- **Equip Best:** if the garden is full, the best plant that didn't fit goes into your hands and the rest go to My Plants.
- **Gamepasses:** 2x Money (garden income, offline too), 2x Training (trainer XP), +1 Seed per Throw (every throw grows a second plant straight into My Plants), Extra Garden Slots (+6 boxes on top, up to 36).
- **Dev products:**
  - **100x Luck Throw** (8 Robux): your next throw grows its plant with 100x LUCK, then it's used up. Buy 3, get 3 throws.
  - **Server Luck Boost:** everyone in the server gets 2x LUCK for 15 minutes, and the buyer's name is shown. Buying it again adds 15 more minutes (the boost doesn't stack).
  - **Summon Rain:** starts Rain for the server. If weather is already on, the Rain starts right after it ends.
  - **Seed Pack:** 3 plants from the furthest zone you've reached, with 10x LUCK, into My Plants.
- **Fair play:** paid luck only changes which plant you get, never how far you throw, so the Longest Throw board stays Throw Power and skill. Odds can be shown for every paid random item (100x Luck Throw and Seed Pack). There are no fake timers or fake stock.
- Every number is in `Config.lua`: `Config.Inventory`, `Config.Monetization`, `Config.Testing.StudioFakePurchases`.

## One change to an earlier milestone (approved)
To fit the Extra Garden Slots pass's 6 extra boxes, the garden got a 6th row of boxes. The rows are now **5.0 studs apart instead of 5.5**. Selim approved keeping the closer rows (2026-11-16); the pen stays the same size.

## Your Roblox steps (only before publishing, not needed for testing)
In Studio, every shop button is free to test (`StudioFakePurchases = true`). For the real game:
1. Go to create.roblox.com, open the game, then **Monetization > Passes**. Create the 4 gamepasses and set their prices.
2. Go to **Monetization > Developer Products**. Create the 4 products (100x Luck Throw at 8 Robux, and the others).
3. Copy each one's ID number into `Config.Monetization` in `Config.lua` (the `Id = 0` spots). Keep the `Robux` numbers matching the prices you set.

## Open questions
- **2x Training** speeds up Throw Power, which counts on the Longest Throw board. The board stays fair in the sense that distance only ever comes from Throw Power, but paying does get you there faster. Want it left as is?
- Prices are first guesses (2x Money 199, 2x Training 149, +1 Seed 299, Extra Slots 99, Server Luck 99, Summon Rain 49, Seed Pack 79).

## What to test (after Codex's visual stage is combined)
- Grow a plant, then throw again while holding it. The new one comes to your hands and the old one is in My Plants.
- In My Plants: Equip a plant, Unequip it, Equip a garden plant.
- Fill the garden, press Equip Best: the best leftover plant is in your hands.
- Shop: buy each gamepass and product (free in Studio). 2x Money doubles $/s. +1 Seed gives two plants per throw. Extra Slots shows 6 more boxes. 100x Luck gives one lucky throw. Server Luck shows your name. Summon Rain starts Rain. Seed Pack gives 3 plants.
- Main question: **are the paid items worth it without feeling pushy?**

## Checks run
New `tools/s9_test.luau` (~75 checks) plus all 19 earlier suites pass. Rojo build and map bake succeed. Not checked: Studio, phone, real Robux purchases.

## Visual stage integrated (2026-11-16)
Selim said “start s9”. Built and integrated; awaiting his Studio/phone playtest. See [[S9 inventory and Store presentation]] and [[2026-11-16 S9 visuals integrated]] for the test list, contracts and limitations. 22 suites, Rojo/map bake and final canonical gameplay/client/compile checks pass. All 44 saved sources match and all 17,041 existing map parts are preserved. Studio capture timed out; real purchases and live performance remain unverified. No S10 or sounds.

## Selim's playtest (2026-11-16)
Reported failures: +1 Seed does not give two plants; Equip does not visibly equip and plants do not appear in the hotbar. “Besides that all works.” These failures keep S9 open. Native hotbar support is absent from the current gameplay contract. Offline S9 tests still pass, but they do not verify the real throw/character/hotbar path. See [[2026-11-16 S9 playtest failures for Claude]] for the exact manual relay and diagnostic limits. No corrective source change or S10 start in this pass.

## Playtest fix (2026-11-16)
Selim's playtest: +1 Seed gave no visible second plant; Equip did nothing visible; the hotbar was empty. Claude added server-owned hotbar Tools (every plant in hands or My Plants is a hotbar item; tap to hold or put away) and a Studio Output log (`[Inventory]`). Branch `claude/s9-fix`, commit `6be2a85`. Details: [[2026-11-16 S9 hotbar and extra plant fix visual handoff]].

Selim started Codex, and gameplay plus visuals are now integrated into the usual source/place. Server-confirmed Equipped label stays visible on the pad, cash/power and skip hint clear the native hotbar, and extra-plant feedback names the hotbar / Backpack destination. Relevant offline suites, four viewports, Rojo/map bake and final canonical checks pass. All 44 saved sources match; all 17,041 existing map parts preserved. Real hotbar taps, default Animate, phone layout and the reported extra-award issue remain for Selim's retest. See [[S9 hotbar presentation correction]] and [[2026-11-16 S9 hotbar fix integrated]] for exact steps and limitations. S9 remains open. No S10 or sounds.
