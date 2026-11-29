---
tags: [roblox, throw-seeds, handoff, milestone]
---
# S9 playtest fix: hotbar plants and +1 Seed plant (visual handoff)

**Status:** gameplay fix done and checked. Visual/integration stage waits for Selim to start Codex. S9 stays open until Selim's playtest.
Answers [[2026-11-16 S9 playtest failures for Claude]].

## What I found
- **+1 Seed:** the server code is correct end to end. LaunchServer reads `MonetizationServer.ExtraSeeds` at the throw, sends `shot.extra` to `CritterServer.Release`, and that grows one extra plant as `Stored` with `Caught.source = "Extra"`. If that extra grow failed, `land()` would stop before `Ready` and throwing would break, but Selim says throwing works. The likely problem: the extra plant was only a row in My Plants plus a toast, so nothing in the game showed a second plant.
- **Equip:** the server Equip/Unequip path is correct (tests cover the swaps). Nothing ever made a Tool, so the Roblox hotbar was always empty. That matches "equips don't show up in hotbar". Also, `CarryPresentation` hides the carried plant while `ThrowState` is `Aiming`/`Thrown`, so an equip made while standing on the pad looks like nothing happened.
- I had no live Studio evidence. I added a Studio-only Output log (below) so the next playtest shows exactly what the server did.

## What changed (gameplay)
Workspace `Roblox-collaboration/Claude`, branch `claude/s9-fix` (from codex/visuals `3820dbe`), commit `6be2a85`.
- `src/ServerScriptService/CritterServer.lua`: server-owned hotbar Tools; Equip/Unequip moved into shared `equipRecord`/`unequipRecord`; `[Inventory]` Studio log.
- `src/ReplicatedStorage/Config.lua`: `Config.Inventory.HotbarTools = true`, `Config.Testing.StudioInventoryLog = true`.
- `tools/s9_test.luau`: 27 new hotbar checks.

## Integration contract
- Every plant that is `Held` or `Stored` (and not still growing in the reveal) is a `Tool`:
  - `Stored` → in `player.Backpack`. The plant in your hands → in `player.Character`. Garden, sold or still-growing plants → no Tool.
  - Tool: `Name` = plant name with mutation names ("Gold Wet Sunflower"), `RequiresHandle = false`, `CanBeDropped = false`, `ManualActivationOnly = true`, `ToolTip` = rarity, `TextureId` empty.
  - Attributes: `PlantTool = true`, `PlantId` (number = name of the entry in `Player.Critters`), `Species`, `Mutation`, `Weather`, `Rarity`, `Income`.
- Tapping a hotbar item = Equip (Tool moves into the character); tapping it again = Unequip. The server checks the move, updates the save, then puts every Tool back where the save says. It refuses during a reveal ("Wait for your plant to finish growing!"). My Plants `Equip`/`Unequip` (Game remote, numeric id) work as before and move the Tools too.
- Order: oldest plant first; new plants join the end. The extra plant appears in the hotbar right away; the throw's plant appears (equipped) when the reveal ends.
- The held model is still `Character.CarriedCritter` (welded to the root) with `Carrying` attribute. Unchanged.

## Visual work for Codex
1. **Hotbar icons:** set `Tool.TextureId` client-side or ask for a server field. The server doesn't need it. Without an icon, Roblox shows the name text. A client script may read the Tool attributes to draw a custom hotbar instead, but must only move Tools into/out of the character (never create, rename or destroy them).
2. **Layout:** the default Roblox Backpack hotbar is now visible at the bottom. Check that the bottom HUD and buttons don't cover it on phone, and decide if the hotbar should look like TFFA's.
3. **Visible equip on the pad:** `CarryPresentation` hides the held plant while `ThrowState` is `Aiming`. Consider showing it or a hotbar highlight so equip is obvious there.
4. Optional: make the +1 Seed second plant more obvious when it lands (e.g. a small second plant pop or a hotbar flash). Gameplay already gives it; don't add a second full growth reveal.

Keep: single Held record, server-decided equips, garden slot freeing, hand delivery, throw while holding, respawn rebuild, saves.

## Checks run
- `lune run tools/s9_test.luau`: all pass, including the new hotbar section: join, extra plant in hotbar, equip/unequip from hotbar and My Plants, switch in one go, garden/sell/pickup, refusal during reveal, respawn rebuild, `HotbarTools = false`.
- Also pass: check, s2, s3 rolls, s4 garden, s5 seed shop, s7, s8, hand delivery, launch cleanup, interaction pose, s8/s9 visual, s9 motion. Rojo build OK.
- **Not checked live:** Lune can't fire Roblox events, so the hotbar was tested with a Tool stand-in. Real hotbar taps, the phone hotbar layout and the default Animate script with handle-less tools need Studio.

## For Selim's playtest (after Codex integrates)
Open Studio's **Output** window (View → Output). Each throw prints `[Inventory] ... throw landed: +1 extra plant(s)` and two `grew ...` lines when you own +1 Seed. Equips print `equipped plant N`. If something fails, a screenshot of those lines shows where.
