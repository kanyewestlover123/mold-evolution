---
tags: [roblox, siege-engine, milestone]
---
# M2. The launch

Status: **Done** (approved 2026-11-13, moved on to [[M3 Castles and critters]])

Brief: section 4 with the Rusty Ball and a fixed starting Crank Power (20). See [[SIEGE_ENGINE_BUILD_BRIEF|Build brief]]. Builds on [[M1 Map and art kit]].

## What was built

- **Your plot.** Each player who joins gets a free plot. The pen gate sign shows "Name's Plot", and a bobbing yellow "YOUR PAD" marker floats over your launch pad. ([[Plots]], [[Launch client scripts|Hud]])
- **Pull back.** Step on your pad and your character grabs the band, arms forward, and walks it back. The band stretches thinner and trembles (the creak; sound comes later). The Rusty Ball sits in the pouch. Stronger Crank Power pulls farther back (3 to 9 studs, in [[Config]]).
- **The meter.** A big vertical meter right of your character: red, orange, yellow, green, with a gold band in the middle of the green. The white marker slides up and down at a fixed speed. Next to it, "+104" shows how many studs this tap would send the ball, coloured by zone.
- **TAP TO FIRE!** Big button bottom right (Space also works on a keyboard). One tap per shot, no spamming.
- **Power zones.** Red 30%, Orange 55%, Yellow 75%, Green 95%, Gold (Perfect) 110% and 2x damage. A word pops up: WEAK, OKAY, GOOD, GREAT!, PERFECT!
- **First two shots are always Perfect.** The marker snaps to the gold band.
- **Release.** The band snaps forward, overshoots and wobbles. Your character lunges forward. The ball rides the pouch out of the fork.
- **Flight camera.** The camera follows the ball down the valley. Perfect shots shake the screen hard on impact. (Slow motion was removed after the first playtest.)
- **Skip.** "Tap anywhere to skip" shows after 1 second, but only if you've landed in that band before.
- **Landing.** The server works out distance and band. A banner shows the band ("FARMLAND", "112 studs"). The ball leaves a blocky crater that fades after 4 seconds, kicks up dust and dirt clods, pops gold coins, and shows a big red "+$2" with a white outline. Money shows bottom left.
- **Loop.** After the landing the camera swings back, and if you're still on the pad you grab the band again for the next shot.
- **Walk off.** Push the joystick (or WASD) for a moment while aiming to let go and walk away. You won't grab again until you step off and back on.
- Everyone sees everyone's band pulls, flying balls and craters.

## Server decides everything

The phone only says "I'm on my pad" and "I tapped". The server works out where the marker was at the tap, the zone, distance, band and coins. To keep it fair on laggy phones, it trusts the phone's tap time only if it's within 0.15 s of what it expects from that player's ping. See [[LaunchServer]].

## At the starting Crank Power (20)

| Zone | Distance | Lands in |
| --- | --- | --- |
| Red | 33 studs | Short (before Farmland) |
| Orange | 61 | Farmland |
| Yellow | 83 | Farmland |
| Green | 105 | Farmland |
| Perfect | 121 | Forest (just) |

So with the starting Crank Power only a Perfect reaches Forest. To test farther bands, raise `Config.Crank.StartPower` (for example 330 reaches Cloud).

## Things to know

- **Money and shot count reset when you leave.** Saving comes in M3 with income. That also means "first two shots Perfect" happens every time you join, for now.
- **Coin bundle amounts are placeholders** (`Config.Launch.GroundCoins`: $1 short, then $2, $4, $8, $16, $32, $64 by band). M3 sets the real economy.
- **My reading of "+9 / +13" next to the meter:** it shows the distance in studs that the current marker spot would give. If you'd prefer something else there, tell me.
- **Small extras not in the brief:** the "YOUR PAD" marker, the zone words, the band banner on landing, and a money counter (the full HUD is M5). All easy to remove.
- **The character's arms are posed, not animated.** Real pull and release animations need animation files uploaded to Roblox. Worth doing in the polish pass.

## What to test

First, because the project gained a new folder of phone scripts:
1. Close Roblox Studio and the black Rojo window.
2. Double-click **Start Siege Engine.bat** again, then in Studio click **Plugins > Rojo > Connect**.

Then press **Play** and:
1. Walk to the pad with the "YOUR PAD" marker. Does your character grab the band and pull back, with the meter and the TAP TO FIRE! button showing up?
2. Fire twice. Both should say PERFECT!, go slow-motion at the end, and shake the screen.
3. Fire a few more. Try to stop on each colour. Does the result match where the marker stopped?
4. Watch the flight: does the camera follow nicely, and do you see the crater, dust, coins and "+$" pop?
5. Fire again into a band you've hit before. After 1 second, tap anywhere. Does it skip?
6. While the meter is running, push the joystick. Do you let go and walk off?
7. Phone check: Test tab, pick a phone in the device dropdown next to Play. Is the button easy to hit with a thumb, and does it stay smooth?
8. Two players: Test tab, **Clients and Servers**, 2 players, Start. Can each player see the other's band and ball?
9. **The big question from the brief:** does pulling back and tapping on green feel as good as Throw Food For Animals?

Things you can tune in [[Config]] without code: `Config.Launch.MeterCycleSeconds` (meter speed), the zone sizes (`From`/`To`), the gold band size (`Perfect`), flight times, camera distances, shake strength, crater time.

## Playtest 1 results (2026-11-13)

What you said:
- Drop the slow motion. It doesn't feel as good as Throw Food For Animals: their sound, stronger shake and better animation sell it.
- One shared catapult for everyone (players can't see each other while using it), so the map can be much smaller. Same for the Sell stall.
- Training and buying stay per player, in front of each plot.
- Zones should be as big as in the reference video.
- Training upgrades through an UPGRADE banner. Not all stations need to be on the map.

## Rework after playtest 1

- **Slow motion removed.** Every flight moves at an even pace. Landing shake is stronger: `ShakePerfect` 1.6 to 2.8, `ShakeNormal` 0.4 to 0.9, and it lasts 0.6 s instead of 0.45 ([[Config]]).
- **One shared slingshot** on one launch pad, in the middle of the valley edge. Anyone can step on it. Other players on the pad are hidden on your screen (body and name tag), you only see your own band pull, and you only see your own balls, craters and cash pops. Players walk through each other, so nobody gets pushed off the pad.
- **One shared Sell stall** (red awning) beside the launch pad.
- **New compact layout.** A walkway runs from the spawn at the back to the launch pad. The 8 plots line both sides of it, facing it. The hub went from 640 x 140 studs to 160 x 280, the valley is 160 wide instead of 640, and the map has about 1,650 parts instead of 2,450. See [[MapBuilder]].
- **Each plot's front yard:** the owner's own crank station (starts as the Wooden Crank) on its ring, a red **UPGRADE** banner over it ("Iron Crank $50, +2 XP / rep"), and the Ball Shop with the dimmed next ball on its pedestal. Behind the yard, the pen (40 x 40).
- The old training area with all 5 stations is gone. The banner doesn't do anything yet: upgrading and training are M4.
- The "YOUR PAD" marker is now a "LAUNCH" marker over the shared pad.
- The brief is updated to match (sections 3, 4 and 8b, plus a new 11b).

Not changed:
- **Band distances** (40, 120, 240, 400, 600, 850 studs) stay as the brief has them, because Crank Power and range are built around them. I read "zones as big as the reference" as the hub areas (plots, yards, stalls, launch spot) and made those match the video. If you meant the valley bands should be shorter or longer, tell me roughly how far apart they should feel and I'll change `Config.Bands`.
- **Animation.** The character's arms are still posed, not animated. Proper pull and release animations need animation files uploaded to Roblox; that fits the polish pass (or sooner if you want).
- **Sound** comes last, as the rules say.

## Playtest 2 results (2026-11-13)

Works. Two more changes asked for before M3:
- Pushing the joystick shouldn't end the throw. Only walking off the pad should.
- Smaller map again: 6 plots at most (6 players), because walking around is slow and boring.

## Rework after playtest 2

- **Walk while aiming.** Pushing the joystick no longer lets go. You walk around the pad with the meter still running, and when you stop you're held facing the valley again. Step off the pad and you let go. If you tap while walking, your feet plant and it fires. The hint under the meter now says "Step off the pad to let go". (`CancelMoveSeconds` was removed from [[Config]].)
- **6 plots.** 3 each side of a narrower walkway (30 studs). Plots are 44 x 54 with a 34 x 34 pen. The hub went from 160 x 280 studs to 138 x 200, and about 1,400 parts. From the farthest plot to the launch pad is now about 9 seconds of walking; from the nearest, about 3.
- **You need to set the server size to 6** once the game is published (Roblox doesn't let a script do it). Steps are in [[Setup and tools]] under "Server size".

## What to test (playtest 3)

1. Press **Play**. Walk down the walkway: 3 plots each side. Does it feel short enough now?
2. Step on the launch pad. While the meter runs, walk around on the pad. You should keep aiming, and stand still facing the valley again when you stop.
3. Tap TAP TO FIRE! while walking. It should fire normally.
4. Walk off the pad edge while aiming. The meter and button should disappear.
5. Two players on the pad at once still can't see each other.

## Earlier test list (playtest 2)

Rojo picks up the changes by itself. If Studio was closed, double-click **Start Siege Engine.bat** and click **Plugins > Rojo > Connect**. Then press **Play**:
1. You spawn at the back of the walkway, facing the valley. Walk down it. Do the plots on both sides look the right size compared to the reference?
2. Find your plot (the gate sign says "YourName's Plot"). In its front yard: the Wooden Crank on its ring, the red UPGRADE banner over it, the Ball Shop and the dimmed Iron Ball.
3. Walk to the launch pad at the end (yellow "LAUNCH" marker). Fire a few shots. No slow motion now; does the bigger shake feel better?
4. Find the Sell stall beside the launch pad.
5. Two players: **Test** tab, **Clients and Servers**, 2 players, **Start**. Put both on the launch pad at once. Each window should show only its own player and its own band pull. Step one off: it should reappear for the other.
6. Phone check on the Test tab device list: still smooth?

## Playtest 3 results

Approved: you said "start m3" on 2026-11-13. No changes were asked for.
