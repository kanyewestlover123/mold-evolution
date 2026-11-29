---
tags: [roblox, siege-engine]
---
# Guide, Index and leaderboards

The M5 code. Part of [[Siege Engine]]. Brief sections 9 and 10, see [[M5 Guide, Index and leaderboards]].

## The onboarding guide

A short quest line at the top middle, yellow chevron arrows on the ground sliding from you toward the target, and a yellow marker floating over it. No pop-ups. Each step disappears once done and never comes back (the step is saved).

| Step | Quest text | Arrows lead to | Done when |
| --- | --- | --- | --- |
| 1 | Fire your slingshot! (0/2) | the launch pad (its own LAUNCH marker) | 2 shots fired (both the free Perfect shots) |
| 2 | Place your critter (the critter screen's own line) | your pen's gate | nothing in your hands |
| 3 | Train your Crank Power! (Level 1/3) | your crank station | Crank level 3 |
| 4 | Fire again and reach Forest! | the launch pad | a shot reached Forest (or farther) |
| 5 | Earn $60 for the Iron Ball ($20/$60), then Buy the Iron Ball | the launch pad, then your Ball Shop | you own the Iron Ball (or a better one) |
| 6 | Earn $50 for the Iron Crank ($10/$50), then Buy the Iron Crank | the launch pad, then your crank station (marker over the UPGRADE banner) | Iron Crank (or better) |

Between shots 1 and 2 you're carrying your first critter, so the arrows lead to your pen and then it's back to "Fire your slingshot! (1/2)". Arrows and marker hide when you're there (on the pad, training, in the pen, next to the shop), while you aim, and while a card or panel is open. The quest line steps aside while a "NEW BALL UNLOCKED!" toast is showing.

Old saves skip every step they've already done.

## Critter Index

- **Index** button (blue book, left side) opens the Critter Index: "Unlocked: X/25" at the top, then one section per zone (Farmland to Cloud) with its own count ("2/4").
- Each critter you've caught: a 3D picture, its name, income and rarity tag. Not caught yet: a dark silhouette and "???" (rarity still shown so players know what to hunt; `Config.Index.ShowRarityOfMissing`).
- **Shop** button (red gift box) under it. The Shop is filled in M8; until then it says "Coming soon!" and the button has a "Soon" tag.

## Leaderboards

The three boards on the back cliff, filled in live:
- **MOST CRITTERS**: critters caught in total, ever (saves from before M5 start at the number of critters they own).
- **TOP MONEY**: money right now.
- **BIGGEST HIT**: your longest shot ever, in studs. Castles have no HP since the M3 playtest, so there's no damage to rank. This is how far the shot would have flown with nothing in the way, so it keeps growing with Crank Power even past Cloud.

They show the all-time top 10 from every server, with the scores of players in this server updating every 3 seconds. In Studio before the game is published (or with saving off), they show only the players in the server.

## Friend boost (HUD, section 10)

+10% income for each friend in your server (up to 5). Once a friend is there, a light blue line under your money shows "+10% per friend: +10%". Studio test players aren't real accounts, so this only shows in the real game.

## Files

| File | Runs on | What it does |
| --- | --- | --- |
| `src/ServerScriptService/ProgressServer.lua` | Server | Works out each player's guide step and quest text, sends the list of critters they've caught (for the Index), counts friends in the server for the boost. |
| `src/ServerScriptService/LeaderboardServer.lua` | Server | Fills the three boards (all-time scores from every server plus live scores). |
| `src/StarterPlayerScripts/GuideClient.client.lua` | Phone | Draws the quest line, ground arrows and marker. |
| `src/StarterPlayerScripts/IndexUi.client.lua` | Phone | Index and Shop buttons, the Critter Index panel, the "Coming soon" Shop. |
| `src/ReplicatedStorage/GameMath.lua` | Both | `GameMath.guide` (which step and what it says), friend boost, critters per zone. |

Small additions to earlier scripts: CritterServer counts catches and pays income with the friend boost, LaunchServer records your longest shot, PlayerData saves the guide step, catches and longest shot, Hud draws the friend boost line.

Numbers and texts: `Config.Guide`, `Config.Index`, `Config.FriendBoost`, `Config.Hud`, `Config.Leaderboards`, `Config.LeaderboardTiming` (see [[Config]]).
