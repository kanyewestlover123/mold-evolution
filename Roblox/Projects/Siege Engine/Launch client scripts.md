---
tags: [roblox, siege-engine, throw-seeds]
---
# Launch client scripts

> [!info] S1 (Throw Seeds): **LaunchClient** now walks you to the throw spot, raises the seed behind your head, swings your arm on the tap (only on your screen), and shows the live counters at the top during flight: distance ("1,284 studs"), LUCK (1.00X to 3.00X through each zone) and the zone name, plus the big zone flash, "NEW BEST!" and "Next zone in X studs". **LaunchVisuals** draws the seed in your hand, the seed and its coloured streak in flight, a dirt puff and patch on landing, and your yellow "Best" flag. CastleClient was removed. See [[S1 Strip and reskin]]. The older notes below describe the Siege version.

> [!info] S1 fix (2026-11-14): the tap now plays the **spin throw** copied from the Throw Food For Animals videos (see [[ThrowAnimation]]). The aiming camera is a close over-the-shoulder view (no slingshot zoom-out). During the throw the camera swings round to the front of you, low, then whips back behind as the seed leaves your hand, with a small widening of the view. You can throw from anywhere along the strip on the valley edge, and other players are only hidden when they stand right next to you (`HideOthersWithin`). You also see other players do the spin throw.

> [!info] Playtest 3 (2026-11-14): the throw camera no longer swings. It stays behind you through the pause and the snap, then **cuts** to a close, low, wide front shot the moment the seed leaves your hand (with wind streaks and a white haze on screen), holds 0.5 s, then cuts straight to chasing the seed. A white flash on the tap. The meter stays up through the pause. Numbers: `Config.Launch.FrontShot`, `TapFlash`, `WindStreaks`, `WindHaze`, `PausePushIn`. See [[ThrowAnimation]].

M3 added more phone scripts: see [[Castles]] (CastleClient) and [[Critters]] (PenClient, CritterUi). M4 added ShopUi and TrainingUi, and each ball's look and landing effect here: see [[Balls and training]].

The scripts that run on each player's phone or computer. Folder: `src/StarterPlayerScripts/` (goes into StarterPlayer > StarterPlayerScripts). They only draw and send taps; the server decides results ([[LaunchServer]]). Part of [[Siege Engine]], built in [[M2 The launch]].

## LaunchClient

Your controls on the shared slingshot:
- Notices you stepping on the launch pad and asks the server to grab the band.
- Holds your character in place facing down the valley and walks it back as you pull. Jumping is off while holding (this also hides the phone jump button so a tap to throw doesn't make you jump).
- Draws the power meter (since the M3 playtest it looks like the reference: a tall pill with a dark outline, one smooth red-to-green fade in 8 segments, a white pill marker with the "+studs" number riding beside it, no gold band; sizes in `Config.Launch.Meter`), "TAP TO THROW!" under the character (tap anywhere to throw, no button since the M3 playtest), the zone word, the band banner and the skip hint.
- Runs the camera: aiming view behind you, following the ball, holding on the landing, then back.
- M3: waits to grab the band while a critter card or the My Critters panel is open, and lets the critter scripts borrow the camera for the first-catch look at your pen.
- You can walk around on the pad while aiming (the meter keeps going; you're held in place again where you stop). Stepping off the pad lets go of the band. The server also refuses a shot fired from off the pad.

## LaunchVisuals

The shared slingshot, as you see it:
- Moves the band and pouch for you only: stretched to your hands while pulling, springing forward with a wobble on release. Everyone uses the same slingshot, so each phone draws only its own player's pull.
- Hides other players while they stand on the launch pad (body and name), and shows them again when they step off.
- Only your own balls, craters and cash pops show, unless `Config.Launch.ShowOtherPlayersShots` is true.
- The wrecking ball in the pouch and in flight (with a white trail).
- M3: a shot that curves into a castle follows the bent arc from [[LaunchMath]], and skips the crater and coins ([[Castles|CastleClient]] draws the smash or bounce).
- Landing: blocky crater that fades, dust puff, dirt clods, shockwave ring (gold on Perfect), popping coins, and the big red "+$" number.
- Addendum 1 (streaming): when your throw starts it asks Roblox to load the map around the landing spot, then every 0.4 s around a point 250 studs ahead of the ball (`Config.Streaming`), so the ground is there before the camera arrives.

## ValleyTour (A1, Studio only)

A blue **TOUR** button top right, only in Studio (`Config.Testing.ValleyTour`). It flies the camera from the slingshot to the end of the valley and back in 90 seconds, showing the zone and distance at the top, and asks streaming for the ground ahead as it goes. Tap **STOP** to end early. When it finishes, the Output shows how many frames were slower than 30 FPS.

## Hud

- Money bottom left with a drawn cash-stack icon. It bounces when money comes in.
- The "LAUNCH" marker over the shared launch pad (hidden while you stand on it).
- M3: income per second ("+$5/s") just above the money. The money only bounces on bigger gains, not every second of income.
- The full HUD from brief section 10 comes in M5.
