# S19 Zone art (Claude) — 2026-11-17

#roblox #throw-seeds #milestone

Plan: [[S17-S24 Twenty zones and 1000x cooler plan]] (S19 only: matrix row 13). Claude builds everything, so there's no Codex handoff.

Code is in the worktree `Codex/Roblox-collaboration/Claude`, on branch `claude/s17-twenty-zones`. It sits on top of the S17 and S18 work. **Nothing is committed, pushed, merged or published.** A backup of the S18 state you passed is in `build/s18-passed-backup/`.

## What you'll see

Zones 7–20 are no longer plain ground. Each one has its own colours, 3–5 kinds of Blender props along the canyon, a big landmark, and a skyline piece. The skyline piece is tall enough to see from the zone before, so the next zone teases you.

| Zone | Landmark | Skyline piece (seen from the zone before) |
|---|---|---|
| 7 Sky Garden | Cloud castle | Floating sky island |
| 8 Autumn Orchard | Red barn | Giant maple |
| 9 Coral Lagoon | Giant clam | Lighthouse |
| 10 Candy Canyon | Candy gate | Ice-cream tower |
| 11 Blossom Hills | Hill tower | Giant blossom |
| 12 Crystal Cliffs | Geode | Crystal tower |
| 13 Rainbow Falls | Seven waterfalls | Giant rainbow |
| 14 Clockwork Garden | Clock tower | Giant turning gear |
| 15 Storm Plateau | Lightning tower (it zaps) | Big thundercloud |
| 16 Golden Ruins | Golden seed statue | Step pyramid |
| 17 Moon Meadow | Crashed rocket | Big moon |
| 18 Asteroid Reef | Ringed planet | Giant planet |
| 19 Dreamland | Sleeping creature (it breathes) | Giant dream star |
| 20 Genesis Grove | World tree | Seed halo |

Contact sheets of every Blender model: `References/Images/S19/blender/zone07.png` to `zone20.png`. Live captures are listed in [[References]].

When you reach a **new zone**, a short flyover plays (2.5 s):

1. a white flash, then the camera sweeps over the zone line to its landmark
2. "NEW ZONE DISCOVERED!", with the zone name stamped big in the zone's colour
3. the discovery cash counts up
4. a strip of 20 pips lights up the new zone

You can tap to skip it. It waits until the plant reveal is finished. If the screen stays busy for too long, you get the old "NEW ZONE REACHED!" toast instead.

The **Zone Map board** stands on the back cliff of the hub, above the three leaderboards. It shows "ZONE MAP n/20" and 20 tiles. Zones you've found show in their colour with their name, and the others are a grey "?". The next time you look at the board after finding a new zone, that zone's tile stamps on.

## Coverage (matrix row 13)

| Plan item | Built | Seen live |
|---|---|---|
| Zones 7–20 with Blender props | ✅ 96 models, 1,758 pieces | ✅ all 14 toured |
| Each zone: palette | ✅ (S17 ground colours plus the models' own colours) | ✅ |
| Each zone: 3–5 prop kinds | ✅ 3–5 each (a test checks it) | ✅ |
| Each zone: a landmark | ✅ | ✅ |
| Each zone: a skyline piece visible from the previous zone | ✅ (a test checks height and distance; corrected 2026-11-17, it never checked line of sight) | ✅ e.g. the rainbow from Crystal Cliffs |
| Budget: ≤ 1,800 parts per zone | ✅ worst is Clockwork Garden at 1,719 | — |
| Scatter and small props built on the phone near the camera | ✅ | ✅ |
| Landmarks always loaded | ✅ within 7,000 studs (see below) | ✅ |
| Discovery flyover, 2.5 s, name stamped big, discovery cash | ✅ | ✅ Clockwork, Asteroid Reef, Orchard |
| Stamp on the Zone Map board | ✅ (the board is built here, see below) | ✅ |

## How it works (short)

- **Server unchanged except one thing.** The server now also writes which zones you've found onto your player (`ZonesFound`), so the board and the pips can read it. Rolls, cash and discovery are decided exactly as before.
- **All the art is built on your phone, and only near the camera.**
  - Props go up in 120-stud pieces of valley, from 180 studs behind the camera to 660 ahead.
  - It never builds more than 160 parts in one frame.
  - Pieces the camera has left are kept hidden for a while, so throwing there again is instant.
- **Landmarks and skyline pieces** show whenever the camera is within 7,000 studs. That's farther than any zone is long, so they're always there when you can see them.
- **Moving things** (windmills, gears, balloons, the breathing creature, the lightning) only move within 2,600 studs of the camera.
- Props never stand in the seed's flight path, and never in front of a zone gate or a distance sign.
- Every number is in Config. See [[Config]] → "Handy S19 tweaks" and [[ZoneArt]].

## Checked

- `check.luau`, `rojo build` and all 29 test suites pass, including the new `tools/s19_test.luau`. It checks:
  - every zone 7–20 has 3–5 prop kinds, a landmark, a skyline piece and a palette
  - scatter is at most 3 studs tall, so it never hides a plant
  - props land in the same place every time, for every player
  - nothing stands in the flight path, and edge props stay inside the canyon edge
  - the part budget, counted the way a phone loads it: the ground near the camera, the far ground, landmarks, skyline pieces and the props in view
  - every skyline piece is tall enough to be seen over at least 1,000 studs of the zone before
  - no strong purple anywhere
  - the flyover timing and the found-zones list
- `s8_visual_test` was updated. The old "NEW ZONE REACHED!" toast now only shows when the flyover is off or can't play, and the test checks both cases.
- **Live in Studio Play**:
  - toured all 14 zones
  - played the flyover for three zones and saw the camera come back to you afterwards
  - watched the Zone Map stamp a new tile
  - saw the lightning tower zap
  - no script errors, only the old sound-asset warnings
- `Config.Testing.StudioMaxPower` is back to `false`.

## Problems found and fixed while checking

1. **Over budget.** Bamboo, little rainbows and gears are heavy, which put zones 11, 13 and 14 over 1,800 parts. I gave those zones fewer props (`Density` 0.9 / 0.85 / 0.8).
2. **Crystal spires stood in the flight path.** I moved them off the canyon edge.
3. **A giant rainbow glitch.** After the camera jumped a long way (a flyover or a far respawn), the Rainbow Falls rainbow sometimes drew as if it were right in front of you. Its data was right, but Roblox kept the old look. Now landmarks are redrawn after any jump longer than 1,500 studs. Checked: it didn't come back.
4. **Flyover pips** drew as tall bars and came out in the wrong order. Both fixed.
5. **Text too small.** The zone name in the flyover and the text on the board were tiny, because the UI kit caps text size for phones. I raised the cap for these two places only.
6. **The rainbow's inner band looked violet.** It's now a clear blue (no purple rule).
7. **Autumn Orchard looked samey**, with a long row of scarecrows down the edge. That edge now has about half as many. Wider orchard props would have entered the flight path.

## Changes from the plan (please confirm)

- **The Zone Map board is built in S19.** The plan has it in S22, but S19 asks for a "stamp on the Zone Map board", so I built a simple version now. S22 can grow it.
- **Where the board stands.** The plan says x = 98, but that's outside the hub's back wall. I put it centred above the three leaderboards instead. Move it with `Config.ZoneMap.X` and `Above`.
- **How the 1,800-part budget is counted.** I counted everything one phone has loaded while standing in that zone: ground, far ground, landmarks, skyline pieces and props in view. That's stricter than counting the art alone.

## Not done or not sure

- **Some zones look pale.** Sky Garden, Crystal Cliffs and the space zones use the light pastel ground colours from S17. Weather also tints the whole screen (Meteor Shower goes lavender, Rain goes grey). **Dreamland and Asteroid Reef read lavender.** That's the S17 ground colour, not purple UI, but tell me if you want them bluer or brighter.
- **Frame rate.** This PC's Studio ran at about 15 fps with or without the new art, and at the hub too. Two Studio windows were open, so this PC's numbers say nothing about phones. A real phone test (S23) is the true check.
- **Sounds:** none (they come last).
- Zones 8–20 still use borrowed plant bodies until S20. That's planned.
- While checking, a second "Roblox Studio" start window opened. You can close it without saving.

## What to test (plain steps)

1. In Studio, use the window that's connected to Rojo (the one with the S17/S18 code).
2. **Tour the zones.** Press **Play**, then tap **TOUR** (top right). The camera flies down the whole valley. Does every zone from 7 to 20 look different? Is it bright and sunny?
3. **Throw for real with max power:**
   1. Stop Play.
   2. Open `src/ReplicatedStorage/Config.lua`, search for `StudioMaxPower = false` and change it to `true`. Save.
   3. Press Play and throw. Watch the zones go by. Can you see the next zone's skyline piece before you get there?
   4. When the seed lands in a new zone and the plant reveal finishes, the **flyover** should play. Is the zone name big? Does the cash count up? Can you tap to skip?
   5. Walk to the back cliff of the hub, behind the plots. The **Zone Map** is above the leaderboards. Does your new zone stamp on?
   6. **Set `StudioMaxPower` back to `false` afterwards** and save.
4. If you can, play on a phone (or Studio's phone view) and check it stays smooth in the far zones.

The big questions: **does every zone look different and bright? Is it smooth on a phone?**

## Playtest result

**Passed** by Selim on 2026-11-17 ("s19 passed, start s20"). Backup of the passed state: `build/s19-passed-backup/`.

## Skill check (2026-11-17)

Re-checked with the Roblox skills after S20–S23. Findings and fixes are in [[Pre-S24 fixes]].

**Fixed on Selim's OK (cheap ones):**
- **Flyover safety net and timer (S19-1).** A broken flyover can't freeze the camera.
- **Title outline hidden until the stamp (S19-4).**
- **Whole-phone part count in s19_test (S19-7).** 6,741 now, limit 7,500 (`Config.ZoneArt.PhoneBudget`).
- **Flyover return numbers in Config (S19-8).**
- **TOUR button hides during the flyover (S19-9).**
- **Brighter Blender preview sheets (S19-11).**

All 33 suites still pass.

**Fixed 2026-11-18 (S19-3 and S19-6, S17 and S7 colours included):** no lavender left in the zone art or zone colours, a sky-blue Sleeping Creature with a yellow nightcap, warmer Dreamland pastels, a mint Dreamland ground and silver-blue Moon Meadow, weather tints that no longer turn pink purple, and a stricter no-purple test. New open finding S19-13: pinks in other zones look mauve in the game's light. Details in [[Pre-S24 fixes#S19-3 and S19-6 colour fix (2026-11-18)]].

**Fixed 2026-11-18 (S19-2):** the gap at each zone gate now counts a prop's width, so the red maple no longer reaches into the zone 9 gate. 14 props near zone lines were removed and no other prop moved (checked prop by prop). Details in [[Pre-S24 fixes#S19-2 and S20-3 gate gap and tile ring fix (2026-11-18)]].
