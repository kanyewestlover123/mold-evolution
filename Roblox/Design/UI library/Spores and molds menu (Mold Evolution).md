# Spores and molds menu (Mold Evolution)

Approved 2026-12-02. #ui #roblox

**Spores tab**

![[UI library - Spores and molds menu Spores tab.png]]

Current game | remake | reference: ![[UI library - Spores and molds menu Spores tab side by side.png]]

**Molds tab**

![[UI library - Spores and molds menu Molds tab.png]]

Current game | remake | reference: ![[UI library - Spores and molds menu Molds tab side by side.png]]

Part of the full +1 Mold Evolution UI remake. Designed in FigCraft, built in Luau, previewed in [[Mold Evolution UI remake preview.html]]. Manifest IDs: `ui_inventory`. Every price, odd and number shown is a placeholder from config.

**Recipe**
1. **Power chip:** a Rainbow plate with "+N POWER" and a gleam.
2. **Spores tab:** equipped slots (+ when empty, LOCKED past the slot count), the owned row with xN chips, EQUIP BEST and FILL SLOTS. Cards use their rarity variant.
3. **Molds tab:** a Mold-plate WEARING card on the left (preview, name, rainbow `xN MULTI` chip with gleam). On the right, a 140×124 card grid: Gold wearing, Blue owned, Lime affordable, Dark too pricey. Each card has a WEAR / BUY N button.

**Effects:** gleam on the power and multiplier chips, smooth and burst on cards and tabs.

**Roblox build:** `InventoryController` with a `UIGridLayout` in the mold list. The render key includes how many molds are affordable, so cards re-tint as coins change. Buying and wearing still go through the `BuyMold` / `EquipMold` remotes, which the server validates.

**Files:** `src/client/Controllers/InventoryController.luau`, `design/figcraft/Mold Evolution UI remake.figcraft`.

Related: [[UI library]], [[Stud UI kit (Mold Evolution)]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
