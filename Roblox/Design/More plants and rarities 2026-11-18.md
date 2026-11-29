---
tags: [roblox, throw-seeds, design]
---
# More plants and rarities (2026-11-18)

Part of [[Throw Seeds for Plants]] (Launch a Seed). Asked by Selim on 2026-11-18.

## What Selim asked

- New plants from zone 3: zone 3 has 8, zone 4 has 9, and so on, up to 15 plants in the higher zones.
- "We'll benefit from new rarities as well."
- Separate from this, a friend's money complaint: "a plant that pays 70k and a plant that pays 2.5m are in the same garden from the same zone, unless that 2.5m plant is a high rarity, and it isn't." To be fixed **after** the "Game balance and odds adjustments" session finishes. See [[#Money fix (after the other session)]].

## Plants per zone

| Zone | Plants now | Plants after | New |
|---|---|---|---|
| 1–2 | 7 | 7 | 0 |
| 3 | 7 | 8 | 1 |
| 4 | 7 | 9 | 2 |
| 5 | 7 | 10 | 3 |
| 6 | 7 | 11 | 4 |
| 7 | 7 | 12 | 5 |
| 8 | 7 | 13 | 6 |
| 9 | 7 | 14 | 7 |
| 10–20 | 7 | 15 | 8 each |
| **Total** | 140 | 256 | **116** |

## Selim's choices (2026-11-18)

1. **Placement: a mix.** About half of each zone's new plants slot in between today's plants, and half go on top as rarer chase plants. With an odd number, the extra one goes on top. In zones 18–20 the Secret plant stays the very rarest.
2. **8 new rarities**, so every plant in a zone has its own rarity. They go between Infinite and Secret: **Luminous, Stellar, Ethereal, Primordial, Supreme, Transcendent, Godly, Omega** (Luminous was going to be "Radiant", but Radiant is already a mutation). Each gets its own bright colour (no purple), aura level and reveal. Players still see only colours and "1 in X", never the names (S10 rule).
3. **Top odds:** a zone's rarest plant is about **1 in 500,000** at base luck. *Changed 2026-11-19 to about 1 in 1 million, see below.* Zone LUCK (up to 10,000X) still makes it gettable.
4. **Skills:** roblox-code (all four checks), roblox-3d-model (the 116 models), roblox-vfx (auras and reveals for the new rarities), roblox-ui (Index and Odds screens with 15 plants per zone), roblox-animation (moving parts and idles), **roblox-sfx** (reveal sounds for the new top rarities). Skipped: roblox-map (no map changes) and roblox-texture-gen (plants use the existing materials).

## Rarity ladder after the change

Each zone climbs one rarity per plant. *(2026-11-19: zones 3-7 now start higher, see the money fix.)*

| # | Rarity | | # | Rarity |
|---|---|---|---|---|
| 1 | Common | | 12 | Infinite |
| 2 | Uncommon | | 13 | Luminous (new) |
| 3 | Rare | | 14 | Stellar (new) |
| 4 | Epic | | 15 | Ethereal (new) |
| 5 | Legendary | | 16 | Primordial (new) |
| 6 | Mythical | | 17 | Supreme (new) |
| 7 | Divine | | 18 | Transcendent (new) |
| 8 | Prismatic | | 19 | Godly (new) |
| 9 | Cosmic | | 20 | Omega (new) |
| 10 | Celestial | | 21 | Secret (stays the top) |
| 11 | Eternal | | | |

Zones 18–20 run from Divine (7) to Secret (21), which is exactly 15 plants.

**Changes an earlier system (Selim's choice "mix"):** because new plants slot in between, some of today's plants move up the ladder. Their odds, colour and aura level change. Their Ids and names never change, so saves are safe.

## Changes after building (2026-11-19)

1. **Odds clash, Selim picked "1 in 1 million".** Yesterday's playtest rule says that at the strongest luck a zone's commonest plant still comes up more than any Rare-or-better plant. With 15 plants, that rule and "1 in 500,000" can't both hold. Selim kept the rule. New ladders (`tools/more_plants_odds.py`): the rarest plant of an 8-plant zone is about 1 in 8,000, and the rarest doubles per extra plant up to about **1 in 1,070,000** for 15. A Secret plant is 1/5 as likely as a normal rarest plant, as before: about 1 in 5 million, under 0.5% at the strongest luck.
2. **Hidden zone unlock (TFFA style, Selim's request).** The further into a zone a seed lands, the more of that zone's plants can grow. At a zone's start the commonest half is open; the rest open one by one, and all are open from 85% of the way in. Players are never told. See `Config.ZoneUnlock`.
3. **Tier step.** Looks that go by "how rare is it in its zone" (size, aura, reveal drama, pedestal, server announce) use the plant's place stretched onto 0-14 (`Config.PlantTiers`), so zones 1-2 look exactly as before.

## Money fix (2026-11-19)

**What confused the friend:** Snowbell Sprite (zone 5, $75K/s) and Pepper Peppy (zone 6, $2.5M/s) were both **Uncommon**, and a garden doesn't say which zone a plant came from.

**Selim's choices:**
- **Rise to 7, show the zone.** Zones 3-7 start one rarity higher each: zone 3 Uncommon, 4 Rare, 5 Epic, 6 Legendary, 7 Mythical. No zone starts lower than the one before: zones 8-17 start at Mythical, zones 18-20 at Divine. With 15 plants per zone the 21 rarities run out, so it can't keep rising after zone 7 (that would need about 34 rarities). Every plant also shows its zone ("🌶 Ember Valley" in the zone's colour) on the garden $/s tag, My Plants and Sell rows, the reveal and the +1 Seed / GIFT card (`Config.ZoneTag`).
- **x1.4 per top plant.** New plants on top of a zone earn 1.4x the plant below (it was x3 before this fix), so a zone's best plant earns under 1,000x its commonest. Today's plants keep their income; a Secret plant earns 1.4x the plant below it if that is more, so it stays its zone's best (`tools/more_plants_money.py`).

## Status

- 2026-11-18: choices made; built after the balance session finished.
- 2026-11-19: built, with the odds clash, zone unlock and money fix above. All checks pass. Waiting for the live Studio check and Selim's playtest: [[More plants, money fix and forgiving throw 2026-11-19]].
