---
tags: [roblox, siege-engine, throw-seeds]
---
# PlayerData

> [!info] S1: new saved field `BestThrow` (your longest throw in studs, for the Best flag).

File: `src/ServerScriptService/PlayerData.lua`. Loads and saves each player's progress. Part of [[Siege Engine]], built in [[M3 Castles and critters]]. Settings in [[Config]] under `Config.Save`.

## What's saved

Money, critters (species, mutation, in pen / waiting / picked up), pen slots and expansions, shots fired (so the two free Perfects only happen once), bands reached (for skip), critters discovered (for "NEW!"), and when you left (for offline earnings).

Since M4 also: the wrecking balls you own and the one equipped, your crank station, your Crank level and XP (Crank Power comes from the level). See [[Balls and training]].

## When it saves

When you leave, every 60 seconds (`AutosaveSeconds`), and when the server shuts down.

## Saving in Studio

Roblox only lets a game save after it's published, and in Studio only with a setting turned on. Until then the game works but forgets everything when you stop, and the Output shows one orange line starting "Saving is off". Steps are in [[Setup and tools]] under "Turn on saving".

## Safety

- If loading a player's save fails, the game never saves over it that session, so a hiccup can't wipe progress.
- To start everyone fresh (for example before launch), change `Config.Save.StoreName`.
