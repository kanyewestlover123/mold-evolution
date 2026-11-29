---
tags: [roblox, throw-seeds, milestone]
---

# Pre-S24 fixes

#roblox #throw-seeds #milestone

Problems found by the skill re-checks of earlier milestones, with the fix suggested for each. They get fixed **before S24 starts**, but only the ones Selim approves.

**2026-11-17: Selim said to do all the cheap ones.** Done: S19-1, S19-4, S19-7, S19-8, S19-9, S19-11, S20-1, S20-5, S20-8. **S19-5 (flicker) done the same day**, see [[#S19-5 flicker fix (2026-11-17)]]. **2026-11-18: S19-3 and S19-6 done, S17 and S7 parts included** (Selim said fix them), see [[#S19-3 and S19-6 colour fix (2026-11-18)]]. That fix found a new one, **S19-13** (pinks in other zones show mauve in the game's light). **2026-11-18: S20-2 and S20-4 done** (Selim said start them), see [[#S20-2 and S20-4 plant motion fix (2026-11-18)]]. **2026-11-18: S19-2 and S20-3 done** (Selim said do them), see [[#S19-2 and S20-3 gate gap and tile ring fix (2026-11-18)]]. That fix raised one question for Selim: Epic plants get a purple ring. Still waiting: S19-10, S19-12, S19-13, S20-6, S20-7. Results are in [[#Cheap fixes done (2026-11-17)]] at the bottom.

- Worktree: `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`, uncommitted.
- Rule for every fix: it must not break S21–S23, and every test suite must still pass afterwards.
- Plan: [[S17-S24 Twenty zones and 1000x cooler plan]]. Prompts for the re-checks: [[Skill check prompts S19 and S20]].

**Status key:** ⬜ waiting for Selim's OK · ❓ Selim needs to decide · ✅ fixed · ⏭️ skipped

---

## S19 zone art (skill check, 2026-11-17)

What was checked: [[S19 Zone art]] as the files are **now** (after S20–S23 changed some of them). Code notes: [[ZoneArt]].

**Skills used:** roblox-code, roblox-map, roblox-3d-model, roblox-vfx, roblox-animation, roblox-ui, roblox-texture-gen. Where a skill's own tools didn't fit, its checklist was applied by hand:
- **roblox-3d-model:** the zone models are built from parts in Blender, so its mesh pipeline doesn't apply. Its checklist was used on the models and the preview sheets.
- **roblox-vfx:** its simulator only reads its own effect files. S19's particles and lightning are made in code.
- **roblox-animation:** it works on R15/R6 characters. Windmills, gears and balloons are moved by code.
- **roblox-texture-gen:** used to review colours and materials only. Nothing was generated or applied.

**Skills not used:**
- **roblox-sfx:** no sounds until every milestone is done.
- **roblox-build-orchestrator:** it runs whole game builds, and this was a review.
- **roblox-skills-setup:** everything was already set up.
- **create-roblox-game:** it's for starting a new game.
- **Studio's built-in skills** (device simulator, performance profiling, scene analysis): available but not run. Selim to say if he wants them.

### Gates

| Check | Result |
|---|---|
| `rojo build` | ✅ passes |
| `check.luau` + all 33 test suites (S20–S23 included; s19_test says "S19 TEST PASSED") | ✅ all pass |
| selene on S19 files (settings file kept in a temp folder, nothing added to the project) | ⚠️ 0 errors, 2 warnings (an unused value in `ZoneArtClient`, a style hint in `ZoneDiscovery`). The only error in the whole project is in `PlantModels.lua` (S20), already listed below. |
| `stylua --check` | ⚠️ small line-wrap differences in S19 files. Same project-wide issue as S20. |

### Seen live in Studio Play (the window connected to Rojo, same code as disk)

- **Zone Map:** the found-zones value was set to 7 zones on the server. The board went from 1/20 to 7/20 as soon as the camera saw it, and tile 7 stamped in and settled.
- **Flyover** (zone test switch): 2.52 s. The name arrives at about 0.35 s, cash counts up, the pip lights at about 1.4 s, and the camera comes back normally. Slowest frame 23 ms. The rest of the HUD hides during it.
- **Far camera jump:**
  - hub: 109 parts
  - far end of the valley: 1,249 parts, 7 particle spots, 6 correct landmarks, slowest frame 19 ms
  - back to zone 6: 1,022 parts, correct landmarks, slowest frame 27 ms
  - no errors
- **Zones toured:** 7, 8, 9 and 11.
- **Not finished:** Studio's 3D view went white from zone 10 on (in Edit mode too). It's a Studio display problem, not the game. **Zones 10 and 12–20 and the Storm Plateau lightning were not seen live.** To finish: bring the Studio window to the front, not minimised, and ask Claude to finish the tour.
- Afterwards: no test switches left, Play stopped, `StudioMaxPower` still `false`.

### What turned out fine

- **Only the server decides found zones** (`ZonesFound`). Every client only reads it.
- **Models:** 96 models, 1,758 pieces. The biggest is the Sky Rainbow at 100 parts. None is too big to build in one frame.
- **Phone load:** the most parts on screen at once in zones 7–20 is 2,539. The overall peak is 4,921, near zones 1–6, and is mostly their ground.
- **Particles are cheap:** at most 57 particle spots and about 300 particles alive at once.
- **Skyline pieces** show over the cliff at low, medium and high flight heights.
- **No prop overlaps a distance sign.**

### Findings (most important first)

#### S19-1. The camera could get stuck if the flyover hits an error

- **File:** `src/StarterPlayerScripts/ZoneDiscovery.client.lua`
- **What's wrong:** the flyover waits for itself to finish with no time limit, and its safety net doesn't cover the part that moves the camera each frame. If anything goes wrong partway through, the camera stays frozen and the HUD stays hidden.
- **Why it matters:** it's unlikely, but nothing could undo it. Looks must never break the game.
- **Fix:** add a safety timer (a number in `Config.ZoneDiscovery`) that always gives the camera and HUD back.
- **Touches later milestones?** No.
- **Status:** ✅ fixed 2026-11-17. Each camera frame now runs inside a safety net: if it errors, the flyover ends. A safety timer also always ends it `Config.ZoneDiscovery.SafetySeconds` (3) after the normal 2.5 s. Either way the camera and HUD come back.

#### S19-2. A red maple pokes into the zone 9 gate

- **File:** `src/ReplicatedStorage/ZoneArt.lua` (where props are placed)
- **What's wrong:** a red maple at the start of Coral Lagoon sticks into the gate pillar and cap, and it shows on screen. The gap check measures from the middle of a prop and ignores how wide it is.
- **Why it matters:** a tree growing through a gate looks like a mistake.
- **Fix:** count the prop's width in the gap check, and add a test for it. Side effect: the props in that one spot get rearranged.
- **Touches later milestones?** No.
- **Status:** ✅ fixed 2026-11-18. The maple actually belonged to the end of Autumn Orchard and hung forward into the gate. Nothing got rearranged: 14 props near zone lines were removed and none of the other 5,577 moved. See [[#S19-2 and S20-3 gate gap and tile ring fix (2026-11-18)]].

#### S19-3. Lavender and purple colours (the no-purple rule)

- **Files:** `tools/s19_zone_models.py` (model colours), `tools/s19_test.luau` (colour test), `src/ReplicatedStorage/Config.lua` (zone colours)
- **What's wrong:**
  - **S19's own models:** the asteroid grass, geode and comet rock use a greyish lavender.
  - **The test:** it only catches strong purple, so pale lilac slips through.
  - **Not S19:** the Moon Meadow, Dreamland and Asteroid Reef ground and cliff colours come from S17. Under the thunderstorm and meteor-shower weather tints (S7), pink and grey zones read as purple.
- **Why it matters:** the rule is bright and blocky, with no purple.
- **Fix:** change S19's lavender to a cool blue-grey and make the test stricter. The S17 and S7 colours change only if Selim says so.
- **Touches later milestones?** S17 and S7, only if Selim wants those changed too.
- **Status:** ✅ fixed 2026-11-18, S17 and S7 parts included. See [[#S19-3 and S19-6 colour fix (2026-11-18)]].

#### S19-4. The flyover zone name shows as a hollow black outline before it stamps in

- **File:** `src/StarterPlayerScripts/ZoneDiscovery.client.lua`
- **What's wrong:** before the stamp the letters are hidden, but their black outline isn't.
- **Why it matters:** for a moment the title looks broken.
- **Fix:** hide the outline too until the stamp. S21's smaller text size stays as it is.
- **Touches later milestones?** No.
- **Status:** ✅ fixed 2026-11-17. The "NEW ZONE DISCOVERED!" line is now hidden with its outline until the stamp. Seen live: hidden before the stamp, shown after.

#### S19-5. Possible flicker on 38 of the 96 zone models

- **File:** `tools/s19_zone_models.py` (rebuilds `src/ReplicatedStorage/ZoneArtData.lua`)
- **What's wrong:** some models have two differently coloured surfaces sitting exactly on top of each other. Examples: the red barn, clock tower, cloud castle, world tree, crater and koi pond.
- **Why it matters:** Roblox can draw these as flicker when the camera moves (roblox-map's checklist). Not confirmed live, because of the white screen.
- **Fix:** nudge those surfaces apart slightly in the model script and add a check for it. This rebuilds the zone model data file, so the before and after are compared.
- **Touches later milestones?** No.
- **Status:** ✅ fixed 2026-11-17. A full check found **54** models, not 38 (850 pairs of faces, using roblox-map's own flicker rule). All fixed; the other 42 models are unchanged byte for byte. Details in [[#S19-5 flicker fix (2026-11-17)]].

#### S19-6. Dreamland is hard to read, and its landmark barely shows

- **Files:** `tools/s19_zone_models.py` (Sleeping Creature colours); `src/ReplicatedStorage/Config.lua` (Dreamland ground, S17)
- **What's wrong:** Dreamland is nearly all pale lavender-white. The pale blue Sleeping Creature landmark barely stands out and sits behind the big zone name. Sky Garden is very white, with one dark grey cliff face (S17 shapes).
- **Why it matters:** the landmark is meant to be the zone's "wow".
- **Fix:** give the Sleeping Creature a stronger colour. The pale ground (S17) changes only if Selim says so.
- **Touches later milestones?** S17, only if Selim wants it.
- **Status:** ✅ fixed 2026-11-18, the S17 ground included. Sky Garden's whiteness and grey cliff face were not changed (not part of the fix). See [[#S19-3 and S19-6 colour fix (2026-11-18)]].

#### S19-7. The S19 test checks less than the milestone note says

- **Files:** `tools/s19_test.luau`, [[S19 Zone art]]
- **What's wrong:**
  - The part limit (1,800) is counted per zone, not for everything a phone draws at once.
  - The note says the test checks the landmarks' line of sight. It only checks their height.
- **Why it matters:** a later change could push the real phone load up without the test noticing.
- **Fix:** add a whole-phone count to the test and correct the note's wording.
- **Touches later milestones?** No.
- **Status:** ✅ fixed 2026-11-17. s19_test now also counts everything one phone has loaded at once, all zones together (streamed ground, far ground, props in view, landmarks and skyline pieces in range). It's 6,741 parts today, near zone 3 (most of it is the zones 1–6 ground). The limit is `Config.ZoneArt.PhoneBudget` = 7,500. The S19 note now says "height and distance" instead of "line of sight".

#### S19-8. Two flyover numbers aren't in Config

- **File:** `src/StarterPlayerScripts/ZoneDiscovery.client.lua`
- **What's wrong:** the camera's field of view (70) and its position when it comes back are written into the code.
- **Why it matters:** CLAUDE.md says every number goes in Config.
- **Fix:** move both into `Config.ZoneDiscovery`, keeping the same values.
- **Touches later milestones?** No.
- **Status:** ✅ fixed 2026-11-17. Now `Config.ZoneDiscovery.ReturnFov` (70), `ReturnUp` (6), `ReturnBack` (14) and `ReturnLookUp` (2), same values as before. Seen live: field of view 70, camera 13 studs from the character.

#### S19-9. The TOUR button stays on screen during the flyover

- **File:** the valley tour button script (`ValleyTour`)
- **What's wrong:** the rest of the HUD hides during the flyover, but the TOUR button doesn't. It can't be tapped.
- **Why it matters:** it only spoils the look.
- **Fix:** hide it during the flyover like the rest of the HUD.
- **Touches later milestones?** Yes, if the button was added after S19. It only changes when the button hides.
- **Status:** ✅ fixed 2026-11-17. The button hides whenever another camera move has the screen, and comes back after. Only when it shows has changed. Seen live.

#### S19-10. Zone names on the Zone Map can't be read from the plots

- **File:** `src/StarterPlayerScripts/ZoneMap.client.lua`
- **What's wrong:** the zone names on the tiles are about 3 studs tall, seen from about 200 studs away. The title and the "?" marks read fine.
- **Why it matters:** S21 made zone text smaller on purpose, so this isn't an S19 mistake.
- **Fix, if wanted:** bigger names on the board only.
- **Touches later milestones?** Yes (S21).
- **Status:** ❓ Selim to decide

#### S19-11. The Blender preview sheets are too dark to judge colours

- **File:** `tools/s19_blender_zones.py` (pictures only, not the game)
- **What's wrong:** the review pictures in `References/Images/S19/blender/` are dark and muddy, so they can't show whether the bright colours are right. The comet rock is just a 2-part box.
- **Why it matters:** the model check relies on these pictures.
- **Fix:** brighten the render lighting and the background, and render the sheets again.
- **Touches later milestones?** No.
- **Status:** ✅ fixed 2026-11-17. Bright white sky light, a soft fill light, and every model on a mid sky-blue tile so white clouds still stand out. All 96 re-rendered and the 14 sheets remade. The models themselves didn't change (the comet rock is still a 2-part box).

#### S19-12. Small speed waste

- **Files:** `src/StarterPlayerScripts/ZoneArtClient.client.lua`, `src/ReplicatedStorage/ZoneArt.lua`
- **What's wrong:** after a big camera jump, landmarks get redrawn even when they're about to be hidden. One breathing animation moves its parts twice a frame.
- **Why it matters:** it doesn't show up in frame times (slowest 27 ms), so it's a tidy-up only.
- **Fix, optional:** skip landmarks that are about to hide, and move the breathing parts once.
- **Touches later milestones?** No.
- **Status:** ❓ Selim to decide

#### S19-13. Pinks in other zones show mauve in the game's normal light (found 2026-11-18)

- **Files:** the game's lighting (`Lighting`: blue sky light, blue haze, the `SiegeColor` saturation boost, from S10/S11), or the pink colours in `tools/s19_zone_models.py` and `Config.Bands` (S17)
- **What's wrong:** on screen, red drops against blue: about 20% on a sunlit face and 37% in shade (measured from Studio captures in Dreamland). Pale pink (255, 200, 225) showed as lilac (229, 212, 230) in sun and (161, 155, 193) in shade. Pale yellow showed grey-green. Working from those numbers, pinks in Sky Garden, Coral Lagoon, Candy Canyon, Blossom Hills, Crystal Cliffs, Rainbow Falls and Genesis Grove would also look mauve. So would the Candy Canyon ground and the Blossom Hills cliff tops, and the Lava Gardens ground (zone 6) looks grey-purple.
- **Seen live?** Only in Dreamland, where it's now fixed. Candy Canyon and Coral Lagoon couldn't be checked: Studio's 3D view went white.
- **Why it matters:** the no-purple rule. Players would see lilac where the art is pink.
- **Fix, two options:**
  1. Recolour those pinks warmer and stronger, the way Dreamland was done (zone art only, earlier zones look the same).
  2. Warm the lighting slightly so the whole game stops leaning blue. One change fixes every zone, but every zone's look shifts a little, zones 1–6 included.
- **Touches earlier milestones?** Option 1: S17 and S19. Option 2: S10/S11 lighting.
- **Status:** ❓ Selim to decide

#### Later, not before S24: formatting and lint

- **Files:** S19 files, as part of the whole project
- **What's wrong:** two selene warnings (unused values in `ZoneArtClient` and `ZoneArt.zapOf`, a style hint in `ZoneDiscovery`) and a few stylua line-wrap differences.
- **Why it matters:** this doesn't change the game.
- **Fix:** do it in the same project-wide formatting pass as S20, after the last milestone.
- **Status:** ⏭️ later

#### Note: two files were rebuilt by mistake during the check

While reviewing, Claude ran `tools/s19_zone_models.py` and `tools/s19_export_zones.py` again. `ZoneArtData.lua` came out byte for byte the same as the S19–S23 backups. `assets/s19/zones.json` was rewritten with the same content, and the game doesn't read it. Only the file dates changed.

---

## S20 plant art (skill check, 2026-11-17)

What was checked: [[S20 Plant art]] as the files are **now** (after S21–S23 changed some of them). Code notes: [[Plant art]].

**Skills used:** roblox-code, roblox-vfx, roblox-animation, roblox-3d-model, roblox-ui, roblox-texture-gen. Where a skill's own tools didn't fit, its checklist was applied by hand:
- **roblox-vfx:** its simulator only reads its own effect files, and S20's effects are made in code.
- **roblox-animation:** it works on R15/R6 characters in Blender, and plants are moved by code.
- **roblox-3d-model:** its mesh pipeline doesn't apply, because the plants are built from parts.
- **roblox-texture-gen:** used to review the materials only. Nothing was generated or applied.

**Skills not used:**
- **roblox-sfx:** no sounds until every milestone is done.
- **roblox-map:** S20 didn't touch the map.
- **roblox-build-orchestrator:** it runs whole game builds, and this was a review.
- **roblox-skills-setup:** everything was already set up.
- **create-roblox-game:** it's for starting a new game.

### Gates

| Check | Result |
|---|---|
| `rojo build` | ✅ passes |
| `check.luau` + all 33 test suites (S21, S22 and S23 included) | ✅ all pass |
| selene (settings file kept in a temp folder, nothing added to the project) | ⚠️ 1 error and 514 warnings. The error dates from before S20 (an S3/S11 colour line where two branches do the same thing; harmless). Almost all warnings are the project's one-line coding style. |
| `stylua --check` | ❌ 68 of 69 script files have never been auto-formatted. This covers the whole project, not just S20. |

### Seen live in Studio Play (the window connected to Rojo, same code as disk)

- A test garden of 22 plants (zones 18–20 and one Infinite), on this Play screen only: nothing was sent to the server or saved.
- Dancing in a meteor shower and in rain (the rain was on this screen only).
- The Index on Genesis Grove.
- No script errors, only the old sound-ID warnings.
- Afterwards the test plants were removed and Play was stopped. `StudioMaxPower` is still `false`.

### What turned out fine

- **The Blender plants rebuild exactly.** Running the Python again makes `PlantArtData.lua` byte for byte the same.
- **Part budget.** The heaviest plant in the garden is 81 parts, under the 100 limit. The 22-plant garden is 1,112 parts.
- **Particles are cheap.** At most about 18 particles are alive per plant at once. They're only on near the camera, all images are our own uploads, glow stays low on the bright world, and none are Neon.
- **Outlines.** Roblox can stop drawing outlines when too many are on screen. 54 were tested at once and all drew on this PC. Phones are still unknown.
- **Big scripts.** Config (281k characters) and PlantArtData (247k) are over the size the VFX skill warns about, but Studio holds both in full.

### Findings (most important first)

#### S20-1. A typo in Config can freeze every plant in the garden

- **File:** `src/StarterPlayerScripts/PenClient.client.lua` (where each garden plant is built)
- **What's wrong:** the S20 extras (zone material, tier aura, particles) run with no safety net. If a material name in `Config.PlantMaterials` is misspelled, building that plant fails on every frame. Every plant after it in the list stops moving.
- **Why it matters:** CLAUDE.md and roblox-code both say looks must never break the game, and Selim tunes Config by hand.
- **Fix:** if the S20 extras fail, skip just those and draw the plain plant (the reveal already works this way). A wrong material name falls back to Plastic.
- **Touches later milestones?** No.
- **Status:** ✅ fixed 2026-11-17. If the aura or particles fail, that plant is drawn plain and the rest of the garden keeps moving. A misspelled material name now warns once and uses Plastic. Seen live: "Glasss" built the plant with a warning instead of an error.

#### S20-2. The weather dance starts and stops with a jump

- **File:** `src/StarterPlayerScripts/PenClient.client.lua`
- **What's wrong:** when a dance starts or ends, the plant snaps in one frame: it twists up to 26°, its arms jump up to about 60°, and it hops up to about 1 stud.
- **Why it matters:** roblox-animation treats a one-frame snap as a defect. Since S22 (dance 4 seconds out of every 12), this happens twice every 12 seconds per plant during weather. The snap itself is S20 code. S22's change on purpose made it more frequent, and that change stays.
- **Fix:** ease into and out of the dance over about 0.3 seconds. The time goes in `Config.PlantIdle`.
- **Seen live?** Found by reading the code. Studio only ran at 15 frames a second in the background, too slow to film it frame by frame.
- **Status:** ✅ fixed 2026-11-18. Eases in and out over `Config.PlantIdle.DanceEase` (0.3 s). See [[#S20-2 and S20-4 plant motion fix (2026-11-18)]].

#### S20-3. In the Index and My Plants, the 4th and 5th rarest plants of a zone show no aura

- **Files:** `src/StarterPlayerScripts/ProgressUi.client.lua` (Index, S23 layout) and `src/StarterPlayerScripts/CritterUi.client.lua` (My Plants portraits, S22)
- **What's wrong:** for those two places the aura is just an outline, and outlines don't draw inside these little 3D pictures. Seen live: Bloom of Ages and Worldvine Warden look plain. The 6th and 7th rarest show their stars and halo correctly.
- **Why it matters:** players can't see those plants are rare on these screens. The screens belong to S22 and S23, so this needs Selim's OK.
- **Fix:** give those tiles a thin coloured border in the plant's rarity colour, and stop making the outline that never shows.
- **Status:** ✅ fixed 2026-11-18 (Selim said do it). Every found plant with an aura gets the ring, not only the 4th and 5th. ❓ Epic plants' ring is purple: see [[#S19-2 and S20-3 gate gap and tile ring fix (2026-11-18)]].

#### S20-4. Plants can whip around when you're behind them

- **File:** `src/StarterPlayerScripts/PenClient.client.lua`
- **What's wrong:** the turning maths barely moves when the target is right behind the plant, then spins it round in a frame or two. This is older code, but S20's "look at the owner" makes it happen often.
- **Why it matters:** it looks like a glitch instead of a turn.
- **Fix:** turn at a steady, limited speed, with the speed in Config.
- **Status:** ✅ fixed 2026-11-18. Turns at most `Config.GardenArt.TurnMaxDegrees` (270° a second). Measuring the old code showed it a bit differently than written above: from right behind it sat almost still for about half a second, then swung fast, and from *exactly* behind it never turned round at all. See [[#S20-2 and S20-4 plant motion fix (2026-11-18)]].

#### S20-5. Garden effects switch on and off at the wrong spot

- **File:** `src/StarterPlayerScripts/PenClient.client.lua`
- **What's wrong:** the 65-stud cutoff for auras and particles (`Config.PlantFx.Distance`) is measured from the plant's home box, not from where it stands. Since S22, plants roam the whole 60-stud garden.
- **Why it matters:** effects can be off on a plant close to you, or on for one far away.
- **Fix:** measure from where the plant is now. It's a one-word change.
- **Status:** ✅ fixed 2026-11-17. Measured from where the plant stands now.

#### S20-6. The colour-changing aura on Infinite plants turns lilac part of the time

- **File:** `src/ReplicatedStorage/PlantModels.lua`
- **What's wrong:** the colour cycles through the whole rainbow (`Config.PlantAuras.CycleRate`), so it spends part of each loop on lilac and purple.
- **Why it matters:** the no-purple rule is about menus, but Selim may want it for plants too.
- **Fix, if wanted:** skip the purple part of the cycle, with the hue range in Config.
- **Status:** ❓ Selim to decide

#### S20-7. Golden plants in zones 7–20 take on their zone's material

- **File:** `src/ReplicatedStorage/PlantModels.lua`
- **What's wrong:** a Golden plant from those zones is drawn in its zone's material (sand, wood or see-through glass) with a gold tint, instead of shiny gold like zones 1–6. Not seen live.
- **Why it matters:** Golden might not look as golden in late zones.
- **Fix, if wanted:** Golden plants always use a shiny gold material (Foil), set in Config.
- **Status:** ❓ Selim to decide

#### S20-8. The part-budget test skips two things

- **File:** `tools/s20_test.luau`
- **What's wrong:** it doesn't count the S22 pedestal (+1 part) or the Wet weather drops (+3 parts). The worst real case is 84 parts, still under 100.
- **Why it matters:** the test says 80 when the real worst case is 84, so it could miss a plant that goes over later.
- **Fix:** count both in the test.
- **Status:** ✅ fixed 2026-11-17. The test now builds every plant in every weather look (Wet, Shocked, Starry) and adds the pedestal for the 3 rarest of each zone. Worst case: Singularity Sprout, 84 parts (limit 100).

#### Later, not before S24: formatting and lint

- **Files:** the whole project
- **What's wrong:** stylua says 68 of 69 files aren't formatted. selene finds 1 old error and style warnings. A few small items are in S20 files: a reused name (`placed`) in `PenClient`, and unused or reused names in `CritterUi` and `ProgressUi`.
- **Why it matters:** this doesn't change the game, but formatting would touch every file at once.
- **Fix:** one formatting pass of its own after the last milestone, with a real `selene.toml` added then (with Selim's OK).
- **Status:** ⏭️ later

---

## Cheap fixes done (2026-11-17)

- **Where:** worktree `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`, still **uncommitted**. The code from before these fixes is in `build/pre-s24-fixes-backup/` (`src` and `tools`).
- **Files changed:**
  - `ZoneDiscovery.client.lua`, `ValleyTour.client.lua`, `PenClient.client.lua`, `PlantModels.lua`, `Config.lua`
  - `tools/s19_test.luau`, `tools/s20_test.luau`, `tools/s19_blender_zones.py`, `tools/s19_sheets.py`
- **New Config numbers:**
  - `Config.ZoneDiscovery`: `SafetySeconds`, `ReturnFov`, `ReturnUp`, `ReturnBack`, `ReturnLookUp`
  - `Config.ZoneArt`: `PhoneBudget`

### Gates

| Check | Result |
|---|---|
| `rojo build` | ✅ passes |
| `check.luau` + all 33 test suites | ✅ all pass (they passed before the changes too) |
| selene on every changed file | ✅ no new warnings or errors (same counts as the backup) |
| `stylua --check` | ⏭️ not run as a gate. The whole project still needs its one formatting pass later. |

### Seen live in Studio Play (the window connected to Rojo)

- **Flyover (zone 9, then zone 11):**
  - the title was hidden until the stamp
  - the TOUR button was hidden during the flyover and came back after
  - the camera came back to the character: field of view 70, 13 studs away, CameraBusy off
  - it lasted 2.54 s
- **A forced error inside the flyover could not be tested live.** Studio's test commands run their own copy of the modules, so a broken value can't reach the running flyover. The safety net is checked by reading the code only.
- **Misspelled plant material:** the plant built and showed a warning instead of an error.
- **Afterwards:** no script errors, only the old sound-ID warnings. Test switch cleared, Play stopped, `StudioMaxPower` still `false`.

## S19-5 flicker fix (2026-11-17)

Selim asked for S19-5 after the cheap fixes.

- **Where:** worktree `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`, still **uncommitted**. Before copies of `ZoneArtData.lua`, `zones.json`, `s19_zone_models.py` and `s19_test.luau` are in `build/s19-5-before/`.
- **Skills used:**
  - **roblox-map:** its flicker check (P10) is where this finding came from. It counts two faces closer than 0.06 studs as the same plane. Claude's first try nudged by only 0.04, which roblox-map would still call flicker, so the nudge was raised to at least 0.1 (see below).
  - **roblox-code:** all four gates (rojo build, the Lune tests, selene, stylua).
- **Skills not used:**
  - **roblox-3d-model:** its mesh pipeline doesn't fit models built from parts. The Blender sheets weren't re-rendered.
  - **roblox-ui, roblox-vfx, roblox-animation, roblox-texture-gen:** nothing here is UI, effects, animation or textures.
  - **roblox-sfx:** no sounds yet.
  - **roblox-build-orchestrator, create-roblox-game, roblox-skills-setup:** they're for whole-game builds, new games and setup. None fit a single fix.
- **What was wrong:** the first estimate (38 models) was by hand. A real check of every face found **54 of 96 models** with **850 pairs** of different-looking faces in the same spot (within roblox-map's distance). The biggest were the Sky Rainbow (its colour bands), the Candy Gate and the Hill Tower.
- **The fix (new `tools/s19_flicker.py`):**
  - It finds every pair: same direction, same plane, overlapping, moving together, and different in colour, material or studs.
  - The smaller piece's face moves by a hair: 0.1 studs on small props, growing with size up to 0.25 studs on the huge landmarks (so they don't flicker from far away either). Models can be placed as small as 0.68×, so the check counts 0.09 studs as "same plane". That's still over roblox-map's 0.06 once placed.
  - When several pieces share one plane (like the 7 steps of the barn roof), the biggest stays put and the others take turns. Neighbours that look different always end up apart, and most pieces move only once.
  - A face is pushed out, unless out would land on yet another face. Then it's pulled in instead. (Without this, the Genesis Sprout's gold tip went from 0.6 to 1.0 studs wide.)
  - `s19_zone_models.py` runs it on every build, so new models can't bring flicker back.
  - These numbers are authoring settings inside the tool, not game settings, so they aren't in Config.
- **New check:** `tools/s19_test.luau` now checks the shipped `ZoneArtData.lua` with Roblox's own maths. On the old file it fails (850 pairs in 54 models). On the new file it passes (0).
  - It caught one pair the tool had missed (the Candy Gate hooks), because the data file keeps turns to 3 decimals. The tool now checks at that same precision.

### Before and after, all 96 models

| | Result |
|---|---|
| Models with no change at all | **42**, byte for byte the same in `ZoneArtData.lua` |
| Models changed | 54: 404 faces moved |
| Same pieces, names, colours, materials, turns, animations, particles | ✅ all 96 |
| Part count | 1,758 before and after |
| Biggest change to one piece | 0.5 studs, on the 374-stud World Tree (0.25 per side). On small props at most 0.3 (petal patch, barn), mostly 0.1–0.2 |
| Biggest change to a model's measured size | 0.25 studs |
| Running the model script again | gives the same file |

### Gates

| Check | Result |
|---|---|
| `rojo build` | ✅ passes |
| `check.luau` + all 33 test suites | ✅ all pass |
| selene on `s19_test.luau` | ✅ same 2 old warnings as before, nothing new |
| stylua on `s19_test.luau` | ✅ same differences as before (the project-wide pass is still for later). The new code is formatted |
| Flicker report on the new data | ✅ 0 of 96 models |

### Seen live in Studio (Edit view, the window connected to Rojo)

- **The white screen didn't happen this time.** Studio's 3D view drew fine.
- Fixed models were built from the new data high above the map and looked at up close: red barn, clock tower, Sky Rainbow, koi pond, biome rock, petal patch, Genesis sprout and Big Moon. On the first try also the cloud castle, crater, candy gate and golden tree.
- Every seam was sharp with no noisy pattern: the barn roof steps and white corners, the clock ticks, the rainbow's colour bands, the grass and snow on the biome rock, the candy cane stripes.
- Pictures: [[References/Images/S19/S19-5_after_barn_and_clock_tower.jpg|barn and clock tower]], [[References/Images/S19/S19-5_after_sky_rainbow.jpg|Sky Rainbow]], [[References/Images/S19/S19-5_after_candy_gate.jpg|candy gate]], [[References/Images/S19/S19-5_after_biome_rock_koi_pond.jpg|biome rock and koi pond]], [[References/Images/S19/S19-5_after_sprout_and_petals.jpg|sprout and petals]].
- The test models were deleted afterwards. The place was not saved.
- **Not done:**
  - The flicker was never filmed *before* the fix, so this shows the fixed models look right, not a side-by-side.
  - Moving-camera flicker on a real phone still needs Selim's playtest.
  - Zones 10 and 12–20 still haven't had a live Play tour.
  - The Blender preview sheets weren't re-rendered (changes of 0.1–0.25 studs don't show there).

## S19-3 and S19-6 colour fix (2026-11-18)

Selim said: fix S19-3 and S19-6, S17 and S7 parts included.

- **Where:** worktree `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`, still **uncommitted**. The files from before this fix are in `build/s19-3-6-before/` (Config, ZoneArtData, zones.json, the model script, the test, the .blend and the 10 old renders).
- **Skills used:**
  - **roblox-map:** its lighting facts (a colour-correction tint multiplies the whole screen, blue light makes things look bluer). Following its "look at a capture and read the colours" approach, colours were measured from the live captures.
  - **roblox-code:** all four gates.
  - **roblox-3d-model:** its "render after recolouring" step. The 10 recoloured models were re-rendered in Blender and their sheets remade.
- **Skills not used:**
  - **roblox-texture-gen:** nothing was textured.
  - **roblox-ui, roblox-vfx, roblox-animation:** no menus, effects or animation changed. (The weather banner's colour is a Config number only.)
  - **roblox-sfx:** no sounds yet.
  - **roblox-build-orchestrator, create-roblox-game, roblox-skills-setup:** they're for whole-game builds, new games and setup.

### What changed

| What | Before | After |
|---|---|---|
| Geode shell (Crystal Cliffs, S19) | greyish lavender | cool blue-grey |
| Asteroid rock, comet rock, space coral base (Asteroid Reef, S19) | greyish lavender | cool blue-grey |
| Space coral pink stalk | (255, 150, 200), showed mauve | warm pink (255, 140, 160) |
| Sleeping Creature (Dreamland landmark, S19) | white and pale blue; nightcap and Zzz pale blue | sky-blue cloud body, yellow and white nightcap, yellow Zzz |
| Dreamland pink and yellow (pillows, stars, blush, giant star) | pale pink (255, 200, 225) and pale yellow (255, 240, 180): showed lilac and grey-green | warm pink (255, 150, 165), clear yellow (255, 220, 100) |
| Moon Meadow ground, cliffs, name colour (S17) | lavender | silver-blue |
| Asteroid Reef and Crystal Cliffs cliff dirt (S17) | lilac | blue-grey |
| Dreamland ground, cliffs, name colour (S17) | pale pink, lilac, purple | mint ground, pale yellow cliff tops, peach cliff sides, pink name |
| Rain screen tint (S7) | (225, 238, 250), leaned blue | (230, 238, 244) |
| Thunderstorm screen tint and haze (S7) | blue (217, 225, 246), haze (146, 164, 193) | near grey (224, 226, 230), haze (165, 172, 182) |
| Meteor Shower banner, screen tint, haze (S7) | all lilac | orange banner, warm tint, peach haze (a gold evening) |

- 10 of the 96 zone models changed, **colours only**: same pieces, sizes, positions, animations and particles. The other 86 are byte for byte the same.
- All the numbers above are in `Config.lua` (zones and weather) or `tools/s19_zone_models.py` (model colours, as for every S19 model).

### Stricter test (`tools/s19_test.luau`)

- "No purple" now also catches pale lilac. The old rule only caught strong purple.
- It checks each zone name colour, each weather colour, and every zone 7–20 colour under each weather's screen tint.
- New: zones 17–19 must not turn lilac in the game's sunlight. This uses the measured change (red ×0.89, blue ×1.07). Zones 7–16 and 20 aren't in it yet, see S19-13.
- On the old files the test **fails** and names every problem, including rain turning Candy Canyon purple, which nobody had noticed. On the new files it passes.

### Gates

| Check | Result |
|---|---|
| `rojo build` | ✅ passes |
| `check.luau` + all 35 test files (33 suites, the index sim and pacing) | ✅ all pass |
| selene on `s19_test.luau` and `Config.lua` | ✅ same as before (2 old warnings in the test, 0 in Config) |
| stylua on `s19_test.luau` | ✅ same differences as before; the new code is formatted. Config shows 2 more lines, from one new comment line in the project's one-line style (left for the formatting pass) |
| Line endings | ✅ kept as they were (one edit had switched them; caught by stylua and put back) |

### Seen live in Studio Play (the window connected to Rojo)

- **Dreamland, first pass:** the ground was the new mint and the sky-blue creature stood out clearly from far down the valley, in a thunderstorm and in clear weather. Pictures: [[References/Images/S19/S19-6_live_creature_in_thunderstorm.jpg|thunderstorm]], [[References/Images/S19/S19-6_live_creature_clear_first_pass.jpg|clear]].
- **The same captures showed a problem:** the pink pillows and stars still looked lilac and the yellow ones grey-green, up close and in sun ([[References/Images/S19/S19-3_live_pale_pink_reads_lilac.jpg|close-up]]). The colours were measured from the picture, which is how the game's blue-leaning light was found (S19-13). Dreamland's pastels were then made warmer and stronger, and the sunlight check was added to the test.
- **Not seen live:** the second pass (warmer pinks and yellows, greener mint, stronger peach cliffs, warmer coral), Moon Meadow, Asteroid Reef, and the new weather tints on screen. Studio's 3D view went white everywhere, even at the spawn. It looks like the Studio window was minimised. The second pass was checked in the Blender sheets instead ([[References/Images/S19/blender/zone19.png|Dreamland]], [[References/Images/S19/blender/zone18.png|Asteroid Reef]], [[References/Images/S19/blender/zone12.png|Crystal Cliffs]]): no lilac left.
- **Afterwards:** Play stopped, test weather cleared, nothing saved. The test character was only moved inside Play.
- **The .blend file** still holds the old colours for those 10 models. Rendering only some models overwrites it with just those models, so the full file was put back. A full Blender run updates it.

### To check in the playtest

1. Dreamland: the Sleeping Creature should stand out from far away; pillows and stars should look pink and yellow, not lilac or green.
2. Moon Meadow and Asteroid Reef: silver-blue and blue-grey, with no lavender.
3. Each weather in a pink zone (Candy Canyon, Blossom Hills): rain and thunderstorm should only look greyer, not purple. Meteor shower should look warm, with an orange banner.
4. Decide S19-13.

## S20-2 and S20-4 plant motion fix (2026-11-18)

Selim said start S20-2 and S20-4.

- **Where:** worktree `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`, still **uncommitted**. The files from before this fix are in `build/pre-s24-s20-2-4-before/` (PenClient and Config).
- **Skills used:**
  - **roblox-code:** its rule to put pure maths in its own module with a test that runs without Studio, plus all four gates.
  - **roblox-animation:** its rule that a one-frame jump is a defect, used as the pass/fail line in the new test and the live check. Its Blender tools weren't used: they make character animations, and plant motion is done in code.
- **Skills not used:**
  - **roblox-vfx, roblox-ui, roblox-map, roblox-3d-model, roblox-texture-gen:** no effects, menus, map, models or textures changed.
  - **roblox-sfx:** no sounds yet.
  - **roblox-build-orchestrator, create-roblox-game, roblox-skills-setup:** they're for whole-game builds, new games and setup.

### What changed

| What | Before | After |
|---|---|---|
| Dance start and end (S20-2) | twist, arms and hop jumped in one frame | eases in and out over `Config.PlantIdle.DanceEase` = **0.3 s**, with a smooth start and finish. 0 brings back the old snap |
| Turning (S20-4) | blended the facing toward the target: from right behind it barely moved, then swung fast; from exactly behind it never turned | turns the short way round at no more than `Config.GardenArt.TurnMaxDegrees` = **270° a second** (about 0.7 s to turn right round). Small turns still ease in and settle. 0 brings back the old way |

- Both kinds of turn use it: turning to walk, and turning to look at the owner, a visitor or a new plant.
- The maths is in a new module, `src/ReplicatedStorage/PlantMotion.lua`. It has no Roblox objects in it, so it can be tested outside Studio. Notes: [[PlantMotion]].
- No server change. The S21–S23 garden behaviour (roaming, dance 4 s of every 12, look at a new arrival, waves, floating) is the same apart from the smoothing.

### New test: `tools/pre_s24_motion_test.luau`

It plays the plant maths frame by frame at **60 and at 15 frames a second**, the check the S20 review couldn't do in Studio.

| Check | Old code | Now |
|---|---|---|
| Biggest one-frame twist at the start or end of a dance, 60 fps | 0.45 (26°) | 0.039 (2.2°) |
| Biggest one-frame arm jump, 60 fps | 1.12 | 0.096 |
| Biggest one-frame hop jump, 60 fps | 0.45 studs | 0.044 studs |
| Same three at 15 fps | 0.45 / 1.11 / 0.45 | 0.15 / 0.37 / 0.17 (mostly the dance's own movement at 15 fps) |
| Turning round from 0.5° off straight behind, 60 fps | barely moves for 0.57 s, then up to 6° a frame | turns from the first frame at a steady 4.5° a frame, done in about 1 s |
| Same at 15 fps | barely moves for 0.33 s, then up to 29° a frame | steady 18° a frame |
| Exactly behind | never turns round | turns round |
| Owner walking round a plant 5 studs away at full walk speed | | never over the limit; trails by up to 40° |

- The test also **fails on the old code**: it runs the same checks with `DanceEase = 0` and the old turning maths and expects them to break, so it can't pass by checking nothing.
- It also checks that PenClient really uses the new maths and that the old blend is gone.

### Gates

| Check | Result |
|---|---|
| `rojo build` | ✅ passes |
| `check.luau` + all 36 test files (34 suites, the index sim and pacing) | ✅ all pass |
| selene | ✅ PlantMotion clean. The new test has the same `_G` warning every test file has. PenClient went from 21 warnings to 19. Config 0 |
| stylua | ✅ PlantMotion and the new test are formatted. PenClient and Config keep the project's one-line style, as before (the formatting pass is still for later) |

### Seen live in Studio Play (the window connected to Rojo)

- 4 test plants were added on the player's side only (nothing saved). Then every real frame of the real garden was measured for 36 s at a steady **60 frames a second**: idle, a rain event (the dance switching on and off), after the rain, and with the player moved to the far side of the garden so the plants had to turn round.
- **Biggest one-frame turn:** 4.7° when turning round (the 270°/s limit is 4.5–4.7° a frame), and 7.3° during the dance (the dance's own twist plus the turn plus the ease, under the 7.9° those add up to). The old snap could be 26° in one frame.
- **Biggest one-frame height change:** 0.11 studs.
- No errors from the plant code. (The sound asset warnings are old.)
- **Not seen with eyes:** Studio's 3D view was white again (the UI and the rain banner drew). So this was measured, not watched. How it *feels* is for Selim's playtest.
- Play stopped, nothing saved.

### To check in the playtest

1. Start a weather event (or wait for one) and watch your garden: plants should slide into the dance and back out, with no jerk.
2. Walk round behind your plants: they should turn round smoothly to face you, never spin in a blink. If 270° a second feels too slow or too fast, change `Config.GardenArt.TurnMaxDegrees`.

## S19-2 and S20-3 gate gap and tile ring fix (2026-11-18)

Selim said do S19-2 and S20-3.

- **Where:** worktree `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`, still **uncommitted**. The files from before this fix are in `build/pre-s24-s19-2-s20-3-before/` (ZoneArt, ProgressUi, CritterUi).
- **Skills used:** roblox-code (all four gates; each new test fails on the old code). roblox-map's rule that props never cut into the level's own pieces was the pass line for S19-2.
- **Skills not used:** roblox-ui's spec builder (two small additions to S22 and S23 screens, not a new screen). roblox-vfx, roblox-3d-model, roblox-animation and roblox-texture-gen: no effects, models, animations or textures changed. roblox-sfx: no sounds yet.

### S19-2: props keep clear of the zone gates

- **What was really wrong:** the red maple belonged to the end of **Autumn Orchard** (zone 8), not Coral Lagoon. The rule kept a prop's middle 6.6 studs before the next gate and 22 after it, but the maple is wide enough to reach into the gate pillar from there.
- **Fix in `ZoneArt.lua`:** the same two gaps (`Config.ZoneArt.GateClear`, unchanged), measured from the edge of the prop instead of its middle. The check runs last, after the prop's random rolls, so the random numbers come out in the same order and **no other prop moves**.
- **Proof that nothing else moved:** every prop down the whole valley was listed before and after, with its model, position, turn and size:

| | Before | After |
|---|---|---|
| Props in the whole valley | 5,591 | 5,577 |
| Props that moved or changed | | **0** |
| Props removed | | 14, all within a few studs of a zone line |
| Props touching a real gate pillar, cap or beam | 1 (the red maple, gate 9) | **0** |

Removed: 2 cloud puffs, a red maple and a leaf pile (by gate 9), a candy cane, a lollipop, a candy bit, a blossom tree, a mist rock, a wind streamer, a wind-up flower, a crater, a comet rock and a space coral. Every zone keeps all its prop kinds.

- **Test:** `tools/s19_test.luau` has a new part, "No prop reaches into a zone gate". It checks every prop's edges against the gaps, and every prop against the 57 real gate pieces at the sizes `FlightFlair.buildGates` uses. On the old file it fails (14 in the gap, the maple in gate 9). Now it passes.

### S20-3: the aura shows in the Index and My Plants

- **Fix:** in both screens, a found plant with an aura gets a thin ring in its aura colour, just inside the tile's dark outline. The outline that never draws in those little 3D pictures is no longer made there. The garden, the reveal and the gate showcase still get their outline exactly as before.
- **Which plants:** every plant with an aura (plants 4 to 7 of each zone and every Secret: 80 plants). The 6th and 7th keep their stars and halo too, so the ring looks the same across a zone. Locked **???** tiles in the Index get no ring, so it gives nothing away.
- **Numbers:** `Config.PlantAuras.TileRing` = `{ Thickness = 3, Inset = 4 }` (pixels).
- **Code:** `PlantModels.auraColor` (the aura's colour, or nothing), a new `outline = false` option on `PlantModels.addAura`, a new `UiKit.ring`, and two small additions in `ProgressUi` (Index) and `CritterUi` (My Plants).
- **Test:** `tools/s20_test.luau` has a new part. It checks that the ring colour exists exactly when a plant has an aura, no outline is made inside the pictures, the garden keeps all 80 outlines, plants 4 and 5 of every zone get a ring, both screens draw it, and ??? tiles don't. Its screen checks fail on the old screens.

### ❓ For Selim: Epic plants get a purple ring

The ring uses the plant's aura colour, as the fix said. That colour is the rarity colour, and **Epic is purple** (180, 90, 255). **Infinite** starts magenta (255, 130, 230). So in zone 1, Clover Captain's tile has a purple ring. The garden already shows the same purple outline on the plant, but in a menu it goes against the no-purple UI rule. Choices:
1. **Swap them in the menus only** (suggested): Epic and Infinite rings use a non-purple colour from Config. The plant and the garden don't change.
2. **Keep it:** it's the plant's own colour, not a menu colour.

### Gates

| Check | Result |
|---|---|
| `rojo build` | ✅ passes |
| `check.luau` + all 36 test files (34 suites, the index sim and pacing) | ✅ all pass |
| selene (settings file in a temp folder, as before) | ✅ nothing new: ZoneArt 0 → 0, ProgressUi 65 → 65, CritterUi 59 → 59, no warning in the new lines of PlantModels or UiKit |
| stylua | ✅ nothing new (the same differences as before in all three files) |

### Seen live in Studio Play (the window connected to Rojo)

- **S19-2:** with the player moved to gate 9, the game built 25 props around it. The red maple at the end of Autumn Orchard is gone, and Roblox's own touch test found **no prop touching any of the gate's 19 parts**. Studio's 3D view was white again, so this was measured, not watched.
- **S20-3:** the test player was given all 7 zone 1 plants in the Index and 5 in My Plants (only in that Play session, nothing saved). Both screens drew the rings inside the dark outline: Clover Captain purple, Honeywheel gold, Tulip Tumbler red-pink, Dawn Duchess pale yellow. The three plain plants had none. The plant pictures themselves were blank because of the same white 3D view.
- No errors from the game's code. (The sound asset warnings are old.) Play stopped, nothing saved.

### To check in the playtest

1. Throw toward zone 9 and fly through the gate: no tree should poke into the pillars. Other gates should look the same, just with a little more room round them.
2. Open the Index on a zone where you've found its rarer plants, then My Plants: those tiles should have a coloured ring with the plant visible inside. Check on a phone that the ring doesn't cover the plant.

## When fixes are approved

1. Make only the approved fixes. Every new number goes in Config.
2. Rerun every gate: `rojo build`, `check.luau`, every test suite, selene and stylua.
3. Check live in Studio Play.
4. Mark each fix ✅ above, add a "Skill check" section to [[S20 Plant art]] (and [[S19 Zone art]]), and update [[Current state]] and [[Throw Seeds for Plants]].
5. Stop for Selim's playtest before S24.
