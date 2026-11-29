---
tags: [roblox, throw-seeds, milestone]
---
# S1. Strip and reskin

Status: **Fixes from playtest 4 built (throw rebuilt, valley is a stepped canyon, hub opened up, 4 plots), waiting for playtest** (2026-11-14)

First Throw Seeds milestone. Plan: [[THROW_SEEDS_BUILD_BRIEF|Build brief]]. Builds on [[A1 Long valley and long zones]]. Code notes: [[LaunchServer]], [[Launch client scripts]], [[MapBuilder]], [[Config]], [[Balls and training]] (seeds now), [[Setup and tools]].

## What was built

**Removed** (the files are kept in `Projects/Siege Engine/archive/S1 removed 2026-11-14/`, in case you want anything back)
- Castles: CastleServer, CastleClient, CastleModels, and the castle settings in Config.
- The slingshot, its stretchy band and pouch, and the pull-back.
- Wrecking balls: BallModels and `Config.WreckingBalls`.
- Ground coins and the "Short" crater (every throw lands in a zone now).

**The hand throw**
- Step on the orange and yellow pad. Your character walks to the throw spot, faces down the valley and raises the seed up behind their head.
- The meter is the same as before (same zones, same hidden Perfect spot, same tap anywhere). The number beside the marker is how far that spot would throw.
- Tap: your arm swings over and the seed leaves your hand. Only you see your own arm and seed, like before.
- PERFECT shows **"PERFECT! +24 POWER"** (the studs it adds over a Green throw) with a small screen shake.
- The pad now has a white throw line and two seed sacks. The floating marker says **THROW**.

**Free flight** (this was Addendum 1 stage A2, which was never built, so I built the parts S1 needs)
- No more curving into a castle. The server works out the landing spot: max range x the meter zone's power. The seed flies exactly there.
- Long throws speed up so no flight lasts longer than **7 seconds** (`Config.Launch.MaxFlightSeconds`). Before, a throw to the far end took about 16 seconds.
- The camera chases the seed like before.

**Live counters** (top center during a throw)
- Distance, big: **"1,284 studs"**, counting up.
- **LUCK** under it: 1.00X at each zone line, climbing to 3.00X at the end of that zone. For now it's only shown. S3 makes it count in the roll, as the brief says.
- The zone name under that, in the zone's colour.
- Crossing a zone line mid-flight: the zone name flashes big in the middle ("BERRY FOREST!") and LUCK drops back to 1.00X with a pop.
- Passing your best throw pops **"NEW BEST!"**.
- After landing: the zone and distance banner, and **"Next zone in 248 studs"** for a few seconds.

**Best flag**
- A yellow flag reading "Best: 2,140" stands 10 studs to the side of the seed's path at your longest throw. Only you see it. It moves when you beat it. Your best throw is saved.

**Seeds** (replace the wrecking balls)
- The brief's 5 example tiers, blocky voxel seeds:

| Seed | Luck | Price | Look |
| --- | --- | --- | --- |
| Basic Seed | 1x | Free | brown with light stripes |
| Sprouty Seed | 1.5x | $60 | green with a leaf sprout |
| Golden Seed | 2x | $1K | shiny gold, sparkles |
| Crystal Seed | 3x | $20K | ice blue, crystal points |
| Cosmic Seed | 5x | $350K | purple, star dots, pink ring |

- The Ball Shop stall, panel, pedestal and toast now say **Seed Shop**, "NEW SEED UNLOCKED!", "ALL SEEDS!". It works the same as the old Ball Shop. S5 builds the real Seed Shop, the stands at the throw spot and the odds.

**The six zones, repainted** (same distances as Addendum 1)

| Zone | Starts at | Ground and walls | Props |
| --- | --- | --- | --- |
| Sunflower Fields | 0 | green grass | sunflower clumps, fences, flower beds |
| Berry Forest | 400 | deeper green | tall blocky trees with berries, berry bushes |
| Cactus Desert | 1,000 | orange sand, orange walls | cacti, layered mesas |
| Tropic Jungle | 1,800 | bright jungle green | palm trees, jungle trees with vines, waterfalls off the walls |
| Frost Peaks | 2,800 | snow, ice-blue walls with snow on top | snowy pines, ice spikes |
| Lava Gardens | 4,000 | warm grey-purple rock | lava rocks, lava pools, 5 bright lava rivers across the ground |

- The valley walls take each zone's colours, and what grows on top of them changes too (trees, cacti, palms, pines, lava rocks).
- Each zone's floating name is in its own colour. Sky Garden (5,500+) unlocks later, so it isn't in the valley yet.

Checked outside Studio with Lune: every script compiles, all checks pass (zones and starts, LUCK 1.00X to 3.00X per zone, the 7 second flight cap, the 5 seeds, the distance counter's commas, the pacing targets are unchanged), and the map builds (5,273 parts, all 14 prop types, all 5 seed models). **I haven't seen it running in Studio, so the look and feel are untested.**

## What broke, and what I did about it

- **Critters came out of castles.** With castles gone, nothing would give you a critter. So for now the old critter (rolled from the zone you land in, with your seed's luck) pops out where the seed lands, and the old reveal, carry and pen all still work. S2 replaces this with the plant growth reveal, S3 with real plants.
- **The Titan Ball ($6M) has no seed.** The brief lists 5 seed tiers and there were 6 balls. If an old save had the Titan Ball equipped, it goes back to the Basic Seed.
- **Old saves:** seeds use the same save slots as the balls did (ball 2 owned = Sprouty Seed owned, and so on).

## My calls (tell me if you want them different)

- The bounce and roll after landing are left for S2 (the brief puts them there). In S1 the seed lands with a dirt puff and a small dirt patch.
- I built the best flag and the "Next zone" line now, since the brief lists them as things to keep and they didn't exist yet.
- The crank station is unchanged (S6 reworks it). The HUD still shows the crank icon.
- The 7 second flight cap is new. Change `Config.Launch.MaxFlightSeconds` to tune it.
- The leaderboards are untouched (still empty; S8).

## What to test

**First, 2 Studio steps** (I removed 4 scripts, and Rojo doesn't delete them from a saved place by itself):
1. Make sure the black Rojo window is running (**Start Siege Engine.bat**), then in Studio: **Plugins > Rojo > Connect**.
2. In the **Explorer**, look for these and delete any you find (click it, press Delete):
   - **ServerScriptService > CastleServer**
   - **StarterPlayer > StarterPlayerScripts > CastleClient**
   - **ReplicatedStorage > CastleModels**
   - **ReplicatedStorage > BallModels**
3. **File > Save to File**.

**To throw down the whole valley without training:** open **ReplicatedStorage > Config**, find `StudioThrowPower = 0` (in the Testing section near the bottom) and change it to `1400`. A Green throw then goes about 5,400 studs. It only works in Studio. Put it back to `0` when you're done.

The brief's test: **can I throw a seed down the whole valley and see the zones change?**

Press **Play** and:
1. Walk onto the pad. Does your character hold the seed up behind their head? Does the meter show?
2. Tap. Does the arm swing and the seed fly? Your first 2 throws are always PERFECT: do you see "PERFECT! +X POWER" and a small shake?
3. During the flight: is the distance counting up at the top, LUCK climbing under it, and the zone name under that? Readable on a phone?
4. After landing: the banner, "Next zone in X studs", and the critter popping out where the seed landed. Place it in your pen as before.
5. Throw again further: does the yellow "Best" flag stand at your last best, and does "NEW BEST!" pop when you pass it?
6. With `StudioThrowPower = 1400`: throw several times. Watch each zone go by: the zone flash ("BERRY FOREST!") at each line, LUCK dropping back to 1.00X, and the ground, walls and props changing. Does 7 seconds feel right for the longest throw?
7. Tap **TOUR** (top right) to fly the camera slowly down the valley and look at each zone up close. Anything too dark, too empty or too busy? Sunflower Fields has the fewest props (about 9 in 400 studs). Tell me if it needs more.
8. Open the Seed Shop at your stall: 5 seeds, each drawn as a seed. Buy the Sprouty Seed (set `StudioMoney` if you need cash). Does the seed in your hand change?
9. Phone check: on the **Test** tab pick a phone and press Play. Are the counters, the meter and TAP TO THROW all readable and clear of each other?

## Playtest 1 feedback and fixes (2026-11-14)

What Selim found:
1. The throw animation looked lame: just one arm swinging over, nothing like the reference videos.
2. The camera zoomed out on the throw pad as if the slingshot were still there.
3. The throw area was one small pad. Since you throw by hand, it should run along the whole valley edge where the guard rail is.

What I changed:

**1. The spin throw** (new [[ThrowAnimation]] script). I went through both reference videos frame by frame (the throws at 0:13 and 1:11 of the 2026-11-13 video). Their throw is a full-body spin, about 0.9 s from tap to release. Ours now does the same:
- **Crouch and twist back:** knees bend, body turns right, seed held low behind you.
- **Spin:** one full turn on the spot, throwing arm stretched straight out, the other arm out for balance, a white swoosh trailing from your hand.
- **Lunge and release:** out of the spin into a big forward lunge, the arm whips over the top and the seed leaves your hand.
- **Follow-through:** arm across your body, then back to the ready pose.
- While aiming you stand ready (knees soft, seed up by your shoulder) instead of holding it stiffly behind your head.
- You also see other players do the spin throw now.

**2. The camera, like the reference**
- Aiming: close over-the-shoulder view, about 9 studs behind you, looking down the valley (before: 16 back and 9 up, the old slingshot view).
- During the spin: the camera swings round to the front of you, low, looking back at you with the lobby behind (just like the video). Then it whips back behind you as the seed leaves your hand, the view widens for a moment, and it chases the seed as before.

**3. The throw strip along the whole valley edge**
- The fence along the ridge edge is gone. The orange and yellow strip with the white throw line runs the full width of the valley edge (138 studs). Step on it anywhere and the meter comes up.
- The seed flies straight down the valley from where you stand. From near the ends it drifts in a little so it never lands in the props by the valley walls (`Config.Map.LandingSideClear`).
- Before, every player on the pad was hidden from everyone else. Now only players right next to you (within 6 studs) are hidden, so people further along the strip stay visible.
- The invisible wall at the edge is still there, so nobody falls off.

**Numbers to tune** (all in Config): `Config.Launch.WindupSeconds` = 0.8 (tap to release; the whole throw speeds up or slows down to match: try 0.6 for snappier, 1.0 for more drama), `ThrowCameraSwing` (false = camera stays behind you), `ThrowCamera` (the camera's path), `ThrowFovKick`, `AimCameraBack` / `AimCameraUp` / `AimCameraSide`, `HideOthersWithin`, `Config.Map.ThrowStripDepth`.

**Checked outside Studio:** every script compiles, all checks pass, the map builds, and the new throw test plays the throw on a pretend R15 and R6 character: one smooth full spin with no jumps between frames, ending facing the valley, and the joints go back to normal after. **I haven't seen it in Studio, so how it looks is untested.**

### What to test (fixes)

No Studio steps this time. With Rojo connected, the new ThrowAnimation script shows up by itself. Press **Play**.

1. Walk to the valley edge. The orange and yellow strip runs the whole width, and the fence is gone. Step on it at the far left, the middle and the far right. Does the meter come up each time?
2. The camera: is it close behind your shoulder looking down the valley, with no zoom-out?
3. Tap. Watch the throw: crouch and twist, a full spin with the arm out and the white swoosh, then the lunge and the seed leaving your hand. Does the camera swing round to your front during the spin and whip back behind as the seed flies? Does it feel like the reference?
4. Too slow or too fast? Change `WindupSeconds` (0.6 to 1.0) and tell me which feels best.
5. Throw from the far ends of the strip. Does the seed land somewhere sensible, not in the trees by the walls?
6. Phone check (Test tab, pick a phone): is the spin smooth? Do the meter and TAP TO THROW still stay clear of your character in the closer camera?
7. If your avatar is R6 (blocky classic body), try that too. The throw works on both, but R6 has no elbows or knees, so it looks a bit stiffer.

## Playtest 2 feedback and fixes (2026-11-14)

Feedback: the throw camera works, but the character's body doesn't throw. The seed in the hand is too big.

- **Body not throwing.** [[ThrowAnimation]] only knew how to move the old kind of character joint (Motor6D). Newer Roblox places can use a newer kind (Workspace > `AvatarJointUpgrade`), and then the script found nothing to move. The camera doesn't need the joints, so it still swung. The script now moves both kinds, and if it ever finds no joints at all it prints a yellow warning in the Output window. `tools/throwanim_test.luau` now checks the new kind too.
- **Seed too big in the hand.** The hand held the full flying-size seed (3 studs, bigger than your head). It now holds it at `Config.Launch.HeldSeedScale` (0.35 of flying size, about 1 stud). Once it leaves your hand it grows back to flying size over `SeedGrowSeconds` (0.25 s), so it's still easy to follow in the air.

### What to test (fixes 2)

No Studio steps. With Rojo connected the changes appear by themselves. Press **Play**.

1. Step on the strip and tap. Does your character now crouch, spin with the arm out, lunge and throw?
2. If the body still doesn't move: open **View > Output** and look for a yellow line starting `[ThrowAnimation]`. Tell me if it's there.
3. Is the seed in your hand a good size now? Change `HeldSeedScale` in Config (0.25 smaller, 0.5 bigger) if you want.
4. Does the seed look right growing as it flies off, or would you rather it stayed small (`SeedGrowSeconds`) or popped to full size (set it to 0)?
5. While aiming before the throw, do your arms and legs sit in the ready pose (seed up by your shoulder)? That pose was also hidden by the same joint problem.

## Playtest 3 feedback and fixes (2026-11-14)

Feedback: the throw works, but it doesn't look nearly as good as the reference. The feeling of power isn't there.

I stepped through both reference throws (0:13 and 1:11 of the 2026-11-13 video) frame by frame and compared them with ours. The moves were roughly right, but the **rhythm and the camera** were wrong:

1. **No pause.** The reference freezes for about 0.6 to 0.9 s after the tap (PERFECT showing, meter still up), then throws. Ours started spinning at once.
2. **Too smooth and slow.** Their wind-up to release takes about 0.3 s. Ours was spread evenly over 0.8 s.
3. **The camera swung instead of cutting.** Theirs stays behind you, then at release **cuts** to a close, low, wide shot in front of you, holds about half a second while you follow through, then cuts to the chase. Ours swung round during the spin and was already swinging back when the seed left your hand.
4. **No speed effects.** They have white wind streaks and a bright haze in the front shot, and a big white slash in the follow-through.
5. **No tap flash.** The screen flashes white on the tap.

What I changed (see [[ThrowAnimation]]):
- Tap: white flash, then a 0.6 s still beat where you brace while PERFECT shows. The meter stays up and the camera creeps in a little.
- Then a 0.35 s snap: twist back, arm over the top, lunge, release.
- At release the camera cuts to a close front shot (wide view, wind streaks, white haze) for 0.5 s. You spin round in the follow-through with a wide white slash from your hand. Then it cuts straight to chasing the seed.
- The seed now leaves your hand 0.95 s after the tap (was 0.8). The server waits the same time, so results are unchanged.
- Removed: the old camera swing (`ThrowCameraSwing`, `ThrowCamera`). `WindupSeconds` now means only the snap.

**Numbers to tune** (`Config.Launch`): `ThrowPauseSeconds` 0.6, `WindupSeconds` 0.35, `TapFlash`, `Slash`, `PausePushIn`, `FrontShot` (Seconds, Distance, Drift, Up, Side, Fov), `WindStreaks`, `WindHaze`, `ThrowFovKick`.

**Checked outside Studio:** every script compiles, all checks pass, and the throw test passes on R15, R6 and the new joints (only a brace during the pause, one smooth spin, no jumps). **I haven't seen it in Studio, so how it looks is untested.**

### What to test (fixes 3)

No Studio steps. With Rojo connected the changes appear by themselves. Press **Play**.

1. Step on the strip and tap. Do you get the white flash, then a short still moment with PERFECT on screen?
2. Then a fast throw. Does it feel snappy now, not floaty?
3. When the seed leaves your hand, does the camera jump to right in front of you, low, with white streaks flying across the bottom of the screen? Do you see yourself spin round with a white slash?
4. After about half a second, does it jump to chasing the seed?
5. Tune by feel: the pause (`ThrowPauseSeconds`, 0.4 to 0.9), the snap (`WindupSeconds`, 0.25 to 0.5), how close the front shot is (`FrontShot.Distance`, 4 to 7), how long it holds (`FrontShot.Seconds`, 0.4 to 0.7).
6. Phone check (Test tab, pick a phone): is the front shot smooth? Are the streaks too much or too little (`WindStreaks`, `WindHaze`)?
7. Is the white flash too strong (`TapFlash`, try 0.3)?

## Playtest results

(waiting for Selim)

## Playtest 4 feedback and fixes (2026-11-14)

Feedback: the throw still looks wonky next to the reference videos, the valley looks wonky too, and so does the hub where players walk. Everything looks low effort. Later: the Seed Shop and Sell stalls are too big and too close together; make it 4 pens for 4 players.

**Why the earlier rounds kept missing:** I was building blind. This time I made a small 3D viewer on my side that draws our map and a test character from the real game code, and compared it with frames from both reference videos. It is not Studio (no Roblox lighting or stud texture), so the feel still needs your playtest.

### The valley: a stepped canyon like the reference ([[MapBuilder]])

Before: one flat floor 138 studs wide with 32-stud tiles, plain brown walls up to 100 studs tall, one prop every 70 studs.

Now, like the reference:
- **Three levels in every zone:** a narrow channel down the middle (56 studs wide) where seeds fly and land, a middle ledge on each side (18 studs up), and a wide top level (40 studs up).
- **Sunflower Fields stays wide and open** (114 studs), because new players' short throws land there from anywhere along the strip. At Berry Forest the valley narrows into the canyon.
- **Small checker tiles everywhere** (14 studs in the channel, 11 on the ledges), in each zone's colours.
- **Cliff faces** have two-tone dirt blocks and stepped grass teeth hanging over the top edge.
- **A thin white line** down the middle of the channel and a cross line at every distance sign.
- **Props on all three levels**, about 1,900 in total (before: about 150): tiny things scattered over the channel floor (grass, flowers, pebbles, mushrooms, ferns, snow piles, ember rocks), medium ones along the channel edges, trees and cacti on the ledges, big trees, mesas and lava rocks on top. 13 new small props.
- **Waterfalls** in Tropic Jungle now pour off the ledge into the channel.
- **Seeds land inside the channel** of the zone they reach. Throws from the ends of the strip drift in.
- **Flight height is capped** (`Config.Launch.ApexMax` = 75). Before, a long throw arced up to 770 studs high and the valley was a thin ribbon far below. Now the seed skims over the canyon like the reference. This changes how flights look, not where they land. Set it to a big number to get the old arcs back.

### The hub ([[MapBuilder]])

Before: the same corridor as the valley, boxed in by 100-stud walls, with 16-stud tiles.

Now:
- **Open sky.** Two low grassy steps up each side with trees and bushes on them. Only the back cliff is tall (the leaderboards hang on it).
- **8-stud checker tiles**, like the reference.
- **4 plots, 2 each side** (was 6), each 62 studs wide (was 44), so the hub is the same size with more room per plot.
- **Smaller stalls, further apart:** Seed Shop 7.5 studs (was 10) and lower, Sell stall 8 (was 12). On each plot the shop and the trainer are now 40 studs apart (was 29).
- **Decorations:** hedges and flowers between the pens, crates and sunflowers by the throw strip, corner trees and flower beds under the leaderboards.
- Invisible walls stop players climbing the side steps.

### The throw ([[ThrowAnimation]])

I re-read the reference frame by frame at larger size. Two things were wrong in ours beyond the poses:
1. **We showed the throw from behind and only the aftermath from the front.** The reference cuts to the front early, so you watch the wind-up and the throw itself from the front.
2. **The ready pose.** The reference character just stands with the food by their side. Ours held the seed up stiffly.

What it does now (1.1 s from tap to release):
1. Tap: white flash, half a second of stillness, knees bent (PERFECT shows).
2. A fast full spin, sinking into a deep crouch with the seed tucked in. The camera rushes in over your shoulder.
3. The camera cuts to the front. You're coiled: crouched, bent forward, throwing arm stretched straight back, other arm pointing down the valley.
4. Up out of the crouch, arm over the top, big lunge, release, with the white slash. Wind streaks on screen.
5. Follow-through, and the camera cuts to chase the seed.
- Feet now stay flat in the crouch (ankles are posed too).

### Numbers to tune (all in [[Config]])

- Canyon: `ChannelHalf`, `LedgeWidth`, `LedgeHeight`, `TopHeight`, `ValleyTileSize`, `LedgeTile`, `TopTile`. Per zone: `ChannelHalf`, `LedgeWidth` in `Config.Bands`.
- Props: `ScatterSpacing`, `PropSpacing`, `LedgePropSpacing`, `TopPropSpacing` (smaller = more), and each zone's `Scatter`, `Props`, `Ledge`, `Top` lists.
- Hub: `PlotCount`, `PlotWidth`, `StallSize`, `SellStallSize`, `BallShopAcross`, `CrankAcross`, `RidgeTileSize`, `HubStepWidth`, `HubStepHeight`, `BackCliffHeight`.
- Throw: `ThrowPauseSeconds` (0.5), `WindupSeconds` (0.6), `FrontShot` (`CutAt`, `AfterRelease`, `Distance`, `Up`, `Side`, `Fov`), `ApexMax`.

### Things to know

- **The map has about 17,000 parts now (was 5,200).** Streaming only loads the part near you, but this is the thing to watch on a phone. If the valley tour stutters, raise `ScatterSpacing` (12 to 20) and `PropSpacing` first.
- **Server size is 4 now.** When the game is published, set max players to 4 on the Roblox website (see [[Setup and tools]]).
- I kept the pens the same size (34 studs).
- **Checked outside Studio:** every script compiles, all checks pass, the map builds, the throw test passes on R15, R6 and the new joints. **Not seen in Studio.**

### What to test (fixes 4)

No Studio steps. With Rojo connected the changes appear by themselves. Press **Play**.

1. Look around the hub. Open sky, small tiles, 4 plots. Are the stalls a good size and far enough apart now?
2. Walk to the throw strip and look down the valley. Does it look like the reference: wide flower field first, then the canyon?
3. Step on the strip. You should stand relaxed with the seed by your side.
4. Tap. Flash, short still moment, then spin and crouch, the camera jumps to your front, you coil with the arm back, then throw overarm. Does it read as one powerful throw? Too fast or slow (`WindupSeconds`)?
5. Does the camera jump to the front at a good moment (`FrontShot.CutAt`), and is it a good distance (`FrontShot.Distance`)?
6. With `StudioThrowPower = 1400`, throw long. Does the seed skim over the canyon with the ledges and props going by? Is 75 a good height (`ApexMax`)?
7. Tap **TOUR**. Look at each zone: enough props, too many, anything ugly or floating?
8. Phone check (Test tab, pick a phone): is the tour smooth?
9. If the body doesn't move on the throw, look in **View > Output** for a yellow `[ThrowAnimation]` line and tell me.
