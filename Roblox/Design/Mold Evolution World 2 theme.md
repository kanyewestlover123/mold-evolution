---
tags:
  - roblox
  - mold-evolution
  - design
---
# Mold Evolution World 2 theme: Planet Sterilia

**Approved by Lord on 2026-12-04** ("approve as is"). This covers the theme and the default answers
to decisions D1-D10. The full build plan is in the [[world2-plan|World 2 plan]] of the
[[Mold Evolution world builder]] skill.

World 2 copies World 1's structure exactly: the same hub layout, 20 zones of 7 units, cash-out and
exit pads, gates, and the same stations. Only the theme and the list rows change.

## Story

After beating the Cosmic Sterilizer HQ, the mold rides a spore pod to **Sterilia**, the cleaners'
home planet, where everything is scrubbed, polished and guarded. The mold infects it from the
crash site to the throne of the Queen Cleanser. It is bright and alien, with candy-coloured cleaning
chemicals. You are still tiny: the scenery is planet-sized cleaning gear and alien nature.

## Hub: Spore Pod Colony

The crashed spore pod, cracked open and overgrown, becomes the mold's base on Sterilia. It uses
World 1's hub layout and coordinates (see [[world1-blueprint|World 1 blueprint]]).

- Ground: soft teal alien moss with lilac mold colonies and glowing spore-root paths.
- Cliffs: cool lavender crystal `B8A8F5` with mint caps.
- The 60% base colour is teal or mint instead of grass green. Each area keeps World 1's accent
  family, following [[Mold Evolution color theory]]:
  - shop: pink and violet
  - training: aqua with the tier rainbow
  - eggs: sunny yellow
  - teleport: indigo and gold
- Pieces (new IDs):

| ID | What |
| --- | --- |
| `hub2_ground` | the hub floor |
| `hub2_mold_shop` | pod-hull storefront |
| `hub2_egg_area` | nest in the pod's shell |
| `hub2_fuse_station` | fuse station |
| `hub2_rebirth_station` | rebirth station |
| `hub2_teleport_station` | pod beacon tower |

## Molds (10)

World 2 sells molds 11-20. Their models already exist. Mold k of World 2 is recommended for zones
19+2k and 20+2k.

| Tier | Mold | Multiplier | Zones |
| --- | --- | --- | --- |
| 1 | 11 Purple | x1,000 | 21-22 |
| 2 | 12 Yellow | x1,300 | 23-24 |
| 3 | 13 Cheese Rind | x1,700 | 25-26 |
| 4 | 14 Slime | x2,100 | 27-28 |
| 5 | 15 Zombie | x2,600 | 29-30 |
| 6 | 16 Mycelium | x3,200 | 31-32 |
| 7 | 17 Snow | x3,900 | 33-34 |
| 8 | 18 Lava | x4,600 | 35-36 |
| 9 | 19 Moon | x5,400 | 37-38 |
| 10 | 20 King Cosmic | x10,000 | 39-40 |

## Zones (20)

| # | Zone | Disinfectant | Attack pattern | Key | Speed | Hero props | Colour |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 21 | Crash Crater | Dust Bunnies (vacuum critters) | Vacuum critters zip in straight lines | lines | 1.0 | smoking spore pod, scorched rocks, giant dust pan | `45C2F7` |
| 22 | Suds Swamp | Soap Toads | Toads hop and lob suds arcs | lob | 1.0 | bubble lily pads, sponge reeds | `5B45F7` |
| 23 | Bleach Falls | Bleach Geysers | Geysers pulse on a rhythm | pulse | 1.05 | white waterfall, fizzing pools | `ED45F7` |
| 24 | Bubble Reef | Bubble Jellies | Jellies drift toward you | drift | 1.05 | bubble coral, foam anemones | `F7456F` |
| 25 | Sponge Jungle | Scrub Sponges | Sponges sweep side to side | sweep | 1.1 | giant sponge trees, loofah vines | `F7AE45` |
| 26 | Mop Marsh | Mop Golems | Golems wade across in lanes | lanes | 1.1 | mop-head willows, bucket ponds | `AEF745` |
| 27 | Citrus Grove | Lemon Polish Drops | Citrus drops fall in volleys | volley | 1.15 | lemon trees, polish puddles | `45F76F` |
| 28 | Wax Peaks | Wax Polishers | Polisher discs rotate | rotate | 1.15 | glossy wax mountains, buffer wheels | `45EEF7` |
| 29 | Rinse River | Rinse Jets | Jets ride the current | conveyor | 1.2 | river of rinse water, rafts | `455BF7` |
| 30 | Sanitizer Dunes | Sand Scrubbers | Scrubbers drift with the dunes | drift | 1.25 | gel-filled dunes, pump-bottle cacti | `C245F7` |
| 31 | Steam Springs | Steam Mops | Steam rings pop out from vents | rings | 1.25 | hot springs, steam stacks | `F7459B` |
| 32 | Filter Forest | Air Purifiers | Purifier fans sweep side to side | sweep | 1.3 | filter-panel trees, fan blossoms | `F78245` |
| 33 | Squeegee Glassworks | Squeegee Bots | Squeegees slide in lanes | lanes | 1.3 | giant window panes, glass towers | `DAF745` |
| 34 | Chrome Canyon | Chrome Scrubbers | Scrubbers race in straight lines | lines | 1.35 | mirror cliffs, chrome arches | `48F745` |
| 35 | Ion Storm Plains | Ionizers | Ion pulses ripple outward | pulse | 1.35 | lightning rods, charged clouds | `45F7D5` |
| 36 | Antiseptic Abyss | Antiseptic Eels | Eels lob acid arcs from the dark | lob | 1.4 | glowing deep trench, bioluminescent kelp | `4587F7` |
| 37 | Plasma Fields | Plasma Cleaners | Plasma beams rotate | rotate | 1.4 | plasma coils, floating orbs | `9645F7` |
| 38 | Laser Maze | Laser Scrubbers | Laser bolts fire in volleys | volley | 1.45 | laser gates, prism towers | `F745C7` |
| 39 | Sterile Citadel | Clean Knights | Knights march in rings | rings | 1.45 | white castle walls, scrub-brush banners | `F75645` |
| 40 | Queen Cleanser's Throne | Queen Cleanser | All earlier patterns combined | combined | 1.5 | throne of polished crystal, crown halo | `F7E945` |

Colours step around the hue wheel, so neighbouring zones differ clearly (hue = 0.55 + k x 0.137).

## Decisions (approved defaults)

| # | Decision |
| --- | --- |
| D1 | Clearing Zone 20 opens a **World Portal** in Zone 20's far wall. Walking in goes to the World 2 hub. |
| D2 | Zones are numbered globally: World 2 is **zones 21-40**. One 40-row zone list with a `world` column. `zonesCleared` stays "highest zone cleared". |
| D3 | Any owned mold can be worn in either world. The under-tier penalty uses global mold tiers. |
| D4 | Aura size runs over all active molds 1-20 (mold 1 smallest, mold 20 largest). |
| D5 | Each hub's mold shop sells its own world's 10 molds (2 rows of 5). The inventory shows everything owned. |
| D6 | The World 2 hub reuses the same 3 eggs, 23 spores and 11 training tiers on reskinned stands. |
| D7 | The Teleport Station gets a world switch. Death returns you to the hub of the world you died in. Rebirth keeps the World 2 unlock. |
| D8 | Zone health keeps the sheet curve as a placeholder. **Lord retunes** `healthGrowthPerZone` or the World 2 mold ladder with the Simulator tab before shipping. |
| D9 | Same place. The World 2 hub is at origin offset `(4000, 0, 0)`, and its zones run along -Z from there. |
| D10 | New placeholder music rows: `music_w2_hub`, `music_w2_zone_early`, `music_w2_zone_mid`, `music_w2_zone_late`. |
