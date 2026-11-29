---
tags: [roblox, siege-engine, milestone]
---
# M3. Castles and critters

Status: **Done.** Passed after playtest 2 and its two fixes (2026-11-13)

Brief: sections 5, 6 and 7. See [[SIEGE_ENGINE_BUILD_BRIEF|Build brief]]. Builds on [[M2 The launch]].

## What was built

- **Your own castles** in every band: a Hut, a Keep and a Fortress, 18 in all, in each band's look (straw huts, log forts, sandstone, ice, lava rock, marble on clouds). Only you see yours. ([[Castles]])
- **HP vs damage.** Band 1: Hut 1, Keep 3, Fortress 8, then x12 per band. Enough damage and the ball smashes through; too little and it bounces off with a red "Too strong!" and an icon of the ball you need.
- **Curving shots.** If you have a castle standing in the band you land in, the ball curves into it. With **smart aim** it picks the nearest one it can break.
- **Breaking.** The castle bursts into its blocks, which fly out, land and fade after 2 seconds. It pops back up after 8 seconds.
- **Critters.** 25 critters across the 6 bands, 6 rarities, and 3 mutations (Golden 3x, Giant 5x and huge, Rainbow 8x). Bigger castles roll rarer critters. ([[Critters]])
- **Run home.** The critter jumps for joy, then runs up the valley, onto the ridge, down the walkway and into your pen with a glowing trail. Your first catch: the camera looks at your pen.
- **Critter card.** Full screen: rarity, the critter spinning, name, "$2/s", "NEW!" on a first catch. Tap to continue.
- **Pen.** 10 slots. Full pen: the critter waits at the gate under a "Pen full!" sign. The yellow **Expand Pen** sign on the fence buys +2 slots ($150, then rising). Critters wander and hop with a "$X/s" tag.
- **Income** every second, shown above your money ("+$5/s"). **Offline earnings** up to 4 hours with a "Welcome back!" card.
- **My Critters panel** from the orange **Animals** button (right side) or the Sell stall: "Pen 3/10", Equip Best, and Pick Up / Place / Sell on each critter.
- **Saving** of money, critters, pen and progress. ([[PlayerData]])
- **Mythic catches** post a banner for the whole server.

Checked outside Studio with Lune: all scripts compile, 89 checks pass (castle HP, castles inside their bands, 20,000 test rolls, mutation rates, prices, the run home, the curving shot), and every castle and critter builds.

## Decided with you before building

The brief's numbers made the first two shots (always Perfect, 121 studs) land just inside Forest, where the weakest castle has 12 HP, against 2 damage. You picked **starter shots + smart aim**: the first two shots fly straight at your Farmland Hut, and after that the ball goes for the nearest castle it can break. To go back to the brief as written, set `Config.Castles.SmartAim = false`. Written into the brief as section 11c.

## Things to know

- **Only Farmland Huts can be broken right now.** The Rusty Ball does 1 damage (2 on a Perfect), and buying balls is M4. So in this playtest you'll catch Chicks, Piglets, sometimes a Cow or a Goat, and see "Too strong!" on everything else. To try other castles and critters, temporarily raise the Rusty Ball's `Damage` in `Config.WreckingBalls` (for example 100) and `Config.Crank.StartPower` (330 reaches Cloud). Put them back after.
- **Saving needs one setting in Studio** (see [[Setup and tools]], "Turn on saving"). Without it, everything resets each time you stop, and the Output shows one orange "Saving is off" line. That's expected.
- **The Sell stall** wasn't described in the brief beyond "one shared Sell stall". I made it open My Critters, where each critter has a Sell button. Tell me if you meant something else.
- **Small extras not in the brief:** the HP tag over each castle, the income line above the money, two taps to sell, and the 60-critter limit.
- **Critter incomes and the Expand Pen prices are first guesses.** M4 (buying balls) is when the economy can really be tuned.

## A problem for later (not blocking this playtest)

HP goes up x12 per band, but balls only go up about x4 (1, 3, 10, 40, 150, 600). Even the Titan Ball on a Perfect (1,200 damage) can't break a Snow Hut (1,728 HP), so Snow, Volcano and Cloud castles can't be broken at launch. Suggested fix: **x4 per band** instead of x12. Then a Perfect with each new ball breaks the next band's Hut (Iron breaks Forest Huts, Spiked Desert, Fire Snow, Frost Volcano, Titan Cloud). It's one number (`Config.Castles.HpPerBand`). I haven't changed it; tell me if you want it.

## What to test

First, because there are new scripts: Rojo should pick them up on its own. If Studio was closed, double-click **Start Siege Engine.bat** and click **Plugins > Rojo > Connect**.

The brief's test is "first 2 minutes: fire, smash, catch, earn". Press **Play** and:
1. Walk to the launch pad and fire. The first two shots should both say PERFECT! and fly straight into your Farmland Hut (left side of the valley, straw roof). Does the smash feel good?
2. Watch the critter jump and run home with its trail. Does the card show up with "NEW!"? Tap it. After the first one, the camera should show your pen.
3. Walk to your pen. Is the critter wandering with a "$X/s" tag? Is the money ticking up, with "+$1/s" above it?
4. Keep firing. While your Hut is broken (8 seconds) you should hit the Keep or Fortress and see "Too strong!" with "Need Iron Ball".
5. Tap the orange **Animals** button. Try Pick Up, Place, Sell (two taps) and Equip Best. Does "Pen 3/10" update?
6. Fill the pen to 10. The next catch should wait at your gate with "Pen full!" over it. Buy **Expand Pen** at the yellow sign on your fence and watch it walk in.
7. Walk to the red Sell stall by the launch pad and press the button. My Critters should open.
8. Phone check (Test tab, pick a phone): are the Animals button, the card and the panel buttons easy to hit with a thumb? Still smooth?
9. Two players (Test tab, **Clients and Servers**, 2 players): each sees only their own castles, but both can see each other's pens.
10. Optional, after turning on saving: stop, wait a minute, play again. "Welcome back!" with your offline earnings?

## Playtest 1 results (2026-11-13)

**Passed**, with changes asked for:
1. The zones need to be bigger.
2. No HP: the slingshot should break straight into a castle in each zone.
3. The zone whose castle breaks gives the critter. It goes into your hands and you place it on your plot by hand.
4. Buying new balls should only raise the luck when the critter comes out.
5. The critter coming out must look like the reference video.
6. The power bar must look like the one in the video.

Written into the brief as section 11d.

## What changed after playtest 1

- **Zones twice as long** (Farmland 80, Forest 240, Desert 480, Snow 800, Volcano 1200, Cloud 1700). Crank range doubled too (120 + Crank Power x 5), so you still reach the same zones with the same Crank Power. Flights take about as long as before. Castles are 2 to 2.4 times bigger.
- **One castle per zone, no HP.** Every shot that reaches a zone flies straight into its castle and smashes it. Short shots still pop coins. ([[Castles]])
- **Balls give Luck instead of damage:** Rusty 1, Iron 1.5, Spiked 2, Fire 3, Frost 5, Titan 8. Luck makes rarer critters in that zone more likely. ([[Critters]] has the odds table.)
- **The critter reveal copies the video** (watched frame by frame from 0:21 to 0:31): it pops out where the castle stood, the camera sits low and close and slowly pulls back, its name types in at the bottom with sparkles, then its income, "NEW!" and "tap to continue". Rarity and "1 in X" sit at the top, like the critter card reference.
- **Carry and place:** tap, white flash, you're at your pen gate carrying it. "Place your critter" at the top, a yellow marker over your pen, and a big green **PLACE** button once you're inside. You can't fire again until it's placed.
- **Power bar like the video:** tall pill, thick dark outline, one smooth red-to-green fade split into 8 segments, a wide white pill marker, the number riding beside the marker in white.

Checked outside Studio with Lune: all scripts compile, every check passes, and every castle and critter builds.

## Things to know (playtest 2)

- **A Perfect at the start reaches Forest** (242 studs, Forest starts at 240), so it gives Forest critters. Your first two shots still go to Farmland on purpose.
- **Old test saves:** critters that were "waiting at the gate" are now in My Critters as "Picked up".
- To try rare critters: raise the Rusty Ball's `Luck` in `Config.WreckingBalls` (for example 8) and `Config.Crank.StartPower` (330 reaches Cloud). Put them back after.

## What to test (playtest 2)

Rojo picks up the changes by itself. There's one new script (Pose), so if anything looks old, close the Rojo window and double-click **Start Siege Engine.bat** again, then **Plugins > Rojo > Connect**.

1. Walk to the launch pad. Does the power bar look like the video?
2. Fire. The first two shots go PERFECT! into the big Farmland straw hut. Does it smash every time?
3. Watch the critter pop out. Does the camera start close and pull back? Does the name type in with sparkles, then "$1/s", "NEW!" and "tap to continue"? Does it feel like the video?
4. Tap. White flash, and you're at your pen gate holding the critter? "Place your critter" at the top, yellow marker over the pen?
5. Walk back to the launch pad while carrying it. You should get "Place your critter first!" and no aiming.
6. Walk into your pen. The green PLACE button shows up? Press it: the critter hops down where you stand, "+$X/s" floats up, and money starts ticking.
7. Fire with different meter spots. Red should fall short (coins), Orange/Yellow/Green reach Farmland. Are the zones big enough now?
8. Fill the pen to 10, catch one more, try PLACE: "Pen full!". Open Animals: it shows "In your hands" with only Sell. Pick one up from the pen, then PLACE works.
9. Phone check (Test tab, pick a phone): PLACE button easy to hit? Bar readable? Still smooth?
10. Two players (Test tab, **Clients and Servers**, 2 players): do you see the other player carrying their critter?

### Decided after playtest 1 (2026-11-13)

- **Perfect gives 1.5x luck** (`Config.Launch.Perfect.LuckMultiplier`).
- **No gold band** on the meter, like the video. The Perfect spot is still there, hidden in the middle of the green, and still pops PERFECT!. To show it again: `Config.Launch.Meter.PerfectTransparency` = 0.
- **No TAP TO FIRE! button.** "TAP TO THROW!" shows under your character and you tap anywhere on the screen to throw, like the video. Taps on buttons or the joystick don't throw. Text and position: `Config.Launch.TapText`, `TapTextX`, `TapTextY`.

Extra tests for this:
- On the pad, tap anywhere on the screen (not a button): it throws. Moving with the joystick while aiming should **not** throw.
- Hit the sweet spot near the top of the green: PERFECT! still shows, with no gold band visible.

## Playtest 2 results (2026-11-13)

- **Bug: kept saying "Place your critter first!"** Likely cause: after the critter card, the teleport to your pen happened while the slingshot's hold (which keeps you on the pad) was still switched on, so it pulled you straight back to the pad, still carrying the critter. **Fixed:** the hold is now removed before the teleport, and the teleport repeats for a moment if anything pulls you away. The pad message now says "Place your critter in your pen first!".
- Retest: fire, tap the card. You should land at your pen gate (not back on the pad), with "Place your critter" at the top. Walk in, press PLACE, then go back to the pad and fire again.
- **Still said "Place your critter in your pen first!" after placing.** Real cause: the game writes "carrying nothing" as an empty word, and the launch pad checks (on the server and on the phone) counted an empty word as "carrying". So once your save loaded, the pad always thought your hands were full. **Fixed** in `LaunchServer.lua` and `LaunchClient.client.lua`: only a real critter name counts as carrying. All checks pass in Lune.
- Retest: walk onto the pad with empty hands. It should let you aim. Fire, tap the card, place the critter, then go back to the pad and fire again.

## Result

**Passed** (2026-11-13). Moving on to [[M4 Wrecking balls and crank training]].
