# Zone arenas (20)

You are a tiny mold in a GIANT world: each arena is a 90 x 90 play floor ringed by a low
themed ledge, with huge scenery past it (20-60 studs tall: bread loaves, milk cartons,
washing machines, a subway train, an erupting volcano, the Mega Sterilizer core...).

![all arenas](previews/_all.png)

## Contract with the game code

- Built in studs. The walkable floor top is 0.5 above the pivot, exactly like the placeholder
  (WorldService does `floor:PivotTo(CFrame.new(centre - 0.5))`).
- The installer adds an invisible, collidable `Floor` part (arenaSize x 1 x arenaSize, read
  from GameConfig) at the pivot. The meshes never collide; the game's invisible walls at
  +-45 stay in charge. Everything past them is scenery.
- Entrance side is Roblox +Z (spawn at z = +42): the gate with the zone number stands behind it.
- The Back-to-hub pad corner (Roblox +37, +37) and the centre are kept clear.
- Floor markings: neon medallion with the zone number at the centre, a dashed neon square
  around the unit area (|x|, |z| <= 32), spawn ring + chevrons at the entrance.
- Parts: `Body` (floor, baked texture), `Rim` (ledge + scenery, baked texture), `Glow_*`
  (Neon), `Glass_*` (Glass). Each part is under 20k triangles.

| # | Arena | Highlights |
| --- | --- | --- |
| 1 | Bread Box | breadboard planks, crumbs, mold patches, giant loaves and slices, baguette, butter + knife, jam jar, roll-top lid |
| 2 | Fridge | frosted glass shelf, milk and juice cartons, egg tray, cheese, jars, ketchup, lettuce, frost crystals, cold light |
| 3 | Bathroom | teal checker tiles, bathtub full of bubbles, running faucet, toilet, rubber duck, soap, toothbrushes |
| 4 | Laundry Room | 3 washing machines with glowing swirling doors, detergent shelf, sock mountains, clothesline |
| 5 | Basement | cracked concrete, brick walls, roaring boiler, copper pipes + valves, stairs with light under the door, bulbs, cobwebs |
| 6 | Attic | floorboards, gable wall with a round window pouring god rays, rafters, trunk, boxes, lamp, mirror, books |
| 7 | Garage | concrete with oil stains and parking lines, roll-up door, pegboard tools, red tool chest, tires, cones, pressure washer |
| 8 | Garden | lawn with stepping stones, picket fence, giant flowers + sunflower, toadstools, gnome, watering can, sprinklers, trees |
| 9 | Backyard Pond | mossy hex island in a glowing pond, lily pads + lotus, cattails, koi, frog statue, copper sulfate crystals |
| 10 | Street | asphalt with lane lines + crosswalk, city blocks with lit windows, lamps, traffic light, hydrant, street sweeper |
| 11 | School Cafeteria | red checker, serving counter + sneeze guard, lunch tables with trays, pudding cup, milk cartons, foam |
| 12 | Supermarket | product shelves, glowing fridges, fruit pyramids, shopping carts, UV lamps sweeping beams |
| 13 | Cheese Factory | diamond plate, pasteurizer vats with gauges and steam, conveyors carrying cheese wheels, wedges |
| 14 | Subway Tunnels | rails and sleepers, tiled walls, a train bursting out of the tunnel with headlights, signals, ozone machines |
| 15 | Greenhouse | terracotta tiles, glass house frame + gabled roof, giant potted plants, vines, glowing exotic flowers, mist |
| 16 | Skyscraper | rooftop helipad, railings, AC units, antenna, water tower, drones, glowing towers dropping away below |
| 17 | Arctic Lab | white panels with cyan seams, ice cliffs, giant crystals, cryo tanks, consoles, satellite dish, cryo blasters |
| 18 | Volcano | basalt hexes with lava glowing through the cracks, lava sea, erupting volcano with lava rivers, flame vents |
| 19 | Moon Base | deck with purple seams, craters, habitat domes, rocket, solar panels, radiation rings, rover, Earth |
| 20 | Cosmic Sterilizer HQ | circuit-trace floor, the Mega Sterilizer reactor core with orbit rings and lightning, ring towers, nebula |

Install: Import 3D `all_arenas.glb` (git-ignored, rebuild with publish), then run `assets/_kit/install_assets.luau`.
Rebuild: `blender --background --python assets/_kit/assetbuild.py -- --designs assets/zone_arena/_build --module arenas --out <work>`
(`hub_ground` is built by the same module from `hub_ground.py` and published to `assets/hub`.)
