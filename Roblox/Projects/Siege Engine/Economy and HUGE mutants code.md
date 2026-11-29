---
tags: [roblox, throw-seeds]
---
# Economy and HUGE mutants code (2026-11-18)

Code for [[Economy and HUGE mutants 2026-11-18]]. Files are in `Projects/Siege Engine/src/` of the worktree `Codex/Roblox-collaboration/Claude`.

- **Config.lua**
  - `Config.Mutations`: new chances, plus `Scale` (how many times bigger) and `RevealLevel` (the reveal is at least this level, so there's time for the pump-up), on the weather mutations too.
  - `Config.Rolls`: `StepOdds` (an odds multiplier per rarity step) and `LuckPower` 0.055.
  - `Config.PlantSize`: `HugeCap`, `MutationStack` and `GardenMaxWidthMutated`.
  - New tables: `Config.BeginnerLuck`, `Config.StarterThrows` and `Config.HugeReveal`.
- **GameMath.lua** (shared by server and client)
  - `beginnerStep(cfg, shots)` and `starterThrow(cfg, shots)`.
  - `rollPool` takes the beginner multiplier and applies StepOdds.
  - `rollCritter(cfg, band, luck, rng, boost, shots)` applies the starter floor (never asking more than the zone has) and the mutation floor. It returns the plant's real "1 in X".
  - `mutationScale` and `plantScale`: the plant's size first, then the mutation x Scale, then HugeCap.
  - `hugePump(cfg, k, since)`: the pump-up curve (3 beats, a settle, exactly full size after).
- **PlantModels.lua:** `scale` uses the same formula, weather included.
- **CritterServer.lua:** passes the player's throw number (`profile.Shots`) into the roll, for the throw's own plant only.
- **CritterUi.client.lua:** the reveal draws a mutated plant at its normal size, then runs the pump-up. Each beat has a shake, a ring and cubes; the last beat adds the HUGE! stamp. The camera follows only part of the growth, and the aura is added after the pump.
- **PenClient.client.lua:** mutated garden plants use `GardenMaxWidthMutated`.
- **tools/pacing.luau:** the pacing player now rolls like the real game (mutations, Beginner Luck, starter floors).
- **tools/economy_rewards_test.luau:** the new checks.
