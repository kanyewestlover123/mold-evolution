# Robux store (Mold Evolution)

Approved 2026-12-02. #ui #roblox

![[UI library - Robux store.png]]

Current game | remake | reference: ![[UI library - Robux store side by side.png]]

Part of the full +1 Mold Evolution UI remake. Designed in FigCraft, built in Luau, previewed in [[Mold Evolution UI remake preview.html]]. Manifest IDs: `ui_store`. Every price, odd and number shown is a placeholder from config.

**Recipe**
1. **Shell:** the standard dark panel with a Rainbow header, STORE title and Magenta X.
2. **VIP card:** a Gold plate with a Purple medallion that wiggles, a gleaming VIP title, benefits with black studs, and the buy plate.
3. **Rows:** Dark plates with an icon well, an upper-case name, a description and an R$ buy plate. Owned or maxed products show a Disabled status chip.

**Effects:** gleam on VIP, wiggle on the medallion, smooth and burst on buy plates.

**Roblox build:** `StoreController` with `StudStyle.plate` slabs. Every price is read from `Monetization` config, and all of them are placeholders. Exclusive Egg and coin packs are not built: they would change the fixed product list, so Lord decides.

**Files:** `src/client/Controllers/StoreController.luau`, `design/figcraft/Mold Evolution UI remake.figcraft`.

Related: [[UI library]], [[Stud UI kit (Mold Evolution)]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
