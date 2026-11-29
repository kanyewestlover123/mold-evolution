---
tags: [roblox, throw-seeds, handoff]
---
# S14 character emotes: handoff for Codex (2026-11-16)

Selim asked Claude to "do animations". Claude ran low on usage, so this lists what is built and exactly what is left. Codex starts only when Selim says so.

## Where the work is

Folder `C:/Users/Selim/Documents/Codex/Roblox-collaboration/Claude`, branch `claude/s10-feel`, **uncommitted**, on top of the S13 stud UI work. Not yet copied into the vault source or `SiegeEngine.rbxl`.

## Built

One-shot character emotes added to the existing procedural system in `src/ReplicatedStorage/ThrowAnimation.lua`:

- New `ThrowAnimation.Emote(char, name, speed)`, a new `"Emote"` mode in `step`, and an `EMOTES` keyframe table (same joint names and fields as the throw `KEYS`).
- `SetAiming` no longer cancels a playing emote. An emote never interrupts a throw, and ends in Aim or Off.
- Three emotes: `Cheer` (dip, jump, both arms up), `Plant` (dip, push hands down, pop up), `Pump` (right fist pump).

Wired in:

| Moment | Emote | Where |
|---|---|---|
| Reveal payoff (star flash) | Cheer | `CritterUi.client.lua`, after `Juice.starFlash` |
| Plant placed | Plant | `CritterUi.client.lua` `onPlaced`, only if my character is within 14 studs |
| Plant sold | Pump | `CritterUi.client.lua`, `"Sold"` action |
| Seed bought | Pump | `ShopUi.client.lua`, after the first `BuyConfetti` |

Speeds are in `Config.Emotes` (0 switches one off). `tools/s5_ui_test.luau` line 124 now registers `ThrowAnimation` for the headless UI harness.

## Checks

`check.luau` passes. 24 of 25 `*_test.luau` suites pass; `s7_visual_test` fails as it did before this work. **Not checked live in Studio.** No test covers the new emotes.

## Left to do, in order

1. **Look at each emote live in Studio** on R15 and R6. The pose signs are guesses from the throw poses:
   - `Plant` uses `Waist x = -12 / -16` for a forward lean. If the character leans backward, flip the sign.
   - Shoulder `z` (`+18` right, `-18` left) should spread the arms outward in `Cheer`. Flip if they cross.
   - `Root oy = 1.3` is the jump height in `Cheer`; R6 scales `oy` by 0.3 in `apply`, so R6 barely hops. Consider skipping that scale in Emote mode.
2. **Carried plant.** After the reveal the plant is held in the hands (`CarryPresentation.client.lua`, `InteractionPose`). Check whether the carry pose overwrites the arms during `Cheer`. Wanted result: the player lifts the plant overhead. If the two fight, play `Cheer` before the carry starts or make the carry yield during an emote, as it does for throws.
3. **Reveal camera.** Confirm the player is in frame at the payoff. If not, move the `Cheer` call to when the camera returns to the player.
4. **Second buy site.** `ShopUi.client.lua` has a second `BuyConfetti` call (about line 367) with no emote. Add `Pump` there if it is also a purchase.
5. **Training level-up.** `TrainingUi.client.lua` near the `LevelUpConfetti` call: add `Cheer`, but training holds the arms with `InteractionPose.reach`, so stop or pause that first.
6. **Other players.** Emotes play only on the local character. To show them to others, the server would have to relay them; that is a gameplay change for Claude.
7. **Add an emote test** to `tools/throwanim_test.luau`: emote starts, finishes, joints return to base, a throw is not interrupted.
8. Copy the result into the vault source and rebuild the place the usual way, then Selim playtests.

## Not touched

Server, rolls, money, prices, timings, throw keyframes, UI layout, sounds.
