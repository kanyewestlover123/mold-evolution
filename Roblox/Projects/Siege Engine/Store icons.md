---
tags: [roblox, throw-seeds]
---
# Store icons (gamepasses and dev products), 2026-11-18

Icons for the Creator Dashboard: the picture Roblox shows on the buy prompt and the game page. 512 x 512 PNG each, in `assets/store-icons/`.

![[_circle_preview.png]]

| File | Upload it on | Picture | Text |
|---|---|---|---|
| `Pass_2x_Money.png` | Gamepass "2x Money" (199) | money bag, green | x2 |
| `Pass_2x_Training.png` | Gamepass "2x Training" (149) | dumbbell, orange | x2 |
| `Pass_Plus1_Seed.png` | Gamepass "+1 Seed per Throw" (299) | seed with a sprout, pink | +1 |
| `Pass_Extra_Garden_Slots.png` | Gamepass "Extra Garden Slots" (99) | sunflower in a planter box, sky blue | +6 |
| `Product_100x_Luck_Throw.png` | Dev product "100x Luck Throw" (8) | golden seed, green | 100x |
| `Product_500x_Luck_Throw.png` | Dev product "500x Luck Throw" (28) | golden seed + more sparkles, orange (like the throw card) | 500x |
| `Product_3_Lucky_Throws.png` | Dev product "3 Lucky Throws" (38) | three golden seeds, blue (like the leave card) | x3 |
| `Product_Server_Luck_Boost.png` | Dev product "Server Luck Boost" (99) | four-leaf clover, yellow | x2 |
| `Product_Summon_Rain.png` | Dev product "Summon Rain" (49) | rain cloud, light blue | none |
| `Product_Seed_Pack.png` | Dev product "Seed Pack" (79) | gift box, teal | x3 |

The pictures follow the Store's own emoji (💰 🌱 🌻 🍀 🌧️ 🎁) and the golden seed the lucky throws show. One swap: 2x Training is a dumbbell instead of 💪, because a flexed arm doesn't read as blocks.

## Look
- Blocky (voxel) models rendered in Blender, thick dark outline, white text with a dark edge in Fredoka One (the Store's font), sunburst background.
- TFFA's gamepass icons are the model: one chunky object, black outline, an x2 chip.
- No purple anywhere.
- Roblox crops gamepass icons to a circle. Every picture and every number stays inside the circle; `compose_icons.py` checks that and fails if anything pokes out.

## How they're made (to change one)
- `tools/store_icons/voxels.py`: the blocky models (shapes and colours).
- `tools/store_icons/render_icons.py`: Blender renders each model to `assets/store-icons/renders/`.
  `"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python render_icons.py -- --out "<full path>/assets/store-icons/renders"` (use a full path: a relative one saves somewhere else).
- `tools/store_icons/compose_icons.py`: background, outline, sparkles, text and the circle check. Each icon is one line in `ICONS` (colours, picture size and spot, text).
  `python compose_icons.py --renders ../../assets/store-icons/renders --out ../../assets/store-icons`
- Bug found on the way: Blender's starter cube was hiding inside every model and showed as a white block under the seeds. The render script now clears the scene first.

## Skills used
- roblox-ui (icon rules: drawn symbols, thick even outline, checked at phone size).
- roblox-3d-model (Blender headless render, colour kept in sRGB → linear correctly).
- Not used: Cloudflare image generation (no CF keys on this machine), roblox-code (no game code changed).

Related: [[Store and luck popups 2026-11-18]], [[Throw Seeds for Plants]]. #roblox #throw-seeds
