---
tags: [roblox, throw-seeds, handoff, milestone]
---
# S7 Mutations and weather: visual handoff (Claude → Codex)

**Status:** S7 gameplay is done and checked. The visual part waits until Selim tells Codex to start. This file appearing is not a go-ahead.
Brief: `Design/THROW_SEEDS_BUILD_BRIEF.md`, "Mutations" and the S7 milestone. Milestone note: [[S7 Mutations and weather]].

## Selim's additions (2026-11-15)
- A plant has at most one of Big / Gold / Rainbow, **plus** a weather mutation if one rolled during an event. Both multiply.
- **TFFA luck labels** over the odds on the reveal (`References/Images/Critter_Card_Reference.webp`: "INSANE LUCK!" over a huge "1 in 220", then GOLD / name / $/s). Selim wants these to make every throw feel suspenseful.

## Where the work is
- Workspace `C:/Users/Selim/Documents/Codex/Roblox-collaboration/Claude`, branch `claude/s7`, commit `f3fd68c`. It branches from `integration/s3-review` at `982573f` (S6 grounded fix included).
- **Not** merged into the vault or `SiegeEngine.rbxl` yet.
- Changed files (under `Projects/Siege Engine/`):
  - `src/ReplicatedStorage/Config.lua`: `Config.Mutations` (new numbers, `Name`, three weather entries), new `Config.Weather`, new `Config.LuckLabels`
  - `src/ReplicatedStorage/GameMath.lua`: `income`/`sellPrice` take an optional 4th `weatherId`; new `mutationName`, `weatherEvent`, `rollMutation`, `rollWeatherMutation`, `resultOneIn`, `luckTier`
  - `src/ServerScriptService/WeatherServer.lua` (new), `CritterServer.lua`, `Main.server.lua`, `PlayerData.lua` (type only)
  - `tools/s7_test.luau` (new), `tools/check.luau`, `tools/s4_garden_test.luau` (test fixes)

## Gameplay numbers (all in Config)
| Mutation (`Id` saved / `Name` shown) | x income | When |
|---|---|---|
| `Rainbow` / Rainbow | 25 | 1 in 1,000 |
| `Golden` / Gold | 10 | 1 in 100 |
| `Giant` / Big | 2 | 1 in 10 (`Scale = 2` kept) |
| `Wet` / Wet | 2 | Rain, 1 in 4 |
| `Shocked` / Shocked | 15 | Thunderstorm, 1 in 4 |
| `Starry` / Starry | 30 | Meteor Shower, 1 in 4 |

Weather: every 20–30 min, 3 min long, weights Rain 3 / Thunderstorm 2 / Meteor Shower 1. **In Studio** (`Config.Weather.StudioFast`): first event 20 s after Play, then every 60–90 s, 60 s long. Luck labels: LUCKY! ≥ 1 in 10, SUPER LUCKY! ≥ 30, MEGA LUCKY! ≥ 80, INSANE LUCK! ≥ 200.

## Integration contract
- **Mutation Ids did not change** (`Golden`, `Giant`, `Rainbow`), so `PlantModels`/`CritterModels` checks still work. Show `mutation.Name` (or `GameMath.mutationName(Config, id)`) instead of the Id, e.g. "GOLD!" not "GOLDEN!".
- New mutation entries `Wet`, `Shocked`, `Starry` have `Color` and a `Weather` field, no `Scale`. `GameMath.mutation(Config, "Shocked")` finds them.
- **Workspace attributes** (also correct for late joiners): `Weather` (event Id or ""), `WeatherEnds` (server time, 0 = clear), `WeatherNext` (server time of the next event, 0 while one is on).
- `Remotes.Game` to everyone: `"WeatherStart" {id, name, mutation, banner, ends}` and `"WeatherEnd" {id}`. Event Ids: `Rain`, `Thunderstorm`, `MeteorShower`. `banner` is the exact text, e.g. "THUNDERSTORM! Throw now for Shocked plants!". `GameMath.weatherEvent(Config, id)` gives `Name`, `Mutation`, `Banner`.
- `"Caught"` (to owner) new fields: `mutationName` ("Gold"), `weather` ("Shocked" / ""), `weatherName`, `event` (the event that counted / ""), `oneIn` (**now the whole result's odds, mutations included**), `plantOneIn` (plant alone), `luckTier` (0 = none, 1–4), `luckText` ("INSANE LUCK!" / ""). `income` and `sellPrice` already include both mutations.
- `"Announce"` (to everyone) adds `weather`.
- Plant entries (`Player.Critters/<id>`) add attributes `Weather` ("" = none) and `SellPrice`. `Income` includes both mutations.
- **Fix needed in `CritterUi.client.lua` ~line 1233:** it calls `GameMath.sellPrice(Config, def.Id, mutationId)` on the client, so weather plants would show the wrong sell price. Read the entry's `SellPrice` attribute, or pass `e:GetAttribute("Weather")` as the 4th argument.

## Visual work still missing (Codex)
1. **Weather banner** at the top for the whole event, with the event's `banner` text and a countdown from `ends`. Bright and blocky, no neon glow. Show it on join if `Workspace.Weather` is set.
2. **Sky/scene per event**, while keeping the game sunny: Rain (light rain, soft grey-blue sky), Thunderstorm (darker clouds and lightning flashes, still readable), Meteor Shower (shooting stars, purple tint). Clear it on `WeatherEnd`. Must stay smooth on a mid-range phone.
3. **Luck label on the reveal card**, TFFA-style: `luckText` in big outlined letters over a huge "1 in `oneIn`" at the top, getting bigger and more colorful by `luckTier` (1 → 4). Only reveal it at the existing suspense beat, not before. No label when `luckTier` is 0. No near-miss effects.
4. **Card mutation text:** use `mutationName`, and show `weatherName` too when present (e.g. "BIG + SHOCKED!").
5. **Mutation looks** on plants (reveal, garden, carry) for the three new weather ones: Wet (droplets/shine), Shocked (small sparks), Starry (twinkles). Rarer ones should look obviously rare in the garden. Keep the existing Gold/Rainbow/Big looks.
6. My Plants panel: show both mutations and the correct sell price (see the fix above).

## Gameplay that must stay as it is
- The server rolls every mutation and runs the weather timer. The client only shows them.
- Don't change mutation Ids, the `oneIn` meaning, or the grace window.
- `WeatherServer.Begin(id, seconds)` is kept for S9's Weather Summon.

## Checks run (all pass)
- New `s7_test.luau`: 49 S7 checks (brief multipliers, Big/Gold/Rainbow rates over 400k rolls, no weather mutations outside events, income stacking, luck labels incl. TFFA's 1 in 220, weather timer 20–30 min / 3 min / no overlap / grace / mix / Studio fast, the real CritterServer giving ~1 in 4 Shocked during a Thunderstorm, `w` saved, entry attributes, an old save without `w`).
- `check.luau` (updated multipliers and one-roll mutation rate; pacing unchanged: Tropic Jungle 15.3 min), `s2_test`, `s3_rolls_test`, `s3_models_test`, `s4_garden_test` (25 runs in a row), `s4_visual_test`, `s5_seed_shop_test`, `s5_ui_test`, `s6_visual_test`, `training_view_test`, `hand_delivery_test`, `interaction_pose_test`, `launch_cleanup_test`, `throwanim_test`.
- `s4_garden_test` had a check that only passed while the player stayed broke. The bigger Gold/Rainbow sell prices sometimes paid for a garden box, so it now sets money to 0 first.
- **Not checked:** Studio, phone, Rojo build. No place or map changes.

## Suggested Current state update (Codex keeps that file)
"S6 passed (Selim, 2026-11-15). S7 gameplay done on claude/s7 f3fd68c: brief mutations (Big x2, Gold x10, Rainbow x25), server weather events every 20–30 min (fast in Studio) with Wet/Shocked/Starry stacking, TFFA luck labels on Caught. Waiting for Selim to start the Codex visual stage; then combine and playtest."
