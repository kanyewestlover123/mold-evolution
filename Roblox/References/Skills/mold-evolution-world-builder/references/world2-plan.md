# World 2 plan

Status: **approved by Lord on 2026-12-04** ("approve as is"): the theme in section 2 and the
defaults in section 1. The approved copy is the vault note `Roblox/Design/Mold Evolution World 2 theme.md`
(with zone colours), and the contract is the World 2 section of the repo's `CLAUDE.md`. Next is Phase B.

## 0. Fixed by Lord

- World 2 copies World 1's structure exactly: a hub with the same layout, 20 zones, 7 units per
  zone, cash-out and exit pads, gates, a teleport station, training pads, eggs, fuse and rebirth.
- **World 2's molds are molds 11-20** (the 10 parked on 4 December 2026). Their models, previews,
  manifest rows, sheet rows and `MoldThemes` entries already exist:

| World 2 tier | Mold | Multiplier | Price (sheet, placeholder) | Recommended for World 2 zones |
| --- | --- | --- | --- | --- |
| 1 | 11 Purple | x1,000 | 9M | 21-22 |
| 2 | 12 Yellow | x1,300 | 23M | 23-24 |
| 3 | 13 Cheese Rind | x1,700 | 58M | 25-26 |
| 4 | 14 Slime | x2,100 | 140M | 27-28 |
| 5 | 15 Zombie | x2,600 | 322M | 29-30 |
| 6 | 16 Mycelium | x3,200 | 708M | 31-32 |
| 7 | 17 Snow | x3,900 | 1.5B | 33-34 |
| 8 | 18 Lava | x4,600 | 3B | 35-36 |
| 9 | 19 Moon | x5,400 | 5.9B | 37-38 |
| 10 | 20 King Cosmic | x10,000 | 30B | 39-40 |

- New themes for the zones and the hub (proposal in section 2).

## 1. Decisions to ask Lord (do not guess)

| # | Question | Default if Lord says "defaults" |
| --- | --- | --- |
| D1 | How is World 2 unlocked? | Clearing Zone 20 opens a World Portal in Zone 20's far wall. Walking in sends you to the World 2 hub. |
| D2 | Zone numbering | Global: World 2 zones are **21-40**. `Balance.zones` becomes one 40-row list with a `world` column, and `zonesCleared` keeps meaning "highest zone cleared". No save migration is needed for zones. |
| D3 | Can World 1 molds be worn in World 2, and World 2 molds in World 1? | Yes, any owned mold anywhere (like World 1, nothing locks). Under-tier penalty uses global tiers: a World 1 mold in World 2 is many tiers under, so it is weak but never blocked. |
| D4 | Aura size | Runs over all active molds 1-20, from `minAuraRadius` to `auraRadius`. Mold 10 stops being the biggest. Alternative: each world spans min to max on its own 10 molds. |
| D5 | Shops | Each hub's mold shop sells its own world's 10 molds (2 rows of 5). The inventory shows all owned. |
| D6 | Eggs, spores, training in World 2 | The World 2 hub reuses the same 3 eggs, 23 spores and 11 training tiers on reskinned stands (no new list rows). New eggs or spores would be a contract change. |
| D7 | Moving between worlds | The Teleport Station gets a world switch (World 1 hub / World 2 hub, plus zones of the chosen world). Death returns you to the hub of the world you died in. Rebirth keeps the World 2 unlock. |
| D8 | Zone health growth | The sheet keeps x2.75 per zone, so Zone 40 is about 2.75^20 times Zone 20 (~1e20 total health). Mold multipliers only grow x13 across molds 11-20, so World 2 needs Lord to retune `healthGrowthPerZone` per world or the mold ladder. Run the Simulator tab before shipping. |
| D9 | Hub location | Same place, World 2 hub at origin offset `(4000, 0, 0)`, with its zones running along -Z from there. |
| D10 | Music | New manifest rows `music_w2_hub`, `music_w2_zone_early/mid/late` (placeholders). |

## 2. Theme proposal: "Planet Sterilia"

**Arc.** After beating the Cosmic Sterilizer HQ, the mold rides a spore pod to **Sterilia**, the
cleaners' home planet, where everything is scrubbed, polished and guarded. The mold infects it
from the crash site to the throne of the Queen Cleanser. It is bright and alien, with candy-coloured
cleaning chemicals, and it is still tiny: the scenery is planet-sized cleaning gear and alien
nature. No World 1 setting repeats.

**Hub: Spore Pod Colony.** The crashed spore pod, cracked open and overgrown, becomes the mold's
base on Sterilia.

- Ground: soft teal alien moss with lilac mold colonies and glowing spore-root paths.
- Cliffs: cool lavender crystal (`B8A8F5`) with mint caps.
- Same layout and the same area accent families as World 1. Base 60% is teal/mint instead of
  grass green, so it reads as a new world at first glance.
- Pieces: `hub2_ground`, `hub2_mold_shop` (a pod-hull storefront), `hub2_egg_area` (a nest in the
  pod's shell), `hub2_fuse_station`, `hub2_rebirth_station`, `hub2_teleport_station`
  (a pod beacon tower).

| # | Zone | Disinfectant | Attack pattern | Key | Speed | Hero props |
| --- | --- | --- | --- | --- | --- | --- |
| 21 | Crash Crater | Dust Bunnies (vacuum critters) | Vacuum critters zip in straight lines | lines | 1.0 | smoking spore pod, scorched rocks, giant dust pan |
| 22 | Suds Swamp | Soap Toads | Toads hop and lob suds arcs | lob | 1.0 | bubble lily pads, sponge reeds |
| 23 | Bleach Falls | Bleach Geysers | Geysers pulse on a rhythm | pulse | 1.05 | white waterfall, fizzing pools |
| 24 | Bubble Reef | Bubble Jellies | Jellies drift toward you | drift | 1.05 | bubble coral, foam anemones |
| 25 | Sponge Jungle | Scrub Sponges | Sponges sweep side to side | sweep | 1.1 | giant sponge trees, loofah vines |
| 26 | Mop Marsh | Mop Golems | Golems wade across in lanes | lanes | 1.1 | mop-head willows, bucket ponds |
| 27 | Citrus Grove | Lemon Polish Drops | Citrus drops fall in volleys | volley | 1.15 | lemon trees, polish puddles |
| 28 | Wax Peaks | Wax Polishers | Polisher discs rotate | rotate | 1.15 | glossy wax mountains, buffer wheels |
| 29 | Rinse River | Rinse Jets | Jets ride the current | conveyor | 1.2 | river of rinse water, rafts |
| 30 | Sanitizer Dunes | Sand Scrubbers | Scrubbers drift with the dunes | drift | 1.25 | gel-filled dunes, pump-bottle cacti |
| 31 | Steam Springs | Steam Mops | Steam rings pop out from vents | rings | 1.25 | hot springs, steam stacks |
| 32 | Filter Forest | Air Purifiers | Purifier fans sweep side to side | sweep | 1.3 | filter-panel trees, fan blossoms |
| 33 | Squeegee Glassworks | Squeegee Bots | Squeegees slide in lanes | lanes | 1.3 | giant window panes, glass towers |
| 34 | Chrome Canyon | Chrome Scrubbers | Scrubbers race in straight lines | lines | 1.35 | mirror cliffs, chrome arches |
| 35 | Ion Storm Plains | Ionizers | Ion pulses ripple outward | pulse | 1.35 | lightning rods, charged clouds |
| 36 | Antiseptic Abyss | Antiseptic Eels | Eels lob acid arcs from the dark | lob | 1.4 | glowing deep trench, bioluminescent kelp |
| 37 | Plasma Fields | Plasma Cleaners | Plasma beams rotate | rotate | 1.4 | plasma coils, floating orbs |
| 38 | Laser Maze | Laser Scrubbers | Laser bolts fire in volleys | volley | 1.45 | laser gates, prism towers |
| 39 | Sterile Citadel | Clean Knights | Knights march in rings | rings | 1.45 | white castle walls, scrub-brush banners |
| 40 | Queen Cleanser's Throne | Queen Cleanser | All earlier patterns combined | combined | 1.5 | throne of polished crystal, crown halo |

Zone colours (vortex, medallion, glow): go around the hue wheel in steps that keep neighbours
apart (for example `hue = (0.55 + k * 0.137) % 1`). Write each hex into the manifest notes and
the design note.

## 3. Code change map (from a grep on 2026-12-04; re-grep before starting)

Make it data-driven: one `GameConfig.worlds` table. Then every place that assumes "the zones" or
"the molds" asks for "this world's zones and molds".

```lua
GameConfig.worlds = {
	{ name = "Mold World", firstZone = 1, lastZone = 20, firstMold = 1, lastMold = 10, origin = Vector3.zero },
	{ name = "Planet Sterilia", firstZone = 21, lastZone = 40, firstMold = 11, lastMold = 20, origin = Vector3.new(4000, 0, 0) },
}
```

| File | Change |
| --- | --- |
| `scripts/export_balance.py` | Contract check: 20 zones **per world** (40 rows), 20 molds. Read the new `world` column. |
| `balance/balance.xlsx` | Zones 21-40 rows (names, disinfectants, patterns), a `world` column, Lord's health curve. Molds 11-20 rows exist already. |
| `design/asset_manifest.csv` | Add rows: `zone_21..40_<slug>` + `_portal`, `unit_21..40_small/medium/boss`, `fx_21..40_attack`, `hub2_*`, `music_w2_*`. Status `placeholder`. |
| `GameConfig` | `worlds` table, replacing `molds.activeCount` (keep it as a derived count). `zonePatterns` rows 21-40. A palette per world. |
| `Core/Molds` | `Molds.forWorld(w)`, `Molds.world(id)`, active set = molds of all built worlds. `bestOwned` across worlds. |
| `Core/Aura` | `radius` over the D4 range. `recommendedTier(zone)` = world's firstMold - 1 + ceil(relZone / 2) (global tier). |
| `Core/Economy` | `canTeleport` / `teleportPrice` across world borders (zone 21 needs zone 20 cleared). |
| `Core/Profile` | Only if D1/D7 need new fields (`world` the player is in). Bump `SCHEMA_VERSION` to 2 with a migration and a spec. |
| `WorldService` | `hubSpawn(world)`, `arenaCenter(zone)` = world origin + rel index. `buildHub(world)` with the same coordinates offset by origin, the world's molds and the world's `hubN_*` pieces and palette. The last zone of each world gets the EndCliff, and World 1's gets the World Portal (D1). Loops over each world's zones. |
| `ZoneService` | `finalZone` = last zone of its world. Death and cash-out return to `hubSpawn(world of zone)`. A World Portal touch checks `zonesCleared >= 20`. |
| `TeleportController` / `TeleportZone` remote | A world switch in the menu. The server validates the world unlock and the zone unlock. |
| `InventoryController`, `ExpeditionController`, `SignController`, `MoldEffectsController`, `PlayerService`, `DevService` | Replace `Molds.list` / `Molds.count` with the world-aware calls. Dev command `world`. |
| `HubPalette` | Become `Palettes[world]` with the same keys. The World 2 palette follows `theming.md`. |
| `tests/` | Specs for world ranges, global tiers, aura range, teleport across the border, the World Portal unlock, and the export contract. |
| `CLAUDE.md` | A World 2 section: the zone table, the mold range, the unlock rule. Lists are contracts. |

## 4. Art jobs (same kit, same contract as World 1)

| Category | Make | Builder |
| --- | --- | --- |
| Arenas | 20 (`zone_21..40_*`) | new `assets/zone_arena/_build/arenas_w2_a..d.py` on `arenakit.py`, with their own `arenas_w2.py` module list (do not edit `arenas.py`) |
| Hub ground | `hub2_ground` | a new `hub2_ground.py` like `hub_ground.py`, same floor size and path layout |
| Portals | 20 | new `assets/zone_portal/_build/portals_w2.py` that imports helpers from `portals.py` |
| Units | 60 | new `assets/unit/_build/units_w2.py` that imports helpers from `units.py` (one character x 3 tiers per zone) |
| Hub pieces | 5 | new `assets/hub/_build/hub2.py` (shop facade, egg area, fuse, rebirth, teleport) |
| Effects | 20 attack fx | new `assets/effect/_build/effects_w2.py` that imports from `effects.py` |
| Molds 11-20 | 0 new | already built. Check they are installed in the art place and voxel-styled |

Each category goes through these steps, all in the blueprint:

1. Build in Blender.
2. Voxel stud pass.
3. Check the previews in a remote viewer.
4. `publish.sh`.
5. Import 3D.
6. `install_assets.luau`. Add `^hub2_` -> `hub` to its TYPES if needed. `zone_` already matches.
7. Re-measure sparkles.
8. `package_place`.

Never touch Selim's files except to add placeholders. New build scripts are new files.
