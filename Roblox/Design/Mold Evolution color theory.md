# Mold Evolution color theory

Written 2026-12-04 for Lord's hub recolour. **Use this for anything coloured in +1 Mold Evolution:** hub, arenas, props, signs, UI, effects. #design #color #roblox #mold-evolution

The target is the bright, vibrant look of most current Roblox simulators: sunny, saturated, toy-like, readable from across the map on a phone.

| Before | After |
| --- | --- |
| ![[Mold Evolution color theory - hub before.jpg\|420]] | ![[Mold Evolution color theory - hub after.jpg\|420]] |

What was wrong before: muddy brown cliffs and maroon plinths took up a third of the screen, the training deck was a dull dark green, the shop's cream deck and brown plinths had no identity, and everything sat at the same middle value, so nothing pulled the eye.

## The rules

1. **60 / 30 / 10.** About 60% of the screen is the base (grass, sky), 30% is the support (paths, cliffs, decks), and 10% is accent (the things you use). Accents only work because they are rare.
2. **Hierarchy by saturation and value.** Player, then enemies, then things you can use, then the background. The more important it is, the more saturated and contrasted it gets. Background stays softer, so play spaces pop in front of it. (Game Developer, *Color in games*.)
3. **Cool recedes, warm advances.** Use cool, lighter colours for the frame (cliffs, far walls, sky) and warm or saturated colours for interactive spots. The hub walls are soft periwinkle so they sit back behind the decks.
4. **One accent family per area.** Each area reads from spawn by colour alone, before any sign is legible:
   - Mold shop: violet deck, hot-pink plinths, deep violet back-row riser. Pink and violet also make the mostly green molds pop (green and magenta are complements).
   - Training: aqua deck with white pad rims, and each pad in its tier colour from the rainbow ramp (low tiers green, high tiers pink and orange), so progression reads left to right.
   - Hatch garden: sunny yellow deck with orange edging and pink, white and orange flowers.
   - Teleport Station: deep indigo stone, gold trim, cyan, blue and violet glow.
5. **Shade by shifting hue, never by adding brown or black.** A shadow side is the same hue, more saturated, lower value and nudged toward blue (`HubPalette.shade`). Mixing toward brown or grey is what made the old hub look muddy.
6. **Highlights go warm and light** (`HubPalette.tint`, toward a warm cream), not pure white.
7. **Pastels die under bright lighting.** With the hub's bloom and colour correction, pale colours wash out to white. Floors that need to read go through `HubPalette.vivid` (more saturation), and decks use mid-light colours rather than near-white.
8. **Text and signs:** names in white with a black outline; state in **green** (available) or **red** (not available). No boxes behind world signs. (Lord, 2026-12-04.)
9. **Glow is for energy, not for surfaces.** Neon goes on rings, runes, crystals and motes. Large Neon floors flatten everything.
10. **Don't overdo saturation everywhere.** Fully saturated colours on every surface cause clutter and eye strain. Keep the base slightly calmer than the accents.

## The hub palette

All in `src/shared/Config/HubPalette.luau`. Change colours there, never inline in `WorldService`.

| Role | Hex | Share |
| --- | --- | --- |
| Grass / grass light (checker) | `#5FCB3E` / `#74D853` | 60% |
| Paths | `#FFE6AE` | 30% |
| Cliffs (cool, recede) | `#A3B4F7` | 30% |
| Cliff caps | `#82E25E` | |
| Gate trim | `#4FA3FF` | |
| Route chevrons | `#FFC83D` | 10% |
| Mold deck / plinth / riser | `#C7A4FF` / `#FF4FA8` / `#8E5CF5` | 10% |
| Training deck / pad rims | `#6FDDEB` / `#FFFFFF` | 10% |
| Hatch deck / edging | `#FFD147` / `#FF8A3D` | 10% |
| Flowers | `#FF5FB3`, `#FFFFFF`, `#FF9A3D`, stems `#3FCB4A` | |
| Sign green / red | `#63FF4F` / `#FF4B4B` | |

Lighting that goes with it (`default.project.json`): Brightness 2.6, colour correction Saturation 0.2 and Contrast 0.1, bloom 0.35 at threshold 0.95, a thin light-blue atmosphere with haze 0.05 so far things stay crisp.

## Checklist for anything new

- Squint at a screenshot: can you still tell the areas apart by colour blobs alone?
- Is the thing the player should use the most saturated thing near it?
- Is any shadow brown or grey? Re-shade it with a hue shift.
- Does it survive the bloom (not washed to white)?
- Check on a phone-sized screenshot too.

## Sources

- [Color in games: an in-depth look at one of game design's most useful tools](https://gamedeveloper.com/design/color-in-games-an-in-depth-look-at-one-of-game-design-s-most-useful-tools) (hierarchy: player > enemies > interactive > background, by value, saturation and hue)
- [Game Art Color Theory: palettes and lighting](https://pixune.com/blog/color-theory-in-game-art-basics-and-complementary/) (saturation for energy, overuse causes clutter)
- [Choose an art style (Roblox Creator Docs)](https://create.roblox.com/docs/tutorials/curriculums/user-interface-design/choose-an-art-style)
- [Solid Coloring Cookbook (Roblox DevForum)](https://devforum.roblox.com/t/solid-coloring-cookbook-making-a-solid-colored-game-whilst-keeping-your-sanity/2031219)
- [How to choose hypercasual game colors](https://www.gamedeveloper.com/game-platforms/how-to-choose-hypercasual-game-colors-5-beginner-tips)

Related: [[UI library]], [[World signs (Mold Evolution)]], [[Stud UI kit (Mold Evolution)]], [[References]]
