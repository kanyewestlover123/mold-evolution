---
tags: [roblox, siege-engine, throw-seeds]
---
# Config

> [!info] S1 (Throw Seeds) changes: `Config.Bands` are the six new zones (with `CliffTop`, `CliffDirt`, `Label`, `Props`, `LavaRivers`). `Config.Seeds` replaced `Config.WreckingBalls`. `Config.Castles` and `Config.BandCastleLooks` are gone. `Config.Launch` lost the slingshot settings and gained the hand throw (`WindupSeconds`, `ArmBackAngle`, `ArmThrowAngle`, `ArmResetSeconds`), `MaxFlightSeconds` (7) and `PerfectShake`. New `Config.Flight`: LUCK start/end (1.00X to 3.00X), zone flash time, "Next zone" time, the Best flag. New `Config.Testing.StudioThrowPower`. `Config.Map` has `ThrowSpotZ`, `ThrowLineZ`, and `BallBaseDiameter` is now the seed size (3). See [[S1 Strip and reskin]].

> [!info] S1 fix (2026-11-14): `Config.Launch` lost `ArmBackAngle`, `ArmThrowAngle` and `ArmResetSeconds`. `WindupSeconds` is now 0.8 (the spin throw: tap to release; the whole animation speeds up or slows down to match). New: `HideOthersWithin`, the close aim camera (`AimCameraBack` 9, `AimCameraUp` 3, `AimCameraSide`, `AimLookAhead`, `AimLookUp`), the throw camera swing (`ThrowCameraSwing`, `ThrowCamera` keys, `ThrowFovKick`). `Config.Map` has `ThrowStripDepth`, `LandingSideClear`, and new `ThrowSpotZ` (-5) and `ThrowLineZ` (-1.5). See [[ThrowAnimation]].

> [!info] Playtest 3 (2026-11-14): `ThrowCameraSwing` and `ThrowCamera` are gone. `WindupSeconds` now means only the fast snap (0.35); new `ThrowPauseSeconds` (0.6) is the still beat before it, so tap to release is the two added together. New: `TapFlash`, `TapFlashSeconds`, `Slash`, `PausePushIn`, `FrontShot` (On, Seconds, Distance, Drift, Up, Side, Fov), `WindStreaks`, `WindStreakSeconds`, `WindHaze`. `ThrowFovKick` now applies when the camera cuts to the chase. See [[ThrowAnimation]].

> [!info] S1 playtest 2 fix (2026-11-14): new `Config.Launch.HeldSeedScale` (0.35, size of the seed in your hand vs. its flying size) and `SeedGrowSeconds` (0.25, how fast it grows to flying size after release).

File: `src/ReplicatedStorage/Config.lua`. Every number in the game lives here, so you can tune things without touching code. Part of [[Siege Engine]].

To change something: open the file (in Studio it's **ReplicatedStorage > Config**, or edit the file here and Rojo pushes it), change the number, press Play.

| Section | What it controls |
| --- | --- |
| `Config.Map` | Map sizes: plot count and size, walkway width, front and back areas, valley length (5,500 since A1), the distance signs and prop spacing (A1), cliff heights, the shared launch pad and Sell stall, where each piece of a plot sits (crank station, UPGRADE banner, Ball Shop, pedestal, pen), cloud count, the biggest ball the pedestal shows (`PedestalBallMax`, M4). `Seed` reshuffles cliffs, trees and clouds. |
| `Config.Colors` | Every colour on the map. |
| `Config.Lighting` | Time of day, brightness, haze, colour boost. |
| `Config.Bands` | The 6 valley zones: name, start distance (0, 400, 1,000, 1,800, 2,800, 4,000 since A1), ground colours, side decoration. |
| `Config.Streaming` | A1: how often and how far ahead of the ball a phone asks for the map during a throw. (Streaming itself is switched on in `default.project.json`.) |
| `Config.WreckingBalls` | Balls 1 to 6: Luck (since the M3 playtest; no damage), size, price, colour, and since M4 the rarity tag on its shop card, its look and its landing effect. |
| `Config.Shop` | How dim the next ball on the pedestal is, how long the toasts stay, how close you must be to the shop and banner (M4). |
| `Config.CrankStations` | Stations 1 to 5: XP per rep, price, size, colours. |
| `Config.Crank` | Starting Crank Power (20), the range formula (80 + CP x 4 since A1), how far back the band pulls (M2), Crank Power per level (+5), XP per level (20, then x1.04 each level, since A1) and the top level (300). |
| `Config.Training` | Crank speed (slow to fast as Crank Power rises), the ring slack, the AFK stop (15 min), the 2x bubbles (every 8 to 15 s, 3 s to tap, 2x for 10 s, up to 4x), the LEVEL UP popup time (M4). |
| `Config.Launch` | Everything about a shot (M2): meter speed, the zones and their power, the gold Perfect band (and its LuckMultiplier), how the meter looks (`Meter`), free Perfect shots for new players, lag tolerance, pull time, flight times and arc height, skip delay, landing pause, crater size and time, coin bundles per band, camera shake, camera distances, whether you see other players' shots (`ShowOtherPlayersShots`), and how far the camera backs off for bigger balls (`CameraPerBallSize`, M4). |
| `Config.BandCastleLooks` | Castle colours, shape (Style) and size (Scale) per band. |
| `Config.Castles` | Where each band's castle stands, respawn time, the starter band, broken-piece timing (no HP since the M3 playtest). |
| `Config.Rarities` | Rarity names and colours (M3). |
| `Config.Mutations` | Golden, Giant, Rainbow: chance and income multiplier (M3). |
| `Config.Critters` | All 25 critters: band, rarity, income, roll odds (one weight each, boosted by ball Luck), and their look (M3). |
| `Config.CritterRelease` | The reveal (pop, camera pull-back, name typing, tap delay, white flash), the "1 in X" odds, carried critter size, which rarity gets a server-wide banner. |
| `Config.Pen` | Starting slots, Expand Pen slots and price, max slots, max critters owned, sell price, wander speed, how far outside the fence a tap to place still counts, the "TAP TO PLACE!" text. |
| `Config.Income` | Income tick, 4-hour offline cap (M3). |
| `Config.Save` | Saving on or off, the save name, autosave time (M3). |
| `Config.UI` | Panel colours and the button cooldown (M3). |
| `Config.Testing` | Studio-only helpers: `StudioMoney` (M4), the TOUR button that flies the camera down the valley (`ValleyTour`, `TourSeconds`, `TourHeight`, A1). |
| `Config.Leaderboards` | Board titles, header colours, and the text after the number (" studs"). The boards stay empty until M5. |
| `Config.LeaderboardHide` | Who never shows on the boards or the winners' podium: `Owner` (you), `Admins` (everyone in `Config.Admin.UserIds`), and extra `UserIds`. Set `Owner = false` to show yourself again. |

Later milestones add their numbers here too.

## Handy playtest-fix tweaks (2026-11-18)

- **No repeats**: `Config.Rolls.NoRepeat`. `MaxInARow` 3 means a 4th in a row can't happen. `Weight` {0.55, 0.3} is how much a plant's chance is cut after 1 and 2 in a row. `Enabled = false` turns it off.
- **How flat the odds are**: `Config.Rolls.StepOdds`. A bigger number for a rarity step makes it rarer.
- **Phone or PC layout**: `Config.UI.PhoneLayout`. `"Auto"` uses touch and no keyboard; `"Always"` forces the phone layout, `"Never"` forces PC.
- **Slo-mo**: `Config.ThrowFlair.SlowNewZoneFrom` (4). Slo-mo plays only the first time a throw reaches a zone this number or higher.
- **Perfect**: `Config.Launch.Perfect.From` (0.96). Lower makes Perfect easier; 0.93 was the old value.
- **Seed float**: `Config.Launch.ArcFloat` (0.72; 1 = the old heavy curve, lower = peaks earlier and glides longer). `FlightSeedScale` is the seed's flying size (0.6). `ShakeNormal`, `ShakePerfect`, and `Config.Landing` (`Bounce1`, `Bounce2`, `BounceShake`).
- **Bar speed**: `Config.Launch.MeterCycleSeconds` (1.65 s for one trip up and down; was 1.8). Smaller = faster = harder.
- **No crawl at the end of a throw**: `Config.ZoneRush.LandingSpeed` (1 = the landing zone flies at normal speed; nil = the old slow-down that looked like slo-mo).
- **Selling**: `Config.PlantsPanel.SellInPlants` (true puts SELL back in My Plants), `SellTitle`, `SellHeaderColor`, `SellAllColor`, `SellAllConfirmSeconds` (3), `SellNote`, `SellEmpty`.
- **Seed prices**: `Price` on each seed in `Config.Seeds`. Keep each jump a bit bigger than the one before. `tools/playtest_fixes_test.luau` checks that.

See [[Playtest fixes 2026-11-18]].

## Handy S21 tweaks (landing, reveal, big numbers)

- **LUCK per zone**: `Config.Flight.ZoneLuckEnd` holds the LUCK at the end of each zone (zone 20 = 10,000). It rises evenly inside a zone. `Config.Rolls.LuckPower` (0.068) sets how much luck moves the odds. If you raise the luck numbers a lot, ask Claude to rerun `tools/s21_test.luau` so the rare-plant caps still hold.
- **Money**: plant incomes are in `Config.Critters` (`Income`); seed and trainer prices are in `Config.Seeds` and `Config.CrankStations` (trainers). `tools/pacing.luau` shows when each zone is reached.
- **Zone emojis**: `Emoji` on each zone in `Config.Bands`.
- **Plant size**: `Config.PlantSize`.
  - `StepScale` is size by place in the zone (commonest = 1, rarest = 1.8).
  - `Garden` (1.6) is the extra size in gardens.
  - `GardenMaxWidth` (15 studs) trims very wide plants in the garden.
  - `SoftCap` and `OverCap` slow down growth past 3.5×.
  - `Vivid` (0.18) is the brightness pass.
  - Rainbow and Golden sizes: `Scale` on those mutations.
- **Garden size**: `Config.Map.PenSize` (60), plus `Config.Garden` spacing.
- **Lucky Aura**: `Config.LuckyAura` sets `Luck` (5), `Seconds` (120), the banner and pill text, and sparkles. `Enabled = false` turns it off.
- **Reveal levels**: `Config.RevealLevels` (pillar, orbit, sky flash, whip zoom, crack glow and rays). `Config.Growth.Drama` sets how long each level takes.
- **Signature effects**: `Config.RevealSignatures` (count, size, colours and seconds per top tier).
- **Sky beams and chat**: `Config.RevealSocial`. `BeamFrom` and `ChatFrom` set the level that triggers them. `BeamLift` and `BeamNear` keep the beam off your own plant.
- **Landing hits**: `Config.LandingImpact`. `Tiers` sets the seed number each hit starts from. `BounceMark` and `BounceMarkSeconds` control the scuffs.
- Milestone: [[S21 Landing and reveal]].

## Handy S20 tweaks (plant art)

- **Go back to the borrowed plant shapes**: `Config.PlantMaterials.Enabled = false`.
- **A zone's materials**: `Config.PlantMaterials.Zones[zone]`. Each slot (Main, Accent, Trim, Leaf, Glass, Metal, Soft) takes a Roblox material name, `Reflectance` (shine) and `Transparency`. Avoid Fabric: it looked dark grey in game.
- **Auras**: `Config.PlantAuras`.
  - `Levels[3]` to `Levels[6]` set what the 4th–7th commonest plant in a zone gets (`Outline`, `Glints`, `Stars`, `Halo`).
  - `Secret` is the gold aura.
  - `Enabled = false` brings back the old rule (outline, glints and diamonds from Rare up).
  - Star and halo size and speed: `StarSize`, `StarRadius`, `StarSpeed`, `HaloRadius`, `HaloSpeed`.
- **Plant particles**: `Config.PlantFx`. `Distance` (65) is how close to the camera a plant has to be to show its aura and particles. Each kind (petals, sugar, sparks…) has its own `Rate`, `Size` and colours.
- **Garden life**: `Config.PlantIdle`.
  - Blinking: `BlinkEvery`, `BlinkSeconds`.
  - `OwnerLook` is how close you have to be for plants to look at you.
  - Waving: `WaveDistance` sets how close you walk past, and `WaveCooldown` sets how soon the same plant waves again.
  - `Dance` is the weather dance (`Hop`, `Twist`, `Arms`, `Rate`).
  - Floating (Asteroid Reef): `FloatHeight` and `FloatBob`.
- Code notes: [[Plant art]].

## Handy S19 tweaks (zone art)

- **Turn the zone art off**: `Config.ZoneArt.On = false`. The zones go back to plain ground.
- **Too many props in a zone**:
  - `Density` on that zone in `Config.ZoneArt.Zones` thins every lane (0.8 = 80% of the props).
  - `Thin = { Edge = 0.45 }` thins one lane only.
  - `Config.ZoneArt.Spacing` changes how often props come for every zone (bigger = fewer).
  - Run `lune run tools/s19_test.luau` afterwards: it checks the 1,800-part budget (`PartBudget`).
- **Which props a zone uses**: the `Edge`, `Ledge`, `Top`, `Scatter`, `Float`, `Landmark` and `Skyline` lists on that zone. Model names are in [[ZoneArt]]. Keep edge props slim, or the test fails the flight path.
- **How far ahead art loads**:
  - `Ahead` / `Behind` set the props window.
  - `PartsPerFrame` (lower = smoother, but the art pops in later).
  - `LandmarkRange` sets how far landmarks and skyline pieces show.
  - `AnimRange` sets how close moving parts have to be to move.
  - `JumpRefresh` sets how far a camera jump has to be before landmarks are redrawn.
- **Lightning tower zap**: `Config.ZoneArt.Zap` (colour, height, thickness).
- **New-zone flyover**: `Config.ZoneDiscovery`.
  - `On = false` brings back the old toast.
  - `Seconds` is how long the flyover lasts. `SkipAfter` is when tapping skips it.
  - `NameSize` / `NameMaxText` set how big the name is.
  - `StampAt`, `CashAt` and `PipsAt` set when each part appears.
  - `WaitMax` sets how long it waits for a busy screen before falling back to the toast.
- **Zone Map board**: `Config.ZoneMap`.
  - `X` moves it across the cliff. `Above` sets how high it sits over the leaderboards.
  - `Tile` / `Gap` set the tile size.
  - `MaxDistance` sets how far away you can read it.
  - `StampSeconds` is how long a tile takes to stamp on.

## Handy S18 tweaks (throw and flight)

- **Slow motion** (new zones only since 2026-11-18, see above): `Config.ThrowFlair.SlowSeconds` (0.3; 0 = off), `SlowRate` (0.2 = one fifth speed), `CatchSeconds` (how fast it catches up). The seed still lands at the server's time.
- **Camera whip after a Perfect**: `ThrowFlair.WhipAngle`, `WhipSeconds`, `WhipFov`.
- **Charge glow on the hand**: `ThrowFlair.Aura` (`GlowTransparency` higher = fainter).
- **Zone Rush** (racing through zones you've already found): `Config.ZoneRush`. `On = false` turns it off. `TimeShare` 0.55 means found zones take 55% of their normal time. `MinStuds` and `MinFlight` stop short throws from rushing.
- **Zone gates**: `Config.ZoneGates`. `HeaderBottom` is the beam height (keep it above the highest arc). `StampY` (0.64) and `StampSize` (0.75) control where the zone name stamps on screen and how big it is.
- **Rings every 1,000 studs**: `Config.FlightMilestones.Every` (0 = off), `BigEvery`.
- **Seed trails**: one entry per seed in `Config.SeedTrails`. `Config.SeedTrailExtras.MaxLength` sets how long a trail is.
- **Luck number**: `Config.FlightHud.ShakeFrom` / `ShakeMax` (shake), `RainbowFrom` (rainbow from 25X; it never turns purple).
- **SHAKE button**: `Config.CameraComfort.Levels` (1, 0.35, 0) and `Names`.
- **Speed-up hint**: `Config.FastForwardHint.Text`.
- **Far ground** (keeps far zones joined up on phones): `Config.Map.FarGround`. Streaming: `Config.Streaming.RequestEvery`, `AheadSeconds`.

## Handy S17 tweaks (twenty zones)

- **Zone timing**: `Config.Crank.XpPerLevel` and `XpQuad` (bigger = every zone later). `PowerSteps` makes levels after Sky Garden add less range, so training never stalls.
- **Trainers and seeds 6-15**: `Price` and `XpPerRep` / `Luck` in `Config.CrankStations` and `Config.Seeds`.
- **Discovery cash**: `Config.Discovery.RewardSeconds` (300 = five minutes of the new zone's commonest plant).
- **Zone completion**: `Config.ZoneCompletion.IncomeBonus` (0.05 = +5% income per zone with all 7 plants found).
- **Long flights**: `Config.Launch.FlightCapFromZone`, `FlightCapPerZone`, `FlightCapMax` (12 s); fast-forward: `FastForwardAfter` (2 s), `FastForwardSeconds` (0.8 s).
- **Luck caps**: `Config.Rolls.LuckPower` and `MaxLuck`. Keep the rarest plant under 2% and Secret under 0.5% at max luck (tools/s17_test.luau checks it).
- **Test switch**: `Config.Testing.StudioMaxPower = true` throws at max level in Studio only. Leave it `false`.
- **Plain-ground zones**: `PlainGround = true` on a zone in `Config.Bands` (renamed from `Placeholder` in S19, because these zones now have art on top). `Config.Map.PlaceholderTile` / `PlaceholderChunk` set how big its ground pieces are.

## Handy A1 tweaks (Addendum 1)

- Zones too long or short: each zone's `Start` in `Config.Bands`, and `Config.Map.ValleyLength` for the end of the last one.
- When players cross into each zone: `Config.Crank.XpBase` and `XpGrowth` (how fast levels come) and `RangePerPower` (studs per Crank Power, so per level). `tools/check.luau` runs a pretend player and prints the minute they reach each zone. It fails if Forest, Desert or Snow drift off target.
- Distance signs: `Config.Map.DistanceSignEvery`, `DistanceSignSize`, `DistanceSignTurn`.
- More or fewer props along the valley: `Config.Map.PropSpacing`.
- Ground shows up late during a throw: raise `Config.Streaming.AheadOfBall`.

## Handy M4 tweaks

- Leveling too fast or slow: `Config.Crank.XpBase` (XP for the first level) and `XpGrowth` (how much more each level needs). `tools/check.luau` prints how many minutes each zone takes on each station.
- Each level gives more or less range: `Config.Crank.PowerPerLevel`.
- Cranking too slow to watch: `Config.Training.RepSecondsSlow` and `RepSecondsFast`.
- 2x bubbles too often or too rare: `Config.Training.BubbleEveryMin` and `BubbleEveryMax`; harder or easier to catch: `BubbleSeconds`, `BubbleSize`.
- Prices: each ball's `Price` in `Config.WreckingBalls`, each station's `Price` in `Config.CrankStations`.
- To test the shop without earning: set `Config.Testing.StudioMoney` (for example 10000000). In Studio you start each Play with at least that much. It never works in the real game. Set it back to 0 after.
- Camera too close or far behind big balls: `Config.Launch.CameraPerBallSize`.

## Handy M3 tweaks

- Castles too tough or too easy: `Config.Castles.HpPerBand` (12 now), or each size's `Hp`.
- Castles come back too slowly: `Config.Castles.RespawnSeconds`.
- Want rare catches while testing: raise a critter's `Odds`, or a mutation's `Chance` (1 = always).
- Critters earn too much or too little: each critter's `Income`.
- Expand Pen too cheap: `Config.Pen.ExpandBasePrice` and `ExpandPriceGrowth`.
- Ball goes for the nearest castle even when it can't break it (the brief as written): `Config.Castles.SmartAim = false`.

## Handy M2 tweaks

> S3 update: use [[S3 implementation]] for current plant tuning. `Config.Critters` contains 49 plants, `LegacyCritters` preserves old saved animals, `Rolls` tunes bounded luck and locks Sky, and `PlantArt` owns geometry. The older ball/castle tips below are historical.

- Meter too fast or slow: `Config.Launch.MeterCycleSeconds` (seconds for one trip up and down).
- Gold band too hard or easy: widen or narrow `Config.Launch.Perfect` `From` / `To`.
- Want to see farther bands while testing: raise `Config.Crank.StartPower` (330 reaches Cloud).
- Want rarer critters while testing: raise the Rusty Ball's `Luck` in `Config.WreckingBalls` (for example 8). Put it back after.
- Landing shake too strong or weak: `Config.Launch.ShakePerfect` and `ShakeNormal` (studs), `ShakeSeconds`.
