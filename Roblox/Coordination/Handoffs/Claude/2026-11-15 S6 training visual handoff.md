---
tags: [roblox, throw-seeds, handoff, milestone]
---
# S6 Training rework: visual handoff (Claude → Codex)

**Status:** S6 gameplay is done and checked. The visual part waits until Selim tells Codex to start. This file appearing is not a go-ahead.
Brief: `Design/THROW_SEEDS_BUILD_BRIEF.md`, "Training" and the S6 milestone. Milestone note: [[S6 Training rework]].

## Selim's changes to the brief (2026-11-15)
- 2x lasts **3 seconds**, and tapping a second bubble **never makes 4x**. It just restarts the 3 s.
- Bubbles come **much more often**: every 3 to 5 s instead of 8 to 15.
- Training is **faster, with bigger jumps per trainer**. It's matched to TFFA's pull-up bar in the 2026-11-13 recording (0:38 to 0:47): a 5 XP bar, about 2 reps a second, a LEVEL UP every ~2.5 s.
- **No row of greyed-out locked trainers.** Copy TFFA: one trainer per plot that upgrades in place. The next tier's price and XP per rep float beside it on a gold ring ("$50 +2 XP / rep" at 0:50), and a "NEW EQUIPMENT! You can now buy …" popup appears once you can afford it (1:34). This replaces the brief's "locked ones dimmed with price rings" line.

## Where the work is
- Workspace `C:/Users/Selim/Documents/Codex/Roblox-collaboration/Claude`, branch `claude/s6`, commits `f72abf7` + `521ea80` (pacing retune). It branches from `integration/s3-review` at `0493e82`, so Pre-S6 and the taller TFFA shop are included.
- It has **not** been merged into the vault or `SiegeEngine.rbxl` yet.
- Changed files (under `Projects/Siege Engine/`):
  - `src/ReplicatedStorage/Config.lua`: `Config.CrankStations` (new names and XP per rep), `Config.Crank.XpBase` 20 → 5, new `Config.Crank.XpPerLevel` = 4, `Config.Training`
  - `src/ReplicatedStorage/GameMath.lua`: `xpToNext` adds `XpPerLevel × (level − 1)` (rep speed, bubbles, boost; `BoostMax` removed)
  - `src/ServerScriptService/TrainingServer.lua`: the boost no longer stacks
  - `src/ServerScriptService/ShopServer.lua`, `PlayerData.lua`: wording and comments only
  - `tools/check.luau`: updated to the S6 numbers

## Gameplay numbers now (all in Config)
| Trainer (`CrankStations[n].Name`) | XP / rep | Price | Scale |
|---|---|---|---|
| Acorn Toss | 1 | free | 1 |
| Pinecone Toss | 3 | $50 | 1.1 |
| Coconut Toss | 8 | $2,000 | 1.2 |
| Pumpkin Toss | 20 | $60,000 | 1.35 |
| Giant Melon Toss | 50 | $1.5M | 1.5 |

- Rep every 0.5 s at the start, down to 0.3 s at high Throw Power (`Training.RepSecondsSlow/Fast`).
- Level 1 needs 5 XP, then 9, 13, 17… (×1.04 growth plus +4 per level). Still +5 Throw Power per level. `CrankXpNeeded` carries the exact number, so the bar must read it rather than assume a formula.
- Bubble every 3 to 5 s, 3 s to tap, 2x for 3 s.

## Integration contract (unchanged interfaces)
- Internal names stay the same so nothing breaks: the plot model `CrankStation` (attribute `StationIndex`, child `Platform`), `UpgradeBanner` with `Cloth` and the server's `UpgradePrompt`, and the player attributes `CrankLevel`, `CrankXp`, `CrankXpNeeded`, `CrankPower` (this is Throw Power), `StationIndex`, `Training`, `Boost` and `BoostEnds`. **`Boost` is now only ever 1 or 2.**
- `Remotes.Game` to the owner: `"Rep" {gain, boost}`, `"LevelUp" {level, power, gained}`, `"Bubble" {id, expires}`, `"Boosted" {boost, ends}` (a second tap fires it again with a later `ends`), `"TrainingStopped" reason`, `"StationUpgraded" n`. From the phone: `"TapBubble" id`, `"StopTraining"`, `"BuyStation"`.
- Each rep now arrives every 0.3 to 0.5 s. Any per-rep animation or "+XP" pop must keep up at that pace (or loop on its own) without stacking tweens.

## Visual work still missing (Codex)
1. **Seed Toss Trainer model** replacing the crank: the player throws a big seed at a target dummy, over and over. Make the seed and dummy bigger per tier (`Scale`), with the tier's seed look (acorn, pinecone, coconut, pumpkin, giant melon). Keep `CrankStation`/`Platform` and the ring radius logic.
2. **Toss animation** synced to `Rep` (replacing the crank-turning pose), readable at 2 to 3 reps a second, with the existing held training camera.
3. **TFFA-style upgrade sign:** restyle `UpgradeBanner` into a floating "$price +N XP / rep" over a gold ring beside the trainer (TFFA 0:50), keeping the `UpgradePrompt`. Don't add any locked trainers to the training area.
4. **Rename the UI text "Crank Power" to "Throw Power"** (HUD, level-up popup `LevelUp`, training bar), and swap the HUD crank icon for an arm/seed icon.
5. **2x bubble and boost UI:** bubbles now appear every 3 to 5 s. Show a short 3 s countdown while 2x runs, and refresh it when `Boosted` arrives again. Remove any 4x display.
6. Check that the existing "NEW EQUIPMENT!" popup in `ShopUi` shows the new trainer names. It reads `Config.CrankStations`.

## Gameplay that must stay as it is
- The server counts every rep and decides every boost. The client only shows them.
- One trainer per plot, upgrading in place. STOP, jump to exit and walking off still end training.

## Checks run (all pass)
- `check.luau` (S6 trainer names, XP, bubble/boost values, no 4x, pacing), `s2_test`, `s3_rolls_test`, `s3_models_test`, `s4_garden_test`, `s4_visual_test`, `s5_seed_shop_test`, `s5_ui_test`, `training_view_test`, `hand_delivery_test`, `interaction_pose_test`, `launch_cleanup_test`, `throwanim_test`.
- **Not checked:** a Studio or phone playtest, or a Rojo build of this branch (no Rojo or place changes were made).

## Pacing (Selim: 4th zone at about 15 minutes)
The pretend player in `tools/pacing.luau` reaches Berry Forest at 2.0 min (was ~4.6 before S6), Cactus Desert at 8.6 (was ~12.5), Tropic Jungle at 15.3 (was ~27), Frost Peaks at 26.3 (was ~71) and Lava at ~80 (was never within 3 hours). Throw range math is unchanged. `Config.Crank.XpPerLevel` is the knob.

## Suggested Current state update (Codex keeps that file)
"S6 gameplay done on claude/s6 521ea80 (4th zone ~15 min, Seed Toss Trainers, TFFA-speed leveling, 2x for 3 s every 3–5 s, no 4x, in-place upgrades like TFFA). Waiting for Selim to start the Codex visual stage; then combine and playtest."
