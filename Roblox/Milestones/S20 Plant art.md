# S20 Plant art (Claude) — 2026-11-17

#roblox #throw-seeds #milestone

Plan: [[S17-S24 Twenty zones and 1000x cooler plan]] (S20 only: matrix row 7). Claude builds everything, so there's no Codex handoff.

Code is in the worktree `Codex/Roblox-collaboration/Claude`, on branch `claude/s17-twenty-zones`. It sits on top of S17–S19. **Nothing is committed, pushed, merged or published.** A backup of the S19 state you passed is in `build/s19-passed-backup/`.

## What you'll see

**98 new plants.** Every plant in zones 7–20 (14 zones × 7) now has its own Blender-made voxel body and crown, instead of the borrowed S17 shapes. Zones 1–6 keep their S3/S11 plants.

Each zone has its own body and **material language**:

| Zone | Body | Materials |
|---|---|---|
| 7 Sky Garden | sitting on a cloud | soft, smooth clouds |
| 8 Autumn Orchard | woven basket | wood |
| 9 Coral Lagoon | sand and shells | sand, pearl shine |
| 10 Candy Canyon | cupcake wrapper | glossy candy |
| 11 Blossom Hills | porcelain pot | glazed porcelain, wood |
| 12 Crystal Cliffs | stone with crystal shards | marble, clear crystal |
| 13 Rainbow Falls | lily pad and splash | see-through water |
| 14 Clockwork Garden | gearbox with a turning key | shiny brass |
| 15 Storm Plateau | copper pot with a cloud tuft | copper |
| 16 Golden Ruins | sandstone drum, gold band | sandstone, gold foil |
| 17 Moon Meadow | moon rock | moon stone, silver |
| 18 Asteroid Reef | a little asteroid that **floats** | space rock |
| 19 Dreamland | pillow | soft pillows; Snoozebud and Starlit Slumberking **sleep** (eyes shut, Zs) |
| 20 Genesis Grove | roots and a golden seed | living gold; The First Seed *is* the seed |

**Tier auras.** The rarer a plant is *within its zone*, the more it shows. This uses the same ladder in every zone:

| Place in its zone (commonest = 1) | Aura |
|---|---|
| 1st–3rd | none |
| 4th | thin coloured outline |
| 5th | outline + twinkles |
| 6th | outline + more twinkles + 3 orbiting stars |
| 7th (rarest) | outline + twinkles + 4 stars + a **halo** above its head |
| Secret plants | a big **gold** aura: 10 twinkles, 6 stars, gold halo |
| Infinite-tier plants | their aura colours keep changing |

Many plants also have **moving parts** (Orbit Olive's ring, Peppermint Pinwheel, Pendulum Pine, The First Seed's orbiting seeds…) and their own little particles (petals, sugar, sparks, mist…).

**Plants are alive in the garden:**
- they **blink** every few seconds (sleepy ones stay asleep)
- they **turn to look at you** when you're near your garden
- they **wave** when you walk past (neighbours a moment apart, not all at once)
- they **dance** during weather (rain, thunderstorm, meteor shower): hop, twist and flap their arms
- Asteroid Reef plants **float** and bob

Galleries of every plant, one sheet per zone: `References/Images/S20/zone07.png` to `zone20.png`. The Blender file with every plant is `assets/s20/S20 plants.blend` in the worktree. Live captures are listed in [[References]].

## Coverage (matrix row 7 and the S20 section)

| Plan item | Built | Seen live |
|---|---|---|
| 98 new voxel plants | ✅ 98 Blender models, 2,987 pieces | ✅ all 98 in the Index |
| Blender bodies and crowns for every new plant | ✅ one body per zone, one crown per plant | ✅ |
| A material language per zone | ✅ 14 zones (see table) | ✅ Dreamland fixed after a live check |
| Higher tiers: permanent auras (sparkles, orbiting stars, halos) | ✅ by place in the zone | ✅ halos and stars in the garden |
| Plants blink | ✅ | ✅ all 36 blinked in 8 s (the 2 sleepy ones stayed shut) |
| Look at their owner | ✅ | ✅ |
| Wave when you walk past | ✅ | ✅ the plants within reach waved |
| Dance during weather | ✅ | ✅ all 36 hopped in the rain |
| Gallery per zone before wiring it in | ✅ `References/Images/S20/` | — |
| Every plant in the Index | ✅ | ✅ zones 7–20 scrolled through |
| A garden of 36 | ✅ | ✅ zones 10, 12, 17–20 |
| A real reveal | ✅ | ✅ Bloom of Ages from Genesis Grove, outline showing |

## How it works (short)

- **Nothing on the server changed.** Rolls, odds, income and money are decided exactly as before. S20 is looks only.
- The plant shapes are made in Python (`tools/s20_plant_models.py`), drawn in Blender to check them, then turned into `PlantArtData.lua`. `PlantModels` builds a plant from that data, with your phone choosing the zone's materials.
- Auras, particles and moving parts only run for plants within 65 studs of the camera, so a big garden stays smooth.
- **Part budget:** the heaviest plant (Singularity Sprout) is 80 parts with its aura, under the 100-part limit per plant.
- Every number is in Config: `PlantMaterials`, `PlantAuras`, `PlantFx`, `PlantIdle`. See [[Config]] → "Handy S20 tweaks" and [[Plant art]].

## Checked

- `check.luau`, `rojo build` and all 30 test suites pass, including the new `tools/s20_test.luau`. It checks:
  - all 98 plants have a model, and every model belongs to a real plant
  - nothing solid sits in front of any plant's eyes or mouth, and there's a head behind every face
  - every material and particle is real
  - moving parts really move
  - the aura ladder: the 3 commonest are plain, the rarest has a halo, Secret plants are gold, and a rarer plant never gets a smaller aura than a commoner one
  - the part budget with auras
  - blinking, and sleepy plants staying asleep
  - no strong purple in the colours S20 adds
- `s3_models_test` was updated: zone 7–20 plants are now unique by name, and sleepy plants may have shut eyes.
- **Live in Studio Play:**
  - a garden of 36 plants from 6 zones
  - all 98 in the Index
  - a real throw to Genesis Grove and its reveal
  - no script errors, only the old sound-asset warnings
- `Config.Testing.StudioMaxPower` is back to `false`. The temporary garden and Index entries were Play-only and are gone.

## Problems found and fixed while checking

1. **Dreamland looked dark grey.** The "Fabric" material for pillows came out dark in game. Dreamland now uses smooth plastic and is soft pastel again.
2. **The First Seed's face was half hidden** behind its golden shell. The face check only looked a little too far in front of the face, so it missed this. The check is now stricter, and the shell sits behind the face.
3. **Three crowns covered faces or didn't move** (Bloom of Ages, Prism Paragon, Nebula Nautilus). Caught by the new test and fixed.
4. **Blender was slow.** Saving every plant into one file took 25+ minutes. It now takes seconds.

## Changes from the plan

- **The aura rule changed for every zone, including zones 1–6.** *Confirmed by Selim on 2026-11-17: keep it everywhere.* Before, every plant from "Rare" up got an outline, glints and diamonds. Past zone 8 nearly every plant is Rare or higher, so they all looked the same. Now the aura depends on a plant's place in its own zone, so rare ones stand out from across a garden in every zone. This changes how zone 1–6 plants look too. To go back to the old rule, set `Config.PlantAuras.Enabled = false`.
- **The carried plant** (the one in your hand) doesn't show an aura. That's the same as before S20.

## Not done or not sure

- **Some plants are purple-ish** (Plum Puff, Wisteria Waltz, Lullaby Lilac, Tempest Thistle). Those colours come from the S17 plant list. They're plant colours, not UI, but tell me if you want them pinker or bluer.
- **Index pictures are small**, and they draw in a moment after you scroll (Roblox draws them a few at a time).
- **Frame rate on a real phone** isn't known yet. This PC's Studio isn't a good guide (see [[S19 Zone art]]).
- **Sounds:** none (they come last).

## What to test (plain steps)

1. In Studio, use the window that's connected to Rojo (the one with the S17–S20 code).
2. **Grow some new plants:**
   1. Stop Play.
   2. Open `src/ReplicatedStorage/Config.lua`, search for `StudioMaxPower = false` and change it to `true`. Save.
   3. Press Play and throw a few seeds. Each one lands far down the valley. Watch the reveal. Is the plant cute? Can you read its face?
3. **Look at your garden.** Put a few plants in your garden and walk around it.
   - Do they blink and turn to look at you?
   - Walk past them: do they wave?
   - Wait for weather (or summon rain from the Store): do they dance?
4. **Rare from far away.** Stand at the other side of your garden. Can you tell which plants are rare (outline, twinkles, stars, halo)?
5. **Open the Index** (left side) and scroll to Sky Garden and beyond. Does every plant you've found look different?
6. **Set `StudioMaxPower` back to `false` afterwards** and save.

The big questions: **is every plant cute and readable? Do rare ones look obviously rare from across a garden?**

## Skill check (2026-11-17)

Re-checked with the Roblox skills after S21–S23. Findings and fixes are in [[Pre-S24 fixes]].

**Fixed on Selim's OK (cheap ones):**
- **A Config typo can't freeze the garden (S20-1).** A failed plant is drawn plain, and a misspelled material falls back to Plastic.
- **Garden effects measured from where each plant stands now (S20-5).**
- **Part-budget test counts weather looks and the pedestal (S20-8).** Worst case is 84 of 100.
- **The weather dance eases in and out (S20-2, 2026-11-18)** over 0.3 s (`Config.PlantIdle.DanceEase`) instead of snapping.
- **Plants turn at a steady speed (S20-4, 2026-11-18)**, at most 270° a second (`Config.GardenArt.TurnMaxDegrees`), instead of stalling and then swinging round. New test `tools/pre_s24_motion_test.luau` checks both frame by frame.
- **Rare plants show their aura in the Index and My Plants (S20-3, 2026-11-18)** as a thin ring in the aura colour (`Config.PlantAuras.TileRing`), since the outline can't draw in those little pictures. Changes S22 and S23 screens (Selim's OK). Open question: Epic's ring is purple. See [[Pre-S24 fixes#S19-2 and S20-3 gate gap and tile ring fix (2026-11-18)]].

All 33 suites still pass.
