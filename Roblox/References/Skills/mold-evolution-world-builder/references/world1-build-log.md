# World 1 build log: how +1 Mold Evolution got here

Reconstructed on 2026-12-04 from the git history of `mold-evolution` (85 commits, branch
`m3/playtest-pass`, last commit `e8769bb`), `HANDOFF.md`, `PLAYTEST.md`, the asset READMEs and
Claude's memory notes. This is the order things were done in. World 2 repeats the same phases.

People: **Lord** (mechanics, code, numbers; the user), **Selim** (art, UI, models, effects).

## Phase 0. Repo and vault (28 Nov)

- `de72440` Set up the repo as an Obsidian vault: `CLAUDE.md` (the rulebook and design contract),
  `TEAM_WORKFLOW.md`, `design/asset_manifest.csv` (every asset ID, status, owner),
  `balance/balance.xlsx` (every tunable number), empty `assets/` and `src/`.

## Phase 1. Rules first, headless and tested (28 Nov)

- `9226f5b` Rojo project, toolchain pins (`rokit.toml`), selene/stylua config, Lune test runner.
  - `scripts/export_balance.py`: `balance.xlsx` + manifest -> `Config/Balance.luau` and
    `Config/Manifest.luau`, checks the list contracts (20 zones / 20 molds / 23 spores / 10+1
    training / 3 eggs).
  - `scripts/check.py`: the 4 gates (rojo build, lune tests, selene, stylua) plus "sheet newer than
    export" check.
  - Pure Core modules: Strength, Progression, Economy, Hatch, Inventory, Patterns (the zone attack
    patterns), Fight, Profile (save shape and migrations). 53 specs green before any Studio work.
- `07454ee` Server services and placeholder assets:
  - `Assets.get(id)`: real asset at `ReplicatedStorage/Assets/<type>/<id>` if present, else a
    labelled coloured placeholder.
  - `Net`: every remote in one place, rate-limited.
  - `DataService`: retry with backoff, session lock, autosave, save on leave and shutdown, migrations.
  - World, Training, Shop, Spore, Rebirth, Zone (per-player fights) and Store (passes, stepped
    products, idempotent receipts) services.
  - Client HUD, unit rendering and screens as placeholder frames.
- `a7813d0` README. `235ea6a` Rojo pinned to 7.4.4 to match the Studio plugin.

## Phase 2. First playtest fixes (28 Nov, build m1)

Each fix came from playing it in Studio:

- `15041a4` Players were hit on arrival. Units now keep `unitMargin` from the edge, players arrive at
  `entranceInset`, 2 s spawn protection, a spec proves no unit can reach the entrance.
  `DevService` (`ServerStorage.DevCommand`, Studio only) added.
- `0c1df16` Units could still reach aura range from the entrance; margin raised, spec added.
- Data safety: `6c5a660` lock timeout 30 -> 5 min, `dc7eafd` only report a save as done when it
  wrote, `9dfea18` no double charges on boosts and slots.
- `e539813` aura effect cleaned up after a fight. `f84d7f7` auto-hatch stops spamming.
- UI readability: `f25d38b` signs and bars sized in studs, `4940178` one screen open at a time,
  `c008cbb` auto-hatch button synced, `6db2512` readable hub signs, HUD clear on short screens.
- `3f4d4f3` `PLAYTEST.md`: the pass/fail checklist and the first run's results.

## Phase 3. Vault and art pass (29 Nov, Selim)

- `a99a3af`..`6b36d88` the shared `Roblox/` vault folder (17 parts).
- All art was built **in Blender from Python code**, one design module per category, through one
  shared kit (`assets/_kit/assetbuild.py` + `assets/mold/_build/moldkit.py`):
  - `afda3ce` 20 molds (Body + `Glow_<HEX>` + `Glass_<HEX>_<alpha>` parts, pivot/front/up markers).
  - `e9aac6e` 23 spores x normal/gold/rainbow = 69 models.
  - `1283d28` 3 eggs and 11 training objects.
  - `41e67cc` 60 disinfectant units (20 zones x small / medium / boss).
  - `08faa97` 20 zone portals with glowing zone numbers.
  - `5d0756f` hub set pieces: mold shop facade, hatchery, fuse, rebirth, VIP.
  - `2192f40`, `c050f04`, `6275d1d` 20 arenas (90 x 90 floor, themed ledge, giant scenery past the
    walls) and `hub_ground` (the inside of a giant petri dish), with `arenakit.py`.
  - `c375c45` 18 UI shells, `26d6277` icon and 3 thumbnails rendered from the real models,
    `cfab47a` 26 particle effects (`fx_XX_attack` per zone + aura, hit, infected, level up,
    rebirth, fuse).
- Later the whole set was redrawn in the **voxel stud** look (`assets/_kit/voxel_stud.py`,
  `assets/voxel-stud/README.md`): stepped voxel surfaces with square studs, one category at a time.
- Install route: Import 3D the packed `.glb` into the art place, then run
  `assets/_kit/install_assets.luau`, which files each model under its manifest ID.

## Phase 4. UI and hub flow (30 Nov, Selim, build m2)

- `71cbccc`, `f787927` UI mockup, then the native UI. `5a2aa0a` portal previews.
- `1c41f95` hub flow, training and **zone cash-outs** (coins are banked on a pad, not per kill).
- `f55482f` Lord's playtest notes + reference recording -> `HANDOFF.md` (11 items).

## Phase 5. The m2 handoff, section by section (30 Nov, Lord, build m3)

Worked one section at a time, each verified in Studio Play before the next:

- `7d39cf8` Section 1, hub and training: mold ladder, tighter hub with every position in
  `GameConfig.hub`, eggs in a row, round training pads with feedback, lighting in the project file.
- `ac16719` Section 2, UI: boxless outlined announcements, two big HUD numbers, phone-safe layout,
  restyled menus.
- `340fc92`, `53562fe`, `a8dbbe1`, `cc1aed8`, `6ea94a7` Section 3 (cloud session): units chase and
  attack with a readable wind-up (`Core/Chase`, server snapshots, lag-compensated hits), trailing
  spores, hatch animation.
- `9a450d9` gate popup, plain-English wording ("strength", not "IS"), next-zone screens, teleport menu.
- `ae2f6a1` save lock-out fix, `263feb2` units walk across pattern jumps, `1b1f080` cleanup.
- `6c1604a` Selim's UI shells used when installed. `74701da`, `3236eb5` stud-style HUD and menus.

## Phase 6. Merge and rule changes (1 Dec)

- `b43b41d` Selim's combined handoff. `dbe1529` merged into m3. **Lord's call: Selim's UI wins
  wholesale**; his rules adopted: aura grows with mold tier, under-tier molds penalised per zone,
  rebirth level target rises (100, 125, then +50), spores circle the body.
- `f6f27d1`, `a074881` **Strength only from training** (level adds nothing). Mold, spores, rebirths,
  VIP form a training multiplier. Clearer health bar. The under-tier cap became a x0.5-per-tier
  penalty (zone 5 was unwinnable). Dev commands `zone` and `mold`.

## Phase 7. Stud UI, hub layout, teleport (3 Dec, Selim)

- `a669265` StudStyle / StudMotion stud UI for HUD and menus.
- `57ef98d` hub layout swap (shop left deck, training right deck, eggs back garden, stations in
  back corners), shaded per-mold auras (`MoldThemes`), moving sparkles (`SparkleController`,
  `SparkleParts`, measured with `scripts/measure_sparkles.luau`), arena glow pieces kept.
- `b2d4742`, `d99586c` combined handoff place rebuilt with `scripts/package_place.luau`.
- `50e4e59` Teleport Station: pay coins to start a run at an unlocked later zone.
- `8233d9f`, `3f7cb9f`, `55e996b`, `ea72d23` vault notes: shop UI tutorials, UI library, FigCraft.

## Phase 8. Hub pass (4 Dec, Lord)

- `d75f002` Teleport Station model in Blender (`assets/hub/_build/hub_teleport.py`, Selim's kit),
  imported with Studio Import 3D.
- `491885e`:
  - floating boxless signs, white names, green/red state per player (`SignText`, `SignController`)
  - **molds 11-20 parked** (`GameConfig.molds.activeCount = 10`, `Core/Molds`), files kept
  - mold shop in 2 rows of 5
  - bright palette (`HubPalette`) and retuned lighting
  - Teleport Station replaces the VIP stand (`SpinController`, `SpinParts`)
  - death returns to the hub in every zone
- `ea2d5f2` vault note `Design/Mold Evolution color theory.md` with before/after shots.
- `e8769bb` combined handoff place rebuilt (`playtest/MoldEvolution-Combined-Handoff.rbxl`).

## Lessons that cost time (do not repeat)

- Rojo only syncs in Studio **Edit** mode: stop Play, let it sync, press Play again.
- Formula cells need Excel to save (recalculate) before `export_balance.py`, or it errors.
- Units must never reach aura range of the entrance; keep the spec that proves it.
- Text in signs: size in studs, or a fixed text size that grows to fit. `TextScaled` labels first
  laid out out of range render as empty boxes.
- A hard damage cap made a zone unwinnable. Penalties, never caps.
- Teleporting units across the arena counted as a hit through lag compensation. Walk them.
- Import 3D: if the preview shows "Have you imported this before?" and ignores clicks, press
  Escape, clear the Import Queue (broom), reopen Home > Import. Open Cloud asset scopes are not
  granted, so Import 3D is the route.
- `install_ui.luau`: a ColorSequence over 20 keypoints is cut before 1.0 and errors.
  `(inst :: X).Prop = ...` after another statement is ambiguous Luau; use a local.
- Roblox honours only one UIScale per frame.
- Pastels wash out to white under the hub bloom; shade with hue shifts, never brown or grey.
- When main and a feature branch diverge, check which commit the other person started from
  before trusting git's merge base.
