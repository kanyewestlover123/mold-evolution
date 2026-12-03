# Icons (Mold Evolution)

Made 2026-12-02, waiting for Selim's review. #ui #roblox

![[UI library - Icons.png]]

Twelve HUD and store icons drawn in the style of the Shop UI tutorial references: chunky glossy objects, thick dark ink outline, light-to-saturated body gradient, darker side for depth, white gloss and a sparkle. Store (basket) and Fill slots (padlock) follow the reference basket and padlock; the rest are our own objects in the same style.

| Row | Icons |
| --- | --- |
| 1 | Store (basket), Spores (spore critter), Rebirth (orb with sprout and cycle arrows), Teleport (swirl portal) |
| 2 | Coin, Strength (slime mold), Training boost (bolt), Coin boost (coin stack, up arrow) |
| 3 | VIP (crown), Fill slots (padlock with plus), 3x hatch (three eggs), Auto-hatch (egg with cycle arrows) |

**Files:** FigCraft page "Icons (reference style)" in `design/figcraft/Mold Evolution UI remake.figcraft`; SVG sources from `design/figcraft/icons/make_icons.py` (`design/figcraft/icons/svg/`); 256 px PNGs in `design/figcraft/icons/png/`. Uploaded to Roblox; the image IDs are in `src/shared/Config/UiIcons.luau`. A `ui_icon_<name>` ImageLabel in `ReplicatedStorage/Assets/ui` still overrides any of them.

**Stud texture:** the FigCraft stud tile, converted from an overlay blend to white highlights and black shadows with alpha (`design/figcraft/icons/png/ui_tex_studs.png`), uploaded and set in `StudUi.plate.studTexture`. It replaces the solid pale squares on every plate.

**Text:** FigCraft font size = Roblox TextSize for Press Start 2P. Text is drawn at the design size (times `StudUi.text.scale`, 1.1) and only shrinks to fit the width. The old code capped text at 80% and squeezed it into tight boxes, so in game it ran at about half the approved size.

Related: [[UI library]], [[Stud UI kit (Mold Evolution)]], [[HUD counters (Mold Evolution)]]
