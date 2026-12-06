# World 1 blueprint: the template every world copies

State of World 1 at commit `e8769bb` (2026-12-04). World 2 matches every structural number
here. It changes only the theme (art, names, colours) and the list rows (zones, units, molds).
If code and this note disagree, the code wins: re-read the file named in brackets, then fix this note.

## The list contract per world

| List | World 1 | Where |
| --- | --- | --- |
| Zones | 20 (index 1-20) | sheet `Zones` tab -> `Balance.zones` |
| Units | 7 per zone: 4 small, 2 medium, 1 boss. 3 models per zone (60) | `unit_XX_small/medium/boss` |
| Zone attack effect | 1 per zone (20) | `fx_XX_attack` |
| Arena + portal art | 1 each per zone (40) | `zone_XX_<slug>`, `zone_XX_<slug>_portal` |
| Molds sold | 10 (molds 1-10). 11-20 parked | `GameConfig.molds.activeCount`, `Core/Molds` |
| Training pads | 10 tiers + 1 VIP pad | sheet `Training` tab |
| Eggs | 3 | sheet `Eggs` tab |
| Hub stations | Fuse, Rebirth, Teleport (VIP stand art kept, not placed) | `hub_*` |

## Space layout [GameConfig.world, WorldService]

- The hub sits at the origin. Zones run along **-Z**.
- Hub floor: `hubSize` 148 across (X) x `hubDepth` 122 (Z). Cliff walls are `wallHeight` 32 tall.
  The gate opening is `gateWidth` 76 wide.
- Spawn: `(0, 4, 22)`, facing -Z (toward the gate).
- Main walk: a cream path `17 x 90` centred at `z = -16`, with yellow chevrons every 11 studs
  from z -48 to 18.
- Zone 1 centre: `zoneOriginZ` -118. Each next zone is `zoneSpacing` 102 further along -Z.
- Each arena is 90 x 90. Between arenas there is a walk strip with trail edges and the next gate at
  the midpoint. The last zone gets an `EndCliff` and no next gate.

### Hub areas (from spawn, facing the gate)

| Area | Position / size | Colours (HubPalette) |
| --- | --- | --- |
| Mold shop deck (left) | centre (-49, -19), 44 x 78. Sign "MOLD SHOP" at (-49, 9, 22) | deck violet `C7A4FF`, plinths hot pink `FF4FA8`, riser `8E5CF5` |
| Mold stands | 2 rows of 5. Front row x -37, back row 16 further out, raised 2. z from 12, every 13 toward the gate. Cheapest nearest spawn [GameConfig.hub.moldShop] | |
| Training deck (right) | centre (49, -19), 44 x 78. Sign "TRAIN HERE" at (48, 9, 21) | aqua `6FDDEB`, white rims |
| Training pads | 12 x 12. Tiers 1-5 at x 37, tiers 6-10 at x 60, z = 13 - k*16. VIP pad at (60, 44) | tier rainbow, `vivid()` |
| Hatch garden (behind spawn) | centre (0, 43), 54 x 29, orange edging, 12 flowers. Sign "HATCH SPORES" at (0, 11, 56) | yellow `FFD147`, edging `FF8A3D` |
| Eggs | x = 18, 0, -18 at z 45 | |
| Fuse Station | (-40, 44) | |
| Rebirth Station | (40, 44) | |
| Teleport Station | (-61, 44), yaw -50 deg, toward the plaza [GameConfig.hub.teleport] | indigo, gold, cyan glow |
| Grass | 10-stud checker tiles with 4 studs each | `5FCB3E` / `74D853` |
| Cliffs | periwinkle `A3B4F7` with green caps `82E25E` | |

### Arena layout (relative to arena centre) [WorldService.buildArena]

- Walkable `ArenaFloor` 90 x 90, top at y 0. It is invisible when the real art is installed.
- Side cliffs at x +/-45, tinted per zone (hue = 0.12 + i x 0.071).
- Entry apron at z +39 (43 x 9). Players arrive at `entranceInset` 3 from the +Z edge.
- Finish apron at z -38 (68 x 12).
- **Cash-out pad** at (-34, -40), 14 x 9. Its sign stays red until the zone is cleared, then turns
  green with the payout.
- **EXIT RUN pad** at (34, -40), 12 x 8, yellow.
- Arena art keeps only pieces that fit the zone's slot (|z| <= spacing/2 + 4, |x| <= 1.2 x arena,
  below the cliff tops) or sit under the floor. Under-floor seas are staggered 0.03 x i to stop
  z-fighting.
- Gate: shoulders, stud trim, threshold, and an invisible `StageBoundary` with attributes
  `GateZone`, `RecommendedStrength`, `RecommendedMoldTier` and `ZoneName`, plus a stud SurfaceGui
  sign "ZONE N - NAME". It is tagged `ExpeditionGate`.

## Fight and progression numbers [GameConfig, sheet Params]

- Player: 100 HP, walk speed 20. Aura radius runs from 7.5 (first active mold) to 23 (last active
  mold), evenly spaced [Core/Aura]. 1 s invulnerability, 2 s spawn protection, starting trained 10.
- Units: radius small 2 / medium 3 / boss 5. Chase AI tuning in `GameConfig.units.ai`. At most 3
  attackers at once. Chase speeds stay under the walk speed even at zone speed x1.5.
- Aura damage = strength x 1.45 x 0.5^(missing mold tiers). Recommended mold tier =
  ceil(zone / `zonesPerMoldStep` 2), so 20 zones fit 10 molds exactly.
- Recommended strength: from zone total health, target clear 60 s, contact fraction 0.35, boss
  contact 8 s [Aura.recommendedStrength].
- Zone health: base small 100, x2.75 per zone, medium x2.5, boss x8. Coins = 0.1 x health. XP from
  units only. Hits: small 8% of the bar, medium x1.5, boss x2.5.
- Zone patterns (Core/Patterns): `lines, sweep, lob, pulse, drift, rings, rotate, volley, lanes,
  conveyor, combined`, each with a per-zone speed of 1.0 to 1.5 [GameConfig.zonePatterns].
- Teleport price = `priceFactor` x the previous zone's base clear payout.
- Death in any zone ends the run, unbanked coins are lost, and the player goes back to the hub.

## Mold ladder World 1 (sheet Molds tab)

Molds 1-10: Bread x1 free, Blue x10, Green x20, Red x50, Black x100, Gray Fuzz x150, Orange x250,
Gray Rot x400, Water x500, Pink x750. Prices 0, 350, 1.2K, 4.2K, 14K, 44K ... (sheet).

## Asset part contract (every model)

- 1 Blender unit = 1 stud. The front faces Blender -Y, which becomes the Roblox LookVector.
- Parts: `Body` (baked texture), optional extra textured parts (`Rim` on arenas), `Glow_<HEX>`
  (Neon), `Glass_<HEX>_<alpha>` (Glass, transparency = 1 - alpha/100). Every part is under
  20,000 triangles (the voxel pass limit is 19,000).
- PivotMarker / FrontMarker / UpMarker are read and then deleted by `install_assets.luau`.
- Sizes:
  - molds: about 3 studs
  - units: body diameter 4 / 6 / 10
  - portals: at most 9.4 wide, 10 to 12.4 tall
  - arenas: 90 x 90 floor, floor top 0.5 above the pivot, entrance on +Z, unit area |x|,|z| <= 32
    marked by a dashed neon square, a zone-number medallion in the centre
  - hub pieces: sizes in `assets/hub/README.md`
- Each arena has: a themed floor, a low ledge, giant scenery 20-60 studs tall past the walls (you
  are a tiny mold in a giant world), and 1-3 hero props that tell the theme at a glance.
- Units: one character per zone with an angry face. The tiers escalate the same character:
  - medium adds canisters, hazard trim and more of the attack prop
  - boss adds a crown, glowing eyes, fangs, a floor aura ring, orbiting orbs and spikes
- Portals: stone steps, a themed arch, a glass vortex in the zone colour, 5 spiral glow arms, and
  the zone number in 7-segment glow digits on the keystone.

## Build and install commands

```
# design modules -> GLBs + renders (per category)
blender --background --python assets/_kit/assetbuild.py -- --designs assets/<cat>/_build --module <module> --out <work> [--tex 1024 --budget 14000]
# voxel stud redraw (the look in game)
blender -b --python-exit-code 1 --python assets/_kit/voxel_stud.py -- --category <cat> --out assets/voxel-stud/<cat> --preview
# copy into assets/<cat>, preview sheet, packed GLB (git-ignored)
bash assets/_kit/publish.sh <work> <cat> <prefix> <all_x.glb> [cols] [spacing]
```

Then in Studio:

1. Open the art place (`MoldEvolution-art.rbxl`).
2. Use Home > Import 3D on the packed GLB, keeping studs as the unit.
3. Run `assets/_kit/install_assets.luau` through `execute_luau` in Edit mode.
4. Save the place.
5. Package the playtest place:

```
rojo build -o "$build/Code.rbxl"
lune run scripts/package_place <asset place> "$build/Code.rbxl" "$build/MoldEvolution-Combined-Handoff.rbxl"
```

After that:

- Run `scripts/measure_sparkles.luau` in Studio to refresh `SparkleParts`.
- Add spinning parts to `SpinParts`.
- Mold aura looks live in `MoldThemes`. Molds 11-20 already have entries.

## Verification loop (every section)

1. `python scripts/check.py`: export fresh, rojo build, lune specs, selene, stylua. All must be green.
2. Studio: `rojo serve`. Sync happens in Edit mode, then press Play.
3. Check with the Studio MCP: screenshots, plus
   `game.ServerStorage.DevCommand:Invoke("coins"|"xp"|"trained"|"clear"|"zone"|"mold"|"dump", n)`.
4. Tick the relevant `PLAYTEST.md` lines and log the results.
5. Commit small and push. Update `HANDOFF.md` with what changed, what was checked, and what was not.
