---
tags: [roblox, throw-seeds, ui, effects]
---
# S13 stud UI and juice

2026-11-16. Selim's feedback on the S12 build: no purple gradients at all, the buttons were not the thick stud style from the GUI references, and the game was nowhere near as satisfying as the reference videos. He asked for everything to be made far cooler, using the image and video references in the vault.

Code is in the Claude folder on branch `claude/s10-feel`, **not committed**. Checked live in Studio (screenshots below). Awaiting Selim's playtest.

![[S13 live stud seed shop.jpg]]
![[S13 live lucky reveal.jpg]]
![[S13 live store.jpg]]

## What changed

### Stud UI (GUI references 2 and 3, the stud shop tiles)
- Every button, header, menu tile and Store tile is now one flat bright colour covered in embossed studs, with a thick ink outline, a lit top line and a dark lip along the bottom.
- The stud texture is drawn once in code and tiled (no uploaded image needed). If a device can't do that, the same studs are drawn from small frames.
- Buttons squash when pressed and bounce back.
- **No gradients left in the menus.** Headers are flat: Seed Shop green, Index blue, My Plants orange, Store gold. The Store menu tile is gold instead of magenta. Luck colours no longer end in purple.
- The luck number in flight sits on a stud plate that changes colour as luck climbs.

### Effects kit: `ReplicatedStorage/Juice.lua`
One shared set of clean effects, built from what the reference videos use: ground shockwave rings, screen-facing rings, beams of light, lightning bolts, bursts of spinning cubes, four-point glints, a spinning sunburst, white star flash, confetti, floating "+$" numbers, and a world tint for suspense.

### Where they are used
| Moment | What happens now |
| --- | --- |
| Throw release | White ring pops at the hand with glints and cubes; a second green ring on PERFECT |
| Flying into a new zone | Ring bursts around the seed, screen blinks in the zone's colour, luck plate bumps |
| Landing and bounces | Crisp double ring, cubes in the zone's colour, glints; a beam of light on PERFECT |
| Reveal: charge | "1 IN ..." counts up over the seed. One strike per luck level (lightning, ring, beam, flash, shake), each in a new colour, and the world tints with it |
| Reveal: growing | The plant grows as a black silhouette with a white outline |
| Reveal: payoff | White star flash, then the real plant with spinning rays, ring, cubes and glints. Confetti for the luckiest. Luck words now sit above the plant |
| Planting | Ring, cubes and glints where it lands |
| Selling, buying, Store purchase | Confetti and a flash |
| Trainer upgrade | Ring, beam, cubes, glints, confetti |
| Training rep / level up | Pop on the trainer each rep; ring, beam and confetti on level up |
| Money going up | The number bumps and "+$" floats up |

## Tuning (all in [[Config]], bottom of the file, "S13 STUD UI + JUICE")
- `Config.UI.Stud...`, `Button...`, `Header...`: stud size, button depth, header colours.
- `Config.Juice`: sizes and timings of every effect.
- `Config.RevealJuice`: the reveal (strikes, silhouette colour, cubes and confetti per luck level).
- `Config.ThrowJuice`, `Config.MomentJuice`: throw, landing and the small moments.
- `Config.Testing.StudioRevealLevel = 4` makes every reveal play as the luckiest one in Studio (set back to 0 after).

## Things to know
- The lucky reveal tints and slightly dims the world for a few seconds (green, blue, pink), then snaps back bright. The references go fully black; this stays within the "bright everywhere" rule. `Config.Juice.FocusDim = 0` turns the dimming off.
- No new sounds were added.
- Gameplay and server code are untouched. Reveal timing is unchanged.

## Checks
- Compile check passes, Rojo build works.
- 24 of 26 offline test files pass. `s7_visual_test` was already failing before this work (its reveal-card part predates the S10 reveal). `hand_delivery_test` fails about one run in six with or without these changes (server timing test, not touched here).
- Live in Studio: menus (Seeds, Store), a normal throw and reveal, and a level-4 lucky reveal, with no errors in the Output. Not checked live: My Plants and Index panels, training, planting, selling, phone emulator.

## Playtest
1. Studio: Rojo is already connected. Press Play.
2. Open Seeds, Index, Plants, Store. Look for stud buttons and flat headers, and no purple.
3. Throw a seed. Watch the release pop, the luck plate, the landing and the reveal.
4. To see the biggest reveal: ask Claude to set `StudioRevealLevel = 4`, or keep throwing.
5. Plant it, sell one, buy a seed, train until a level up.
6. Try the phone view (device emulator, phone landscape).

Stud button and animated shop recipes from tutorial videos (2026-12-02): [[Stud Shop Button tutorial]], [[Animated Shop UI tutorial]].

Related: [[S12 Figma UI design]], [[S10 rejection and feel correction]], [[References]].
