# Spores (23 + Gold + Rainbow = 69)

Every spore pet from `design/asset_manifest.csv`, built in Blender from code, plus its Gold and Rainbow fusion versions.

- `spore_XX_name.glb`, `..._gold.glb`, `..._rainbow.glb`: one file per asset (1 unit = 1 stud, face toward -Z / LookVector, pivot at the centre).
- `all_spores.glb`: all 69 in one file for a single Studio import. Not committed (49 MB); rebuild it with the command below.
- `previews/`: front and back renders. Overviews: `_all_spores.png`, `_all_gold.png`, `_all_rainbow.png`.
- `_build/`: the designs (`spores_a.py` = Common/Uncommon/Rare, `spores_b.py` = Epic/Legendary/Mythic/Secret, `spores.py` = build list). Shared tools are in `assets/_kit/`.

## Rarity escalation

| Rarity | What it gets |
| --- | --- |
| Common | Cute, readable, detailed texture, small props (mold fuzz, curls, splash) |
| Uncommon | A real prop personality (sponge foam, bunny ears, mushroom grove, stinky sock) |
| Rare | Props + glow accents + orbiting bits (lily-pad lotus, cheese flag, mushroom boot, rusty gear) |
| Epic | Glass and glow everywhere (slime shell, zombie eye, bioluminescent cap) |
| Legendary | Elemental crowns and orbits (ice petals, flame crown, glowing mycelium cage) |
| Mythic | Cosmic (moon with rings and horns, comet star) |
| Secret | Rule-breaking (voxel glitch, rainbow sky cloud, black hole with accretion disks) |

**Gold** (`assets/_kit/variants.py`): body re-graded to polished gold, gold neon, halo, sparkles, orbiting coins.
**Rainbow**: hue sweeps around the body, neon cycles the rainbow, rainbow arc, rainbow orbs, big sparkles.

Size: base spores are about 2 to 3.6 studs across (higher rarity = bigger). Triangles: up to ~12k per asset, every part under Roblox's 20k limit. One 512 texture per asset.

## Put them in the game

1. Rebuild the packed file (or import the single files you want):
   `blender --background --python assets/_kit/combine.py -- --dir assets/spore --prefix spore_ --out assets/spore/all_spores.glb --spacing 5`
2. Roblox Studio > **Import 3D** > `assets/spore/all_spores.glb` (scale unit **Stud**).
3. **View > Command Bar**, paste `assets/_kit/install_assets.luau`, Ctrl+Enter.
4. Output: `installed 69 assets`. They now live in `ReplicatedStorage/Assets/spore` and `.../spore_variant`, replacing the yellow balls.
5. Save, set the manifest rows to `review`, tell Lord.

## Rebuild after a change

```
blender --background --python assets/_kit/assetbuild.py -- --designs assets/spore/_build --module spores --out <work> --tex 512 --budget 9000
python assets/_kit/sheet.py <work> <work>/_sheet.png --cols 6
```
