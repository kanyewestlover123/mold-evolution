---
tags: [roblox, throw-seeds]
---
# Plant art

The 98 Blender plants of zones 7–20, their tier auras and their garden life (S20). Built in [[S20 Plant art]], part of [[Throw Seeds for Plants]]. Every number is in [[Config]] under `Config.PlantMaterials`, `Config.PlantAuras`, `Config.PlantFx` and `Config.PlantIdle`. Nothing here decides a result. It's all looks.

## The pieces

| File | What it does |
|---|---|
| `tools/s20_plant_models.py` | Describes all 98 plants as blocky pieces: one body per zone, one crown per plant, which pieces move, which particles they give off. Reads each plant's colours and size from Config. |
| `tools/s20_blender_plants.py` | Draws every plant in Blender (one picture each in `assets/s20/renders/`) and saves `assets/s20/S20 plants.blend` with every plant, one zone per row. |
| `tools/s20_sheets.py` | Makes one gallery per zone: `References/Images/S20/zone07.png` … `zone20.png`. |
| `tools/s20_export_plants.py` | Turns the plants into `src/ReplicatedStorage/PlantArtData.lua` (generated, don't edit by hand). |
| `src/ReplicatedStorage/PlantModels.lua` | Builds a plant from that data with the zone's materials, adds its face, aura (`addAura`), particles (`addEffects`) and moving parts (`animate`). |
| `src/StarterPlayerScripts/PenClient.client.lua` | The garden: blinking, looking at the owner, waving when you walk past, dancing in weather, floating (Asteroid Reef). Auras and particles only run near the camera. |
| `CritterUi.client.lua` / `ProgressUi.client.lua` | The reveal and the Index show the same auras. In the little 3D pictures (Index, My Plants) the outline can't draw, so since the pre-S24 fix S20-3 the tile gets a ring in the aura colour instead (`PlantModels.auraColor`, `UiKit.ring`, `Config.PlantAuras.TileRing`). |
| `tools/s20_test.luau` | The S20 checks (faces readable, materials real, auras by rank, part budget, blinking). |

## Redo the art after a change

Run these from `Projects/Siege Engine` in the worktree:

1. Edit a plant in `tools/s20_plant_models.py` (each plant is a function `p_<PlantId>`).
2. `blender -b -P tools/s20_blender_plants.py` (about 35 s; add `-- PlantId` to draw just one).
3. `python tools/s20_sheets.py`
4. `python tools/s20_export_plants.py`
5. `lune run tools/s20_test.luau`

## Rules the models keep

- The plant stands with its feet at the bottom and faces forward. The face's front sits at z = −0.8. Nothing solid may stand in front of it (the test checks).
- Plant Ids never change.
- Each plant stays under `Config.PlantArt.MaxParts` (100) with its aura. The heaviest, Singularity Sprout, is 80.
- No strong purple in colours the art adds itself.

## Auras

A plant's aura level is how many rarity steps it sits above its zone's commonest plant. So every zone has the same ladder: the 3 commonest are plain and the rarest has a halo. Secret plants get the gold aura. The ladder is in `Config.PlantAuras.Levels`. `Config.PlantAuras.Enabled = false` brings back the old "outline from Rare up" rule.
