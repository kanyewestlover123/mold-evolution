# Fuse (Mold Evolution)

Approved 2026-12-02. #ui #roblox

![[UI library - Fuse.png]]

Current game | remake | reference: ![[UI library - Fuse side by side.png]]

Part of the full +1 Mold Evolution UI remake. Designed in FigCraft, built in Luau, previewed in [[Mold Evolution UI remake preview.html]]. Manifest IDs: `ui_fuse`. Every price, odd and number shown is a placeholder from config.

**Recipe**
1. **Selectors:** one plate per owned spore in its rarity variant. The selected one goes Disabled.
2. **Lanes:** the Gold lane (5 to 1) and the Rainbow lane (5 Golds to 1). Filled ingredient slots are rarity plates; missing ones are wells with "+".
3. **Result:** a Gold plate (Rainbow stripes for the rainbow result) with READY count, POWER, and a FUSE button that is Disabled until enough are free.

**Effects:** smooth and burst on FUSE, pop on open.

**Roblox build:** Reskinned through `Ui.block` (nearest variant) inside `InventoryController.renderLanes`. Fusing happens only at the hub Fuse Station.

**Files:** `src/client/Controllers/InventoryController.luau`, `design/figcraft/Mold Evolution UI remake.figcraft`.

Related: [[UI library]], [[Stud UI kit (Mold Evolution)]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
