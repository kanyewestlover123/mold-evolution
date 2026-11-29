# S21 Landing and reveal (Claude), 2026-11-17

#roblox #throw-seeds #milestone

Plan: [[S17-S24 Twenty zones and 1000x cooler plan]] (S21: matrix rows 5, 6, 16, 18). This also covers the five extra changes Selim asked for when he passed S20.

The code is in the worktree `Codex/Roblox-collaboration/Claude`, on branch `claude/s17-twenty-zones`. **Nothing is committed, pushed, merged or published.**

## Your extra changes (from the S20 pass)

| You asked for | What changed |
|---|---|
| **Big money numbers sooner** (Sx in about 2 hours, like TFFA) | Every plant's income and every price was rescaled. Zone 1 still starts at $1/s. After that each zone jumps much more: zone 3's commonest plant makes $150/s, zone 6 makes $2.5M/s, zone 7 makes $100M/s, and from zone 8 each zone is ×1,000. The paced player earns about **$2.85Qi/s at 2 hours**, so Sx arrives a few minutes later. The top plant makes $15Qid/s. **How long it takes to reach each zone hasn't changed** (the pacing test checks this). |
| **Big luck numbers** (zone 20 only reached 40X) | Each zone now ends on its own LUCK number: 3, 5, 8, 12, 18, 27, 40, 60, 90, 140, 210, 320, 480, 720, 1,100, 1,700, 2,600, 4,000, 6,000 and **10,000X** at the end of zone 20. Seen live: 68X in Coral Lagoon, 690X in Clockwork Garden, **9,989X** in Genesis Grove. The odds were retuned so the bigger number isn't free luck: the rarest plant is still under 2% and Secret under 0.5%, even at 10,000X. |
| **Emojis by zone names, smaller text** | 🌻 Sunflower Fields, 🍓 Berry Forest, 🌵 … 🌳 Genesis Grove. They show on the flight stamp, the zone pill under LUCK, the gate signs, the new-zone flyover, the Zone Map, the Store and the odds list. The name text is smaller everywhere it shows. |
| **A bigger garden** | Each garden is now **60 studs** (it was smaller), with wider gaps between plants and bigger planter boxes. |
| **Bigger, brighter plants** (a garden should be a flex) | Plants are about **2× bigger on average** in the garden. The rarer a plant is in its zone, the bigger it is (rarest = 1.8×). Rainbow plants are 1.4× and Golden plants 1.2× on top of that. Colours got a vivid pass, so plants are brighter. To keep it sane, a very big plant only grows a little more past a limit, and in the garden a plant wider than 15 studs is trimmed to fit so it doesn't cover its neighbours. It still stands tall. |

## S21: landing and reveal

**Landing: the better your seed, the bigger the hit**

| Seed | Landing |
|---|---|
| Seeds 1–3 | dust puff |
| Seeds 4–7 | a crater with dirt and grass blocks thrown up |
| Seeds 8–11 | crater and a shockwave ring |
| Seeds 12–15 | crater, shockwave and a pillar of light |

Every bounce leaves a dirt scuff that fades after a few seconds. The camera only punches in on **your own** throw.

**The crack tells the truth.** The crack in the mound glows in the colour of the plant's **real** rarity, never a fake. For rarer plants it takes longer, glows brighter, opens wider and shoots light rays.

**Five reveal levels** (the server decides the level from what you really grew):

| Level | When | What you see |
|---|---|---|
| 0 | common plants | quick pop, no shake |
| 1–2 | a bit rarer | pillar of light |
| 3 | rare for the zone | sunburst, the camera orbits the plant, whip zoom |
| 4 | very rare | sky flash and a **sky beam everyone in the server sees**, plus a chat line |
| 5 | **Secret** | everything gold: gold shatter (gold shards burst out and the screen "breaks" into gold pieces), a full-server moment and the **Lucky Aura** |

The reveal gets longer with each level, and it can still be skipped after 1 second.

**Signature effects** for the five top tiers:
- **Cosmic**: stars swirl up around the plant.
- **Celestial**: golden halo rings rise and spin.
- **Eternal**: rose-gold petals fall.
- **Infinite**: rings of blocks cycle through the rainbow.
- **Secret**: gold shatter.

**"1 in X" counts up** to the true odds (seen live: 1 IN 5 → 1 IN 2.5M).

**Lucky Aura** (decided by the server): when anyone grows a Secret plant, everyone in the server gets **5× luck for 2 minutes**. Everyone sees a gold flash, a banner and a chat line. A gold "LUCKY AURA 5x 2:00" timer sits under the top bar, and every player sparkles gold. Another Secret during an aura adds 2 more minutes.

**Camera:** FOV punches and whip zooms on big moments, and the camera orbits the plant from level 3. Commons never shake. The SHAKE button (S18) still turns shake down.

## Coverage (matrix rows 5, 6, 16, 18)

| Plan item | Built | Seen live |
|---|---|---|
| Impact grows with seed tier (puff → crater → shockwave) | ✅ 4 tiers | ✅ puff and crater |
| Bounces leave marks | ✅ dirt scuffs | ✅ 2 scuffs on a real throw |
| Honest rarity-coloured crack, longer for higher tiers | ✅ | ✅ |
| 5 reveal levels | ✅ 0–5 | ✅ level 0 (common), level 5 (Secret) |
| 5 signature effects | ✅ | ✅ Secret gold shatter (the other four by test only) |
| Card: name, income, mutation, "1 in X" count-up | ✅ | ✅ 1 IN 2.5M |
| Server-wide beams for big pulls + chat + banner | ✅ | ✅ |
| Lucky Aura (server luck, 2 minutes) | ✅ `Config.LuckyAura` | ✅ timer, confetti, sparkles |
| Reveal length grows with tier (server and phone share it) | ✅ `GameMath.growthTimes` | ✅ |
| FOV punches, whip cuts, orbit; no shake on commons | ✅ | ✅ |

## Problems found live and fixed

1. **The biggest plants were enormous.** A Giant top plant was 34 studs tall and 27 wide, taller than the trees. Now a plant past 3.5× only grows a little more, and garden plants are capped at 15 studs wide.
2. **The sky beam hid the grower's own plant.** Seen from close by (you, watching your own reveal), the beam now starts 45 studs up, above the plant. From far away it still rises from the ground.
3. **Big numbers were rounded wrong** (2.5Ud showed as 2.49Ud). Fixed.
4. **The hand-delivery test failed now and then** (noted since S14). A random rare roll made the reveal longer than the test expected. The test now pins reveals to the plain level, and it passed 8 of 8 runs.

## Changes to earlier systems (you asked for these, listed so nothing is hidden)

- **Economy:** every plant income, seed price and trainer price (S3/S5/S6/S17). Zone reach times stay the same.
- **Luck:** the zone LUCK numbers (S3/S17) and the odds curve (`LuckPower` 0.105 → 0.068). Paid luck boosts keep their old strength (`BoostPower` 0.105).
- **Zone text size** (S19 stamps, the flyover, gate signs) and emojis added to the names.
- **Garden size and spacing** (S4/S11), and **plant sizes** everywhere.
- Tests updated to match: `check.luau` (prices, and a steadier luck check), `s3_rolls_test`, `s5_ui_test`, `s7_visual_test`, `s9_visual_test`, `hand_delivery_test`.

## Checked

- `check.luau`, the pacing test, `rojo build` and **all 33 test suites pass**, including the new `tools/s21_test.luau`. It checks:
  - luck rises zone by zone and reaches 10,000X
  - the rare-plant caps hold at max luck
  - big numbers have suffixes and round right
  - every zone has an emoji
  - plants are about 2× bigger, rarer is never smaller, and the size caps hold
  - the reveal levels, the signatures and the Lucky Aura timing
- **Live in Studio Play:**
  - a full garden of 24 top plants
  - a real max-power throw through all 20 zones
  - a test Secret reveal with beam and Lucky Aura
  - a normal common throw
  - no script errors, only the old sound-asset warnings
- `Config.Testing.StudioMaxPower` is back to `false`. Test plants were Play-only and are gone.

Captures are in `References/Images/S21/`:
- ![[S21 bigger garden.jpg]]
- ![[S21 luck 690X emoji zone.jpg]]
- ![[S21 luck 9989X zone 20.jpg]]
- ![[S21 secret gold shatter.jpg]]
- ![[S21 zone 20 reveal.jpg]]
- ![[S21 lucky aura pill.jpg]]

## Not done or not sure

- **Four signatures** (Cosmic, Celestial, Eternal, Infinite) were checked by test, not watched live. Growing those plants takes many throws.
- **The Lucky Aura's 5×** is a guess. It's `Config.LuckyAura.Luck`.
- **A full garden of only top plants is crowded.** A real garden mixes sizes, so it should look better. Tell me if it's too much.
- **Phone frame rate** with bigger plants and effects isn't known yet.
- **Sounds:** none (they come last).

## What to test (plain steps)

1. In Studio, use the window connected to Rojo (the one with the S17–S21 code).
2. **Big numbers:** play normally for a while. Does money climb into big suffixes fast enough? Does the LUCK counter feel exciting in later zones?
3. **Max-power throw:**
   1. Stop Play.
   2. Open `src/ReplicatedStorage/Config.lua`, search for `StudioMaxPower = false` and change it to `true`. Save.
   3. Press Play and throw.
   4. Watch the LUCK counter climb toward 10,000X, the emoji zone names, the landing (crater or shockwave) and the reveal.
4. **Garden flex:** put several plants in your garden and walk around it. Is it bigger? Are the plants big and bright? Do rare and Rainbow ones stand out?
5. **Commons stay quick:** throw a few normal seeds. Does a common reveal feel fast, with no shake?
6. **Set `StudioMaxPower` back to `false`** afterwards and save.

To see a Secret reveal, the sky beam and the Lucky Aura without grinding, ask me and I'll trigger one for you in Play.

The plan's questions: **is a Secret pull the best moment in the game? Do commons stay quick?**

Handy numbers in Config: `Flight.ZoneLuckEnd` (luck per zone), `PlantSize` (plant size, garden size, caps, brightness), `LuckyAura` (luck and seconds), `RevealLevels`, `RevealSignatures`, `RevealSocial` (beams), `LandingImpact`.
