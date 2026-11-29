# S18 Throw and flight (Claude) — 2026-11-17

#roblox #throw-seeds #milestone

Plan: [[S17-S24 Twenty zones and 1000x cooler plan]] (S18 only: matrix rows 3, 4 and 18). Claude builds the visuals too, so there is no Codex handoff work.

Code: worktree `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`. It sits on top of the uncommitted S17 work. **Not committed, pushed, merged or published.**

## Your question: "the far zones don't connect to each other"

It was a loading gap. It wasn't a missing map.

- Phones only load the map near the camera. On a max-power throw the seed moved about 1,500 studs between load requests, so the ground ahead hadn't loaded yet and zones looked like separate islands.
- S18 fixes it now:
  - Each zone gets a simple, always-loaded ground strip (in each zone's colours) underneath the detailed ground.
  - The game asks for the ground ahead 4× a second instead of 2.5×, and further ahead the faster the seed flies.
- Checked live: the far ground runs all the way to 45,056 studs, and the zones read as one long canyon.
- The soft fade at the very horizon is the sunny haze that was already there. It isn't a gap.
- S19 adds the real zone art on top.

## Coverage (matrix rows 3, 4, 18)

| Plan item | Built | Seen live |
|---|---|---|
| Charge aura on the hand, grows with trainer tier | ✅ | ✅ |
| Perfect: slow motion | ✅ 0.3 s (plan said 0.25; tunable) | ✅ |
| Perfect: ground crack + shockwave ring | ✅ | ✅ |
| Perfect: camera whip into the flight | ✅ | ✅ |
| Perfect streak: aura colour climbs (x2 gold, x3 rainbow) | ✅ | ❓ not caught on camera |
| 15 seed trails (one per seed) | ✅ | ✅ (seed 1) |
| Zone gates: an arch over every zone line, with name and colour | ✅ | ✅ |
| Seed punches through: burst + name stamp | ✅ | ✅ stamp, ❓ burst |
| Luck jump at the gate | uses the existing per-zone luck step | ✅ |
| Zone Rush: speeds through zones you've found, speed lines, wider view, slows into the landing zone | ✅ | ✅ |
| Ring every 1,000 studs | ✅ | ❓ not caught on camera |
| NEW BEST: flag snaps and spins when you pass it | ✅ (+ new flag pops out of the ground) | ❓ |
| Luck counter colour by tier + shakes at high luck | ✅ (rainbow past 25X, never purple) | ✅ |
| Tap to fast-forward hint | ✅ "TAP TO SPEED UP" | ✅ |
| Camera: FOV punches and whip cuts on big moments | ✅ | ✅ |
| Orbit shots on big moments | left for S21 (reveal) | — |
| Comfort: shake can be turned down | ✅ SHAKE button under SOUND: SHAKE / LOW SHAKE / NO SHAKE, saved | ✅ |
| Comfort: no shake on common results | already true (the reveal only shakes on rare tiers); also follows the SHAKE button | — |
| Steady frame rate in flight | ✅ | 59 fps average on a 14 s max-power flight, 9 short hitches in 832 frames (PC Studio) |

## What was built

- **Windup.** A glow round your throwing hand while you aim. It's bigger on better trainers and changes colour on a Perfect streak.
- **Perfect throws.**
  - The ground cracks under you with a double shockwave.
  - The seed leaves in slow motion with a warm tint and a slight zoom.
  - The camera whips round from the side into the chase.
  - It all catches up, so the seed lands at the **same time and same spot** the server decided.
- **Seed trails.** Each of the 15 seeds has its own trail colours and sparkles. Seeds 14 and 15 have rainbow trails (red to blue, no purple).
- **Zone gates.** A blocky arch stands over the channel at every zone line (zones 2–20), with the zone's name on a sign. When your seed flies through:
  - the arch bounces and bursts
  - the zone name stamps onto the screen, below the seed so it doesn't hide it
- **Zone Rush.** On long throws past zones you've already found, the flight speeds through them with speed lines and a wider view. Then it slows down for the zone you land in. The landing time is still the server's, so the flight just spends its time on the interesting part.
- **Rings every 1,000 studs**, with the distance popping up. Every 5,000 is a bigger gold one.
- **NEW BEST moment.** When your seed passes your best-throw flag, the flag spins and hops. When the throw lands, the new flag pops up out of the ground.
- **Luck counter.**
  - Its colour climbs white → yellow → orange → pink-red → red.
  - Past 8X it starts shaking, and it shakes more the higher it goes.
  - Past 25X it cycles through the rainbow.
- **TAP TO SPEED UP.** Shows on long flights to a new zone after 2 s. Tapping gives a whoosh (wider view, white flash, speed lines).
- **SHAKE button** under SOUND. Tap it to cycle SHAKE → LOW SHAKE → NO SHAKE. It turns down every camera shake and the luck-number jitter, and it's saved with your progress.
- Every number is in Config. See [[Config]] → "Handy S18 tweaks".

## Checked

- `check.luau`, `rojo build` and all 29 test suites pass, including the new `tools/s18_test.luau`. It checks:
  - Perfect slow motion and Zone Rush never move the seed backwards, and always leave the hand and touch down at the server's exact times, even with fast-forward on top.
  - The rush stops at the first zone you haven't found. Short throws and brand-new players never rush.
  - 15 trails, the SHAKE levels, gate beams above the highest arc, far ground pieces under Roblox's 2,048-stud size limit, and no purple in the luck colours or the rainbow.
- Server: the SHAKE setting rejects bad values (tested with 99).
- **Live in Studio Play** (captures in `References/Images/S18/`, listed in [[References]]):
  - max-power throws to zone 20 and a second throw that rushed
  - the Perfect crack, whip, gates, zone stamps, speed-up hint, SHAKE button and far ground
  - no script errors (only the old sound-asset warnings)

## Problems found and fixed while checking

1. The trail looked like a big white wedge pointing at the chase camera. It's now shorter and fainter at the start.
2. The hand glow covered the seed in your hand. It's fainter now.
3. The zone name stamped right on top of the seed. It now sits lower and smaller.
4. The rainbow luck number passed through purple (seen at 29.81X). The rainbow now swings red → blue and back, and a test checks it.
5. S17 bug: the zone counter on landing could crash one of the Index tests when a landing had no zone. Guarded.

## Not done or not sure

- The streak colours, the gate burst, the 1,000-stud rings and the NEW BEST spin are built and run without errors, but I didn't catch them on camera. Please look for them in your playtest.
- The rush slows into the landing zone quite suddenly. If it feels jerky, raise `Config.ZoneRush.TimeShare` (towards 0.8) and it gets gentler.
- I measured frame rate on PC Studio. Studio's phone emulator uses your PC's speed, so a real phone test (S23) is still the true check.
- Storm Plateau's sky gives the whole screen a purple tint during that part of the flight. That's world colour from S17, not UI. Tell me if you want it bluer.
- Orbit shots on big moments are left for S21 (the reveal).

## What to test (plain steps)

1. In Studio, use the window that's connected to Rojo (the one with the S17 code).
2. Press **Play** and throw a few times. You're a new player each time, so your first two throws are Perfect:
   - Does the ground crack and the seed leave in slow motion, with the camera swinging in?
   - Do you see the glow round your hand while aiming?
3. Look down the valley. **Is there an arch at every zone line?** When a seed flies through one, does the zone name stamp on screen?
4. Throw past your flag: does it spin? When the throw lands, does the new flag pop up?
5. Tap **SHAKE** (under SOUND, right side). It should cycle to LOW SHAKE, then NO SHAKE. Throw again: is the camera calmer?
6. **Max-power test** (same as S17):
   1. Stop Play.
   2. Open `src/ReplicatedStorage/Config.lua`, search `StudioMaxPower = false` and change it to `true`. Save.
   3. Press Play and throw. Does it feel like a ride through the zones? Do the zones join up?
   4. Watch for "TAP TO SPEED UP", and the luck number shaking and going rainbow.
   5. **Throw a second time.** It should race through the zones you've found, then slow into the landing zone.
   6. **Set it back to `false` afterwards.**

The big question: **does a long throw feel like a ride through the zones?**

Stop here for your playtest. S19 isn't started.

## Playtest result

Passed: Selim, 2026-11-17 ("s17 and 18 passed"). S19 started: [[S19 Zone art]].
