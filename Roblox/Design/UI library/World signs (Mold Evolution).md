# World signs (Mold Evolution)

Approved 2026-12-02. #ui #roblox

> **Changed 2026-12-04 (Lord):** world signs no longer have plates. They are floating text: the name in white, details in green when available to that player and red when not (`Shared/SignText`, `SignController`). See [[Mold Evolution color theory]]. The plate recipe below is kept for reference.

![[UI library - World signs.png]]

Current game | remake | reference: ![[UI library - World signs side by side.png]]

Part of the full +1 Mold Evolution UI remake. Designed in FigCraft, built in Luau, previewed in [[Mold Evolution UI remake preview.html]]. Manifest IDs: `ui_shop_mold`. Every price, odd and number shown is a placeholder from config.

**Recipe**
1. **Signs:** a stud plate (radius 10, stroke 3) inside each BillboardGui, with upper-case Press Start 2P text. Variant by sign: MOLD SHOP Rainbow, TRAIN HERE Lime, HATCH SPORES Magenta, EXIT RUN Red, FUSE SPORES Purple, REBIRTH Blue, VIP Rainbow, eggs Gold. Anything else takes the variant nearest its accent, or Dark.
2. **Mold shop tags:** Gold EQUIPPED, Blue TAP TO WEAR, Lime affordable with a tilted wiggling BUY! tag, grey with a red price when too pricey.
3. **Gate board:** a dark panel with a Rainbow header, ZONE n - NAME, and the status in yellow (open) or pink (locked).

**Effects:** bob (0.35 studs, 2.4 s), wiggle on BUY!.

**Roblox build:** `WorldService.sign` builds the plates and tags each board `StudSign`; the client bobs tagged boards in `ExpeditionController`. `InventoryController.updateShopTags` finds the sign recursively, hides it, and lays the tag over it.

**Files:** `src/server/Services/WorldService.luau`, `src/client/Controllers/InventoryController.luau`, `src/client/Controllers/ExpeditionController.luau`, `design/figcraft/Mold Evolution UI remake.figcraft`.

Related: [[UI library]], [[Stud UI kit (Mold Evolution)]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
