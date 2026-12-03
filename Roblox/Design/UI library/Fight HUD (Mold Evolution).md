# Fight HUD (Mold Evolution)

Approved 2026-12-02. #ui #roblox

![[UI library - Fight HUD.png]]

Current game | remake | reference: ![[UI library - Fight HUD side by side.png]]

Part of the full +1 Mold Evolution UI remake. Designed in FigCraft, built in Luau, previewed in [[Mold Evolution UI remake preview.html]]. Manifest IDs: `ui_health_bar`, `ui_enemy_bar`. Every price, odd and number shown is a placeholder from config.

**Recipe**
1. **Health bar:** 20 px studded bar. The variant steps from Lime to Gold to Red as health drops (`setBarVariant`).
2. **Objective:** a Purple plate with the zone title in yellow, enemies left, coins at risk and the cash-out prompt.
3. **Leave:** a Red LEAVE plate.
4. **Unit bars:** the same studded bar over each disinfectant.

**Effects:** shake and a red "-N" float on every hit.

**Roblox build:** `FightController.drawHealth` uses `StudStyle.setBarVariant`, `StudMotion.shake` and `floatText`. Health is server-owned; the client only draws it.

**Files:** `src/client/Controllers/FightController.luau`, `design/figcraft/Mold Evolution UI remake.figcraft`.

Related: [[UI library]], [[Stud UI kit (Mold Evolution)]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
