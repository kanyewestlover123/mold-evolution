# ui_icons: game icon and thumbnails

| File | Size | Use |
| --- | --- | --- |
| `icon_512.png` | 512 x 512 | Game icon (Roblox crops it to a circle on some surfaces, so the art stays inside the frame) |
| `thumb_01_evolve.png` | 1920 x 1080 | Logo + the mold evolution lineup (Bread to King Cosmic) |
| `thumb_02_infect.png` | 1920 x 1080 | Bread mold with its infection aura vs the Mega Sterilizer boss and disinfectant units |
| `thumb_03_hatch.png` | 1920 x 1080 | The 3 eggs on a rainbow halo with Gold, Rainbow and Secret spores |

Preview of all four: [`_all.png`](_all.png). Upload them in Creator Hub > your experience > Places > Thumbnails / Icon.

The models are the real game GLBs, rendered in Blender, then composited with drawn sunbursts, glows,
spore particles and the slime title lettering:

```
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python assets/ui/_build/icon_renders.py
python assets/ui/_build/icons.py
```
