# Playtime gift boxes

Five boxes for the FREE GIFTS menu and the HUD REWARDS tile, modelled in Blender and rendered as 256 px icons. See them all in [`_all.png`](_all.png).

| Icon | Look | Used by |
| --- | --- | --- |
| `gift1` | lime box, pink bow | gifts 1-3, HUD tile |
| `gift2` | blue box, gold bow and studs | gifts 4-6 |
| `gift3` | purple box, mint bow, mushroom | gifts 7-9 |
| `gift4` | gold box, red bow, crown | gifts 10-11 |
| `gift5` | rainbow box, pink bow, crown, stars | gift 12 (3.5 hours), menu badge |

The game reads the image IDs from `src/shared/Config/UiIcons.luau`. To replace one without touching code, add an ImageLabel named `ui_icon_gift1` (to `ui_icon_gift5`) to `ReplicatedStorage/Assets/ui`.

Rebuild:

```
blender --background --python assets/ui/gifts/_build/gifts.py
python assets/ui/gifts/_build/outline.py
```
