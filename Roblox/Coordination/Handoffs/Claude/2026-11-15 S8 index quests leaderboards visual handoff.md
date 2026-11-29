---
tags: [roblox, throw-seeds, handoff, milestone]
---
# S8 Index, quests, leaderboards, server messages: visual handoff (Claude → Codex)

**Status:** S8 gameplay is done and checked. The visual part waits until Selim tells Codex to start. This file appearing is not a go-ahead.
Brief: `Design/THROW_SEEDS_BUILD_BRIEF.md`, "UI list" and the S8 milestone. Milestone note: [[S8 Index, quests, leaderboards, server messages]].

## Where the work is
- Workspace `C:/Users/Selim/Documents/Codex/Roblox-collaboration/Claude`, branch `claude/s8`, commit `81ff9f8`, branched from `integration/s3-review` at `f7e5d35` (S7 integrated).
- **Not** merged into the vault or `SiegeEngine.rbxl` yet. (The workspace also has older uncommitted edits to `AGENTS.md`, `CLAUDE.md` and `docs/COLLABORATION.md` that aren't part of S8.)
- Changed files (under `Projects/Siege Engine/`):
  - `src/ReplicatedStorage/Config.lua`: `Config.Leaderboards` (new titles/order, `Stat`, `Store`), new `Config.LeaderboardUpdate`, `Config.Index`, `Config.Quests`; `Config.CritterRelease.AnnounceFrom` is now `"Divine"`
  - `src/ReplicatedStorage/GameMath.lua`: new `indexList`, `indexCount`, `announceText`, `questCounts`, `questAt`, `questText`, `questReward`, `questValue`, `questStep`
  - `src/ServerScriptService/QuestServer.lua`, `LeaderboardServer.lua`, `Progress.lua` (new)
  - `CritterServer.lua`, `LaunchServer.lua`, `ShopServer.lua`, `TrainingServer.lua`, `Main.server.lua`, `PlayerData.lua` (type only)
  - `tools/s8_test.luau` (new), `tools/s3_rolls_test.luau` (the announcement check now expects Divine)

## Integration contract

**Quests** (attributes on the Player, so late joins work too):
| Attribute | Type | Meaning |
|---|---|---|
| `QuestText` | string | "Throw a seed into Berry Forest" (already filled in) |
| `QuestProgress` / `QuestGoal` | number | progress bar, e.g. 4 / 5. Progress never goes above Goal |
| `QuestReward` | number | money it pays (`Format.money`) |
| `QuestStep` | number | 1, 2, 3... |
| `QuestTarget` | string | where arrows point: `"ThrowSpot"`, `"Garden"`, `"Trainer"`, `"SeedStands"`, `"SellStall"` or `""` |
| `QuestTargetIndex` | number | for `SeedStands`, the seed number (stand to point at); for Zone quests, the zone number; else 0 |
| `ShowGuide` | bool | show the yellow ground arrows (quests 1–9 with a target) |

Target objects: ThrowSpot = `Map/Launch/LaunchPad`; Garden = the player's `Map/Plots/Plot<n>/Pen` (plot from the Player's `PlotId` attribute); Trainer = that plot's `CrankStation`; SeedStands = `Map/Launch/SeedStands` (stand for seed `QuestTargetIndex`); SellStall = `Map/Launch/SellStall`.

`Remotes.Game` to the owner: `"QuestDone" { step, text, reward, nextText }`. Up to 3 can arrive back to back when a player has already done the next ones, so queue them.

**Index**
- Player folder `Index`: one attribute per found plant, name = plant `Id`, value `true` (missing = not found).
- Player attributes `IndexFound`, `IndexTotal` ("Found: 12/42").
- `GameMath.indexList(Config)` = the plants to show, in zone order (6 zones × 7, Common first). Group by `def.Band`, zone name from `Config.Bands[band].Name`. Sky Garden is left out while locked.
- `"Caught"` adds `indexFound`, `indexTotal`. `isNew` (already there) is the "NEW PLANT!" moment.

**Leaderboards**
- Boards are still built by MapBuilder from `Config.Leaderboards`: `Map/Leaderboards/Leaderboard_<Id>/Screen/BoardGui`. The order changed to Longest Throw (`BiggestHit`), Most Plants (`MostCritters`), Richest (`TopMoney`); the Ids (object names) stayed.
- The server writes `Header.Title.Text` and `Rows.Row<N>.Name` / `.Value` TextLabels (`"---"` = empty), and the same rows as attributes on the board model: `Row<N>Name`, `Row<N>Value`, `Row<N>Text`, `Row<N>UserId`, `Rows`. If you rebuild the boards, either keep those label names or read the attributes.

**Server messages**
- `"Announce"` is now only for **Divine or rarer**, and adds `text` ("Selim grew a DIVINE Dawn Duchess!", with " (Gold + Shocked)" after it when mutated), `userId` and `species`.
- **Fix needed:** `CritterUi.client.lua` ~line 174 builds its own "… caught a …" line. Show `data.text` instead.

**NEW ZONE REACHED!**
- `Remotes.Launch` `"Landed"` adds `newZone` (true the first time this player's seed reaches a zone, zone 2 and up) and `zoneName`. It goes to everyone, so check `userId == LocalPlayer.UserId`.

## Visual work still missing (Codex)
1. **Quest bar, top centre:** `QuestText`, a progress bar from `QuestProgress`/`QuestGoal` (hide the numbers when Goal is 1), and the reward. On `QuestDone`, a short "QUEST COMPLETE! +$X" popup, then the next quest. Readable on a phone, out of the way of the weather banner and the throw meter.
2. **Yellow ground chevrons** (TFFA-style) from the player to `QuestTarget` while `ShowGuide` is true. Hide them while the player is throwing or carrying a plant to the garden if they get in the way.
3. **Index panel** + a big left-side **Index** button (the brief's left column: Seed Shop, Index, My Plants, Rebirth). Grid of plants by zone, voxel model or picture when found, dark silhouette when not, rarity colour, "Found: X/42" at the top.
4. **Leaderboards:** the boards fill themselves. Check they read well with the new titles (LONGEST THROW / MOST PLANTS / RICHEST) and long names.
5. **Server message banner:** use `text`, bright rarity-coloured banner, queue several.
6. **"NEW ZONE REACHED!" toast** with the zone name, like the existing NEW SEED UNLOCKED! toast. "NEW PLANT!" already shows on `isNew`; keep it.

## Gameplay that must stay as it is
- The server decides quest progress, completion, rewards and the Index. Phones only show them.
- Don't rename `Config.Leaderboards` `Id`s, `Stat`s or `Store`s (renaming a Store wipes that board).
- The Longest Throw board must keep counting only Throw Power and skill (matters for S9 boosts).

## Checks run (all pass)
- New `s8_test.luau`, 72 checks: Index list/count (42, Sky left out, old animals not counted); message text, "an EPIC", Divine-only through the real CritterServer; `Grown` counting and old-save start; Index folder/attributes; every quest in the list plus 3 rounds of repeats has a valid kind/target/goal/text; the real QuestServer walking a new player through quests 1–7 with exact one-time rewards, count quests, the 3-per-check limit, repeat rewards from income, old saves skipping without rewards; the real LeaderboardServer filling stand-in boards (studs, $2M, empty rows, attributes) and merging other-server rows with live players.
- Existing suites still pass: `check` (compile + pacing), `s2_test`, `s3_rolls_test`, `s3_models_test`, `s4_garden_test`, `s4_visual_test`, `s5_seed_shop_test`, `s5_ui_test`, `s6_visual_test`, `s7_test`, `s7_models_test`, `s7_visual_test`, `training_view_test`, `hand_delivery_test`, `interaction_pose_test`, `launch_cleanup_test`, `throwanim_test`.
- Rojo build and map bake succeed (to a scratch file, not the real place).
- **Not checked:** Studio, phone, the real all-servers leaderboard lists (they need the published game). The pacing check doesn't include quest rewards.

## Suggested Current state update (Codex keeps that file)
"S7 passed (Selim, 2026-11-15). S8 gameplay done on claude/s8 81ff9f8: server quests (26 + repeating) with rewards and guide targets, Index tracking (Found X/42), three all-servers leaderboards (Longest Throw, Most Plants, Richest), Divine+ server messages with ready text, new-zone flag. Waiting for Selim to start the Codex visual stage; then combine and playtest."
