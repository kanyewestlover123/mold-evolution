---
tags: [roblox, siege-engine, milestone]
---
# A1. Long valley and long zones

Status: **Built, waiting for playtest** (2026-11-14)

Addendum 1, stage A1. See [[SIEGE_ENGINE_ADDENDUM_1|Addendum 1 (throw rework)]]. Builds on [[M4 Wrecking balls and crank training]]. Code notes: [[MapBuilder]], [[Config]], [[Launch client scripts]], [[Setup and tools]].

## What was built

**The long valley**
- The valley now runs **5,500 studs** (it was 2,080). Same 6 zones, same order, same ground colours and props.
- Zones start at **Farmland 0, Forest 400, Desert 1,000, Snow 1,800, Volcano 2,800, Cloud 4,000** (Cloud ends at 5,500). All in `Config.Bands` and `Config.Map.ValleyLength`.
- Each zone has its **white line** across the ground and its **floating name**. Farmland starts right at the ridge edge, so it gets no line and its name floats 60 studs out, so it doesn't sit on top of the slingshot.
- **Distance signs every 100 studs on both walls**: small wooden boards on a post with a yellow top ("100", "200" ... "5400"), turned toward the slingshot and a little toward the middle so you can read them as the ball flies past.
- Props (hay, trees, cacti, pines, lava rocks, cloud puffs) are now spread along the whole valley, about one every 70 studs on each side, kept clear of the signs.
- 30 clouds in the sky instead of 8, spread over the longer valley.

**Streaming (smooth on phones)**
- Roblox streaming is on, so each phone only loads the part of the map near the player. The whole map is about 4,400 parts.
- The hub (ridge, launch pad, slingshot, Sell stall, plots, spawn, leaderboards) and every zone line and name are always loaded, so they never pop in.
- During a throw, your phone asks for the ground at the landing spot straight away, then keeps asking for the ground just ahead of the ball, so the valley is there before the camera gets there.

**Retuned crank training** (all in `Config.Crank`)

| Setting | Before | Now |
| --- | --- | --- |
| Max range | 120 + Crank Power x 5 | 80 + Crank Power x 4 (160 studs at the start) |
| XP for level 1 | 5 | 20 ("Level 1  0/20") |
| Each level needs | x1.1 more XP | x1.04 more XP |
| Top level | 200 | 300 (a Green shot at level 300 goes past the end of the valley) |
| Crank Power per level | +5 | +5 (unchanged) |

Each level now adds 20 studs of max range (19 on a Green shot), so zones take many levels to cross.

A pretend player (trains about 45 seconds per throw, taps half the 2x bubbles, throws Green, places the critter, buys the Iron Ball, then each crank station as soon as they can afford it) gets:

| What | Target | Pretend player |
| --- | --- | --- |
| Crosses into Forest | 4 to 6 min | 4.6 min (level 16) |
| Crosses into Desert | about 15 min | 13.8 min (level 48) |
| Crosses into Snow | around the first rebirth (25 to 35 min) | 27.3 min (level 89) |

Training less (30 s per throw, fewer bubbles) gives 5.8 / 16.4 / 34 min. Training more (90 s) gives 5.6 / 11.8 / 24.4 min. So it stays close to target either way.

**Testing button: TOUR** (Studio only)
- A blue **TOUR** button top right flies the camera from the slingshot to the end of the valley and back (45 seconds each way), showing the zone and distance at the top. Tap **STOP** to end early. Never shows in the real game. Turn it off with `Config.Testing.ValleyTour = false`.

Checked outside Studio with Lune: every script compiles, all 148 checks pass (zone starts, valley length, 108 distance signs from 100 to 5,400, the hub and zone lines always loaded, the pacing targets above), and the map builds.

## Things to know (my calls, tell me if you want them different)

- **Throws still curve into one castle in the middle of each zone.** That's the old system, and A2 removes it. So for now a throw that reaches Farmland always lands at about 200 studs, Forest at 700, Desert at 1,400, and the banner shows that distance, not how far you really threw. Only "which zone you reach" changes as you train, until A2.
- **No more "short" shots.** Farmland starts at 0, so every throw lands in a zone. The crater and coin bundle for short shots never happen now.
- **Long flights to far zones.** Flight time still grows with distance (as set in M2), so a throw to the Desert castle takes about 6 seconds, Snow about 8.5, Cloud about 16. My suggestion for A2: make long flights speed up so no throw takes more than about 6 to 7 seconds. I haven't changed it yet.
- **Volcano and Cloud are far.** With these numbers the pretend player reaches Volcano at about 70 minutes, and Cloud takes hours. The addendum only gives targets up to Snow. I'm assuming the M7 rebirth bonus (more Crank Power after each rebirth) is what gets players to Volcano and Cloud. Tell me if you want them closer without rebirth.
- **Early levels are slower:** level 1 now needs 20 XP (about 20 seconds on the Wooden Crank) instead of 5, but each level is worth more distance. The ball shop, station prices, XP per rep and critter incomes are unchanged.
- **Old saves** keep their level. With the new range formula the same level throws a bit shorter than before.
- The pull-back stretch and crank speed still max out at 330 Crank Power (from M2 and M4). A5 makes the pull keep stretching, so I left them alone.

## What to test

**I changed `default.project.json`** (it turns on streaming) and added a new script (ValleyTour), so first:
1. Close the black Rojo window. Double-click **Start Siege Engine.bat** again. In Studio: **Plugins > Rojo > Connect**.
2. In the **Explorer**, click **Workspace**. In **Properties**, check that **StreamingEnabled** is ticked. If it isn't, tick it.
3. **File > Save to File**, so the place keeps streaming on.

The addendum's test: **walk and fly the camera down the whole valley on a phone. Does it feel long and stay smooth?**

Press **Play** and:
1. The Output should **not** show "Streaming is off".
2. Walk to the ridge edge and look out. Do you see "Farmland" floating out front, the Forest line far away, and the distance signs on both walls?
3. Tap **TOUR** (top right). The camera flies down to 5,500 studs and back. Watch for: a line and floating name at every zone, signs from 100 up to 5400, ground colours and props changing per zone. Does the ground appear before the camera reaches it, or are there holes? Does it feel long? When it ends, the Output says how many frames were slower than 30 FPS.
4. **Phone check:** on the **Test** tab, pick a phone in the device list, press Play, and do the TOUR again. Smooth? Readable signs? (The truest check is on a real phone after publishing, if you want to try that.)
5. Walk onto your crank station: the bar should say **Level 1  0/20**. Train a few levels.
6. Fire a few throws. They should land in Farmland (on the castle at about 200 studs, see above).
7. Optional pacing check: play normally for 5 or 6 minutes (train, throw, place, buy the Iron Ball and Iron Crank). Do you reach Forest at around 4 to 6 minutes?
