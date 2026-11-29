---
tags: [roblox, throw-seeds, marketing]
---
# Thumbnails and icon

Made 2026-11-19 for [[Throw Seeds for Plants|Launch a Seed]] in Blender, in the style of Throw Food For Animals' thumbnails (see [[References/References#Thumbnails and icon (2026-11-19)]]). The original Blender renders are text-free. The lettered exports below use those renders as the base.

| File | Size | What it shows |
|---|---|---|
| `References/Images/Thumbnails/thumb_1_giant_plant.png` | 1920×1080 | The player launches a Golden Seed at a giant Stormeye Sovereign leaping for it |
| `References/Images/Thumbnails/thumb_2_mystery_plant.png` | 1920×1080 | The same throw at a black silhouette (Dreamcatcher Dahlia). Room for a "?" and "!!" |
| `References/Images/Thumbnails/thumb_3_zone_arc.png` | 1920×1080 | One yellow arc over five zones (Sunflower Fields, Cactus Desert, Frost Peaks, Lava Gardens, Candy Canyon), landing in a gold ring by Confection Colossus |
| `References/Images/Thumbnails/thumb_4_huge_gold_plant.png` | 1920×1080 | A HUGE Gold mutant Grovefather towers over the player, who points up. Sun rays, sparkles, coins |
| `References/Images/Thumbnails/thumb_5_diamond_plant.png` | 1920×1080 | A Diamond mutant (Diamond Dahlia) leaps for a Crystal Seed |
| `References/Images/Thumbnails/thumb_6_rainbow_plant.png` | 1920×1080 | A Rainbow mutant (Cradle of Life) under a big rainbow |
| `References/Images/Thumbnails/thumb_7_galaxy_plant.png` | 1920×1080 | A Galaxy mutant (Nebula Nautilus) covered in stars |
| `References/Images/Thumbnails/thumb_8_seed_volley.png` | 1920×1080 | Four seeds (Basic, Sprouty, Golden, Crystal) at four plants, each bigger and rarer |
| `References/Images/Thumbnails/thumb_9_garden_flex.png` | 1920×1080 | The player cheers by a fenced garden of rare plants while coins fly up |
| `References/Images/Thumbnails/thumb_10_reveal_burst.png` | 1920×1080 | Sunseed Sovereign bursts out of the ground with rays and confetti. The player is shocked |
| `References/Images/Thumbnails/thumb_11_three_mysteries.png` | 1920×1080 | Three black silhouettes on pedestals, small to huge, and the throw aims at the biggest |
| `References/Images/Thumbnails/thumb_12_sky_island.png` | 1920×1080 | A huge throw up to a floating island with Cloudcot and balloons |
| `References/Images/Thumbnails/thumb_13_candy_rain.png` | 1920×1080 | Candy Rain weather over pink Candy Canyon. Donut Daisy leaps for a Candy Seed |
| `References/Images/Thumbnails/icon_launch_a_seed.png` | 1024×1024 | Genesis Bloom leaping for a Golden Seed (Roblox shrinks it to 512) |

## How it's made

- Script: `Projects/Siege Engine/tools/thumbnails_blender.py`. It renders all 14 in under a minute with EEVEE.
- The plants are the game's real models (from `tools/s20_plant_models.py`), scaled up, with an excited open-mouth face added for the picture.
- The player is the classic Roblox look from the reference thumbnails: orange swept "bacon" hair, wide grin, black suit with a white collar and blue tie, dark trousers.
- Mutation looks (Gold, Diamond, Rainbow, Galaxy) repaint the plant's body and keep its face, like the game's mutations (`recolor` in the script). Player poses: throw, cheer, shock, look.
- The seed has a rounded teardrop shape with a little sprout so it reads as a seed when small.

## Make them again

From `Projects/Siege Engine`:

1. `blender -b -P tools/thumbnails_blender.py` (all 14), or add scene names after `--`: `giant`, `mystery`, `zones`, `icon`, `gold`, `diamond`, `rainbow`, `galaxy`, `volley`, `garden`, `reveal`, `mysteries`, `sky`, `candy`.
2. Add `fast` after `--` for quick quarter-size test pictures.
3. To use a different plant, change the plant id in `make_plant(...)` in that scene (any id from [[Plant art]], zones 7–20).

## Lettered exports (2026-11-19)

![[Launch a Seed thumbnail preview.png]]

All 14 PNGs are in `References/Images/Launch a Seed - Lettered/`. [[Launch a Seed - 13 thumbnails and icon.zip|Download the 14 PNGs together]]. The thumbnails are 1920×1080 and the icon is 1024×1024. Previewed the thumbnails at 320×180 and the icon at 160, 96 and 64 px.

| # | Image | Lettering |
|---|---|---|
| 1 | Giant plant | 1 IN 1 MILLION |
| 2 | Mystery plant | WHAT DID I GROW? |
| 3 | Zone arc | 20 ZONES! |
| 4 | Huge Gold plant | HUGE GOLD! |
| 5 | Diamond plant | 50× DIAMOND! |
| 6 | Rainbow plant | 25× RAINBOW! |
| 7 | Galaxy plant | 100× GALAXY! |
| 8 | Seed volley | LAUNCH A SEED |
| 9 | Garden flex | $84Qid/s |
| 10 | Reveal burst | JACKPOT! |
| 11 | Three mysteries | WHICH ONE?! |
| 12 | Sky Island | SKY GARDEN! |
| 13 | Candy Rain | CANDY RAIN! |
| Icon | Square icon | LAUNCH A SEED |

- **Throw Food For Animals** uses a throw arc to lead the eye across the zones to an oversized Phoenix. Its compact income label tells players why that catch matters. [Roblox thumbnail](https://tr.rbxcdn.com/180DAY-e66678fe07adf09bfac01102893314a7/500/280/Image/Jpeg/noFilter).
- **Grow a Garden** uses giant plants to communicate scale and puts its offline-growing benefit in two large, outlined words. [Roblox thumbnail](https://tr.rbxcdn.com/180DAY-61c04666df42035ed970c44ad8dd17e4/500/280/Image/Jpeg/noFilter).
- **Steal a Brainrot** pairs one unusual collectible with a prominent per-second rate. The number makes the reward understandable before the player knows the collectible's name. [Roblox thumbnail](https://tr.rbxcdn.com/180DAY-b97b8ca494c3ea42ba1a34d7ab75910b/500/280/Image/Jpeg/noFilter).
- These examples suggest keeping each headline short and using it to tell players what to look for in the scene. Roblox recommends distinct, accurate thumbnails and measures qualified play-through rate. [Roblox Creator Hub thumbnail guidance](https://create.roblox.com/docs/production/publishing/thumbnails) · [Roblox discovery guidance](https://create.roblox.com/docs/discovery).

“1 IN 1 MILLION” rounds the Stormeye Sovereign's base odds in the fully open Storm Plateau pool. Actual odds vary with luck and landing depth. The mutation headlines show income multipliers from `Config.Mutations`. The garden rate adds the pictured plants' configured income, including Gold on Genesis Bloom, before player bonuses, and uses the game's `Qid` suffix.

Run [[Letter Roblox thumbnails.ps1]] from PowerShell to reapply the lettering to the original renders. It uses the vault's Fredoka One font and the transparent [[Launch a Seed wordmark.png]] on the volley and icon.
