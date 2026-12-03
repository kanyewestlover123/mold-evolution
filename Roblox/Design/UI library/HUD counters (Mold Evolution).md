# HUD counters (Mold Evolution)

Approved 2026-12-02. #ui #roblox

![[UI library - HUD counters.png]]

Current game | remake | reference: ![[UI library - HUD counters side by side.png]]

Part of the full +1 Mold Evolution UI remake. Designed in FigCraft, built in Luau, previewed in [[Mold Evolution UI remake preview.html]]. Manifest IDs: `ui_is_display`, `ui_coins`, `ui_xp_level`, `ui_vip_badge`, `ui_boosts`. Every price, odd and number shown is a placeholder from config.

**Recipe**
1. **Strength:** Mold plate 224×70 with icon, STRENGTH caption, the value, and a rainbow `x{N} MULTI` chip.
2. **Coins:** Gold plate at (12, 84), 224×36.
3. **Level:** "LV n" with a 10 px studded Rainbow XP bar. The VIP chip wiggles.
4. **Dock:** side action plates (Store, Spores, Rebirth, Teleport). The rebirth ready badge wiggles.
5. **Hub guide:** a Red plate.

**Effects:** wiggle on the VIP chip and ready badge, smooth and burst on every button, pop on the multiplier when it changes.

**Roblox build:** `HudController` builds the counters with `HudView.plate`. The values come from server state only.

**Files:** `src/client/Controllers/HudController.luau`, `src/client/HudView.luau`, `design/figcraft/Mold Evolution UI remake.figcraft`.

Related: [[UI library]], [[Stud UI kit (Mold Evolution)]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
