# Zone portals (20)

One portal per zone for the hub row (and the "next zone" portal inside each arena). Every portal fits the 10-stud hub spacing: at most 9.4 studs wide, 10 to 12.4 tall. Pivot at the centre, face = LookVector (the side players walk into). The game adds the name + Recommended IS sign itself.

Each portal has: stone steps with a glow strip, a themed arch, a glass vortex in the zone colour with 5 spiral glow arms and pulse rings, a white-hot centre, floating motes, and the **zone number in glowing 7-segment digits** on the keystone.

| # | Theme on the arch |
| --- | --- |
| 1 Bread Box | moldy crust arch, toast slices, fuzz and sporangia |
| 2 Fridge | white fridge door frame, handle, magnets, icicles, ice cubes, snowflakes |
| 3 Bathroom | tile checker arch, rubber duck, shower head, bubbles |
| 4 Laundry Room | chrome porthole with bolts, socks on a line, steam |
| 5 Basement | brick arch, cobwebs, lantern, old pipe |
| 6 Attic | roof beams, round window, boxes, teddy bear |
| 7 Garage | hazard-striped girders, tyre stack, wrench, beacons |
| 8 Garden | hedge arch with flowers, garden gnome |
| 9 Backyard Pond | river-stone arch, pond, lily pads + lotus, reeds, frog |
| 10 Street | barrier stripes, traffic lights, cones, road lines |
| 11 School Cafeteria | locker pillars, apple, lunch tray |
| 12 Supermarket | stocked shelves, neon sign, shopping cart |
| 13 Cheese Factory | holey cheese arch, gears, conveyor of cheese blocks |
| 14 Subway Tunnels | subway tile with green stripe, rails, tunnel lights, sign |
| 15 Greenhouse | glass panes, potted plants with glowing flowers, vines |
| 16 Skyscraper | glass towers with lit windows, antenna beacon, helipad |
| 17 Arctic Lab | ice crystals, lab control panels, snowflakes |
| 18 Volcano | obsidian with glowing lava cracks, flame horns, lava floor |
| 19 Moon Base | panelled white arch, satellite dish, moon, stars |
| 20 Cosmic Sterilizer HQ | black-and-gold bands, giant crown, rainbow arcs, planets, star storm |

Install: Import 3D `all_portals.glb`, then run `assets/_kit/install_assets.luau`.
Rebuild: `blender --background --python assets/_kit/assetbuild.py -- --designs assets/zone_portal/_build --module portals --out <work> --tex 1024 --budget 14000`
