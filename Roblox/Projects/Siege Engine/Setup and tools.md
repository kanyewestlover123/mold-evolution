---
tags: [roblox, siege-engine, throw-seeds]
---
# Setup and tools

> [!info] S1: `tools/bake.luau` now saves to `build/baked.rbxl` unless you name another file, so it can never overwrite `SiegeEngine.rbxl` by accident. CastleModels and BallModels were removed (SeedModels is new). If they still show in Studio, delete them by hand: see [[S1 Strip and reskin]].

How the code in this folder gets into Roblox Studio. Part of [[Siege Engine]].

## Day to day

1. Double-click **Start Siege Engine.bat** in this folder. It opens the game in Studio and starts Rojo. Keep its black window open.
2. In Studio, open the **Plugins** tab, click **Rojo**, then click **Connect**.
3. Claude's code changes now appear in Studio by themselves.
4. Press **Play** to test. The map is rebuilt from [[Config]] every time you press Play.
5. To look at the map without playing, click **Rebuild Map** on the **Plugins** tab (Siege Engine toolbar).
6. Save with **File > Save to File** (it saves `SiegeEngine.rbxl`). Later you'll publish with **File > Publish to Roblox**.

## What's installed

| Tool | What it does | Where |
| --- | --- | --- |
| Rojo 7.7.1 | Pushes the code files in `src/` into Studio live | winget package `Rojo.Rojo`, plugin in `%LOCALAPPDATA%\Roblox\Plugins\Rojo.rbxm` |
| Siege Tools plugin | The "Rebuild Map" button in Studio | `%LOCALAPPDATA%\Roblox\Plugins\SiegeTools.rbxm`, source in `plugin/` |
| Lune 0.10.5 | Lets Claude run the game code outside Studio to check it and bake the map | winget package `Lune.Lune` |

## Files

- `src/ReplicatedStorage/` goes into ReplicatedStorage: [[Config]], [[Format]], [[LaunchMath]], since M3 [[GameMath]], CastleModels ([[Castles]]) and CritterModels ([[Critters]]), and since M4 BallModels and UiKit ([[Balls and training]]).
- `src/ServerScriptService/` goes into ServerScriptService: [[MapBuilder]], [[Plots]], [[LaunchServer]], and since M3 [[PlayerData]], CastleServer ([[Castles]]), CritterServer and Pose ([[Critters]]), since M4 ShopServer and TrainingServer ([[Balls and training]]). `Main` builds the map and starts everything when the game starts.
- `src/StarterPlayerScripts/` goes into StarterPlayer > StarterPlayerScripts: the [[Launch client scripts]] (LaunchClient, LaunchVisuals, Hud, from M2), CastleClient ([[Castles]]), PenClient and CritterUi ([[Critters]]) from M3, ShopUi and TrainingUi ([[Balls and training]]) from M4, ValleyTour (Studio-only test button, [[Launch client scripts]]) from A1.
- `default.project.json` tells Rojo where each file goes. **If this file changes, close the Rojo window and run Start Siege Engine.bat again.**
- `tools/bake.luau` builds the map with Lune, checks it, and saves `SiegeEngine.rbxl` with the map already in it.
- `tools/check.luau` checks every script compiles and tests the launch math, castles, critter rolls, pen, (M4) ball and station prices, levels and training (`lune run tools/check.luau`). It also prints how many minutes of training each zone takes on each station, and (since A1) runs `tools/pacing.luau`, a pretend player who trains, throws and buys upgrades, to check when they cross into Forest, Desert and Snow.
- `tools/throwanim_test.luau` (S1 fix) plays the spin throw on a pretend R15 and R6 character and checks it makes one smooth full spin, ends facing the valley and lets go of the joints after (`lune run tools/throwanim_test.luau`). See [[ThrowAnimation]].
- `default.project.json` also turns on **streaming** (A1): `StreamingEnabled`, and how far around the player the map loads (`StreamingTargetRadius` 1024, `StreamingMinRadius` 128). If the Output says "Streaming is off", restart Start Siege Engine.bat and reconnect Rojo, or in Studio click **Workspace** in the Explorer and tick **StreamingEnabled** in Properties. Then **File > Save to File**.
- `tools/bake.luau` also builds every castle and critter once to catch mistakes.
- `SiegeEngine.rbxl` is the place file Studio opens.

## Server size: 4 players

The map has 4 plots (playtest 4, was 6), so each server must hold at most 4 players. Roblox only lets you set this on the website, after the game is published:
1. In Studio: **File > Publish to Roblox** (once).
2. Go to create.roblox.com, open **Creations**, click the Siege Engine experience.
3. On the left, open **Places**, click the place, then **Access** (or **Settings**).
4. Set **Server size** (max players) to **4** and save.

Until then, a 5th player in the same server gets no plot (the Output shows "No free plot").

## Turn on saving (M3)

Saving (money, critters, offline earnings) only works once the game is published, and in Studio only with one setting on. Until then everything resets when you stop playing, which is fine for most testing.
1. Publish once: **File > Publish to Roblox** (skip if you already did it for the server size).
2. In Studio, open the **Home** tab and click **Game Settings**.
3. Click **Security** on the left.
4. Turn on **Enable Studio Access to API Services** and click **Save**.
5. Press **Play**. The orange "Saving is off" line in the Output should be gone.

To test offline earnings: play, catch a few critters, stop, wait at least a minute, then play again. You should get a "Welcome back!" card.
