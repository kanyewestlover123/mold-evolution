# Making a new world theme (zones and hub)

World 1's theme is "a tiny mold in a giant house, then out to the cosmos". The world gets
bigger and stranger zone by zone, from a bread box to the Cosmic Sterilizer HQ. A new world needs
its own arc with the same shape.

## 1. The arc (write this first, one paragraph)

- **One place, one story.** All 20 zones belong to one setting that gets bigger and more dangerous.
  Zone 1 is cosy and readable. Zone 20 is the boss lair, and its disinfectant combines all earlier
  patterns.
- **Never reuse a World 1 setting** (bread box, fridge, bathroom, laundry, basement, attic, garage,
  garden, pond, street, cafeteria, supermarket, cheese factory, subway, greenhouse, skyscraper,
  arctic lab, volcano, moon base, cosmic HQ). A new world can echo a mood, but not the place.
- **Every zone has a disinfectant enemy.** It must be a cleaning or sterilising thing, because the
  game is mold against cleaners. Use generic names, never a real brand.
- **The world's molds should feel at home.** Point the zone themes so each mold in the world's
  ladder roughly matches the zones it is recommended for: mold k is recommended for zones
  2k-1 and 2k of its world.
- **Scale joke stays:** you are tiny and the scenery past the walls is huge (20-60 studs).

## 2. Per zone, fill this row

| # | Zone name | Disinfectant (unit character) | Attack pattern (plain words) | Pattern key | Speed | Hero props past the wall | Floor | Zone colour |

- **Pattern key** must be one Core/Patterns already implements: `lines, sweep, lob, pulse, drift,
  rings, rotate, volley, lanes, conveyor, combined`. Zone 20 is always `combined`. A new key means
  new code and a new spec, so ask Lord first.
- **Speed** climbs about 1.0 -> 1.5 like World 1, or continues higher only if Lord says so. Chase
  speeds must stay under the walk speed (`Chase.spec`).
- **Unit character:** one silhouette that reads at 4 studs. Medium adds gear, the boss adds the
  crown kit (see the blueprint). The attack prop is baked into the model.
- **Arena:** 1-3 hero props that tell the zone at a glance from the entrance. Keep the unit area
  floor readable: low-contrast pattern, no busy texture under the fight. Glow goes on energy (cracks,
  runes, vents), never on big floors.
- **Portal arch:** a themed arch, a vortex in the zone colour, and the zone number on the keystone.
- **Zone colour:** each zone gets one hue for its vortex, medallion and glow. Neighbouring zones
  should differ clearly.

## 3. The hub theme

The hub keeps World 1's **exact layout** (blueprint): the same decks, positions, sizes and walk.
Only the skin changes:

- **Ground** (`hubN_ground`): the setting's floor. Main walk and decks stay readable. World 1 is
  a petri dish with an agar floor, colonies and glowing mycelium paths.
- **Mold shop facade, egg area, fuse, rebirth and teleport stations:** reskinned in the setting's
  materials. Same footprint as World 1's piece, and the same pivot and facing rules.
- **Palette:** a new `HubPalette` table for the world (same keys as World 1), built with the rules
  below. Each area keeps its own accent family, so players who know World 1 find the shop, the pads
  and the eggs by colour alone. Change the **base** (ground, sky, cliffs) to give the world its
  identity.

## 4. Colour rules (from `Roblox/Design/Mold Evolution color theory.md`)

1. Use 60 / 30 / 10: base / support / accent. Accents only go on things you use.
2. Hierarchy: player > enemies > interactive > background, by saturation and value.
3. Cool, lighter colours for the frame (they recede). Warm, saturated colours for interactive spots.
4. One accent family per area. Keep World 1's families: shop pink/violet, training aqua plus the
   tier rainbow, eggs sunny yellow, teleport indigo/gold.
5. Shade by shifting hue toward blue and dropping value (`HubPalette.shade`). Never mix toward
   brown, grey or black.
6. Highlights go warm cream (`tint`), not pure white.
7. Pastels wash out under the bloom: put floors through `vivid`.
8. Signs: white names with a black outline, green when available, red when not. No boxes.
9. Neon is for energy, not surfaces.
10. Bright and sunny even in a "dark" setting: lift a night or space theme with saturated
    purples, teals and pinks rather than going dark.

Checklist: squint test on a screenshot, the interactive thing is the most saturated thing near it,
no brown or grey shadows, it survives the bloom, and it reads on a phone-sized screenshot.

## 5. Write it down before building

1. Save the theme table as a vault design note: `Roblox/Design/Mold Evolution World N theme.md`.
2. Get Lord's OK.
3. Then add it to `CLAUDE.md` (the design contract): a World N zone table like World 1's.
4. Then update the manifest.
5. Then update the sheet.
6. Then write the code.
