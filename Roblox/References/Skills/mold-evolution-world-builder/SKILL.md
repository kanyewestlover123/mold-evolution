---
name: mold-evolution-world-builder
description: Build a new world for +1 Mold Evolution (World 2, World 3...) exactly the way World 1 was built - same hub layout, 20 zones of 7 units, cash-out and gates, same code rules, same Blender-to-Studio art pipeline, same section-by-section Studio verification - with a new theme for the zones and the hub. World 2 uses molds 11-20 (parked from World 1 on 2026-12-04). Use whenever Lord asks to start, plan, theme, build, art, wire up or verify World 2 or any later world, asks for new zone or hub themes, asks to bring molds 11-20 back, or asks how World 1 was made.
---

# Mold Evolution world builder

The recipe for a new world in **+1 Mold Evolution** (repo `C:\Users\lenovo\Downloads\mold-evolution`).
World 1 is the template. A new world copies its **structure** exactly and changes only its **theme**
and its list rows.

Read these before acting, in this order:

1. The repo's `CLAUDE.md`: the design contract and rules. It always wins over this skill.
2. [references/world1-blueprint.md](references/world1-blueprint.md): every number, position, asset
   contract and command World 1 uses. This is what "exactly like World 1" means.
3. [references/world2-plan.md](references/world2-plan.md): World 2's molds (11-20), the open
   decisions, the draft theme, the code change map and the art jobs.
4. [references/theming.md](references/theming.md): how to invent a new zone and hub theme.
5. [references/world1-build-log.md](references/world1-build-log.md): the history of how World 1
   was built, and the mistakes not to repeat.
6. [references/world2-build-log.md](references/world2-build-log.md): how World 2 was built, the
   plain vs voxel GLB sets, and the Studio pass problems (locked place, dialogs, window focus).
   Add to it as you go.

## Ground rules (from CLAUDE.md, never bend them)

- **Contract order:**
  1. Design note in the vault and Lord's OK.
  2. `CLAUDE.md`.
  3. `design/asset_manifest.csv`.
  4. `balance/balance.xlsx`, then export.
  5. Code.
  6. Tell Lord.

  Lists are contracts: 20 zones per world, 7 units per zone, 10 molds per world.
- **Numbers live in the sheet.** Only layout tunables not yet in the sheet go in `GameConfig`. Robux
  prices go in `Monetization`. Nothing is inline.
- **Server-authoritative.** The client sends intent. The server owns coins, strength, health, rolls,
  unlocks and world access.
- **Placeholders first.** Every new asset ID gets a placeholder through `Assets.get(id)` before any
  art exists. Build mechanics against placeholders and never wait for art.
- **Selim's files are his.** Add new build scripts beside his and import his kit. Never edit or
  delete his files or placeholders.
- **Strict Luau, ModuleScripts, Rojo layout.** Pure rules go in `src/shared/Core` with a Lune spec.
- **Ask, don't guess:** anything in world2-plan section 1, egg prices, spore power, Robux prices
  and the zone health curve are Lord's.
- **Studio:** run Studio and 3D viewers only on Lord's PC, never Selim's. Review 3D in a viewer
  throughout. Before a handoff, combine code and approved art into one verified place.

## The phases (same order as World 1)

Do one phase at a time. After each section, verify it, commit small, push, and update `HANDOFF.md`.
Then stop and tell Lord what to playtest. Do not start the next phase until Lord says so.

### Phase A. Theme and decisions (no code)

1. Draft the world theme with [theming.md](references/theming.md): the arc, 20 zone rows, the hub
   skin and the palette. For World 2, start from the draft in world2-plan section 2.
2. Save it as `Roblox/Design/Mold Evolution World N theme.md` (tags `#roblox #mold-evolution #design`).
3. Ask Lord every open decision (world2-plan section 1) in one message, with the default for each.
4. With Lord's OK, write the World N section into `CLAUDE.md`: the zone table, the mold range and
   the unlock rule.

### Phase B. Contract and numbers

1. Manifest rows for every new ID, status `placeholder`. Use World 1's naming:
   - `zone_NN_<slug>` and `zone_NN_<slug>_portal`
   - `unit_NN_small|medium|boss`
   - `fx_NN_attack`
   - `hubN_*`
   - `music_wN_*`
2. Sheet: zone rows with a `world` column, mold rows (already there for 11-20), and Lord's health
   curve. Save in Excel. Run `python scripts/export_balance.py`.
3. Update the contract checks in `export_balance.py` (20 zones per world).

### Phase C. Rules, headless (like World 1 phase 1)

1. Add `GameConfig.worlds` and make `Core/Molds`, `Core/Aura` and `Core/Economy` world-aware,
   following the code change map.
2. Add Lune specs:
   - world ranges and global mold tiers
   - aura range
   - teleport and unlock across the world border
   - entrance safety for every new zone's pattern and speed
   - chase speed under the walk speed
   - any save migration
3. `python scripts/check.py` must be green before any Studio work.

### Phase D. World in the game, with placeholders

1. `WorldService`: `buildHub(world)` copies World 1's hub coordinates offset by the world's origin,
   then `buildArena` runs for every zone of every world. Add the unlock path from Lord's decision.
2. `ZoneService`: last zone per world, return to that world's hub on death and on cash-out, and
   validate the world unlock on the server.
3. Client: the world's molds in its shop, an all-owned inventory, a world switch in the teleport
   menu, and signs.
4. Add a `world` dev command to `DevService`.
5. Verify in Studio Play:
   - walk the new hub from spawn: shop on the left, pads on the right, eggs behind
   - clear zone 21, cash out
   - die and land in the right hub
   - teleport both ways
   - buy and wear mold 11
   - check the aura size and the recommended tier on the gates

### Phase E. Art (like World 1 phase 3)

Build every category with Selim's kit into new `_w2` build files:

- arenas
- hub ground and hub pieces
- portals
- units
- attack effects

Molds 11-20 already exist. The order per category:

1. `assetbuild.py`.
2. `voxel_stud.py` pass.
3. Check the previews and `_all.png` sheet in a remote viewer. Fix and rebuild until they read well.
4. `publish.sh`.
5. Studio Import 3D of the packed GLB into `MoldEvolution-art.rbxl`.
6. `install_assets.luau` through `execute_luau` in Edit mode.
7. Save.

Follow the asset part contract and sizes in the blueprint exactly. Then:

- re-measure sparkles (`scripts/measure_sparkles.luau` -> `SparkleParts`)
- add spinning parts to `SpinParts`
- set manifest rows to `in_progress` or `review` with `real_asset_ref`

Import quirk: if the preview's "imported before?" banner freezes, press Escape, clear the queue
and reopen.

### Phase F. Handoff

1. Package with `scripts/package_place.luau` (see `PLAYTEST.md` "Package code and assets") into a
   new output path. Verify it, then replace `playtest/MoldEvolution-Combined-Handoff.rbxl`.
2. Add World N lines to `PLAYTEST.md`, run them and log the results.
3. Update `HANDOFF.md`: what changed, what was checked in Studio, and what was not.
4. Write a vault milestone note.

## Verification loop (every section, no exceptions)

1. Edit.
2. `python scripts/check.py` must be all green.
3. Studio: `rojo serve` syncs in **Edit** mode only. Stop Play, let it sync, then Play.
4. Prove it with the Studio MCP: screenshots, plus `game.ServerStorage.DevCommand:Invoke(...)`
   with `coins`, `xp`, `trained`, `clear`, `zone`, `mold`, `world` or `dump`.
5. Commit with a clear message and push.
6. Say plainly what was verified and what was not (phone layout, a real device, persistence).

## Definition of done for a world

- [ ] Theme note in the vault, approved. World section in `CLAUDE.md`.
- [ ] Manifest and sheet rows for every new ID, export fresh, contract checks pass.
- [ ] The hub matches the World 1 layout numbers (blueprint) with the new skin and palette.
- [ ] 20 zones: 7 units each, a pattern, cash-out, exit, gates and recommended strength and tier.
- [ ] The world's 10 molds are sold, wearable, with auras, and gate the recommended tiers.
- [ ] Unlock, teleport and death routing between worlds are server-validated and tested.
- [ ] Every new asset is a placeholder or installed art under its exact ID.
- [ ] Gates green, Studio Play verified, `PLAYTEST.md` logged, combined place rebuilt, pushed.
