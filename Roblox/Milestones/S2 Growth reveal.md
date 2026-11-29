---
tags: [roblox, throw-seeds, milestone]
---
# S2 Growth reveal

Status: user reports playtest passed; requested hand delivery correction pending.

> [!info] 2026-11-14: the reviewed S2 code is now in the normal place, `Projects/Siege Engine`. Test it there with **Start Siege Engine.bat** and Rojo, as in [[Setup and tools]]. The separate preview file below is no longer needed. Details: [[2026-11-14 S2 combined into vault]].
Back to [[Throw Seeds for Plants]]. Do not advance to S3 until the user accepts S2.

## Implemented candidate

- Server-timed seed bounces, rolling and stopping while preserving throw distances.
- A half-second soil pause, sprout, bud and full placeholder plant, eyes and wake jump.
- Rarity/name card, optional timed skip, short walk toward the garden, and automatic
  camera return. No tap is required and the player is not teleported to the pen.
- Server-authoritative garden/storage delivery and full-inventory handling.
- Cleanup for respawn, delayed/queued reveal callbacks and malformed timing data.

The old species catalog, animal names and existing garden appearance are retained
for S3/S4. No sounds, monetization or later milestone features were added.

## Validation

Passed: Lune general checks and compilation, focused S2 timeline/model checks,
throw-animation checks on the candidate, Rojo project build and map bake.
The focused checks include source assertions; they do not execute a live client
or prove multiplayer behavior, phone performance, camera feel or visual quality.
No Studio playtest or 3D visual inspection has been performed by this workflow.

## One complete-feature playtest

Open the separate preview file below in Studio and press Play. It contains the
reviewed source and a baked map, so no Rojo connection is needed for this preview.
Do not connect an existing Rojo server, which could replace the preview's scripts.

Opening steps: In Roblox Studio choose File > Open from File, paste the full
preview path below into the file name box, and open it. Press Play (F5).
If Rojo is currently connected, disconnect it before opening this preview.

1. Throw a seed. Watch two bounces and rolling, then three growth stages, the card,
   walk-off and automatic camera return. Check that the feel and timing are right.
2. Throw again, try a late card skip, then reset during a reveal. The next spawn
   should regain camera/control and should not replay a stale growth card.
3. Check the plant reaches storage/garden and that a phone-sized viewport remains usable.

Try several throws, including weak and strong throws. Confirm each successful
throw delivers only one reward, then verify another throw still works after
camera return. For phone layout, use Studio's device emulator and check that
the rarity card and skip button fit and remain readable.

Report what broke, whether the reveal felt too slow or too fast, and any red
errors in Studio's Output panel. Placeholder models, old animal names and the
existing garden are expected at this milestone.

Preview file:
C:/Users/OPT/Documents/Codex/2026-11-14/referenced-chatgpt-conversation-this-is-an/outputs/S2-preview.rbxl

Reviewed source folder:
C:/Users/OPT/Documents/Codex/Roblox-collaboration/Integration/Projects/Siege Engine

The original game and saved place are unchanged. Nothing new has been published.

## User playtest — 2026-11-14

S2 test passed. The awarded plant should end up in the player's hand after the throw, not automatically go to the pen/garden. This overrides the original delivery requirement in [[THROW_SEEDS_BUILD_BRIEF]]. Correction recorded; not implemented or tested yet. S3 has not started.

