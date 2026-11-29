# UI shells: +1 Mold Evolution

18 designed UI shells, one per `ui_*` manifest ID (`ui_icons` is images and lives in `icons/`).
Previews: [`previews/_all.png`](previews/_all.png), plus one PNG per ID in `previews/`.
Each preview shows the shell with **mock game content** (white text, bars and buttons) at the
exact positions the code uses, so you can judge it the way the player will see it.

## Install (Studio)

Open `install_ui.luau`, copy everything, paste into **View > Command Bar** and press Enter.
It replaces the plain placeholder frames in `ReplicatedStorage/Assets/ui` with the designed
shells, under the same names. No code changes: `Assets.ui(id)` picks them up.
Running it again is safe; it replaces only these shells.

## How a shell works

The game clones the shell, sets its Position and Size, then adds its own labels, bars and
buttons on top. So each shell is a decorative container:

| Child | ZIndex | What it holds |
| --- | --- | --- |
| `Back` | 0 (behind the game's content) | pulsing glow, drop shadow, slime drips, gradient face with a 3 px gradient stroke, gloss, spore speckles, shine sweep |
| `Front` | 2 | badges that hang **outside** the edges: mold mascot, coin, heart, crown, bolt, egg, rings, sparkles, confetti, bubbles |
| `Juice` | LocalScript | cosmetic motion: pop-in, shine sweeps, spinning sunbursts and rainbow strokes, pulsing glows, breathing hearts and sparkles, bobbing crowns and bubbles |

All sizes are Scale or edge-relative, so the shells fit whatever size the code sets. The top-right
corner of the screens stays clear for the game's X button. Every stroke is 3 px.

## The shells

| ID | Theme | Highlights |
| --- | --- | --- |
| `ui_is_display` | toxic green slime | mold mascot, gold "+1" badge, slime drips |
| `ui_coins` | gold pill | stacked bobbing coins |
| `ui_xp_level` | electric blue pill | "XP" badge |
| `ui_boosts` | purple-magenta | lightning bolt, diagonal energy stripes |
| `ui_vip_badge` | gold with a purple stroke | jewelled crown, pop-in |
| `ui_health_bar` | crimson | breathing heart, blood-red drips |
| `ui_enemy_bar` | slim dark red | tiny gloss, sits over enemies |
| `ui_disinfected` | crimson and cyan | hazard stripes, disinfectant bubbles, spray streaks |
| `ui_zone_cleared` | green and gold | double sunburst, crown, confetti |
| `ui_reveal_legendary` | molten orange | counter-rotating sunbursts, crown, sparkles |
| `ui_reveal_secret` | black-violet starfield | rainbow sunbursts, spinning rainbow stroke, twinkling stars |
| `ui_egg_hatch` | purple and gold | cracking egg badge, title band |
| `ui_inventory` | mold green | mascot, drips, spore speckles |
| `ui_store` | pink and gold | striped header, coins, gem |
| `ui_fuse` | gold to rainbow | merge badge, rainbow stroke |
| `ui_rebirth` | cosmic | spinning rainbow rings and rays |
| `ui_portal_recommended` | portal purple | spinning vortex rings |
| `ui_shop_mold` | lime price tag | tag hole, coin, sparkle |

`ui_shop_mold`, `ui_fuse`, `ui_rebirth` and `ui_portal_recommended` are not used by the code yet,
but their shells are ready for when they are.

## Editing

Everything is generated from one tree, so the previews and the installer cannot disagree:

```
python assets/ui/_build/ui_shells.py
```

- `_build/uitree.py`: node helpers, Luau emitter, PIL preview renderer
- `_build/ui_shells.py`: the 18 designs and palettes
- `_build/juice.luau`: the motion script embedded in every shell
