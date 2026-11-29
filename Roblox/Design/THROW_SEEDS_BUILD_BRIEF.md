# Throw Seeds for Plants: build brief for Claude Code

## Approved delivery correction — 2026-11-14

After the throw reveal, the awarded plant must end up in the player's hand, not automatically in the pen/garden. This overrides automatic delivery and walk-home requirements below. S2 playtest passed; this correction remains pending implementation and testing.

## The game in one line

You train your arm, throw a seed down a huge valley, and a living plant creature bursts out of the ground exactly where the seed stops. It walks home to your garden and earns money while you're offline.

## Why it makes sense (the logic rule)

What you throw explains what you get. A seed lands in soil and grows. Where it lands decides the plant: a seed that rolls to a stop in the desert grows a cactus creature, one that lands in the snow grows an ice flower. Better seeds grow rarer plants. Nothing needs explaining to a 10-year-old.

## Style

- Voxel stud style, exactly like Throw Food For Animals. Match STYLE_REFERENCE.jpg.
- Bright, sunny, outdoor. Every zone is colorful, even the snow and volcano zones.
- Plant creatures are blocky, chunky and cute: a stem body, a flower or fruit head, two leaf arms, simple face, tiny root feet.
- UI uses chunky rounded panels with thick dark outlines, bold blocky font, and flat colors (green, yellow, magenta like the reference). No neon glow, no gradients everywhere, no stock icons.

---

## Coming from Siege Engine (read this first)

Selim already built Siege Engine up to M4/M5. Don't restart. Repurpose what works, delete what doesn't.

**Keep and reskin**
- Tap-on-green meter, including the Perfect zone. It stays the same, just restyled.
- Training station with auto-train and 2x bubbles. The crank becomes a **Seed Toss Trainer** (a boulder-size seed you throw against a target dummy, over and over). It still trains Throw Power.
- Long map with zones, live LUCK counter, distance counter, best-throw flag, "next zone in X studs" readout (from Addendum 1, stage A1/A2). Rename and repaint the zones.
- Camera that follows the thrown object.
- Critter that appears where the ball stops. This becomes the plant growth reveal.
- Pen becomes the **Garden**. Pickup, sell, equip best, offline income all stay.
- Shop becomes the **Seed Shop**.
- Index, quests, HUD, money, leaderboards.
- The config module. Keep using one module for every number.

**Remove**
- Castles, castle pieces, smash combo, Smash Power.
- Slingshot and stretchy band. The player throws by hand now, like TFFA.
- Wrecking balls (replaced by seeds).
- Any damage, HP or destruction systems.

If removing something breaks another system, tell Selim what broke and suggest a fix before changing anything else.

---

## Core loop

1. Train Throw Power at the trainer (auto-trains, tap 2x bubbles to speed up).
2. Walk to the throw spot, pick your seed, tap on the green meter.
3. Watch the seed fly down the valley. LUCK climbs live as it crosses zones.
4. The seed lands, bounces, rolls and stops. The soil rumbles and a plant creature bursts up.
5. The plant uproots itself and walks into your garden. It earns money per second.
6. Spend money on better seeds and trainers. Throw further, grow rarer plants. Repeat.

---

## The throw (the most important part, spend the most time here)

**Meter**
- Vertical tap-on-green meter, same as now. Power = Throw Power x meter result.
- Perfect zone gives "PERFECT! +X POWER" and a small screen shake.

**Flight**
- Camera follows the seed in a smooth chase view.
- Big distance counter top center: "1,284 studs".
- LUCK counter under it, climbing live: 1.00X at the start, up to about 3.00X inside each zone, with the zone name below ("Sunflower Fields").
- When the seed crosses into a new zone, flash the zone name big and play a banner.
- A small "Best: 2,140" flag stands in the world at your best throw, so you see if you beat it.
- After landing, show "Next zone in 380 studs" so players know how close they are.

**Landing and growth reveal (the twist, make it feel amazing)**
1. Seed hits the ground, bounces twice, rolls, stops.
2. Half a second of pause. Dirt particles shake. A crack appears.
3. A sprout pops up, grows fast in 3 quick stages (sprout, bud, full plant), with a "pop" scale bounce on each.
4. The plant opens its eyes and does a little jump. Name and rarity card pops up: "CACTUS CHUCK, Rare". Color the card by rarity.
5. If it has a mutation, it glows in that mutation's color and the card says "GOLD!" in big letters.
6. The plant pulls its roots out and walks back toward the garden. The camera snaps back to the player after 2 seconds (don't make players watch the whole walk). The plant appears in the garden.

---

## Zones

Long valley, same distances as Addendum 1 so the existing map can be reused. All numbers go in config.

| Zone | Starts at (studs) | Look | Example plants |
|---|---|---|---|
| Sunflower Fields | 0 | green grass, fences, flowers | Carrot Kid, Daisy, Strawberry Bud |
| Berry Forest | 400 | tall blocky trees, bushes | Blueberry Bro, Mushroom Pal, Acorn |
| Cactus Desert | 1,000 | orange sand, mesas | Cactus Chuck, Prickly Pear, Tumbleweed |
| Tropic Jungle | 1,800 | vines, waterfalls | Coconut, Mango Max, Flytrap |
| Frost Peaks | 2,800 | snow, ice, pine trees | Ice Lily, Frost Pine, Snowdrop |
| Lava Gardens | 4,000 | black rock, lava rivers (still bright) | Ember Pepper, Fire Lily, Magma Melon |
| Sky Garden | 5,500 (unlock later) | floating islands, clouds | Cloud Puff, Star Fruit, Moon Bloom |

Each zone has exactly 7 plants (user confirmed 2026-11-14). Codex owns all plant designs, using the existing vault references for visual guidance. This means 42 plants across the six initial zones, plus 7 for Sky Garden when it unlocks later (49 total including Sky Garden). Plant names are originals, not copied from Grow a Garden.

---

## Rarity and seeds

Rarity ladder (same idea as Grow a Garden's ladder, which players already understand):
Common, Uncommon, Rare, Epic, Legendary, Mythical, Divine, Prismatic.

- **Zone** decides which plants can appear.
- **Seed tier + LUCK** decides which rarity rolls inside that zone.
- Seed tiers (examples): Basic Seed, Sprouty Seed, Golden Seed, Crystal Seed, Cosmic Seed. Each one costs more and boosts rarity odds.
- Show seeds on stands next to the throw spot. Locked ones are dimmed with a price ring under them ("$50,000"). Players should see the next seed in the world, not only in a menu.
- The server rolls every result. Show odds for every seed in the Seed Shop.

## Mutations

Rolled when the plant grows. Shown as a glow plus a tag on the card. Multiply income.

| Mutation | Income | How |
|---|---|---|
| Big | x2 | random, small chance |
| Gold | x10 | random, rare |
| Rainbow | x25 | random, very rare (Gold and Rainbow never stack) |
| Wet | x2 | only during Rain event |
| Shocked | x15 | only during Thunderstorm event |
| Starry | x30 | only during Meteor Shower event |

**Weather events** are server-wide, every 20 to 30 minutes, lasting 3 minutes. Sky changes, banner at the top: "THUNDERSTORM! Throw now for Shocked plants!" This makes everyone in the server throw at once. All numbers in config.

---

## Garden

- Each player gets a plot. Plants stand in planter boxes and bob gently.
- Each plant shows its $/s above it.
- Garden starts with 6 slots. Buy more slots with money.
- "My Plants" menu: Pick Up, Sell, Equip Best (same as current pen menu).
- Offline income caps at 4 hours (config). Show "You earned $X while away!" on join.
- Other players can walk into your garden and see your plants. Rare ones should look obviously rare (glow, particles, bigger size).

## Training

- Seed Toss Trainer: auto-trains Throw Power while the player stands in it. "LEVEL UP! Throw Power +5" popup.
- 2x bubbles pop up every so often. Tap to double training speed for 10 seconds.
- Better trainers sit next to each other in the training area, locked ones dimmed with price rings. Each one trains faster and looks bigger (bigger seed, bigger dummy).

---

## UI list

- Top center: quest text ("Throw a seed into Berry Forest").
- Left side: big buttons for Seed Shop, Index, My Plants, Rebirth.
- Bottom: equipped seed with a swap arrow.
- Toasts: "NEW SEED UNLOCKED!", "NEW ZONE REACHED!", "NEW PLANT!".
- Index: grid of plants by zone, silhouettes until found, "Found: 12/45".
- Lobby leaderboards (physical boards in the world): Longest Throw, Most Plants, Richest.
- Server message when anyone grows Divine or above: "Selim grew a PRISMATIC Moon Bloom!"
- Yellow ground chevrons point to the next goal for new players.

---

## Rebirth

- Resets money, seeds and Throw Power. Keeps plants in the Index.
- Gives +50% income and +10% Throw Power per rebirth (config).
- Each rebirth unlocks a cosmetic seed trail (sparkles, fire, rainbow).

## Monetization (with hard lines)

- Gamepasses: 2x Money, 2x Training, +1 Throw at a time (throw 2 seeds), Extra Garden Slots, Auto Throw.
- Dev products: Server Luck Boost (everyone in server gets +LUCK for 15 min, buyer's name shown), Weather Summon (starts a Rain event for the server), seed packs.
- Odds shown on every paid random item.
- No fake timers or fake stock limits. No near-miss animations on paid rolls. No "ask your parents" prompts.
- Longest Throw leaderboard counts only Throw Power and skill, never paid power boosts.

---

## Milestones (one at a time, stop for playtest after each)

**S1: Strip and reskin**
Remove castles, slingshot, wrecking balls and smash systems. Player throws by hand with a seed. Repaint the valley into the 6 zones. Meter, camera follow, LUCK counter and distance counter still work.
Playtest: can I throw a seed down the whole valley and see the zones change?

**S2: Growth reveal**
Seed lands, bounces, stops, and a placeholder plant grows in 3 stages with the rarity card. Plant walks off, camera returns to the player.
Playtest: does the reveal feel exciting every time? Is it too slow?

**S3: Plants and rarity**
Build the plant list in config (zones, rarities, income). Server rolls zone + seed + LUCK. Build 2 to 3 real voxel plant models per zone first, then the rest.
Playtest: do different zones give different plants? Do rare ones feel rare?

**S4: Garden**
Pen becomes the garden. Plants appear in planter boxes, show $/s, offline income, My Plants menu, buy more slots.
Playtest: does money come in? Does the garden look good with 6 plants?

**S5: Seed Shop and seed stands**
Seed tiers, stands with price rings at the throw spot, shop menu with odds.
Playtest: is the next seed always visible and wanted?

**S6: Training rework**
Seed Toss Trainer with auto-train, 2x bubbles, trainer ladder.
Playtest: does each trainer upgrade make throws visibly longer?

**S7: Mutations and weather**
Random mutations, then the 3 weather events with banners.
Playtest: does a weather event make me want to throw right now?

**S8: Index, quests, leaderboards, server messages**
Playtest: is there always something to chase?

**S9: Rebirth and monetization**
Playtest: does rebirth hurt but feel worth it?

**S10: Polish and sounds**
Sounds only now. Fix friction found in playtests.

---

## Rules for Claude Code

- Read this brief before every session. This brief replaces SIEGE_ENGINE_BUILD_BRIEF.md and SIEGE_ENGINE_ADDENDUM_1.md.
- One milestone at a time. Stop, list what to test, wait for Selim.
- Every number in one config module.
- The server decides every result. The client only shows.
- Phones first. Big buttons, one thumb, no tap spamming.
- Selim doesn't code. Explain any Studio steps in plain words.


