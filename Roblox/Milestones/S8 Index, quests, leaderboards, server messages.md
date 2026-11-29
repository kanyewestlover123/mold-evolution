---
tags: [roblox, throw-seeds, milestone]
---
# S8 Index, quests, leaderboards, server messages

Part of [[Throw Seeds for Plants]]. Visual handoff: [[2026-11-15 S8 index quests leaderboards visual handoff]].

## What was built (gameplay, 2026-11-15)
- **Quests:** one quest at a time, shown at the top of the screen. 26 set quests take a new player from "Throw your first seed!" to "Throw a seed into Lava Gardens", for example "Throw a seed into Berry Forest", "Buy the Sprouty Seed", "Find 8 plants for your Index" and "Grow an Epic plant or rarer". Each one pays a reward ($10 at the start, up to $1M at the end). After the last one, four repeat quests go round forever with bigger goals, and pay 5 minutes of your garden income (at least $1,000).
- **Yellow arrows for new players:** quests 1 to 9 say where to go (throw spot, garden, trainer, seed stands). Codex draws the arrows.
- **Index:** every plant you grow is "found" and stays found. Counts the 42 plants in the six valley zones ("Found: 12/42"). Sky Garden's 7 plants aren't shown or counted until that zone opens.
- **Leaderboards:** the three boards on the back cliff are now Longest Throw, Most Plants (plants grown ever, selling doesn't lower it) and Richest (money right now). They update every minute across all servers. In Studio they show only the players in your test.
- **Server messages:** when anyone grows a Divine or Prismatic plant, everyone sees "Selim grew a DIVINE Dawn Duchess!" (with "(Gold + Shocked)" after it if mutated). Before S8 this started at Mythical; the brief says Divine.
- **NEW ZONE REACHED!** The server now flags the first time your seed reaches a new zone, so Codex can show the toast.
- Every number is in `Config.lua`: `Config.Quests`, `Config.Index`, `Config.Leaderboards`, `Config.LeaderboardUpdate`, `Config.CritterRelease.AnnounceFrom`.

## Notes
- Saves from before S8 skip the quests they've already done (no rewards for those) and start Most Plants at the number of plants they own.
- Quest rewards add a little early money (about $215 before Berry Forest). If early zones now come too fast, lower the `Reward` numbers in `Config.Quests.List`.
- Rebirth (S9) resets money, so Richest will drop after a rebirth. If you'd rather rank "money earned ever", that's a small change in S9.

## What to test (after Codex's visual stage is combined)
- New save: the top quest reads "Throw your first seed!", arrows lead to the throw spot. Throw, and it ticks to "Plant it in your garden" with a reward popup.
- Follow the first 9 quests: each pays once and the next starts straight away.
- Open the Index: found plants show, the rest are silhouettes, "Found: X/42".
- Walk to the back cliff: your name is on the three boards within about a minute.
- First seed into Berry Forest: "NEW ZONE REACHED!".
- Main question: **is there always something to chase?**

## Visual stage integrated (2026-11-16)

Selim said “start s8”. Quest/reward bar, yellow ground guide, 42-plant Index with previews and silhouettes, left navigation, queued quest/new-zone/server notifications and readable reordered boards are now in the usual game and SiegeEngine.rbxl. See [[S8 quest and Index presentation]] and [[2026-11-16 S8 visuals integrated]] for exact files and playtest steps.

18 suites, Rojo build and map bake pass; final canonical checks pass. 42 saved sources verified; 17,035 non-board map parts retained. Studio capture failed after activation; live visuals and phone performance remain for Selim. Existing saves can begin later in the quest sequence. Stop here; S9 and sounds are not started.

## Playtest results
(waiting)
