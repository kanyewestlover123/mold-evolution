---
tags: [roblox, throw-seeds]
---
# ThrowAnimation

`src/ReplicatedStorage/ThrowAnimation.lua`. Added in the S1 fix (2026-11-14), rebuilt after playtest 3 (2026-11-14). Part of [[Throw Seeds for Plants]], milestone [[S1 Strip and reskin]].

The hand throw, copied frame by frame from the Throw Food For Animals gameplay videos (`References/Videos`, the throws at 0:13 and 1:11 of the 2026-11-13 video). It moves the character's joints straight from the script, so there is no animation to upload, and it works on both R15 and R6 characters.

## What makes the reference feel powerful (playtest 3)

The first version spun smoothly for 0.8 s with the camera swinging round. It looked floaty. Stepping through the video showed the power comes from **rhythm and camera cuts**, not from the spin:

1. **A white flash** the instant you tap.
2. **A still beat** (about 0.6 to 0.9 s): PERFECT shows, the meter stays up, the character braces and holds still.
3. **A very fast snap** (about 0.3 s): twist back, arm over the top, lunge, release.
4. **A hard camera cut** at release to a close, low, wide shot *in front* of the character looking back at them, with white wind streaks and a bright haze. The spin happens here, as the follow-through, with a big white slash from the hand.
5. **Another hard cut** after about half a second, straight to chasing the seed.

## What ours does now (0.95 s from tap to release)

1. **Tap**: white flash. You brace (a bit lower, more coiled) and hold still while PERFECT shows. The camera creeps in a little.
2. **Snap** (0.35 s): twist back hard, the arm comes over the top, big forward lunge, the seed leaves your hand.
3. **Front shot** (0.5 s): the camera cuts to just in front of you, low and wide, wind streaks flying across the screen. Your throw's momentum spins you round with arms flung out, a wide white slash trailing from your hand.
4. **Chase**: the camera cuts behind the seed, the view starting a little wide and settling.

While you're on the strip you stand in a **ready pose** (knees soft, seed up beside your shoulder).

The camera and screen effects are in [[Launch client scripts|LaunchClient]].

## Tuning (all in [[Config]] > `Config.Launch`)

| Setting | What it does |
| --- | --- |
| `ThrowPauseSeconds` (0.6) | The still beat after the tap. 0 = no pause. Try 0.4 to 0.9. |
| `WindupSeconds` (0.35) | The snap, from the end of the pause to release. Smaller = more violent. |
| `TapFlash` (0.55), `TapFlashSeconds` (0.15) | The white flash on the tap (0 = off) |
| `Slash` (Width 3, Lifetime 0.25) | The white slash: how far past the hand it reaches, how long it lingers |
| `PausePushIn` (1.5) | How far the camera creeps in during the pause |
| `FrontShot` | The front shot: `On`, `Seconds` (0.5), `Distance` (5, smaller = closer), `Drift` (2), `Up` (0.6), `Side` (-1), `Fov` (22, how much wider) |
| `WindStreaks` (10), `WindStreakSeconds` (0.2), `WindHaze` (0.45) | The wind in the front shot (0 = off) |
| `ThrowFovKick` (10) | How wide the view starts when it cuts to the chase |
| `AimCameraBack`, `AimCameraUp`, `AimCameraSide` | The close over-the-shoulder view while aiming |

The poses themselves (how far each joint turns at each moment) are at the top of `ThrowAnimation.lua`, like the seed and critter models are art in their own files.

## Which character joints it moves

Roblox characters have two kinds of joints. Older places use **Motor6D** joints; newer places can switch on **AnimationConstraint** joints (Workspace > `AvatarJointUpgrade`). The script moves either kind. If it finds no joints at all, it prints a yellow `[ThrowAnimation]` warning in the Output window.

## The seed in your hand

Drawn by [[Launch client scripts|LaunchVisuals]] at `Config.Launch.HeldSeedScale` (0.35) of its flying size, then it grows to full size over `SeedGrowSeconds` (0.25 s) after it leaves the hand.

## Who sees it

You see your own throw with the camera cuts and effects. Other players see your body do the throw and the slash, with no camera or screen effects (their seeds stay hidden, as before: `ShowOtherPlayersShots`).

## Checked outside Studio

`lune run tools/throwanim_test.luau` plays the throw on a pretend R15 and R6 character: only a small brace (no spinning) during the pause, one smooth full spin with no jumps between frames, ending facing the valley, and the joints go back to normal after.

## Playtest 4 rebuild (2026-11-14)

This replaces the sections above where they differ.

- **Posed where I could see it.** The poses were made on a test character in a 3D viewer, next to the reference frames, instead of by guessing numbers.
- **Ready pose:** standing easy, seed by your side (the reference does this).
- **The throw** (0.6 s after a 0.5 s pause): full spin into a deep crouch, the coil (bent forward, throwing arm straight back, other arm pointing down the valley), up and over the top, lunge, release, follow-through.
- **Ankles are posed too**, so feet stay flat in the crouch.
- **Camera** ([[Launch client scripts|LaunchClient]]): rushes in over your shoulder as the spin starts, cuts to the front `FrontShot.CutAt` (0.24 s) into the spin, holds until `FrontShot.AfterRelease` (0.22 s) after the seed leaves your hand, then cuts to the chase. So the coil and the throw are seen from the front.
- **R6 characters** (no knees): they sink less and swing their legs less.
- `FrontShot.Seconds` is gone. New: `CutAt`, `AfterRelease`, `RushBack`, `RushUp`, `LookUp`. Defaults changed: `Distance` 7.5, `Up` 1, `Side` -1.5, `Fov` 10.


## S14 candidate (not integrated) — 2026-11-16

See [[S14 character emotes]] and [[2026-11-16 S14 live baseline and pending retest]]. Candidate source is in the assigned Codex workspace, commit `9c935c0`. IsEmoting lets CarryPresentation and TrainingUi yield arm ownership; carried plants follow the animated palms. TrainingCheerSpeed and PlantNearDistance are tunable in Config.Emotes. Reward emotes return to Aim/Off and never interrupt throws. The reveal cheer is scheduled after camera return. Actual corrected live checks and normal-place integration remain required.


S14 final integration: [[2026-11-16 S14 emotes and left HUD integrated]]. Candidate notes above are superseded. VisualEmoteToken is a local character attribute that shares visual arm ownership across client contexts and clears on completion, throw or Stop. It carries no server result. Carry follows the palms during emotes; training yields its cosmetic toss. Final source is in the normal vault and place, pending Selim playtest.
