# Egg hatch (Mold Evolution)

Approved 2026-12-02. #ui #roblox

![[UI library - Egg hatch.png]]

Current game | remake | reference: ![[UI library - Egg hatch side by side.png]]

Part of the full +1 Mold Evolution UI remake. Designed in FigCraft, built in Luau, previewed in [[Mold Evolution UI remake preview.html]]. Manifest IDs: `ui_egg_hatch`. Every price, odd and number shown is a placeholder from config.

**Recipe**
1. **Shell:** standard screen shell with the Rainbow header.
2. **Odds cards:** one plate per rarity in its rarity variant (Secret is Rainbow), with a spore preview, the chance and the rarity name. Odds come from `Balance` and are placeholders.
3. **Buttons:** HATCH 1 / HATCH 3 / AUTO plates. The pass-gated ones stay Disabled until owned.

**Effects:** smooth and burst on buttons, pop on open.

**Roblox build:** `HatchController` uses `Ui.plate` with `Ui.rarityVariant`. Rolls happen on the server only.

**Files:** `src/client/Controllers/HatchController.luau`, `design/figcraft/Mold Evolution UI remake.figcraft`.

Related: [[UI library]], [[Stud UI kit (Mold Evolution)]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
