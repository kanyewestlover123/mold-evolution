# Disinfectant units (20 zones x small / medium / boss = 60)

Every zone's disinfectant is its own character with an angry face. Tiers escalate the same character:

- **small** (4 studs): the base cleaner.
- **medium** (6 studs): + side canisters with glowing caps, hazard trim, antennae, more of its attack prop.
- **boss** (10 studs body, extras stick out): + jewelled crown, glowing eyes, fangs, aura ring on the floor, orbiting hazard orbs, back spikes, the biggest version of its attack prop.

The body matches `GameConfig.units.radius` (small 2, medium 3, boss 5 = diameter 4 / 6 / 10). Pivot at the centre, face = LookVector.

| Zone | Character | Attack prop baked in |
| --- | --- | --- |
| 01 Dish Soap | green squeeze bottle | bubbles, pink soap bars |
| 02 Vinegar Spray | glass trigger sprayer, amber vinegar | spray cone mist |
| 03 Bleach | white jug with handle, blue cap | splash arcs |
| 04 Hot-Wash Detergent | swirled laundry pod in a glass skin, glowing core | pulsing steam vents |
| 05 Borax Powder | cardboard powder box, flaps open | powder clouds |
| 06 Hydrogen Peroxide | brown bottle | fizz bubble rings |
| 07 Pressure Washer | yellow wheeled machine | lance with a water beam |
| 08 Fungicide Spray | pump sprayer with skull label | rotating sprinkler arms |
| 09 Copper Sulfate | faceted crystal golem | falling crystals + ripples |
| 10 Ammonia Cleaner | orange street sweeper with beacon | spinning brushes, fume cloud |
| 11 Sanitizer Foam | pump dispenser with a foam head | splitting foam blobs |
| 12 UV Lamps | lamp-head robot | rotating UV light cones |
| 13 Steam Pasteurizer | riveted copper boiler on treads | gauge, valve, steam whistle |
| 14 Ozone Machines | white machine with antenna | emitter rings, ozone waves |
| 15 Chlorine Mist | hazard-striped canister | mist banks |
| 16 Cleaning Drones | quadcopter drone | spray cone, dive trails |
| 17 Cryo Blasters | frosty robot with twin ice cannons | ice shards, snowflakes |
| 18 Flame Jets | red fuel tank robot | burner flames, flamethrower |
| 19 Radiation Sterilizer | radiation-symbol sphere, glowing rod | rotating radiation rings |
| 20 Mega Sterilizer | white mech with every earlier weapon bolted on | flame + UV jets, cryo cannon, rotors, rad rod, rings |

Install: Import 3D `all_units.glb` (rebuild with `assets/_kit/combine.py -- --dir assets/unit --prefix unit_ --out all_units.glb`), then run `assets/_kit/install_assets.luau`.
Rebuild: `blender --background --python assets/_kit/assetbuild.py -- --designs assets/unit/_build --module units --out <work>`

## World 2: Planet Sterilia (zones 21-40, 60 more units)

Same tiers and sizes. Designs in `_build/units_w2_a.py` (21-30) and `_build/units_w2_b.py` (31-40), assembled by `_build/units_w2.py`, which imports World 1's helpers from `units.py` without editing it.

| Zone | Character | Attack prop baked in |
| --- | --- | --- |
| 21 Dust Bunnies | fluffy vacuum critter with a dust bag | suction hose, speed streaks |
| 22 Soap Toads | squat lilac toad with bubble warts | suds arcs |
| 23 Bleach Geysers | terraced mineral mound with a crater | pulsing bleach jet |
| 24 Bubble Jellies | coral-pink jellyfish bell | trailing tentacles, drifting bubbles |
| 25 Scrub Sponges | porous orange sponge with a mint scour pad | sweeping suds arcs |
| 26 Mop Golems | lime mop head wading in a cyan bucket | cascading strands |
| 27 Lemon Polish Drops | glossy lemon drop with a leaf sprig | falling polish drops |
| 28 Wax Polishers | cyan floor buffer on a spinning pad | flung buffer discs |
| 29 Rinse Jets | blue water-scooter pod on a wave | twin rinse jets |
| 30 Sand Scrubbers | sandy violet scarab with a bristle skirt | gel pump, sand trail |
| 31 Steam Mops | pink tank on a steam-mop pad | steam rings from vents |
| 32 Air Purifiers | orange purifier tower with a blossom fan | sweeping side fans |
| 33 Squeegee Bots | lime wheeled bot | wide squeegee blade, lane streaks |
| 34 Chrome Scrubbers | mirror-chrome racer on wire-brush wheels | steel-wool bumper |
| 35 Ionizers | mint orb on a tesla-coil base | ion bolts, + particles |
| 36 Antiseptic Eels | coiled glowing deep-sea eel | antiseptic arcs |
| 37 Plasma Cleaners | hovering violet capsule with a plasma dome | rotating plasma beams |
| 38 Laser Scrubbers | hexagonal pink turret on a bristle skirt | laser bolt volleys |
| 39 Clean Knights | white enamel knight with a coral plume | scrub-brush shield and lance |
| 40 Queen Cleanser | gowned queen with a spray scepter and cape | every earlier World 2 attack orbiting her |

Rebuild: `blender -b -t 2 --python assets/_kit/assetbuild.py -- --designs assets/unit/_build --module units_w2 --out <work> --tex 1024 --budget 14000`
Voxel pass: `blender -b -t 2 --python-exit-code 1 --python assets/_kit/voxel_stud_w2.py -- --category unit --library units_w2 --out assets/voxel-stud/unit-w2 --preview`
Install: Import 3D `all_units_w2.glb` (git-ignored; pack with `combine.py` from the 60 `unit_21`-`unit_40` GLBs), then run `assets/_kit/install_assets.luau`. Overview: `previews/_all_w2.png`.
