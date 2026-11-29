# Hub set pieces

WorldService places each with its bottom on the ground and no rotation (LookVector = world -Z). Pivot at the centre.

| ID | Size (studs) | What it is |
| --- | --- | --- |
| `hub_mold_shop` | 206 x 11 x 26 | Giant storefront behind the 20 mold stands: 20 glowing alcoves lined up with the stands (x = -95..95, 10 apart), tier gems (green / cyan / pink / gold per 5 molds), striped scalloped awning, **MOLD SHOP** neon sign, mold mascots on the roof, spore lamps, rainbow string lights. Its decorated side faces **+Z** (toward spawn), the opposite of the other pieces, because it stands behind the stands. |
| `hub_egg_area` | 45 x 46 x 19 | Hatchery: mossy plaza under the 3 egg pedestals, straw nest ring, giant cracked eggshells with glowing yolks, shell shards, glowing mushrooms and sporangia, glowing stepping stones, motes |
| `hub_fuse_station` | 14 x 14 x 13 | 5 input pods piped into a glass-domed fusion chamber with gold + rainbow energy, gold orb and rainbow ring output, "5 dots > 1" sign |
| `hub_rebirth_station` | 15 x 13 x 13 | Tiered rune dais, giant gold ring with a rainbow vortex, rising chevrons and a light spiral, crown, glass wing fins |
| `hub_vip_area` | 16 x 15 x 14 | Marble floor, red carpet with velvet ropes, gold arch, crowned **VIP** neon sign, coin fountains, gem pillars |

| `hub_ground` | 220 x 220 floor (344 with scenery) | The hub is the inside of a GIANT petri dish: amber agar with mold colonies, glowing mycelium paths linking spawn, portals, stations, eggs, training and the shop, a "+1" spawn medallion, a dot under each portal in its zone colour, the glass dish wall far outside the invisible walls, giant glowing-spotted mushrooms and sporangia forests. Floor top 0.5 above the pivot; the installer adds the invisible 220 x 1 x 220 `Floor` collider. Built by `assets/zone_arena/_build/hub_ground.py`. |

Install: Import 3D `all_hub.glb`, then run `assets/_kit/install_assets.luau`.
Rebuild: `blender --background --python assets/_kit/assetbuild.py -- --designs assets/hub/_build --module hub --out <work> --tex 1024 --budget 16000`
