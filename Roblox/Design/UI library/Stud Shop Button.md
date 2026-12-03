# Stud Shop Button

Approved 2026-12-02. #ui #roblox

![[UI library - Stud Shop Button.png]]

Rebuilt in FigCraft from [[Stud Shop Button tutorial]]. Compared with the reference here: ![[UI library - Stud Shop Button side by side.png]]

**Recipe**
1. **Back (bottom lip):** 300×100, corner radius 15, fill #5A0408, black stroke 4 outside.
2. **Face:** 300×95, aligned to the top so 5 px of the back shows as a lip. Linear fill from #FF1414 at the top to #FF9393 at the bottom. Edge stroke is a gradient from #FFC9C9 to #FF0000, inside, about 3. White inner shadow: X 0, Y 0, blur 7.
3. **Studs:** the stud tile at about 50% opacity in overlay blend, about 30 px per stud.
4. **Shine:** two diagonal white strips (35 wide at about 55%, 86 wide at about 22%), rotated about 20°, layer blur 7.4, clipped to the face.
5. **Icon:** 190×190 behind the text, tilted -12°, about 70% opacity.
6. **Text:** Press Start 2P 48, white, black stroke 3 outside, top at y 21.

**Effects:** smooth (hover 1.08, press 0.9), burst (12 cubes, 0.6 s, reach 0.6 button heights, 40–66 px), gleam (1.8 s sweep, 2 s pause, pale yellow band because white text can't get brighter).

**Roblox build:** Frame + UICorner + UIStroke with a UIGradient child; stud and shine pictures as ImageLabels (each 1024 px or smaller); UIScale for smooth; UIGradient Offset tween for gleam; burst cubes in a layer outside any clipped frame.

**Files:** `design/figcraft/Shop UI tutorial rebuilds.figcraft`, `design/figcraft/assets/` (font, stud tile, basket icon).

Related: [[UI library]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
