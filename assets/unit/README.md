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
