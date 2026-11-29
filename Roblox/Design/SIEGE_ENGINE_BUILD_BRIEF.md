> [!warning] Replaced
> The game is now Throw Seeds for Plants. [[THROW_SEEDS_BUILD_BRIEF]] replaces this file (2026-11-14). Kept for history only.

# Siege Engine: Build Brief for Claude Code

## 1. What we're building

A Roblox simulator. Players share one giant slingshot on a sunny ridge. They pull back the stretchy band, tap when the marker on a meter is in the green, and the slingshot flings a wrecking ball across a valley. The ball smashes a castle, and the critter locked inside runs back to the player's pen and earns coins every second.

There are only two ways to get stronger:
- **Crank Power (distance):** trained at crank stations. More Crank Power means the slingshot pulls back farther and the wrecking ball flies farther, into biomes with rarer castles.
- **Wrecking balls (luck):** bought with coins. Better balls are bigger and give more luck, so rarer critters come out of the castles.

The feel to copy is Throw Food For Animals: training on a station, the tap-on-green meter, the camera following the throw, distance deciding the biome, the catch running home to your plot. Crank Power works like Throw Power, and the wrecking ball works like the food. See STYLE_REFERENCE.jpg.

One-line loop: train Crank Power, pull back and tap on green, the wrecking ball smashes a castle, the critter runs home, coins tick up, buy a bigger ball or a better crank station, repeat.

## 2. Art direction (match STYLE_REFERENCE.jpg)

- Classic Roblox voxel stud style. Chunky blocks, visible stud texture on surfaces.
- Ground: bright lime green checkered grass tiles.
- Valley walls: blocky brown dirt cliffs with a bright green grass layer on top, stepped edges.
- Launch pad: orange and yellow checkered tiles where the slingshot stands.
- Slingshot: a huge blocky wooden Y-frame slingshot with a thick stretchy band, taller than the player.
- Wrecking balls: big round blocky balls, each tier with its own look (see section 8).
- Sky: bright blue with a few blocky white clouds. Always daytime.
- Fences: blocky wooden fences around each player's pen.
- Stands and shops: blocky wooden stalls with blue and white striped awnings.
- Critters: blocky voxel animals and creatures, same build style as the frog and owl in the reference. Cute, not scary.
- Castles: blocky voxel castles, each biome with its own look (straw huts, wooden forts, sandstone, ice, lava rock, cloud marble). Bright colors.
- Big floating cash numbers when money comes in, like "$2K" in red with white outline in the reference.
- UI: rounded rectangle panels with a magenta to purple header bar and a red X close button, like "Food Shop" and "Animal Index" in the reference. Chunky outlined text. Vary corner sizes a little so it doesn't look AI-made. No neon glow, no stock icons.

## 3. Map layout (World 1: Green Valley)

- **Compact hub**, sized like the reference video. A walkway runs from the spawn at the back to the valley edge at the front.
- **One shared slingshot:** a single orange checkered launch pad with the giant slingshot, in the middle of the valley edge. Every player uses it. Players standing on the pad can't see each other, and each player only sees their own pull and shots.
- **One shared Sell stall** near the launch pad.
- **Plots:** 6 at most (so 6 players per server), lining both sides of the walkway and facing it. Each plot has a front yard with the player's own crank station (section 8b) and Ball Shop stall (with the next wrecking ball sitting dimmed on a pedestal and its price floating above it), and a fenced pen behind the yard for critters.
- **Valley:** a long straight valley in front of the ridge, as wide as the hub, walled by the blocky cliffs. It's split into 6 distance bands. Each band has a white line across the ground and a floating label with its name, like "Forest" in the reference.
- **Bands (start values, all in config):**

| Band | Name | Starts at (studs from pad) | Castle look |
| --- | --- | --- | --- |
| 1 | Farmland | 80 | Straw huts, hay forts |
| 2 | Forest | 240 | Wooden log forts |
| 3 | Desert | 480 | Sandstone fortresses |
| 4 | Snow | 800 | Ice palaces |
| 5 | Volcano | 1200 | Lava rock strongholds |
| 6 | Cloud | 1700 | Floating marble forts on blocky clouds |

- **Hub extras:** three leaderboards on the back cliff wall (Most Critters, Top Money, Biggest Hit), like the boards in the reference. The spawn point in front of them, at the back of the walkway.

## 4. The launch (the most important system, make it feel great)

- The player stands on the shared launch pad. "TAP TO THROW!" shows under the character and they tap anywhere on the screen to throw (no button, like the reference). They can walk around on the pad while aiming; stepping off the pad lets go of the band.
- When the player steps on the pad, the character grabs the band with the wrecking ball loaded and starts pulling back. The band stretches and creaks.
- A vertical meter appears beside the character, like the reference: red at the bottom, then orange, yellow, green at the top, with a small gold band in the middle of the green.
- A white marker slides up and down the meter. Its speed never changes.
- The player taps once. Where the marker stops sets the shot power:
  - Max range comes from Crank Power (section 8b)
  - Red: 30% of max range
  - Orange: 55%
  - Yellow: 75%
  - Green: 95%
  - Gold (Perfect): 110% range and 2x damage, with a strong screen shake on impact (no slow motion)
- A number next to the meter shows the bonus as the marker moves, like "+9" and "+13" in the reference.
- The first two shots a brand new player takes always land Perfect.
- There's no aiming. The shot always goes straight down the valley.
- **Release animation:** the character lets go, the band snaps forward with a big twang, and the wrecking ball rockets out. The more Crank Power the player has, the farther back they pull the band before release, so stronger players visibly pull harder.
- **Flight camera:** the camera follows the wrecking ball across the valley, like the food flight in the reference. Pressing anywhere after 1 second skips the flight once the player has cleared that band before.
- **Landing:** the server works out the distance and band. If the shot reaches a band, the ball flies straight into that band's castle and smashes it (every shot breaks it, there is no HP). If it falls short of the first band, it slams into the ground, leaves a crater that fades, and pops a small coin bundle.

## 5. Castles

> Changed after the M3 playtest: one castle per band, no HP, every shot breaks it. See 11d.

- Each player has their own castles. Other players' normal castles are invisible to them, so a strong player can't take everything from new players. Only Golden Castles and the Boss Fortress are shared.
- Each band always has 3 castles per player: a Hut, a Keep and a Fortress. A broken castle respawns after 8 seconds.
- Each castle has HP. If the ball's damage is equal to or higher than the HP, the ball smashes straight through and the castle breaks in one hit.
- If damage is too low, the ball bounces off with a red "Too strong!" and a small icon of the wrecking ball needed to break it.
- **Breaking:** use pre-broken castle models. On a hit, swap the whole castle for loose pieces that fly outward and fall, then fade after 2 seconds. Don't use real breakable walls, they lag on phones.
- **HP start values (in config):** a Band 1 Hut is 1 HP, a Keep is 3 and a Fortress is 8. Each band up multiplies HP by about 12.

## 6. Critters

> Changed after the M3 playtest: the critter pops out like the reference, you carry it home and place it by hand (no run home). See 11d.

- When a castle breaks, the server rolls a critter for that band and castle size. Bigger castles and farther bands roll rarer critters.
- The critter bursts out, does a happy jump, then runs back up the valley to the player's pen with a glowing trail. The first time, the camera nudges toward the pen so the player sees where it went.
- A full-screen card shows the critter's name, its income ("$2/s") and a "NEW!" tag if it's a first catch, like the frog card in the reference. Tap to continue.
- **Rarities:** Common, Uncommon, Rare, Epic, Legendary, Mythic. (Cosmic, Celestial and Eternal come in later worlds.)
- **Mutations, rolled on release:** Golden (3x income), Rainbow (8x), Giant (5x and visibly huge in the pen).
- **Launch roster:** about 25 critters across the 6 bands (farm animals in Farmland, deer, fox and owl in Forest, camel and scorpion in Desert, penguin and yeti in Snow, lava salamander and fire golem in Volcano, cloud sheep and sky dragon in Cloud).
- Critters in the pen walk around and show a small "$X/s" tag above them.
- Income is paid every second and keeps running offline, capped at 4 hours.
- Mythic and higher catches post a server-wide message with the player's name.

## 7. Pen and critter panel

- The pen starts with 10 slots. When it's full, the critter waits at the gate and a "Pen full!" sign shows.
- An "Expand Pen" sign on the fence buys +2 slots (price rises each time).
- An "Animals" button (paw icon, right side of the screen) opens My Critters, like "My Animals" in the reference: a list with Pick Up and Sell on each, the slot count "2/10" at the top, and an "Equip Best" button.

## 8. Wrecking balls (luck)

- Bought at the Ball Shop stall on the player's plot, like the Food Shop in the reference: a panel with one card per ball showing its name, rarity, tier, damage and an Equip or price button.
- The next ball the player can't afford yet sits dimmed on a pedestal by the stall with its price floating above it.
- The player can buy any ball they can afford without buying the one before it.
- A "NEW BALL UNLOCKED!" toast appears at the top of the screen when the player can afford the next one, like "NEW FOOD UNLOCKED!" in the reference.
- Each ball is bigger than the last. The size difference has to be obvious in the slingshot and in flight.

**Wrecking balls (start values, in config).** Luck 2 makes each rarity step up twice as likely when the critter comes out:

| # | Ball | Luck | Size | Price | Look and impact |
| --- | --- | --- | --- | --- | --- |
| 1 | Rusty Ball | 1 | 1x | Free | Dull grey, small dust puff |
| 2 | Iron Ball | 1.5 | 1.3x | $60 | Shiny steel, bigger dust puff |
| 3 | Spiked Ball | 2 | 1.7x | $1K | Spikes, ground crack |
| 4 | Fire Ball | 3 | 2.2x | $20K | Burning, fire burst |
| 5 | Frost Ball | 5 | 3x | $350K | Ice crystals, frost shatter |
| 6 | Titan Ball | 8 | 4x | $6M | Gold bands, huge shockwave ring |

More balls (Lava Ball, Galaxy Ball, Moon Ball) come in later updates.

## 8b. Crank training (distance), copy the pull-up bar from Throw Food For Animals

- Each player has one crank station in the front yard of their own plot, on a glowing ring. Only the station they own is there; the others aren't on the map.
- An **UPGRADE** banner hangs over the station showing the next station, its price and XP per rep (like "$50 +2 XP / rep" in the reference). Upgrading swaps the station in place for the next one.
- Walking onto a station you own starts training automatically. The character cranks a big wheel on a loop and every crank is one rep that gives XP. No tapping needed.
- A big red STOP button bottom center ends training. A level bar sits under it ("Level 2  2/5"), like the reference.
- Each level adds Crank Power. A big "LEVEL UP! Crank Power +5" pops at the top of the screen, like "LEVEL UP! Throw Power +5" in the reference.
- **2x boost bubbles:** every 8 to 15 seconds while training, a round "2x" button pops up at a random spot on the screen. Tapping it within 3 seconds doubles XP per rep for the next 10 seconds, with a sparkle burst and a small "2x!" timer by the level bar. Missing it costs nothing, it just fades. Boosts can stack up to 4x if the player taps a new one while one is still running.
- **Crank Power sets range:** max range in studs = 120 + Crank Power x 5 (start values, in config). Crank Power starts at 20. Reaching the last band takes roughly 330 Crank Power.
- Crank Power shows bottom left on the HUD with a crank icon, like the strength number in the reference.
- The crank animation gets faster as Crank Power rises, so players see they're stronger.
- Training stops if the player walks off the station or goes AFK for 15 minutes.

**Crank stations (start values, in config):**

| # | Station | XP per rep | Price |
| --- | --- | --- | --- |
| 1 | Wooden Crank | 1 | Free |
| 2 | Iron Crank | 2 | $50 |
| 3 | Steel Crank | 4 | $2K |
| 4 | Gold Crank | 10 | $60K |
| 5 | Dragon Bone Crank | 25 | $1.5M |

- Each station is bigger and flashier than the last.
- When a player can afford the next station, a "NEW EQUIPMENT!" toast appears with an Upgrade button, like the Steel Bar popup in the reference.

## 9. Onboarding guide (copy the reference)

- Short quest text at the top center of the screen ("Fire your slingshot", "Train your Crank Power", "Buy the Iron Ball"), like "Place your animal" and "Buy a pull-up bar" in the reference.
- Yellow chevron arrows on the ground and a floating yellow marker over the target, like the reference.
- No tutorial pop-ups or text boxes. Each guide step disappears once done.
- Order of the first steps: fire twice (both Perfect), place critters, train until level 3, fire again and reach Forest, buy the Iron Ball, buy the Iron Crank.

## 10. HUD

- Top left: the standard Roblox buttons only.
- Left side: Index (blue book icon) and Shop (red gift box icon), big square buttons stacked, like the reference.
- Right side: Animals (paw icon).
- Bottom left: a crank icon with Crank Power, and a cash stack icon with money, like the strength and cash in the reference.
- Under the character: "TAP TO THROW!" when on the pad (tap anywhere, no button).
- A friend boost line under the money ("+10% per friend") once friends are in the server.

## 11. Milestones (stop after each one and wait for my playtest)

**M1. Map and art kit**
Build Green Valley from section 3 in the art style from section 2. Hub ridge, 8 plots with launch pads, slingshots, pens, Ball Shop stalls, the crank training area, 6 bands with lines and labels, leaderboard walls (empty for now), sky and lighting.
Test: walk the ridge on a phone and confirm it looks like the reference and runs smoothly.

**M2. The launch**
Section 4 in full with the Rusty Ball and a fixed starting Crank Power. Pull back, meter, tap, power zones, Perfect, release snap, flight camera, skip, landing distance, band detection. Ground landings leave a crater and pop a coin bundle.
Test: does pulling back and tapping on green feel as good as Throw Food For Animals?

**M3. Castles and critters**
Sections 5, 6 and 7. Per-player castles in every band, HP vs damage, "Too strong!", breakable castle swap, critter rolls, run-home trail, new critter card, pen, income, offline earnings, My Critters panel.
Test: first 2 minutes. Fire, smash, catch, earn.

**M4. Wrecking balls and crank training**
Sections 8 and 8b. Ball Shop panel, dimmed next ball on its pedestal, the "new ball" toast, balls 1 to 6. Crank stations with auto-training, STOP button, level bar, 2x boost bubbles, the level up popup and the new equipment toast. Crank Power now sets range.
Test: does each new ball feel stronger, not just bigger numbers? Is training fun to sit in for a minute, with the 2x bubbles keeping you watching?

**M5. Guide, Index and leaderboards**
Sections 9 and 10. Top-center quests with ground arrows, the Index (critters grouped by band with silhouettes for missing ones and an "Unlocked: X/25" count, like the reference), and live leaderboards.
Test: a fresh player with zero instructions plays the first 5 minutes.

**M6. Competition**
- Golden Castles: every 4 minutes a shared Golden Castle appears in a random band the player can reach, with a server-wide "GOLDEN CASTLE!" banner. The first player to break it gets a guaranteed Epic or better critter. Everyone who hit it gets coins by damage share.
- Boss Fortress: every 25 minutes a giant shared fortress appears at the far end of the valley. It has a big HP bar, every player's shots chip it, and rewards go by damage share plus a 2% chance at a boss-only critter.
- Server announcements for Mythic+ catches.
Test: does racing for Golden Castles feel exciting with 3 or more players?

**M7. Return loops and rebirth**
- 7-day login streak that pauses instead of resetting, with an OP critter egg on day 7 (odds shown).
- Free daily spin.
- Playtime rewards that get better the longer you stay, ending in a blacked-out OP critter.
- Rebirth: resets coins, wrecking balls, crank stations and Crank Power, keeps critters. Gives a permanent coin and Crank Power multiplier, rebirth gems, and a new rank title. First rebirth around 25 to 35 minutes of play.
Test: one full rebirth run.

**M8. Monetization**
Shop panel like the reference shop: 2x Coins, 2x Crank XP, Bigger Green Zone (never auto-Perfect), Auto-Fire (normal accuracy, doesn't count toward Biggest Hit), Extra Pen Slots, VIP, Royal Critter Egg (the only paid random item, odds shown on the stand and in the shop), Server Luck Boost (boosts the whole server for 15 minutes with a banner naming the buyer), potions, slingshot skins and ball trails, and one free claimable critter.
Hard lines: odds shown on every paid random item, no fake timers or "only X left", no near-miss animations on paid rolls, no "ask your parents" prompts, and paid boosts don't count on the Biggest Hit leaderboard.
Test: buy each item in Studio test mode and confirm it works.

**After M8:** polish pass, then sound effects (I'll ask), then launch.

## 11b. Changes after the M2 playtest (2026-11-13, from the owner)

- No slow motion on Perfect shots. Stronger landing shake instead.
- One shared slingshot and one shared Sell stall instead of one per plot. Players on the launch pad can't see each other.
- Crank station and Ball Shop stay per player, in front of each plot. One crank station per player that upgrades through an UPGRADE banner, instead of a training area with all 5 stations.
- A much smaller map, with zones sized like the reference video. Then smaller again: 6 plots, so 6 players per server, because walking around is slow and boring.
- While aiming you can walk around on the launch pad. Only stepping off the pad lets go of the band.
- Section 3, 4 and 8b above are already updated to match.

## 11c. Decided before M3 (2026-11-13, from the owner; smart aim and the HP question are replaced by 11d)

- **Starter shots:** a brand new player's first two shots (always Perfect) fly straight into their Farmland Hut, so both smash it and catch a critter. (With the numbers above they would land just inside Forest, where the weakest castle is too strong for the Rusty Ball.)
- **Smart aim:** a ball that lands in a band curves into the nearest castle there that it *can* break. It only goes for an unbreakable one ("Too strong!") when nothing in that band is breakable. This replaces "curves into the nearest one" in section 4.
- **Open question for M4:** castle HP rises x12 per band but balls only about x4, so Snow, Volcano and Cloud castles can't be broken by any launch ball. Suggested: x4 per band. Not changed yet.

## 11d. Changes after the M3 playtest (2026-11-13, from the owner)

These replace what sections 3 to 8 said before. Sections 3, 4 and 8 above are already updated.
- **Bigger zones:** each band is twice as long (Farmland 80, Forest 240, Desert 480, Snow 800, Volcano 1200, Cloud 1700). Crank range doubled too (120 + Crank Power x 5), so the same Crank Power still reaches the same band. Castles are bigger.
- **One castle per band, no HP.** Any shot that reaches a band flies straight into that band's castle and breaks it. No "Too strong!", no Hut/Keep/Fortress trio. Section 5's HP rules and the 11c smart aim are gone.
- **The band decides the critter.** The broken castle releases a critter rolled from that band's roster.
- **Wrecking balls give luck, not damage.** A better ball only raises the odds of rarer critters (Luck in the table in section 8). A Perfect shot gives 1.5x luck (instead of the old 2x damage).
- **The critter comes out like Throw Food For Animals:** it pops out where the castle stood, the camera sits low and close and slowly pulls back, its name types in at the bottom with a sparkle burst, income and a "NEW!" tag under it, "tap to continue". Tap: a white flash and you're at your pen holding it.
- **You carry it and place it by hand.** "Place your critter" shows at the top with a yellow marker over your pen. Walk in and press PLACE: it's put down where you stand. You can't fire again until it's placed (or sold in My Critters). This replaces the run home, the glowing trail and waiting at the gate.
- **The power meter looks like the reference:** a tall pill with a dark outline, one smooth fade from red to green split into 8 segments, a wide white pill marker, and the number riding beside it. No gold band on the meter: Perfect is a hidden sweet spot in the middle of the green (still says PERFECT!).
- **No fire button:** "TAP TO THROW!" shows under the character like the reference, and you tap anywhere on the screen to throw.

## 11e. Changes during M5 (2026-11-14, from the owner)

These replace the PLACE button and Equip Best from 11d and section 7.
- **Tap to place:** no PLACE button. Once you walk into your own pen carrying a critter, "TAP TO PLACE!" shows under the character and you tap a spot in the pen to put it there. Taps only work while you're inside your pen.
- **Equip Best** puts your best critters in the pen and swaps out the worst ones if the pen is full. The critter in your hands counts too (it goes in if it's one of the best, otherwise it's picked up, so your hands are free).

## 12. Not in launch (don't build yet)

World 2 and beyond, balls 7 and up, Cosmic and higher rarities, trading, critter fusion, weekly events, and any PvP that targets other players' plots.
