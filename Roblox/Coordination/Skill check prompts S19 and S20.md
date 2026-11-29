---
tags: [roblox, throw-seeds, collaboration]
---
# Skill check prompts: S19 and S20

Paste one prompt into a **new, separate chat** in this vault (`C:\Users\Selim\Desktop\Roblox`). Run one at a time, not both at once: both use the same worktree and the same Studio window. Don't run one while another chat is still building or fixing a milestone in that worktree.

Why these exist: S19 and S20 were built with only some of the installed Roblox skills loaded. These prompts re-check that work with every skill that applies. See [[S20 Plant art]] and [[S19 Zone art]].

---

## S20 prompt (copy everything inside the box)

```text
Re-check the S20 milestone of Throw Seeds for Plants with every installed Roblox skill that applies. This is a review only. Don't start any new milestone, and don't change the game until I say yes.

Read first:
- CLAUDE.md, then Coordination/Current state.md
- Milestones/S20 Plant art.md (what was built)
- Projects/Siege Engine/Plant art.md (which files do what)
- the notes for S21, S22 and S23 in Milestones/

Important: S20 already passed my playtest, and S21, S22 and S23 were built on top of it. Some S20 files have been changed since (for example, S21 made plants bigger and brighter). Review the files as they are now. If a finding touches something a later milestone changed on purpose, say so and don't treat it as an S20 mistake. No fix may break S21–S23. Every later test suite must still pass.

Where the work is:
- Worktree: C:\Users\Selim\Documents\Codex\Roblox-collaboration\Claude\Projects\Siege Engine
- Branch: claude/s17-twenty-zones. Everything is uncommitted. Do not commit, push, merge or publish.
- Studio: use the window that's connected to Rojo with the newest code (list the Studio windows first). If you're not sure which one it is, ask me.

What S20 changed:
- 98 Blender voxel plants for zones 7–20: tools/s20_plant_models.py, tools/s20_blender_plants.py, tools/s20_sheets.py and tools/s20_export_plants.py, which together make src/ReplicatedStorage/PlantArtData.lua
- src/ReplicatedStorage/PlantModels.lua: zone materials, tier auras (outline, twinkles, orbiting stars, halo), plant particles, moving parts, blinking
- src/ReplicatedStorage/Config.lua: PlantMaterials, PlantAuras, PlantFx, PlantIdle
- src/StarterPlayerScripts/PenClient.client.lua: blink, look at the owner, wave on walk-past, dance in weather, Asteroid Reef plants float
- CritterUi.client.lua (reveal) and ProgressUi.client.lua (Index) show the auras
- tools/s20_test.luau (new) and tools/s3_models_test.luau (updated)

Step 1. Before doing anything else, tell me which skills you will use and what each will check. Then wait for my OK. Load every installed roblox-* skill in ~/.claude/skills that touches this work. At least:
- roblox-code: all four gates. That means rojo build, the Lune tests (tools/check.luau and every tools/*test*.luau), selene and stylua --check. The project has no selene.toml yet. If selene needs one, ask me before adding it. Also review the S20 Luau against the skill's rules and traps.
- roblox-vfx: review the auras, twinkles, orbiting stars, halos and every Config.PlantFx particle kind against the skill's standard: readable, not too many particles for a phone, fail-safe, nothing that can break gameplay.
- roblox-animation: review the plant idle motion (blink, wave, look-at, weather dance, float, the spinning and swinging parts) against the skill. Say plainly if a part of the skill doesn't fit code-driven plant motion.
- roblox-3d-model: review the voxel plant models and the Blender scripts against the skill (part budget, how the models are made, how they're checked).
- roblox-ui: review the Index preview change.
- roblox-texture-gen: review the per-zone materials.
For every installed roblox-* skill you don't use, give the reason in one line (for example, roblox-sfx: no sounds until all milestones are done). Don't decide to skip one on your own: list it and let me choose.

Step 2. Run the checks. Watch them live in Studio Play where a skill asks for it. Afterwards, put back anything temporary: Config.Testing.StudioMaxPower = false, no test plants left over, Play stopped.

Step 3. Report, then wait. List every finding with:
- the file
- what's wrong
- why it matters
- the fix you suggest
Rank them from most to least important. Do not fix anything until I say which ones. Make no decisions of your own: if something is unclear, ask me.

Step 4. When I approve fixes, make them. Then rerun every gate, check live in Studio, and update Milestones/S20 Plant art.md (add a "Skill check" section), Coordination/Current state.md and Throw Seeds for Plants.md.

Step 5. Finish by confirming exactly which skills you used, and which you didn't and why. Then stop for my playtest.

Rules from CLAUDE.md still apply: I don't code, so explain anything I need to do in plain steps. Every number goes in Config. The server decides every result. Phones first. Bright and blocky, with no dark areas and no purple gradients. Never change an earlier milestone's system unless I say so. Never edit .obsidian/. Never change plant Ids. No sounds.
```

---

## S19 prompt (copy everything inside the box)

```text
Re-check the S19 milestone of Throw Seeds for Plants with every installed Roblox skill that applies. This is a review only. Don't start any new milestone, and don't change the game until I say yes.

Read first:
- CLAUDE.md, then Coordination/Current state.md
- Milestones/S19 Zone art.md (what was built)
- Projects/Siege Engine/ZoneArt.md (which files do what) and the "Handy S19 tweaks" in Projects/Siege Engine/Config.md
- the notes for S20, S21, S22 and S23 in Milestones/

Important: S19 already passed my playtest, and S20, S21, S22 and S23 were built on top of it. Some S19 files have been changed since. For example:
- S21 added emojis to zone names and made the zone text smaller (on the flyover, the Zone Map and the gate signs).
- S23 renamed the fallback toast to "NEW ZONE DISCOVERED!" and gave it the stamp-in.
Review the files as they are now. If a finding touches something a later milestone changed on purpose, say so and don't treat it as an S19 mistake. No fix may break S20–S23. Every later test suite must still pass.

Where the work is:
- Worktree: C:\Users\Selim\Documents\Codex\Roblox-collaboration\Claude\Projects\Siege Engine
- Branch: claude/s17-twenty-zones. Everything is uncommitted. Do not commit, push, merge or publish.
- Studio: use the window that's connected to Rojo with the newest code (list the Studio windows first). If you're not sure which one it is, ask me.

What S19 changed:
- 96 Blender voxel models for zones 7–20 (props, a landmark and a skyline piece per zone): tools/s19_zone_models.py, tools/s19_blender_zones.py, tools/s19_sheets.py and tools/s19_export_zones.py, which together make src/ReplicatedStorage/ZoneArtData.lua. Contact sheets are in References/Images/S19/blender/.
- src/ReplicatedStorage/ZoneArt.lua: where each prop goes (the same for every player), model sizes, building and animating models
- src/StarterPlayerScripts/ZoneArtClient.client.lua: builds the art on the phone near the camera, with a parts-per-frame limit, a chunk cache, landmark range, moving parts within AnimRange, the Storm Plateau lightning zap, and the redraw after a long camera jump (JumpRefresh)
- src/StarterPlayerScripts/ZoneDiscovery.client.lua: the 2.5 s new-zone flyover (camera path, flash, name stamp, cash count-up, 20 pips, tap to skip, toast fallback)
- src/StarterPlayerScripts/ZoneMap.client.lua: the Zone Map board above the leaderboards (20 tiles, stamp when in view)
- src/ReplicatedStorage/Config.lua: ZoneArt, ZoneDiscovery and ZoneMap blocks; the zone flag Placeholder renamed to PlainGround
- src/ReplicatedStorage/LaunchMath.lua (zoneMask, zoneFound) and src/ServerScriptService/LaunchServer.lua (the ZonesFound player attribute)
- MapBuilder (the PlainGround rename) and ProgressUi.client.lua (the old toast only when the flyover is off)
- tools/s19_test.luau (new), and tools/s17_test.luau and tools/s8_visual_test.luau (updated)

Step 1. Before doing anything else, tell me which skills you will use and what each will check. Then wait for my OK. Load every installed roblox-* skill in ~/.claude/skills that touches this work. At least:
- roblox-code: all four gates. That means rojo build, the Lune tests (tools/check.luau and every tools/*test*.luau), selene and stylua --check. The project has no selene.toml yet. If selene needs one, ask me before adding it. Also review the S19 Luau against the skill's rules and traps, especially:
  - the ZonesFound attribute (the server must decide it, and the client only reads it)
  - the client's per-frame work (Heartbeat loops, BulkMoveTo, building chunks)
  - cleanup when the camera jumps or the player respawns
- roblox-map: review prop placement, the flight-path clearance, the gate and sign clearances, the 1,800-part budget (and how s19_test counts it), and whether every skyline piece really shows from the zone before. Say plainly if a part of the skill (its prover, terrain checks) doesn't fit a part-built canyon.
- roblox-3d-model: review the voxel zone models and the Blender scripts against the skill (part budget per model, how the models are made, how they're checked, slim edge props).
- roblox-ui: review the flyover screen (name, cash, pips, tap to skip) and the Zone Map board (SurfaceGui size, text size, readability from the hub, phone sizes).
- roblox-vfx: review the lightning zap, the white flash, the tile stamp and every Config.ZoneArt.Particles kind against the skill's standard: readable, not too many particles for a phone, fail-safe, nothing that can break gameplay.
- roblox-animation: review the moving parts (windmills, gears, balloons, the breathing creature) and the flyover camera path. Say plainly if a part of the skill doesn't fit code-driven prop or camera motion.
- roblox-texture-gen: review the zone colours and materials (pale or lavender zones such as Dreamland and Asteroid Reef, and the no-purple rule).
For every installed roblox-* skill you don't use, give the reason in one line (for example, roblox-sfx: no sounds until all milestones are done). Don't decide to skip one on your own: list it and let me choose.

Step 2. Run the checks. Watch them live in Studio Play where a skill asks for it. At least:
- tour zones 7–20
- play the flyover (the Workspace attribute TestZoneFlyover set to a zone number plays it in Studio)
- watch the Zone Map stamp a tile
- jump the camera far and back, and check the landmarks still draw right
Afterwards, put back anything temporary: Config.Testing.StudioMaxPower = false, no test attributes left over, Play stopped.

Step 3. Report, then wait. List every finding with:
- the file
- what's wrong
- why it matters
- the fix you suggest
Rank them from most to least important. Do not fix anything until I say which ones. Make no decisions of your own: if something is unclear, ask me.

Step 4. When I approve fixes, make them. Then rerun every gate, check live in Studio, and update Milestones/S19 Zone art.md (add a "Skill check" section), Projects/Siege Engine/ZoneArt.md if how it works changed, Coordination/Current state.md and Throw Seeds for Plants.md.

Step 5. Finish by confirming exactly which skills you used, and which you didn't and why. Then stop for my playtest.

Rules from CLAUDE.md still apply: I don't code, so explain anything I need to do in plain steps. Every number goes in Config. The server decides every result. Phones first. Bright and blocky, with no dark areas and no purple gradients. Never change an earlier milestone's system unless I say so. Never edit .obsidian/. Never change plant Ids. No sounds.
```
