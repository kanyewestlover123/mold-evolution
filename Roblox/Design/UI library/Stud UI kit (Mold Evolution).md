# Stud UI kit (Mold Evolution)

Approved 2026-12-02. #ui #roblox

![[UI library - Stud UI kit.png]]

Current game | remake | reference: ![[UI library - Stud UI kit side by side.png]]

Part of the full +1 Mold Evolution UI remake. Designed in FigCraft, built in Luau, previewed in [[Mold Evolution UI remake preview.html]]. Manifest IDs: all `ui_*` shells. Every price, odd and number shown is a placeholder from config.

**Recipe**
1. **Plate:** a back frame in the lip colour, corner 12, black outside stroke 4. A `Face` frame inset 2 px, 5 px shorter so the lip shows.
2. **Face fill:** vertical gradient, darker top to lighter bottom. A 3 px rim UIStroke with a UIGradient (pale top, saturated bottom).
3. **Studs:** 24 px grid at 50% transparency, or the `ui_tex_studs` picture from `ReplicatedStorage/Assets/ui` when it exists.
4. **Shine:** two white strips at -20°, 45% and 78% transparent, clipped to the face.
5. **Variants:** Lime, Magenta, Red, Blue, Gold, Purple, Disabled, Mold, Dark, Rainbow (7 colours). Rarity map: Common Disabled, Uncommon Lime, Rare Blue, Epic Magenta, Legendary Gold, Mythic Red, Secret Rainbow.
6. **Screen shell:** dark #2B2B2B panel with a 6 px stroke, a Rainbow header plate and a gleaming title, plus a Magenta X close button (72×66).
7. **Text:** Press Start 2P (`rbxasset://fonts/families/PressStart2P.json`), white, black contextual stroke. The font has no × · › — … →, so the UI uses x - > - ... > instead.

**Effects:** smooth (hover 1.08, press 0.9), burst (12 cubes, 0.6 s), gleam (1.8 s on buttons, 3 s on titles, 2 s pause), jump, spin (50°/s), spring, wiggle (12°), fall, pop (0.35 s), count-up, floating numbers, shake, blink (1.2 s), bob (world signs).

**Roblox build:** Every look value is in `src/shared/Config/StudUi.luau`. `src/shared/StudStyle.luau` builds plates, panels, wells, bars and text. `src/client/StudMotion.luau` runs every effect on one shared RenderStepped stepper that drops dead objects. `Theme`, `Ui` and `HudView` delegate to them, so every screen picks up the kit.

**Files:** `src/shared/Config/StudUi.luau`, `src/shared/StudStyle.luau`, `src/client/StudMotion.luau`, `src/client/Theme.luau`, `src/client/Ui.luau`, `src/client/HudView.luau`, `design/figcraft/Mold Evolution UI remake.figcraft`.

Related: [[UI library]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
