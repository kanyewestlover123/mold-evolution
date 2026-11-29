---
tags: [roblox, siege-engine, throw-seeds]
---
# LaunchServer

> [!info] S1 (Throw Seeds): the slingshot and castles are gone. "Aim" now just checks you are on the throw pad and starts the meter (`ThrowState` = "Aiming", sends your max range). "Fire" works out the landing spot: max range x the meter zone's power, straight down the valley, no curving. The seed leaves your hand after `WindupSeconds`. On landing the server saves your best throw (`BestThrow`, sends "NEW BEST!") and a critter from that zone pops out where the seed landed (S2 makes this the plant reveal). `Config.Testing.StudioThrowPower` lets you throw far in Studio. See [[S1 Strip and reskin]]. The older notes below describe the Siege version.

> [!info] S1 fix (2026-11-14): you can throw from anywhere along the strip, so the seed starts from where you stand. Throws from near the ends drift in a little so they land at least `Config.Map.LandingSideClear` studs from the valley walls. The seed leaves your hand `WindupSeconds` (0.8) after the tap, at the end of the spin.

> [!info] Playtest 3 (2026-11-14): the seed now leaves your hand `ThrowPauseSeconds + WindupSeconds` (0.6 + 0.35 = 0.95 s) after the tap (`LaunchMath.releaseDelay`).

File: `src/ServerScriptService/LaunchServer.lua`. The server side of the one shared slingshot. Part of [[Siege Engine]], built in [[M2 The launch]].

The server decides every result. Phones only ask and draw.

## How a shot goes

1. Phone: "Aim" (I'm on the pad). Server checks you're really on the launch pad, starts the meter clock, raises your arms, and sets your `SlingState` to "Pulling". Any number of players can be on the pad at once; each has their own band state.
2. Phone: "Fire" with the tap time. Server works out where the marker was at the tap (using the phone's time only if it's within `TapTimeTolerance` of what your ping says), picks the zone, forces Perfect for your first `GuaranteedPerfectShots`, then works out distance, band and flight time with [[LaunchMath]]. It sends "Shot" (phones only draw their own unless `Config.Launch.ShowOtherPlayersShots` is on).
3. M3: before sending "Shot", it asks [[Castles|CastleServer]] whether one of your castles stands in that band. If so the ball curves into it (the shot carries an `aim` point and the castle as `to`). Your first two shots fly straight at your Farmland Hut.
4. After the flight time the server lands the ball. Castle: [[Castles|CastleServer]] says whether it breaks; if it does, [[Critters|CritterServer]] releases a critter. No castle: it adds the coin bundle to your money. Then it tells everyone "Landed". "Skip" lands it early if you've been to that band before and 1 second has passed.
5. After the landing pause it tells your phone "Ready" and the loop starts again.

Phone messages that arrive at the wrong time (firing twice, firing before the meter shows, skipping too early) are ignored, so tap spamming does nothing.

## What it keeps per player

- `CrankPower` and `BallIndex` as attributes on the player. Money lives in [[PlayerData]] (saved) and shows as the `Money` attribute.
- Shot count (for the free Perfect shots) and which bands you have landed in (for skip) are saved in [[PlayerData]] since M3, so only brand new players get the free Perfects.
- `SlingState` ("Idle", "Pulling", "Released") on the player, which your phone uses to draw the band.

## Shared pad

Everyone's character is put in a collision group that doesn't collide with itself, so players walk through each other and can all grab the band at the same spot.

## Hooks for later milestones

- M3 hooked castles into `onFire` (picking the target) and `land()` (hit or ground). The shot carries its `damage` (ball damage x2 on Perfect).
- You can only grab the band once your save has loaded.
- M4 changes `CrankPower` and `BallIndex`; the launch already reads both.
