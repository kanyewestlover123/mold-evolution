---
tags: [roblox, siege-engine]
---
# Castles

Every player's own castles in the valley. Part of [[Siege Engine]], built in [[M3 Castles and critters]] and reworked after playtest 1. Numbers in [[Config]] under `Config.Castles` and `Config.BandCastleLooks`.

## The rules (since the M3 playtest)

- **One castle per band** per player (6 in all). Only you see yours.
- **No HP.** Any shot that reaches a band flies straight into that band's castle and smashes it. No "Too strong!".
- A shot that falls short of Farmland hits the ground and pops a coin bundle, like in M2.
- A broken castle pops back after 3 seconds, or instantly if your next shot gets there first.
- **Starter shots:** a brand new player's first two shots (always Perfect) go into the Farmland castle (`StarterBand`).

## Look and size

Each band's line in `Config.BandCastleLooks` has its colours, a `Style` (the Hut, Keep or Fortress shape) and a `Scale` (2 = twice the old base size). Farmland is a big straw hut, Forest a log keep, the rest fortresses that grow a little each band. Cloud castles float on a blocky cloud. They stand in the middle of the valley, halfway into their band (`Castles.X`, `Castles.Depth`).

## The parts

| File | Runs on | What it does |
| --- | --- | --- |
| `src/ServerScriptService/CastleServer.lua` | Server | Keeps each player's castles (standing or broken), picks the castle a shot flies into, respawns. |
| `src/StarterPlayerScripts/CastleClient.client.lua` | Phone | Builds your castles, the smash (chunks fly apart and fade after 2 s), the pop back. |
| `src/ReplicatedStorage/CastleModels.lua` | Both | Builds one castle out of chunks, in its band's look, style and size. |
| `src/ReplicatedStorage/GameMath.lua` | Both | Castle spots and the hit point. See [[GameMath]]. |

## History

- M3 (first build): 3 castles per band (Hut, Keep, Fortress) with HP x12 per band, smart aim, "Too strong!" and HP tags. Removed after playtest 1 (brief section 11d).
