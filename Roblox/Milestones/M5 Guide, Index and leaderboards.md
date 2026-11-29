---
tags: [roblox, siege-engine, milestone]
---
# M5. Guide, Index and leaderboards

Status: **Removed on 2026-11-14, to be rebuilt after [[SIEGE_ENGINE_ADDENDUM_1|Addendum 1]]** (built and checked 2026-11-14, never playtested)

## Removed

The owner asked to undo M5 so the throw rework in Addendum 1 lands first. Removed: the onboarding guide, the Critter Index, the Index and Shop buttons, the friend boost, and the live leaderboards (the three boards on the back cliff stay, empty). Kept: tap to place and Equip Best (the owner's own pen changes asked during M5), since they don't clash with the addendum.

The M5 code as it was is saved in `Projects/Siege Engine/archive/M5 removed 2026-11-14/` (with its code note) so it can be reused when M5 is rebuilt with the addendum's changes (new guide steps, Longest Throw instead of Biggest Hit).

Everything below describes the removed version.

Brief: sections 9 and 10. See [[SIEGE_ENGINE_BUILD_BRIEF|Build brief]]. Builds on [[M4 Wrecking balls and crank training]]. Code notes: in the archive folder above.

## What was built

**Onboarding guide (section 9)**
- A short quest line at the top middle, yellow chevron arrows on the ground sliding toward the target, and a yellow marker over it. No pop-ups.
- Steps in the brief's order: **Fire your slingshot! (0/2)**, then place your critter, then **Train your Crank Power! (Level 1/3)**, then **Fire again and reach Forest!**, then **Buy the Iron Ball**, then **Buy the Iron Crank**. Each one disappears once done.
- When you can't afford the Iron Ball or Iron Crank yet, it says "Earn $60 for the Iron Ball ($20/$60)" and points you back to the slingshot. Once you can afford it, it points to the shop.

**Critter Index**
- Blue **Index** button on the left. Opens the Critter Index: "Unlocked: X/25", the critters grouped by zone with a count per zone, a 3D picture of each one you've caught, and dark silhouettes with "???" for the rest.

**Leaderboards**
- The three boards on the back cliff now fill in: **Most Critters**, **Top Money**, **Biggest Hit**. All-time top 10 from every server, and players in your server update every 3 seconds.

**HUD (section 10)**
- **Index** (blue book) and **Shop** (red gift box) stacked on the left, Animals (paw) on the right, Crank Power and money bottom left, "TAP TO THROW!" on the pad (from earlier milestones).
- **Friend boost:** +10% income per friend in your server. A light blue line under your money shows it once a friend is there.

**Your two changes (asked during M5)**
- **Tap to place:** the PLACE button is gone. Walk into your pen carrying a critter, "TAP TO PLACE!" shows, tap a spot in the pen and it hops down there. Taps only count while you're inside your own pen.
- **Equip Best** fills the pen with your best critters and swaps out the worst if it's full. The critter in your hands counts too: it goes in if it's one of the best, otherwise it's picked up, so you can fire again.

Checked outside Studio with Lune: every script compiles and all 160 checks pass, including each guide step and its text, "an old save skips the guide", "level 3 reaches Forest", all 25 critters in the Index, and the friend boost.

## Things to know (my calls, tell me if you want them different)

- **Biggest Hit = your longest shot, in studs.** Castles have no HP since the M3 playtest, so there's no damage to rank. It counts how far the shot would have flown with nothing in the way, so it keeps growing with Crank Power even past Cloud.
- **Most Critters = critters caught in total, ever**, not how many you own (owning is capped at 60, so lots of players would tie). Saves from before M5 start at the number they own.
- **Top Money = money right now**, so it drops when you spend.
- **The Shop button says "Soon".** The Shop is filled in M8. Until then it opens a "Coming soon!" panel. Tell me if you'd rather hide the button until M8.
- **"Place your critter"** uses the same top line and pen marker as before. The guide only adds the ground arrows to your pen.
- **The friend boost only works in the real game.** Studio test players aren't real Roblox accounts, so you can't test it in Studio.
- **The leaderboards show only this server in Studio**, unless the game is published with API access on (see [[Setup and tools]]). In the real game they show the best players from every server.
- The Index and Shop buttons shrink a little on short phone screens so they don't cover your Crank Power and money.

## What to test

Rojo picks up the changes by itself. There are **four new scripts** (ProgressServer, LeaderboardServer, GuideClient, IndexUi), so if anything looks old: close the black Rojo window, double-click **Start Siege Engine.bat** again, then in Studio click **Plugins > Rojo > Connect**.

**To play as a brand new player:** with saving off (the default in Studio) every Play starts fresh. If you turned saving on, change `Config.Save.StoreName` to something new (for example `SiegeEngine_v2`) to start fresh, and change it back after.

The brief's test: **a fresh player with zero instructions plays the first 5 minutes.** Best done by someone who's never seen the game, on a phone, while you watch and don't help. Note where they get stuck.

Press **Play** and check:
1. Top middle: "Fire your slingshot! (0/2)", with yellow arrows on the ground sliding toward the launch pad. Do the arrows disappear once you're on the pad?
2. Fire. After the critter card, you're carrying it: arrows lead to your pen and "Place your critter" shows. Walk in: **TAP TO PLACE!** shows. Tap a spot in the pen: does the critter land where you tapped? Try tapping outside the pen while standing in it: it should land where you stand.
3. Back to "Fire your slingshot! (1/2)". Fire and place again.
4. "Train your Crank Power! (Level 1/3)", arrows and a marker on your crank station. Train: the arrows hide, the level count goes up, then the step changes.
5. "Fire again and reach Forest!" Fire a Green or Perfect shot into Forest.
6. "Earn $60 for the Iron Ball" (or "Buy the Iron Ball" if you already have $60). Earn it: arrows to your Ball Shop. Buy it.
7. Same for the Iron Crank: the marker should float over the UPGRADE banner. Buy it: the guide is gone.
8. Tap the blue **Index** button. "Unlocked: X/25"? Your critters in colour, the rest dark with "???"? Zones in order with counts? Catch a new critter and open it again.
9. Tap the **Shop** button: "Coming soon!"
10. Look at the three boards on the back cliff. Your name on all three? Fire a longer shot or catch a critter: do the numbers change within a few seconds?
11. Equip Best: catch more critters than your pen holds (or pick some up), then press **Equip Best** in Animals. The best ones should be in the pen and the worst picked up. Try it while carrying a good critter too: it should go into the pen and your hands are free.
12. Phone check (Test tab, pick a phone): are the Index and Shop buttons easy to hit with a thumb and clear of the money? Is the quest line readable? Does tap to place work with a tap (and not when you drag to turn the camera)? Still smooth with the arrows showing?
13. Two players (Test tab, **Clients and Servers**, 2 players): both on the boards? Each sees only their own guide and arrows?
