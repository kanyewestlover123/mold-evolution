---
tags: [roblox, throw-seeds, ui, figma]
---
# S12 Figma UI design

2026-11-16. Selim connected Figma and asked for the UI. This is the design for every menu and HUD state, made in Figma first so the look is decided before any Roblox code changes. **Not built in the game yet.**

Figma file: [Throw Seeds UI](https://www.figma.com/design/gJ2sP4wkvQSvPgl3FbONIE) (pages **Components** and **Screens**). Replaces the older Codex spec from S10.

## Direction (from [[S10 rejection and feel correction]] and the GUI references)

- Dark charcoal panels, magenta-to-purple header, thick ink outline, red X. No cream or white panels.
- Chunky buttons with a darker bottom edge and an outlined white label (GUI reference 3). Green = buy, red = can't afford / stop, grey = equipped / owned, blue = equip, magenta = store.
- Glossy square nav tiles with a big icon and one word (GUI reference 1). Only four: **Seeds, Index, Plants, Store**. Two on the left edge, two on the right, like TFFA.
- Money and throw power bottom-left as icon + big outlined number, no box (TFFA).
- Font: Fredoka One (same as the game).
- **No rarity words anywhere.** Plants show mutation tags (Gold, Wet, Big...) only.

## Screens (phone landscape, 844×390)

| # | Screen | What's on it |
| --- | --- | --- |
| 01 | Garden (resting) | 4 tiles, 2 stats, one slim quest pill. Nothing else. |
| 02 | Aim | TFFA power meter beside the player, top band = PERFECT (+20), "TAP TO THROW!". No distance or zone text. |
| 03 | Flight | Tiles and stats slide away. Only a big "x12 LUCK!" that grows and changes colour as luck climbs. |
| 04 | Reveal: normal | Short. Plant big in the middle, name, income. No card. |
| 05 | Reveal: lucky | Longer. Flash, spinning rays, banner word from luck ("SUPER LUCKY!"), mutation tags pop in, income counts up. |
| 06 | Training | Tiles hidden. One XP bar, one STOP button, +XP pops. |
| 07 | Seed Shop | One sideways row of seed cards, one button each. Equipped card has a green outline. |
| 08 | My Plants | Garden count and Equip Best in the header. Cards: portrait, name, mutations, $/s, Equip/Unequip. Selling only at the Sell shop. |
| 09 | Index | Zone chips, found plants in colour, unfound as black silhouettes with ???. |
| 10 | Store | Bright gradient tiles (100x Luck R$8, Seed Pack R$79, +1 Seed R$299, 2x Money), one price button, OWNED goes grey. |

![[01 Garden.png]]
![[02 Aim.png]]
![[03 Flight.png]]
![[05 Reveal lucky.png]]
![[06 Training.png]]
![[07 Seed Shop.png]]
![[08 My Plants.png]]
![[09 Index.png]]
![[10 Store.png]]

Building blocks: ![[00 Buttons.png]] ![[00 Nav tiles.png]] ![[00 Cards.png]]

Screenshots are in `References/Images/Figma UI 2026-11-16/`. The normal-reveal screenshot was taken before a fix (avatar hidden behind the plant) and isn't saved; see the Figma file.

## In the Figma file

- 23 colour variables (collection "Throw Seeds"), matching the planned `Config.UI` colours.
- Components: Button (6 colours, Label text), Close Button, Nav Tile (4 tabs), Stat (Money/Power), Mutation Tag, Seed Card, Plant Card, Index Cell (Found/Unknown), Store Offer.
- Plant and seed pictures in Figma are flat stand-ins. In the game they stay the real 3D models (ViewportFrames).

## Known gaps

- Figma's free (Starter) plan caps how many times Claude can use Figma. The cap was hit right at the end, so the last overview screenshot wasn't taken. Two small things to tidy by hand in Figma if wanted: the Store page has no picture on the "2x Money" tile yet, and the Store tile icons for Seed Pack and +1 Seed are separate layers placed on top of the tiles.
- Portrait phone layouts not drawn yet (tiles would move to a bottom row).

## Built in the game (2026-11-16)

Selim said "build it". Code is in the Claude folder on branch `claude/s10-feel`, **not committed yet**.

- **UiKit**: new chunky button (darker bottom edge, shiny strip, thick outline), shared magenta-purple header with an ink line, red X poking out of the top-right corner, glossy menu tiles with drawn icons (sprout, book, pot, gem), mutation tag pills.
- **Menu tiles**: Seeds and Index on the left edge, Plants and Store on the right. They sit lower on tall screens so popups never cover them, and shrink a little on short phone screens. The sound button sits under the right-hand pair.
- **HUD**: money and throw power have no box now, just the icon and a big outlined number. They also hide while the seed is flying.
- **Quest**: a slim dark pill at the top centre (task, progress bar, green reward). It drops lower while a weather banner is up.
- **Seed Shop**: dark cards with the shared header. Buttons say the price (green when you can afford it, red when you can't), EQUIP (blue) or EQUIPPED (grey, with a green card outline).
- **My Plants**: a grid of cards (picture, name, mutation tags, $/s, EQUIP/UNEQUIP and Sell). Garden count and Equip Best are in the header. The held plant's card has a green outline. Rarity-coloured borders are gone.
- **Index**: found count in the header, no rarity-coloured borders, dark unknown cells with black silhouettes.
- **Store**: bright gradient tile per offer, OWNED goes grey, odds lines no longer use rarity colours.
- All colours and sizes are in [[Config]] under "S12 FIGMA UI".

Differences from the Figma design:
- No "x2 Luck" line on seed cards. The Pre-S6 request was a simple shop with no stats, and its test checks that.
- Plant cards keep the **Sell** button, because the Sell shop opens this same My Plants panel to sell. (The Figma note saying selling isn't here was wrong.)
- The flight luck display and the reveals were already rebuilt TFFA-style in S10, so they weren't changed here.

Also fixed: S11 had broken the offline tests (the Blender plant bodies and world models couldn't load outside Studio). They now load only inside Studio, and the tests use the old shapes.

Checks: compile check passes, Rojo build works, 25 of 26 offline test files pass. `s7_visual_test` still fails because its reveal-card part was written before the S10 reveal rewrite. That's not caused by this UI work. **Not checked live in Studio:** Studio access was declined this session.

## Playtest

1. In Studio, connect the Rojo plugin (it syncs from the Claude folder) and press Play.
2. Check the four tiles (two on each side), the money/power numbers bottom-left and the quest pill at the top.
3. Open each menu: Seeds, Index, Plants, Store. Look for the magenta header, the red X in the corner and the new buttons.
4. In the Seed Shop, buy and equip a seed: the button colours should change (green, red, blue, grey).
5. In My Plants, equip/unequip and sell (two taps). Walk to the Sell shop: it should open the same panel.
6. Throw a seed: tiles and money should hide while it flies.
7. Try the phone view (Studio's device emulator, phone landscape).

## Next step

Selim's playtest of the built UI. Then commit.

Related: [[S11 Blender world and plant models]], [[S10 visual finish]], [[References]].
