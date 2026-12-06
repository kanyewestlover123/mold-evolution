# World 2 build log (Planet Sterilia)

How World 2 was actually built, written as it happened, and what to do differently next world.
Read with [world2-plan.md](world2-plan.md) and [world1-build-log.md](world1-build-log.md).

## Timeline

- 4 Dec 2026: theme approved (D1-D10), phases B-D (sheet, manifest, world-aware rules, two hubs,
  World Portal, Teleport world switch), review fixes. All headless, 89 specs green.
- 5 Dec 2026, headless on Lord's PC: Phase E art in `_w2` build files: arenas 21-40 and
  `hub2_ground`, portals 21-40, hub2 stations and shop, World Portal, spin and sparkle parts,
  attack effects `fx_21`-`fx_40`, units 21-40 (60). Commit `7735949` closed the headless art.
- 5 Dec 2026: Studio pass (import, install, package, Play check). See "Studio pass" below.

## Art pipeline facts (learned on World 2)

- **Two sets of GLBs per category.** `assets/<cat>/*.glb` is the plain `assetbuild.py` build
  (committed, small, `--budget 14000`). `assets/voxel-stud/<cat>-w2/*.glb` is the voxel stud
  redraw (git-ignored, up to 19,000 triangles a part). **The voxel set is what goes into Studio**,
  because World 1's installed art is the voxel look.
- `voxel_stud_w2.py` builds a World 2 hub floor (ID ending `_ground`) under
  `--category zone_arena`, so `hub2_ground.glb` lands in `voxel-stud/zone_arena-w2/`, not `hub-w2/`.
- Check freshness before importing: the voxel output must be newer than the last edit of the
  `_build/*_w2*.py` design files. Compare timestamps; rerun the voxel pass if not.
- Measure triangles straight from the GLB (read the JSON chunk, sum `indices.count / 3` per mesh)
  instead of trusting an old `build-report-*.json`. Every mesh must be under 20,000.
- Pack the import files in the scratchpad, not the repo: `combine.py -- --dir <voxel dir>
  --prefix <p> --out <scratch>/w2_<cat>.glb --spacing 10`. Split arenas in two packs
  (21-30 plus `hub2_ground`, then 31-40): about 50 MB each.
- Review with contact sheets: `sheet.py <dir> <out.png> --cols 6 --prefix unit_` works on the
  voxel folder too, so check both the plain and the voxel sheet.

## Studio pass

- **Which PC.** The repo CLAUDE.md line "keep Studio off Selim's computer" is Selim's rule for his
  machine. `C:\Users\lenovo` is Lord's PC, where Studio is allowed. Do not write "Studio stays off
  this PC" in the handoff.
- **A crashed Studio locks the place.** On 5 Dec a Studio from the night before had died with
  "Device removed (0x887a0006)" (GPU) but its process still held `MoldEvolution-art.rbxl`. A new
  Studio then showed "file in use by another Studio instance" and an Auto Recovery prompt, and
  neither dialog took clicks. Fix: list `RobloxStudioBeta` processes and their window titles, read
  the dialogs with UI Automation if clicks do nothing, back up
  `%LOCALAPPDATA%\Roblox\RobloxStudio\AutoSaves\<place>_AutoRecovery_0.rbxl`, end both processes,
  and reopen the place. Before throwing a recovery file away, compare its size and time with the
  saved place: a few KB newer at a time when only code was syncing means Rojo code, which the repo
  already has.
- **Computer use and Studio.** `open_application "Roblox Studio"` starts a new blank Studio
  window instead of focusing the open place. Focus the place window by PID instead
  (`(New-Object -ComObject WScript.Shell).AppActivate(<pid>)`), and close any blank start windows
  first so clicks land on the right window.
  If Windows will not give Studio focus (the tool says the desktop shell is frontmost), grant
  "File Explorer" (click only) and click Studio's taskbar icon.
- **Root cause of the "frozen preview": imported Scenes left in Workspace.** Each imported pack
  lands at the origin in Workspace. With two unit packs there (about 460 textured voxel meshes)
  Studio's main thread sat at 1.2 cores while idle, so the Import Preview's settings pane and
  Import button processed clicks minutes late or not at all, while the native tree pane still
  answered. After moving them out with `install_assets.luau` (ReplicatedStorage is not drawn)
  idle load fell to 0.26 cores and the next preview answered at once. **Run the installer after
  every pack**, not once at the end. To avoid pasting the 200-line installer each time, keep it
  as a temporary `ServerStorage._TmpInstallAssets` ModuleScript that returns a function, run a
  clone of it, and delete it before packaging.
- **And one import per Studio session.** Even with an empty Workspace, a second Import Preview in
  the same session never answered its settings pane. Restart Studio between packs:
  `CloseMainWindow()`, wait, force-close if needed, `Start-Process <place>.rbxl`, wait about 40 s,
  click the taskbar icon to focus it.
- **Also untick "Upload to Roblox".** After a few packs, the Import
  Preview's Import button stopped doing anything while the rest of the preview still worked
  (Collapse, checkboxes). Restarts, new file names, hovering and empty queues did not help. With
  "Upload to Roblox" unticked, Import started at once, and the meshes and textures **still got
  `rbxassetid://` IDs** (checked: 213 MeshParts, all `ContentSourceType.Uri`). The tick only
  uploads the wrapper Model as its own asset, which the game never uses. So untick it for every
  pack. (Likely cause: a limit on Model uploads that fails silently.)
  Routine per pack:
  1. Click Workspace in the Explorer, press Ctrl+M (toolbar clicks are unreliable), type the
     pack path, then **wait a full 60 s** after the preview appears before touching it. The
     settings pane draws long before it accepts clicks; clicks sent early are lost, and
     repeated clicks can toggle a box back. Click once, then zoom in to check it changed.
  2. Untick "Upload to Roblox" ("Studio Default*" gains an asterisk), make sure the root
     `Scene` row is selected (Import does nothing while a child row is selected), click Import.
  3. Wait for the queue's green tick, check the new `Scene` MeshIds start with `rbxassetid://`,
     then save (`save_place`).
  Imported `Scene` models wait in Workspace across saves, so run `install_assets.luau` once at
  the end. Keep packs at 20-35 MB so each preview loads in under a minute.
- **Upload failures.** A pack can fail with "PublishService AssetUpload failed ... StatusCode -1"
  after many uploads in a few minutes (each model is several meshes and textures). Click OK,
  wait a few minutes and import the same pack again. Nothing from a failed pack lands in
  Workspace, so a retry does not duplicate anything.
- **Packs that worked on 5-6 Dec:** `w2_hub` (6 hub2 pieces plus the World Portal), units in
  three packs of 20, portals in one, arenas in four (5 arenas each; `hub2_ground` with the
  first). Installed totals checked by script: hub 7, unit 60, zone_portal 20, zone_arena 20,
  every MeshId `rbxassetid://`, Workspace empty afterwards.
- **Effects go in by script, in chunks.** `install_effects_w2.luau` is 52 KB, too big for one
  `execute_luau` call. Split it into 4 chunks of 5 effects (keep the shared loop at the end of
  each, drop the `(pe :: any)` cast) and run them one after another. Each returns 5. Then count
  `fx_21_attack`..`fx_40_attack` in `ReplicatedStorage.Assets.effect` (20).
- **Clean up before saving for the handoff:** delete `ServerStorage._TmpInstallAssets`, check
  Workspace holds only Terrain and Camera, then `save_place`.
- **Sparkles, World 2 only.** `scripts/measure_sparkles.luau` measures every model (20-40 min).
  For a new world, copy it to the scratchpad, cut `CATEGORIES` to `hub`, `unit`, `zone_portal`,
  skip models that are not the new world's (`hub2_*`, `hub_world_portal`, number >= 21), and have
  it write progress and the result to Workspace attributes so `execute_luau` can poll them.
  Even so it is about a minute a model (87 models), because every mesh is downloaded as an
  EditableMesh. Start it, then do the docs while it runs.
- **Fresh uploads are not ready at once.** For a while after Import 3D, Output shows
  "Asset content representation is being generated" for the new mesh IDs. A mesh that cannot
  load yet is skipped by the sparkle script, and it also stops counting as a neighbour, so
  parts next to it can be listed wrongly. Wait until those lines stop (play a few seconds and
  read Output) before measuring, and check the result against the parts that are motes by
  design (the `_build` script names them).
- **Play blocks Edit tools.** If someone presses Play during a background Edit script,
  `execute_luau` on Edit fails ("Edit datamodel is not available in Play mode"). Don't stop a
  playtest you didn't start; ask, then re-check the script's progress after Stop.
