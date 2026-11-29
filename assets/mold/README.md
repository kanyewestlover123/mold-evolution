# Molds (20)

All 20 playable molds from `design/asset_manifest.csv`, built in Blender from code.

- `mold_XX_name.glb`: one file per mold (1 unit = 1 stud, face toward -Z).
- `all_molds.glb`: all 20 in one file. Import this one into Studio, not the single files. It is not committed (too big); rebuild it with `_build/combine.py`.
- `previews/`: front and back render of each mold, plus `_all_molds.png`.
- `_build/`: the generator. Change a design in `_build/molds_*.py` and rebuild.

## Parts inside each mold

| Part name | What it is | In Studio |
| --- | --- | --- |
| `Body` | the textured mold (one MeshPart, one 1024 texture) | as imported |
| `Glow_<HEX>` | glowing bits: eyes, gems, flames, spores | Material **Neon**, that colour |
| `Glass_<HEX>_<alpha>` | see-through bits: slime, water shell, crystals, rings | Material **Glass**, Transparency = 1 - alpha/100 |

`install_molds.luau` sets all of that automatically.

Triangles per mold: 9,600 to 21,800 over all parts. Every single part stays under Roblox's 20,000 limit.

## Put them in the game (about 5 minutes)

1. Open the place in Roblox Studio.
2. **Avatar** tab (or **Home** tab) > **Import 3D** > pick `assets/mold/all_molds.glb` > **Import**. Keep the scale unit on **Stud**.
3. **View** > **Command Bar**. Paste everything in `_build/install_molds.luau` and press **Ctrl+Enter**.
4. Output should say `installed 20 molds`. They now live in `ReplicatedStorage > Assets > mold`, replacing the green placeholder balls.
5. Press **Play**: you should be wearing the Bread mold, face pointing the same way as your character.
6. Save the place (Ctrl+S). Then set the manifest rows to `review` and tell Lord.

## Rebuild after a change

```
blender --background --python _build/build.py -- --out <work folder>
blender --background --python _build/combine.py -- --dir <work folder> --out all_molds.glb
python _build/sheet.py <work folder> previews/_all_molds.png
```
