# Numbers and toasts (Mold Evolution)

Approved 2026-12-02. #ui #roblox

**Shown on the hub HUD frame and live in the preview motion kit.**

![[UI library - Numbers and toasts.png]]

Part of the full +1 Mold Evolution UI remake. Designed in FigCraft, built in Luau, previewed in [[Mold Evolution UI remake preview.html]]. Manifest IDs: -. Every price, odd and number shown is a placeholder from config.

**Recipe**
1. **Floating gain:** "+N" over the mold every training second. It rises 40 px over 0.9 s and fades.
2. **Toast:** an upper-case Purple plate that pops in (from server `Notify`).
3. **Count-up:** numbers roll from old to new over 0.6 s.

**Effects:** floatText, pop, countUp.

**Roblox build:** `StudMotion.floatText`, `StudMotion.pop` and `StudMotion.countUp`, called from `HudController` and `FightUi`.

**Files:** `src/client/StudMotion.luau`, `src/client/Controllers/HudController.luau`, `design/figcraft/Mold Evolution UI remake.figcraft`.

Related: [[UI library]], [[Stud UI kit (Mold Evolution)]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
