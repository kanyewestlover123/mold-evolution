---
tags: [roblox, throw-seeds, milestone]
---
# More plants, money fix and forgiving throw (2026-11-19)

Selim asked for four things, in this order:
1. **More plants and rarities.** 8 plants in zone 3, 9 in zone 4, one more per zone up to 15 in zones 10-20 (116 new plants), plus 8 new rarities. Plan and choices: [[More plants and rarities 2026-11-18]].
2. **Hidden zone unlock, like TFFA.** "As a player gets further into the zone they're in, the plants they get inside that zone are better." Players are not told.
3. **Money fix.** A friend was confused: a $75K/s plant and a $2.5M/s plant in one garden, both Uncommon.
4. **A forgiving throw.** "The non-Perfect throws are too unforgiving, at my level you throw a whole zone less far. Perfect is for max luck, not max distance." Then: "anything below a GREAT should decrease the distance and luck, but not by a HUGE margin."

Skills used: **roblox-code** (all four checks), **roblox-3d-model** (116 Blender plants), **roblox-vfx** (auras and reveal drama for the new tiers), **roblox-ui** (zone tags). **roblox-animation** was not needed: plant idles are made in code, not keyframes, and the tests check every new plant's moving parts. **roblox-sfx**: the new top rarities reuse the existing cosmic reveal sound (sounds come last; a new sting can be sourced when Selim asks).

## What changed

### 256 plants, 21 rarities
- **116 new plants** in zones 3-20, half in between the old plants and half on top. Zones 1-2 are unchanged (7 each).
- **8 new rarities** between Infinite and Secret: **Luminous, Stellar, Ethereal, Primordial, Supreme, Transcendent, Godly, Omega**. ("Radiant" was planned, but it is already a mutation.)
- **Odds (Selim picked 1 in 1 million).** Yesterday's playtest rule stays: at the strongest luck a zone's commonest plant still comes more often than any Rare-or-better. A zone's rarest plant at normal luck:

| Plants in the zone | Rarest plant |
|---|---|
| 8 (zone 3) | about 1 in 8,000 |
| 10 (zone 5) | about 1 in 32,000 |
| 12 (zone 7) | about 1 in 129,000 |
| 15 (zones 10-20) | about 1 in 1,070,000 |
| Secret plants (zones 18-20) | about 1 in 5 million |

- **Looks by place in the zone.** Size, aura, reveal drama, pedestal and server announce go by how rare a plant is inside its own zone, stretched onto the 0-14 scale (`Config.PlantTiers.Top`). A zone's rarest plant always gets the top look, and zones 1-2 look exactly as before.
- **Art.** 204 Blender plants (the 116 new ones plus the S20 ones), 6,388 pieces in `PlantArtData`. Every new plant has its own look. One cross-zone double was fixed (Ashen Artichoke was a copy of Pineapple Pirate's shape). The Grovefather's beard now hangs below its mouth.

### Hidden zone unlock
- Where the seed lands inside a zone decides which of that zone's plants can grow. At the zone's start only the commonest half is open (4 of 7, 8 of 15). The rest open one by one as you go deeper, and all of them are open from 85% of the way in.
- The game never says so. The Index and ODDS still show every plant with its normal odds.
- It counts for the throw's plant and its +1 Seed plants. Seed Packs and gifts use the whole zone.
- `Config.ZoneUnlock`: `Enabled`, `OpenAtStart = 0.5`, `AllOpenAt = 0.85`.

### Money fix (Selim picked "Rise to 7, show the zone" and x1.4)
- **Rarer zone starts.** Zone 3 starts at Uncommon, zone 4 at Rare, zone 5 at Epic, **zone 6 at Legendary**, zone 7 at Mythical. Zones 8-17 start at Mythical, zones 18-20 at Divine. No zone starts lower than the one before it. Snowbell Sprite is now Epic and Pepper Peppy Legendary. (My question said "zone 6 starts Mythical". That was a slip: it is Legendary.)
- **Why it stops rising at zone 7:** a 15-plant zone needs 15 rarities in a row, and there are 21, so a zone can't start higher than Mythical without running out.
- **Top plants x1.4.** New plants on top of a zone earn 1.4x the plant below. A zone's best plant earns under 1,000x its commonest. Old plants keep their income. A Secret plant keeps its old income or 1.4x the plant below, whichever is more.
- **Every plant shows its zone** ("🌶 Ember Valley", in the zone's colour): under the garden $/s tag, in My Plants and Sell Plants rows, under the reveal's $/s and on the +1 SEED BONUS! / GIFT! card. `Config.ZoneTag` turns each one on or off.

### Forgiving throw
Perfect is now the **luck** shot. GREAT and PERFECT go the same, full distance. Lower colours lose a little, not a whole zone.

| Meter | Distance before | Distance now | Luck now |
|---|---|---|---|
| PERFECT! | 110% | 95% | x1.5 |
| GREAT! | 95% | 95% | x1 |
| GOOD | 75% | 88% | x0.9 |
| OKAY | 55% | 83% | x0.8 |
| WEAK | 30% | 76% | x0.7 |

- A Perfect now floats **"x1.5 LUCK"** instead of "+20 POWER". `Config.Launch.Zones` (Power, LuckMultiplier), `Perfect`, `PerfectLuckText`, `PowerText`.

## Checks
- All 42 test files, `check.luau` and `rojo build` pass. New: `tools/zone_unlock_test.luau`, `tools/money_throw_fix_test.luau`. Updated: s3, s8, s9, s17, s20, s21, s23 and the s5 UI test (it also had a gap from the admin panel session's idle code, now fixed).
- Selene: no new warnings. Stylua: no new problems in new files. Older files with Windows line endings get flagged on every line; that was there before.
- The admin panel session's changes (`Config.Admin`, `BonusCard`, `Favorite`, idle training) are untouched.
- **Live check in Studio (2026-11-19, Play):** after Selim pressed Connect, every changed script in Studio matched the vault byte for byte. The game started with no script errors. (Two old warnings showed up: EditableImage access, and asset 203785492, which isn't in the game's code.) Live server numbers: 256 plants, 21 rarities, throw colours 76/83/88/95% with luck 0.7/0.8/0.9/1, Perfect 95% with x1.5 luck, zone 10 opens 8 plants at its start and 15 deep in, Snowbell Sprite Epic, Pepper Peppy Legendary. Every garden plant's $/s tag had its zone line ("🍂 Autumn Orchard", "💎 Crystal Cliffs", "⏰ Clockwork Garden"). The Welcome back COLLECT was pressed (Selim's real save got the offline money) and the favorite popup was closed with X (no reward used).
- **Not seen live:** the 3D world drew white in every capture (the menus drew fine), and mouse clicks didn't reach the game, so My Plants, the reveal, the bonus card and a real throw were not checked live. They need Selim's playtest.
- Before copies: `Projects/Siege Engine/build/more-plants-before/`, `zone-unlock-before/`, `throw-distance-before/`, `zone-tag-before/`. Nothing is committed.

## What to test (Selim)
1. **Press Connect** in Studio's Rojo plugin, then Play. Ctrl+S afterwards.
2. **Throw a few times with bad timing** (red, orange, yellow). You should land in the same zone or just short of it, not a whole zone back.
3. **Hit a Perfect.** It should go as far as a GREAT and say "x1.5 LUCK".
4. **Look at your garden.** Each plant shows its zone under the $/s, in the zone's colour.
5. **Open My Plants and the Sell menu.** Each row shows the zone on its top line.
6. **Reveal:** the zone shows under the $/s. Get a +1 Seed: the bonus card shows the zone on the picture.
7. **Index / ODDS:** zones 3 and up have more plants; the new rarity names show (Luminous to Omega) with their colours.
8. **Zone unlock:** throw short into a zone a few times, then deep. Deep throws should give the rarer plants of that zone more often.
9. **Admin panel:** gift yourself a new plant (e.g. a zone 20 Omega). It should look right in the garden, with its aura.

## Playtest results
Waiting for Selim.

#roblox #throw-seeds #milestone
