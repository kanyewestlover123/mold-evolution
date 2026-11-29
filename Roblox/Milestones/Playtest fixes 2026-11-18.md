---
tags: [roblox, throw-seeds, milestone]
---
# Playtest fixes (2026-11-18)

Selim and a friend playtested. The friend got the same plant 5 times in a row, which annoyed him. Selim asked for:
- fairer, less repetitive odds, with never more than 3 of the same plant in a row
- the PC layout on PC (the game showed the phone layout on PC)
- slo-mo only the first time a throw reaches a new zone, from zone 4 on (Selim's mid-build change: "only when they get a new zone, not a new best")
- seed prices that rise steadily instead of jumping
- a harder Perfect, like TFFA
- a seed that looks lighter in the air
- selling separate from the backpack, plus a Sell All button

Skill: roblox-code (all four checks: rojo build, lune tests, selene, stylua). roblox-ui was not loaded: the Sell menu reuses the existing My Plants panel and its look.

## What changed

### Odds and repeats
- **No 4 in a row.** After getting a plant, its chance on the next throw is cut to 55%. After 2 in a row it's cut to 30%. After 3 in a row it can't come next. The shop's "1 in X" still shows the normal odds. Only throws count; prizes and gifts don't. `Config.Rolls.NoRepeat` (`MaxInARow = 3`, `Weight = {0.55, 0.3}`).
- **Flatter odds.** Common, Uncommon and Rare are closer together, so you see more variety. In zone 1 the commonest plant comes 52% of the time (was 61%); 3 in a row now happens about 4% of the time. The chances of Legendary and better are unchanged. `Config.Rolls.StepOdds` now goes 1, 2.2, 2.2, 3, 3.2, 3.6, 4 (was 1, 1.4, 2, 2.6, 3.2, 3.6, 4).

### PC layout on PC
- The phone layout now needs a touch screen **and** no keyboard. Before, the game only looked at the screen's height, so a short PC window looked like a phone. `Config.UI.PhoneLayout`: `"Auto"` (normal), `"Always"` or `"Never"`.

### Slo-mo
- Slo-mo only happens the first time a throw lands in a zone you have never reached, from zone 4 on. Normal Perfects, new bests and old zones get no slo-mo. The server decides. `Config.ThrowFlair.SlowNewZoneFrom = 4`.

### Seed prices
Old prices jumped unevenly: ×158K into Ember, then ×463, then ×3.9M into Candy, then only ×10 into Moon. The new jumps only ever get bigger, step by step.

| Seed | Old price | Old jump | New price | New jump |
|---|---|---|---|---|
| Sprouty | 60 | | 60 | |
| Golden | 1e3 | ×17 | 1e3 | ×17 |
| Crystal | 30e3 | ×30 | 25e3 | ×25 |
| Cosmic | 1.2e6 | ×40 | 700e3 | ×28 |
| Ember | 190e9 | ×158K | 60e6 | ×86 |
| Frostbite | 88e12 | ×463 | 30e9 | ×500 |
| Harvest | 130e15 | ×1.5K | 40e12 | ×1.3K |
| Pearl | 190e18 | ×1.5K | 120e15 | ×3K |
| Candy | 740e24 | ×3.9M | 950e18 | ×7.9K |
| Geode | 1.5e30 | ×2K | 20e24 | ×21K |
| Thunder | 2.3e36 | ×1.5M | 1.1e30 | ×55K |
| Moon | 23e36 | ×10 | 120e33 | ×109K |
| Dream | 48e42 | ×2.1M | 50e39 | ×417K |
| Genesis | 72e45 | ×1.5K | 75e45 | ×1.5M |

(30e3 = 30,000; e6 = million, e9 = billion, e12 = trillion, and so on.)

The wait to afford the next seed now grows smoothly, never more than 2.5x the wait before it. Buy times for a steady player: 1, 2, 3.5, 7, 16, 34, 60, 90, 133, 194, 275, 461, 690, 1207 minutes (Genesis at about 20 h). All prices are in `Config.Seeds`.

### Harder Perfect
- TFFA's bar (measured in the reference video) is linear and goes up and back in about 2.2 s, with a thin Perfect band. The Perfect band here was the top 7% of the bar; it's now the top 4% (`Config.Launch.Perfect.From` 0.93 → 0.96). That's about a 0.07 s window to hit.

### Lighter seed
- The seed rises fast, peaks early (about 38% of the way) and glides down at a shallow angle, instead of a heavy even curve. `Config.Launch.ArcFloat = 0.72` (1 = the old curve).
- The flying seed is 60% of its old flying size (`FlightSeedScale = 0.6`).
- Softer shakes: throw 0.5 → 0.25, Perfect 1.2 → 0.6, landing 0.25 → 0.1.
- Bigger, springier landing bounces: 5.5 → 7.5 and 2.4 → 3.4 studs.
- The camera follows the same new curve.

### Selling
- **My Plants** (the Plants tile) is now only for equipping. The SELL buttons there are gone.
- **The Sell stall** opens its own **Sell Plants** menu: a green header, only the plants not in your garden (in your hands or picked up), each with SELL (tap, then SURE?).
- **SELL ALL** sits at the bottom of that menu. Tap once and it shows "SURE? N FOR $X"; tap again within 3 s to sell them all. Garden plants and the plant still growing are never sold. The server works out the money.
- To bring SELL back into My Plants as well, set `Config.PlantsPanel.SellInPlants = true`. The colours, titles and the 3 s timer are in `Config.PlantsPanel` too.

## Checks
- New test `tools/playtest_fixes_test.luau` covers: never 4 in a row, the new odds, the slo-mo rule, the price ladder (steady steps, all 14 seeds bought, no wait more than 2.5x the last), the Perfect window and the new arc. `phone_hud_test` now also checks two PC windows (1100×620 and 1280×640) get the PC layout. `s9_test` and `s5_ui_test` now cover SELL ALL and the Sell menu.
- All 39 test files, check.luau and rojo build pass. Selene shows no new warnings in the 14 changed files. Stylua shows nothing new on the changed lines.
- One older test rule was relaxed. At the very strongest luck, the Uncommon can now beat the Common, which is part of "less repetitive". Every Rare or better still stays below the Common, and at normal luck the Common is still the likeliest.

## Studio sync problem found (2026-11-18)
When Selim pressed Connect in Rojo, Studio was connected to an **old Codex Rojo server**. It was serving `Documents/Codex/Roblox-collaboration/Claude`, an older copy. That replaced the open place's scripts with old ones: no purchase IDs, no phone HUD fix, and none of this work. Claude stopped that server and started Rojo from the vault project (`Desktop/Roblox/Projects/Siege Engine`) on the same port (34872). Selim reconnected. All 75 scripts in Studio now match the vault byte for byte, with no duplicates, and the purchase IDs are back. Only the vault project should be served from now on.

## Live check in Studio (Play, PC window 1274×635)
- **PC layout:** touch off, keyboard on, so the PC layout shows. The old code would have used the phone layout at this window height.
- **Sell stall:** opens **Sell Plants** with a green header, "Garden plants are kept", the one picked-up plant with SELL $600, and **SELL ALL $600**. EQUIP BEST is hidden.
- **SELL ALL:** the server sold 1 plant for $600 (`[Inventory] SellAll: 1 plants for 600`). The menu then showed "Nothing to sell! Plants in your garden are kept."
- **Slo-mo rule on the server:** zones 1–3 no, zone 4 and up yes for a zone not yet reached. `Perfect.From` is 0.96.
- **Output:** no script errors (only the old sound-asset warnings).
- **Not seen live:** an actual throw (the floatier seed, slo-mo, the harder Perfect) and the phone Device view. Those are covered by the tests and are on Selim's test list.

## What Selim should test
1. **Odds:** throw 20+ times. You should never get the same plant 4 times in a row, and should see more variety.
2. **PC:** play on PC. You should get the PC layout: big money line, PC hotbar, TOUR visible in Studio. In Studio's phone Device view, the phone layout should still show.
3. **Slo-mo:** normal throws and Perfects in zones 1–3 have no slo-mo. The first time a throw reaches zone 4 (and every new zone after), it slows down. Throwing into that zone again gets no slo-mo.
4. **Prices:** open the Seeds shop. Each seed should feel like the next sensible goal, with no huge jump.
5. **Perfect:** a Perfect +20 should be noticeably harder to hit.
6. **Seed:** the seed should look small and floaty, rising fast and gliding down, with softer shakes and a springier bounce.
7. **Selling:**
   - At the Sell stall you get "Sell Plants", listing only plants not in your garden.
   - SELL ALL needs two taps and keeps your garden plants.
   - The Plants tile shows My Plants with no SELL.
8. **Purchases** still open the real Roblox prompts. Checking this proves the old sync is undone.

## Follow-up (same day): "slomo still happens everytime" + a slightly faster bar
- **The every-throw slo-mo was Zone Rush, not the Perfect slow motion.** On throws into zones you'd already found, the seed raced through them, then the landing zone got all the time saved. The seed crawled at about 1/3 to 1/20 of its normal speed at the end of every throw. Now the landing zone flies at normal speed and the flight just ends sooner: for example, a zone 4 throw takes 4.5 s instead of 7 s. The server lands it at the new time. `Config.ZoneRush.LandingSpeed = 1` (nil = the old crawl). The real slo-mo is still only for a new zone from zone 4.
- **Faster bar:** `Config.Launch.MeterCycleSeconds` 1.8 → 1.65 (about 8% faster). The Perfect window is now 0.066 s per pass.
- **Checks:** new sections 8 and 9 in `tools/playtest_fixes_test.luau` check that no part of a rushed flight is slower than normal speed, that the seed lands exactly at the server's time, and the bar speed. s18 and s10 tests pass. The changes are live in Studio through Rojo, with no errors in Play.
- **Open:** the price-ladder check now just misses (one wait is 2.6x the one before, limit 2.5x). That comes from the other session's new plants and payouts, not this change, so re-tune the prices once that work lands.

## Where
Vault project, **uncommitted**. Before copies are in `Projects/Siege Engine/build/playtest-fixes-before/`. Back to [[Throw Seeds for Plants]].
