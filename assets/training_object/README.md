# Training objects (10 + VIP)

Each sits on a round training pad (about 6 studs wide) with a glowing rim in its tier colour and one pip per tier, so tiers read from across the hub. Pivot at the centre, front = LookVector. Higher tiers are taller and louder.

| ID | Look |
| --- | --- |
| `train_01_petri_dish` | Giant petri dish: agar with coloured colonies, glass wall, floating tilted lid, pipette drip |
| `train_02_wet_sponge` | Huge kitchen sponge with scrubber top, foam heap, bubbles, water squirts and puddle |
| `train_03_compost_heap` | Soil heap with banana peels, apple cores, eggshells, leaves, steam, fireflies, fence |
| `train_04_rotten_log` | Hollow mossy log with glowing ends, shelf fungi, glowing and red mushrooms |
| `train_05_sewer_grate` | Concrete slab, iron grate over a toxic glow pit, dripping pipes, fumes, warning sign |
| `train_06_toxic_barrel` | Stacked hazard barrels in a neon goo pool, one tipped and pouring |
| `train_07_glowing_spore_pod` | Alien pod with glowing seams, glowing bulbs on vines, tendril crown |
| `train_08_crystal_cave_vent` | Rock mound of crystals around a vent shooting a light column, orbiting shards |
| `train_09_lava_vent` | Cracked volcano with lava rivers, eruption, flying lava bombs |
| `train_10_cosmic_spore_reactor` | Octagon reactor, energy pillars, galaxy core in gold gyro rings, spore beam |
| `train_vip_spore_altar` | Marble steps, velvet runner, gold V altar, crown on a cushion, flame braziers, orbiting gems, coins |

Install: Import 3D `all_training.glb`, then run `assets/_kit/install_assets.luau`.
Rebuild: `blender --background --python assets/_kit/assetbuild.py -- --designs assets/training_object/_build --module training --out <work> --tex 1024 --budget 16000`
