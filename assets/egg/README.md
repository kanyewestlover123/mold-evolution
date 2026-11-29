# Eggs (3)

Hub spore eggs, each on its own pedestal (about 4 x 7.5 x 4 studs, pivot at the centre, front = LookVector).

| ID | Theme | Highlights |
| --- | --- | --- |
| `egg_01` | Mossy forest egg | speckled shell, glowing hatch cracks, wrapping vines, mushroom + sporangia ring, green rune pedestal |
| `egg_02` | Crystal arcane egg | swirling blue/violet shell, gold filigree with gems, crystals bursting from the top, orbiting rune ring + shards, floating glyph stones |
| `egg_03` | Cosmic galaxy egg | galaxy shell with star specks, golden cage, jewelled crown, two planet orbits, rainbow shard ring |

Not done here: the hatch-open animation. It belongs with the hatch screen (`ui_egg_hatch`).

Install: Import 3D `all_eggs.glb` (rebuild with `assets/_kit/publish.sh` or `combine.py`), then run `assets/_kit/install_assets.luau`.
Rebuild: `blender --background --python assets/_kit/assetbuild.py -- --designs assets/egg/_build --module eggs --out <work> --tex 1024 --budget 16000`
