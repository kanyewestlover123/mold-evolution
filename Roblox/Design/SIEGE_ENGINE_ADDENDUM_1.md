> [!warning] Replaced
> The game is now Throw Seeds for Plants. [[THROW_SEEDS_BUILD_BRIEF]] replaces this file (2026-11-14). Kept for history only.

# Siege Engine: Addendum 1 (throw rework)

M1 to M4 are built. Playtesting showed the throw feels stale next to Throw Food For Animals. Training only matters when it pushes you into the next zone, the ball curves into the nearest castle so landing farther changes nothing, and "Too strong!" is all or nothing.

This addendum reworks the throw so every stud of distance counts, like the food throw in Throw Food For Animals. Do it before M5. Where this file and SIEGE_ENGINE_BUILD_BRIEF.md disagree, this file wins.

**Keep everything that already works:** the map style, slingshot, pull-back and meter, Perfect, flight camera, crank stations and auto-training with 2x bubbles, wrecking ball models, castle models and their break swap, critters, pen, income, My Critters panel, Ball Shop. Change only what's listed below. Don't rebuild from scratch.

Build it in 5 stages. Stop after each stage, list what to test, and wait for my playtest.

## The target feel (from my Throw Food For Animals video)

- While the food flies, a big "LUCK" number at the top of the screen climbs live (1.00X, then 1.93X, then 2.07X) as it passes more ground. The zone name shows under it ("Forest").
- The food lands, bounces, rolls to a stop, and the animal appears right where it stopped.
- Zones are long, so players creep toward the next zone line over many throws and can guess when they'll cross it.
- A Perfect adds bonus power on the spot ("+19 POWER").

## Stage A1: Long valley and long zones

- Stretch the valley so each zone takes many throws to cross. Keep the same 6 zones, same order and looks.
- Starting zone lengths (in config):

| Zone | Name | Starts at (studs) |
| --- | --- | --- |
| 1 | Farmland | 0 |
| 2 | Forest | 400 |
| 3 | Desert | 1,000 |
| 4 | Snow | 1,800 |
| 5 | Volcano | 2,800 |
| 6 | Cloud | 4,000 (ends at 5,500) |

- Each zone line is a white line across the ground with a floating zone name, like the reference.
- Distance markers every 100 studs on the valley walls (small blocky signs: "100", "200"...) so players can read how far they threw.
- Use Roblox streaming so the long valley stays smooth on phones.
- Retune crank training so the pacing hits these targets with normal play (training plus throwing): cross into Forest at about 4 to 6 minutes, Desert at about 15 minutes, Snow around the first rebirth. Put every number that drives this in config.

Test: walk and fly the camera down the whole valley on a phone. Does it feel long and stay smooth?

## Stage A2: Free flight and live counters

- **Remove the curve into the nearest castle.** The server works out exactly where the ball lands: max range (from Crank Power) x the meter zone %. The ball goes exactly there.
- After landing, the ball bounces twice and rolls to a stop. Bigger balls roll a little farther (in config). The server decides the final stop point. The client only animates it.
- **Live LUCK counter:** a big "1.00X LUCK" number at the top center during flight, climbing as the ball passes ground, like the reference. Luck starts at 1.00X at the start of each zone and climbs to 3.00X at the end of that zone (in config). The current zone name shows under it.
- **Live distance counter:** under the luck number, "312 studs", counting up during flight.
- **Crossing a zone line mid-flight:** the zone name flashes big ("FOREST!") and the luck counter drops to 1.00X with a new, rarer pool showing a different color.
- **Best throw flag:** a tall blocky flag with the player's name planted where their best throw ever stopped. Only the owner sees it. When a throw passes it, "NEW BEST!" pops and the flag moves.
- **Next zone readout:** when the player is within 150 studs of the next zone, a small HUD line shows "Desert in 38 studs".
- **Perfect bonus:** a Perfect shows "+X POWER" next to the meter and adds that power to this throw only, like "+19 POWER" in the reference. Keep the 2x damage on Perfect too.

Test: train a level, throw, train a level, throw. Can you see the ball land a little farther each time, and does the luck counter make every extra stud feel worth it?

## Stage A3: Castle field and smashing

- **Remove the old fixed castles (3 per band) and "Too strong!".** Remove castle HP as a gate.
- **Fill the valley with castle pieces:** small huts, towers, walls, gates and full castles scattered along each player's lane, using the existing castle models and their zone looks. Denser and bigger farther out.
- Each player still sees only their own castle field. Build pieces only near the ball's path, a little ahead of it, and clear them after the throw, so phones stay smooth.
- **Smashing:** anything the ball touches on its bounces and roll gets smashed with the existing break swap, pops coins, and adds to a combo counter in the middle of the screen ("x14 SMASHED!") that grows with each hit. Coins per smash scale with the zone.
- Every smash slows the ball a little. Bigger, stronger balls lose less speed per smash, so they plow through more before stopping. Smashing never stops the throw early by itself, so the ball always lands at its full distance first.
- **The critter:** wherever the ball finally stops, the last castle piece it hits (or a small rubble pile if it stopped on open ground) cracks open and the critter jumps out, then runs home like now. Keep the new critter card.
- Rubble fades after 2 seconds.

Test: does every throw feel powerful, with a big smash combo, even when you don't reach a new zone?

## Stage A4: Rarity, luck and wrecking balls

- **Critter roll** = the zone's critter pool, weighted by luck at the stop point (1.00X to 3.00X across the zone), times the ball's luck bonus. Mutation chances also scale with luck.
- **Wrecking balls now work like food tiers in Throw Food For Animals.** Each ball has a Luck bonus (rarer critters) and Smash Power (how much speed it keeps per smash). Size stays as it is now.

| # | Ball | Luck bonus | Smash Power | Price |
| --- | --- | --- | --- | --- |
| 1 | Rusty Ball | 1.0x | 1 | Free |
| 2 | Iron Ball | 1.2x | 2 | $60 |
| 3 | Spiked Ball | 1.5x | 4 | $1K |
| 4 | Fire Ball | 2.0x | 8 | $20K |
| 5 | Frost Ball | 2.75x | 16 | $350K |
| 6 | Titan Ball | 4.0x | 32 | $6M |

- Update the Ball Shop cards to show Luck and Smash Power instead of Damage.
- The luck counter during flight shows the ball's bonus already included, so better balls visibly start higher.

Test: buy the Iron Ball. Can you feel rarer critters and longer smash runs within a few throws?

## Stage A5: Make training feel like strength

- The level up popup adds the range gained: "LEVEL UP! Crank Power +5  (+12 studs)".
- HUD bottom left shows Crank Power and max range in studs side by side.
- While training, a small line above the level bar shows "Next level: +12 studs".
- The pull-back animation keeps stretching farther as Crank Power rises (already in the brief), so the throw itself looks stronger.

Test: does training now feel like it's making each throw better, not just unlocking the next zone?

## Changes to M5 to M8 after this addendum

- **M5 guide:** first steps become: throw twice (both Perfect), place critters, train until level 3, throw again and beat your best flag, buy the Iron Ball, buy the Iron Crank.
- **M5 leaderboards:** replace "Biggest Hit" with "Longest Throw".
- **M6 Golden Castles:** a shared Golden Castle spawns at a random spot within reach of the players in the server (each player sees it at a distance they can reach). The first ball to smash it wins the guaranteed Epic or better critter. Everyone who reached it gets coins.
- **M6 Boss Fortress:** it drops from the sky close to the ridge so every player can hit it. Each hit deals damage based on ball Smash Power and the throw's combo. Rewards stay by damage share.
- **M8:** "Bigger Green Zone" and "Auto-Fire" stay off the Longest Throw leaderboard. Paid boosts never count toward it.
