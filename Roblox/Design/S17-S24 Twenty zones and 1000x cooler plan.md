---
tags: [roblox, throw-seeds, plan, milestone]
---
# S17–S24: Twenty zones and the 1000x cooler pass

Written 2026-11-17 by Claude for Selim to hand to a new chat. Planning only: nothing here has been built yet.

## For Selim, in plain words

- **The game goes from 6 playable zones to 20.** Sky Garden finally opens, and 13 brand-new zones come after it. Each one has its own look, landmark and 7 plants: 98 new plants in all. Five new hidden rarity tiers sit above Prismatic.
- **The first zones come much faster.** Berry Forest in under a minute, Cactus Desert in about 2½, Lava Gardens in about 15 (it's about 80 now). After that the grind gets longer and longer, up to about 40 hours of play for zone 20.
- **"1000x cooler" means every system, not a few.** Below is a list of every part of the game. Each part has a set of concrete upgrades that must be built, watched live in Studio and shown in before/after captures. Changing a number or a colour doesn't count as an upgrade.
- It is split into **8 milestones (S17 to S24)**. The new chat builds one, stops, and waits for your playtest, the same way as before.

## Decisions to confirm (the new chat asks Selim before S17 if these aren't answered)

1. **How many zones.** You asked for 15 new zones to reach 20. The game has 6 playable zones today, and Sky Garden (7) is designed but locked. So **Sky Garden + 13 new = 20**, which is what this plan does. If you really want 15 new zones, the cap becomes 21.
2. **Rarity names stay hidden.** Your S10 rule: "Never expose plant rarity levels to players." The new tiers (Cosmic, Celestial, Eternal, Infinite, Secret) are used inside the game only. They decide the odds, how big the reveal is, and which luck words show ("GODLY LUCK!"). They never show as a label. If you want the names shown now, say so: that reverses the S10 rule.
3. **Who builds the visuals.** Shared rules say Claude does gameplay and Codex does visuals. S15 and S16 were built entirely by Claude because you asked Claude to make everything cooler. This plan assumes **that takeover continues: Claude builds both the gameplay and the visuals for S17–S24.** If you'd rather Codex does the visuals, every milestone ends in a visual handoff file instead, with the visual list below as its content.
4. **Sounds.** CLAUDE.md says no new sounds until you ask. New moments reuse the existing `SoundCues` names. No new audio gets sourced unless you say so.

## Ground rules for the chat that builds this

- Read `CLAUDE.md`, `Coordination/Shared rules.md`, the top of `Coordination/Current state.md` and this file. Load the matching skill before touching the game: `roblox-code` (gameplay/server), `roblox-map` (zones), `roblox-3d-model` (plants and props in Blender), `roblox-vfx` (effects), `roblox-ui` (menus).
- Work in Claude's worktree `C:/Users/Selim/Documents/Codex/Roblox-collaboration/Claude`. Start a new branch `claude/s17-twenty-zones` from `claude/s16-dopamine` (6ecf49b), which already has the S15 and S16 work. S15 and S16 are not integrated or playtested yet. Tell Selim this plan builds on top of them.
- Every number goes in `Config.lua`. The server decides every roll, every mutation and all money. The client only shows things.
- Phones first: watch the part budget, the particle budget and the frame rate in the Studio phone emulator at every milestone.
- **Watch every change live in Studio Play before keeping it** (FFmpeg gdigrab works; see memory `studio-live-capture`). Save before/after captures to `References/Images/S17…S24/`.
- One milestone at a time. At the end of each: write `Milestones/S<n> ….md`, update [[Current state]] (suggested text) and [[Throw Seeds for Plants]], list what to test, and **stop**.
- Never change a plant `Id`. Old saves must load. Never push, merge to main or publish without Selim saying so.
- Keep `tools/check.luau` and the test suites green. Update a test only when this plan changes the rule it checks, and say so.

## What "1000x cooler" means here (the bar)

The S15 and S16 passes touched about six areas. This time **every row in the coverage matrix below must get every listed upgrade**, and each milestone note includes the matrix with a ✅ and a capture for each item. Rules:

- **Contrast between moments.** A common plant reveal is quick and clean; a Secret one stops the server. If every moment is loud, none of them feel big. Each system has a "small, medium, huge" version tied to the internal rarity, the luck or the zone.
- **Something new every few seconds.** Level-ups, zone gates, milestones, records, pops: the player should never go 10 seconds without a reward beat (TFFA rhythm).
- **The world reacts.** Plants, trainers, dummies, the hub and other players respond to what you do (cheer, wave, dance, beams visible to everyone).
- **Big numbers grow visibly.** Distance, luck, money and income always count up, never just appear.
- **Bright, sunny and blocky, always.** Even the moon and storm zones are sunlit. No dark screens, no neon glow UI, no purple gradients (memory `ui-no-purple-stud-style`).
- **Honest.** Effects only ever show the real result the server already rolled. No fake-outs and no near-misses on paid rolls (brief, Monetization).

### Coverage matrix (every row is required)

| # | System | Upgrades that must ship | Milestone |
|---|---|---|---|
| 1 | Hub and spawn | Arrival swoop camera on first join (3 s, skippable). Living hub: windmills turning, butterflies and birds, flowers bobbing, a waterfall off the back cliff. **Zone Map board** on the cliff with all 20 zones that light up as you discover them, plus your best distance marker. **Seed monument** at the throw spot that changes with your best zone. Animated chevrons. Leaderboard podium: blocky statues of the top 3 Longest Throw players. | S22 |
| 2 | Training | 15 trainer tiers, each a bigger, themed object (see table). Dummy reacts to every hit: wobble, spin on crits, and gets knocked flat and pops back up on level-up. **Crit reps**: random "x5 REP!" with a burst (server-rolled, Config chance). Level-up ring shockwave and a +POWER count-up. **Milestone levels** every 25 levels: big banner, confetti, a short Cheer emote. The 2x bubble gets a pop burst and a combo count when you chain them. | S22 |
| 3 | Windup and release | Charge aura on the hand that grows with Throw Power tier. Perfect: 0.25 s slow-motion, ground crack decal and a shockwave ring, plus a camera whip into the flight. Streak of Perfects: the aura colour climbs (x2 gold, x3 rainbow). Trail by seed tier (15 trails). | S18 |
| 4 | Flight | **Zone gates**: a physical arch over the channel at every zone line, with the zone's name and colour; the seed punches through it with a burst, a banner stamp and a luck jump. **Zone Rush**: on long throws the camera speeds up through zones you've already found (speed lines, FOV push), then slows into the landing zone. Distance milestone rings every 1,000 studs. **"NEW BEST!"** when you pass your best flag: the flag snaps and spins. Luck counter changes colour by tier and shakes at high luck. Tap to fast-forward after 2 s on long flights. | S18 |
| 5 | Landing | Impact grows with seed tier: dust puff, then crater, then shockwave. Bounces leave decals. **Rarity tease**: the crack glows in the colour of the *real* internal tier (never a fake). The crack takes longer and builds more for higher tiers (this delivers the S10 note "tiered anticipation"). | S21 |
| 6 | Reveal | Five reveal levels driven by the internal tier: quick pop, then light pillar, then sunburst plus orbit camera, then a sky flash plus a beam everyone in the server sees, then (Secret) a full-server moment. Each of the 5 new tiers gets its own signature effect (star swirl, halo rings, rose-gold petals, a colour-cycling aura, and a golden shatter for Secret). Card: the name types in and the income rolls up, the mutation stamps in, and the "1 in X" counts up to the true odds. | S21 |
| 7 | Plants | 98 new voxel plants. Each zone has its own material language (candy gloss, crystal, brass, moon stone…). Higher tiers carry permanent auras: sparkles, orbiting stars, halos. Plants blink, look at their owner and wave when you walk past. They dance during weather. | S20 |
| 8 | Garden | Plants interact: high-tier plants get a pedestal box, and neighbours turn to face a new arrival. **Showcase spot** at the gate shows your best plant to visitors. Coin pops scale with income. The garden's border flowers change to match your best zone. | S22 |
| 9 | Money and income | Every money change counts up with cash bits flying into the counter (S16 Hype). Income per second shows on the HUD. The offline card counts up with a coin rain. | S23 |
| 10 | Seed Shop | 15 seeds, each with its own model, idle animation and trail preview. The stands at the throw spot extend to 15. The next seed glows and hops. Odds browser covers all 20 zones (still no rarity names, just plants and "1 in X"). | S23 |
| 11 | Index | 140 plants in 20 zone tabs. Found plants spin; unfound are silhouettes. **Zone completion bonus**: find all 7 in a zone and get a permanent income bonus (gameplay, see S17). There's a completion stamp animation and a progress bar per zone. | S23 |
| 12 | HUD | "Zone 7/20" progress strip with next-zone distance. Every toast restyled ("NEW ZONE DISCOVERED!", "NEW SEED!", "ZONE COMPLETE!"). The quest pill animates on complete. | S23 |
| 13 | Zone discovery | First landing in a new zone: a 2.5 s flyover cinematic of that zone with its name stamped big, plus a discovery cash reward and a stamp on the Zone Map board. | S19 |
| 14 | Weather | 4 new events (see S24). Each has a sky change, a world effect and its own mutation. Event banners count down. Plants react. | S24 |
| 15 | Mutations | 2 new random mutations above Rainbow (Diamond, Galaxy) and 4 weather ones. Each has its own permanent plant effect. | S24 |
| 16 | Social | Server-wide beams for high-tier pulls, a chat and banner announcement, and a **Lucky Aura** on Secret pulls: everyone in the server gets +luck for 2 minutes (gameplay, server-side). Players near a big reveal see it happen. | S21 |
| 17 | Quests | The quest chain goes up to zone 20, with quests for discovering zones, completing zones and hitting Perfect streaks. | S23 |
| 18 | Camera | FOV punches, whip cuts and orbit shots on big moments. Comfort cap: no shake on common results, and shake can be turned down in sound settings (reuse the settings panel). | S18/S21 |

## Zone roster (20 zones)

Distances grow by 200 studs more each zone after Sky Garden. The valley ends at **45,000** (now 5,500). All numbers go in `Config.Bands`; zones 1–6 stay exactly as they are.

| # | Zone | Starts at | Look (always bright and sunny) | Landmark | Plant tiers |
|---|---|---|---|---|---|
| 1 | Sunflower Fields | 0 | existing | — | Common–Divine |
| 2 | Berry Forest | 400 | existing | — | Common–Divine |
| 3 | Cactus Desert | 1,000 | existing | — | Common–Divine |
| 4 | Tropic Jungle | 1,800 | existing | — | Uncommon–Prismatic |
| 5 | Frost Peaks | 2,800 | existing | — | Uncommon–Prismatic |
| 6 | Lava Gardens | 4,000 | existing | — | Uncommon–Prismatic |
| 7 | **Sky Garden** | 5,500 | floating grass islands over a cloud channel, rope bridges, hot air balloons | giant cloud castle gate | Uncommon–Prismatic (existing roster) |
| 8 | **Autumn Orchard** | 7,000 | orange and red blocky trees, haystacks, pumpkin rows, falling leaves | a red barn with a spinning windmill | Rare–Cosmic |
| 9 | **Coral Lagoon** | 8,700 | turquoise shallow water, white sand, pink and orange coral, shells | a giant clam arch | Rare–Cosmic |
| 10 | **Candy Canyon** | 10,600 | pastel frosting cliffs, lollipop trees, gumdrop rocks, chocolate river | a candy-cane gate | Epic–Celestial |
| 11 | **Blossom Hills** | 12,700 | pink blossom trees, koi ponds, stone lanterns, bamboo | a hilltop pagoda-style tower (generic, blocky) | Epic–Celestial |
| 12 | **Crystal Cliffs** | 15,000 | sunlit pastel crystal spires, white stone, rainbow light flecks | a huge rotating geode | Legendary–Eternal |
| 13 | **Rainbow Falls** | 17,500 | terraced pools, rainbow waterfalls, mist and permanent rainbows | a seven-colour waterfall | Legendary–Eternal |
| 14 | **Clockwork Garden** | 20,200 | brass gears in the cliffs, toy-block hedges, wind-up flowers | a giant turning clock tower | Mythical–Infinite |
| 15 | **Storm Plateau** | 23,100 | sunny mesa under fluffy white thunderheads, lightning rods, wind streamers | a lightning-catcher tower that zaps every 10 s | Mythical–Infinite |
| 16 | **Golden Ruins** | 26,200 | warm sandstone ruins in green jungle, gold trim, statues | a giant golden seed statue | Mythical–Infinite |
| 17 | **Moon Meadow** | 29,500 | lavender-silver ground in bright daylight, craters, a huge moon in the sky | a crashed blocky rocket | Mythical–Infinite |
| 18 | **Asteroid Reef** | 33,000 | grassy floating asteroids, ringed planets in a blue sky, comet streaks | a ringed planet you fly under | Divine–Secret |
| 19 | **Dreamland** | 36,700 | pastel pillows, bubbles, sleepy clouds, star mobiles | a giant sleeping cloud creature | Divine–Secret |
| 20 | **Genesis Grove** | 40,600 | every biome blending together, golden sunlight, floating seeds | the World Tree, visible from far down the valley | Divine–Secret |

Valley end: 45,000.

### Rarity ladder (internal only, never shown as words)

Existing: Common, Uncommon, Rare, Epic, Legendary, Mythical, Divine, Prismatic. **New:** Cosmic (bright blue with star flecks), Celestial (warm white and gold halo), Eternal (rose gold), Infinite (colour-cycling), Secret (gold shatter on white). Add them to `Config.Rarities` and give each a reveal level and an effect set. The luck words get new top tiers in `Config.LuckLabels`: "LEGENDARY LUCK!" (1 in 1,000), "GODLY LUCK!" (1 in 10,000), "IMPOSSIBLE!" (1 in 100,000), "SECRET!!" (Secret pulls only).

### New plants (91; Sky Garden keeps its existing 7)

Order in each zone goes from commonest to rarest tier. The **Odds** pattern stays 1000 / 300 / 80 / 20 / 4 / 0.8 / 0.12. **Income** keeps the same within-zone multipliers (×1, 2, 4, 8, 20, 50, 150). The commonest plant earns **×8 the previous zone's commonest**: Sky 700K, then 5.6M, 45M, 360M, 2.9B, 23B, 184B, 1.5T, 12T, 94T, 755T, 6Qa, 48Qa, 386Qa. The pacing simulator tunes these. Each plant needs a `PlantKind` and `Crown`; new kinds and crowns go in `Config.PlantArt` and the Blender body set.

- **Autumn Orchard:** Crabapple Cub (round apple, leaf sprig) · Maple Twirl (maple-leaf head, spinning seed wings) · Gourd Gallant (striped gourd, curly stem) · Chestnut Champ (spiky shell, open grin) · Pumpkin Paladin (pumpkin with a lantern glow inside) · Russet Regent (golden apple tree crown) · Equinox Elm (half orange leaves, half starry blue: Cosmic)
- **Coral Lagoon:** Kelp Kid (ribbon kelp) · Anemone Puff (wiggly tentacle petals) · Shellbloom (clam flower holding a pearl) · Coral Crowner (branching coral antlers) · Pearlpod Empress (pearl pod cluster) · Tidecrest Monarch (wave-shaped petals) · Nebula Nautilus (spiral shell with star swirl)
- **Candy Canyon:** Gumdrop Sprout · Peppermint Pinwheel · Flossbloom (cotton-candy cloud head) · Lollipop Laird · Rock Candy Rex (crystal sugar spikes) · Sherbet Comet · Sugarstar Seraph (sugar-star halo, wings)
- **Blossom Hills:** Bamboo Bopper · Plum Puff · Wisteria Waltz (hanging bloom curtains) · Camellia Countess · Petalstorm Sakura (always shedding petals) · Moonpetal Koi (koi-shaped flower) · Thousand-Lantern Lily (lantern blossoms)
- **Crystal Cliffs:** Quartz Quill · Geode Nugget (cracked-open geode head) · Topaz Tulip · Opal Orchid · Sapphire Sentinel · Diamond Dahlia · Heartstone Rose (Eternal)
- **Rainbow Falls:** Drizzle Daisy · Splashpetal · Mistveil Iris · Rainbow Ribbonleaf · Cascade Crown (water-flow crown) · Halo Hydrangea · Everfall Monarch (a small waterfall pours from its head)
- **Clockwork Garden:** Cogsprout · Springstep Tulip (hops on a spring) · Gearbloom Gizmo · Pendulum Pine · Brass Bellflower · Tick-Tock Titan · Perpetual Primrose (Infinite; petals turn like clock hands)
- **Storm Plateau:** Static Sprig (hair stands up) · Thunderbud · Voltage Vine · Gale Gladiolus · Cyclone Cyclamen (spinning petals) · Tempest Thistle · Stormcrown Colossus (a little cloud with sparks for a crown)
- **Golden Ruins:** Relic Radish · Scarabloom (beetle-shell petals) · Pillar Palm · Idol Ivy · Sunstone Fig · Obelisk Oak · Gilded Goliath
- **Moon Meadow:** Crater Cress · Lunar Lupine · Silverbeam Sprout · Eclipse Echinacea (sunny gold ring around a silver centre) · Selene Starflower · Halfmoon Hydra (three crescent heads) · Harvest Moon Titan
- **Asteroid Reef:** Meteor Mint · Comet Clover · Saturnip (a turnip with a ring) · Nova Nectarine · Pulsar Peony (pulses with light) · Quasar Quince · Singularity Sprout (Secret)
- **Dreamland:** Snoozebud (sleeping, with Z bubbles) · Pillow Poppy · Bubble Bellflower · Lullaby Lilac · Daydream Dandelion · Wishing Willow · Starlit Slumberking (Secret)
- **Genesis Grove:** Firstleaf Sprout · Rootling Elder · Seedkeeper · Bloom of Ages · Worldvine Warden · Genesis Bloom · The First Seed (Secret: the rarest plant in the game)

### Seeds (5 → 15) and trainers (5 → 15)

Existing ones stay as they are. Luck and prices get tuned by the pacing simulator; the starting values are suggestions.

| # | Seed (Luck) | Trainer |
|---|---|---|
| 6 | Ember Seed (8) | Pineapple Toss |
| 7 | Frostbite Seed (12) | Jackfruit Toss |
| 8 | Harvest Seed (18) | Ice Boulder Toss |
| 9 | Pearl Seed (27) | Lava Rock Toss |
| 10 | Candy Seed (40) | Giant Gumball Toss |
| 11 | Geode Seed (60) | Geode Toss |
| 12 | Thunder Seed (90) | Gear Toss |
| 13 | Moon Seed (135) | Meteor Toss |
| 14 | Dream Seed (200) | Moon Rock Toss |
| 15 | Genesis Seed (300) | World Seed Toss |

## Pacing targets (the grind)

Measured by `tools/pacing.luau` (a pretend player who plays normally) and enforced in `tools/check.luau`. The existing S6 assertions (Berry ≤3 min, Cactus ~9, Jungle ~15) get replaced. Selim asked for this.

| Zone | Now | Target | | Zone | Target |
|---|---|---|---|---|---|
| 2 Berry | ~2 min | **0:45** | | 11 | 2 h 15 |
| 3 Cactus | ~9 | **2:30** | | 12 | 3 h |
| 4 Jungle | ~15 | **5** | | 13 | 4 h |
| 5 Frost | ~26 | **9** | | 14 | 6 h |
| 6 Lava | ~80 | **15** | | 15 | 8 h |
| 7 Sky | locked | **25** | | 16 | 11 h |
| 8 | — | 40 | | 17 | 15 h |
| 9 | — | 1 h | | 18 | 20 h |
| 10 | — | 1 h 30 | | 19 | 28 h |
| | | | | 20 | ~40 h |

Allow ±20% on each. Also check: **a level-up every 3–10 s in the first 15 minutes, and never slower than one every 40 s late game**, so training always feels alive. The range rule stays at about +20 studs per level, so zone 20 is around level 2,100. That means switching the XP curve from steep exponential to a gentler polynomial (add an `XpQuad` knob and lower `XpGrowth`). Raise `MaxLevel` to cover the 45,000-stud valley.

## Milestones

### S17 — Twenty-zone foundation and fast early pacing (gameplay first)
Gameplay:
- `Config.Bands` gets 20 zones; `Map.ValleyLength` = 45,000. Remove `Rolls.LockedBands[7]`. Add the 5 new rarities, 91 plants, 10 seeds and 10 trainers. Every check that is hard-coded to 6 zones or 49 plants moves to the new counts (`check.luau` lines 78, 144 and others).
- Pacing retune to the table above, plus a new pacing test that checks every zone target.
- Luck: with luck carrying through zones, zone 20 reaches about 41X zone luck. Raise `Rolls.MaxLuck` and retune `LuckPower` so each zone's rarest plant stays under 2% at max luck, and every Secret stays under 0.5%. Add a test for that.
- Flight duration: `MaxFlightSeconds` scales with the number of zones crossed (about 7 s base, 12 s cap). Server and client share `LaunchMath.flightDuration`. Fast-forward request: the client asks, and the server shortens the wait only after 2 s. The result is unchanged.
- Streaming: at throw time the server knows the landing point, so it calls `RequestStreamAroundAsync` on the landing spot during the windup.
- Zone discovery (server): `DiscoveredZones` is saved. On load it is filled from the best distance for old saves. The first landing in a zone fires `ZoneDiscovered {band, reward}` with a cash reward (`Config.Discovery`).
- Zone completion: finding all 7 in a zone gives a permanent income bonus (`Config.ZoneCompletion.IncomeBonus`, suggest +5% each). It's applied on the server in the income tick and is shown in My Plants.
- Richest leaderboard: OrderedDataStore can't hold numbers above 9.2 quintillion, and late money goes far past that. Store `floor(log10(money) × 1e6)` and decode it for display. Other boards are checked the same way.
- Map: zones 7–20 get **simple placeholder ground** in their colours (no props yet), so you can throw through every zone. Part budget check: the server builds the map in a reasonable time and the hub part count doesn't change.
- `Config.Testing`: a Studio-only "max power" switch so Selim can throw to zone 20 straight away.

Playtest: Berry Forest in under a minute? Cactus about 2½? Can you throw through all 20 zones with the test switch? Do old saves keep their plants?

### S18 — Throw and flight, 1000x (matrix rows 3, 4, 18)
Windup aura, Perfect slow-mo, crack and shockwave, streak colours, 15 seed trails, zone gates (lightweight: one arch model per zone, client-built), Zone Rush camera, milestone rings, NEW BEST flag moment, luck counter tiers, tap to fast-forward. Phone check: flight holds a steady frame rate on the phone emulator.
Playtest: does a long throw feel like a ride through the zones?

### S19 — Zone art for 14 zones (matrix row 13)
Build zones 7–20 with `roblox-map` and Blender props (`roblox-3d-model`). Each zone needs its palette, 3–5 prop kinds, its landmark and a skyline element visible from the previous zone. **Budget: ≤ 1,800 parts per new zone.** Scatter and small props are built on the client, only near the camera, and the landmarks are always loaded. Zone discovery cinematic plus the Zone Map board stamp.
Playtest: does every zone look different and bright? Is it smooth on a phone?

### S20 — 98 plants (matrix row 7)
Blender bodies and crowns for every new plant, plus a material language per zone, permanent tier auras, and idle behaviours (blink, look at owner, wave). Render a gallery per zone into `References/Images/S20/` before wiring it in. Check every plant in the Index and in a garden of 36.
Playtest: is every plant cute and readable? Do rare ones look obviously rare from across a garden?

### S21 — Landing and reveal (matrix rows 5, 6, 16, 18)
Tiered impact, the honest rarity-coloured crack, 5 reveal levels with 5 signature effects, a "1 in X" count-up, server beams and announcements, and the Lucky Aura (server: `Config.LuckyAura` with Seconds = 120 and a Luck bonus). The reveal duration grows with tier (server and client share the timing in `GameMath.growthTimes`, which takes the tier). It stays skippable after 1 s.
Playtest: is a Secret pull the best moment in the game? Do commons stay quick?

### S22 — Hub, training and garden (matrix rows 1, 2, 8)
Everything in rows 1, 2 and 8: arrival swoop, living hub, Zone Map board, seed monument, podium statues, 15 trainer models, dummy reactions, crit reps (server-rolled), milestone levels, garden showcase, pedestals and border flowers.
Playtest: does the hub feel alive? Does training feel rewarding every few seconds?

### S23 — Every menu and the HUD (matrix rows 9–12, 17)
Seed Shop with 15 seeds, Index with 20 tabs and completion stamps, zone progress HUD, restyled toasts, offline card, quests up to zone 20. Phone layouts checked at 375 px wide.
Playtest: is there always something to chase? Is every menu easy with one thumb?

### S24 — Weather and mutations (matrix rows 14, 15)
New events (all bright): **Bloom Festival** (petal storm, *Blooming* ×8), **Candy Rain** (sugar sprinkles, *Sugared* ×20), **Aurora Day** (pastel ribbons across a blue sky, *Aurora* ×50), **Golden Hour** (everything goes gold, *Radiant* ×60). New random mutations above Rainbow, in the same never-stack group: **Diamond** ×50 (1 in 10,000) and **Galaxy** ×100 (1 in 50,000). Each mutation gets a permanent plant effect.
Playtest: does a weather event make the whole server throw at once?

## Risks to watch

- **Map size.** 45,000 studs of valley: server-built parts plus streaming could get heavy. Client-side scatter, part budgets and a server build-time check are in S17 and S19. If it's still too heavy, fall back to building the far zones' decor only once the player has discovered them.
- **Number size.** Incomes go up to ~58 quintillion per second: inside `Format`'s suffixes (up to Dc). The Leaderboard fix is in S17.
- **Float precision** at 45K studs is fine for scripted flight (about 0.004 studs). Characters never go there.
- **Scope.** This is about 8 milestones of work. If a milestone runs long, split it, but don't drop matrix rows.
- **Brief update.** Once Selim approves this plan, the zone table, rarity ladder and milestone list in `THROW_SEEDS_BUILD_BRIEF.md` get updated to point here.

## Hand-off prompt for the new chat

> Read `Design/S17-S24 Twenty zones and 1000x cooler plan.md`, `CLAUDE.md`, `Coordination/Shared rules.md` and the top of `Coordination/Current state.md`. Confirm the four decisions at the top with me if I haven't answered them, then build **S17 only**, check it live in Studio, write the milestone note and stop for my playtest.
