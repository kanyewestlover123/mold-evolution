---
tags: [roblox, throw-seeds]
---
# ZoneArt

The art for zones 7–20 (S19). Built in [[S19 Zone art]], part of [[Throw Seeds for Plants]]. Every number is in [[Config]] under `Config.ZoneArt`, `Config.ZoneDiscovery` and `Config.ZoneMap`. Nothing here decides a result. It's all looks.

## The pieces

| File | What it does |
|---|---|
| `tools/s19_zone_models.py` | Describes the 96 blocky models (props, landmarks and skyline pieces for zones 7–20) |
| `tools/s19_blender_zones.py` | Builds them in Blender and renders the contact sheets (`References/Images/S19/blender/`) |
| `tools/s19_export_zones.py` | Turns the models into `ZoneArtData.lua` |
| `tools/s19_flicker.py` | Finds flicker (two different-looking faces in the same spot) and fixes it by moving the smaller piece's face a hair (0.1–0.25 studs: out, or in when out would land on another face). `s19_zone_models.py` runs it on every build. Run it alone for a report (pre-S24 fix S19-5) |
| `src/ReplicatedStorage/ZoneArtData.lua` | **Generated, don't edit by hand.** Every model's blocks, colours, moving parts and particle spots |
| `src/ReplicatedStorage/ZoneArt.lua` | The rules: where each prop goes (the same spot for every player), how big a model is, and how to build and animate one |
| `src/StarterPlayerScripts/ZoneArtClient.client.lua` | Builds the art on the phone, only near the camera, a few parts a frame |
| `src/StarterPlayerScripts/ZoneDiscovery.client.lua` | The 2.5 s new-zone flyover |
| `src/StarterPlayerScripts/ZoneMap.client.lua` | The Zone Map board above the leaderboards |
| `tools/s19_test.luau` | Checks props, landmarks, the flight path, the part budget, skyline sight lines, no purple and no flicker |

To change a model: edit `s19_zone_models.py`, then run
`python tools/s19_zone_models.py && python tools/s19_export_zones.py`, then run `lune run tools/s19_test.luau`.

## Where props go

Each zone's entry in `Config.ZoneArt.Zones` lists its props by lane:

- **Edge**: along the channel's rim. These must be slim, or they enter the seed's path.
- **Ledge**: on the middle step.
- **Top**: up on the canyon's top level.
- **Scatter**: tiny bits on the floor, never over 3 studs tall, so they never hide a plant.
- **Float**: things in the sky out past the edge.

It also lists the zone's **Landmark** and **Skyline** piece, plus optional coloured **Strips** down the channel (the Coral Lagoon water, the chocolate river, the rainbow streams).

The valley is cut into 120-stud pieces, and each piece always rolls the same props. So every player sees the same valley, and nothing is saved or sent.

No prop stands within `Config.ZoneArt.GateClear` (22 studs) after a zone line, or 30% of that before the next one, where the zone gates stand. Since the pre-S24 fix S19-2 this is measured from the prop's edge, not its middle, and the check comes last so the other props keep their spots. `s19_test` checks that no prop touches a gate.

## On the phone

- Props are built from 180 studs behind the camera to 660 ahead, at most 160 parts per frame, nearest first.
- Pieces the camera leaves are hidden, not deleted, until more than 36 are hidden.
- Landmarks and skyline pieces show within 7,000 studs. Any camera jump over 1,500 studs redraws them. This fixes a Roblox glitch where a far rainbow kept its old on-screen size.
- Moving parts only move within 2,600 studs.

## Discovery flyover

The server already sends "ZoneDiscovered" (with the cash) and "Landed" (with `newZone`). The flyover waits for the plant reveal to finish, then:

1. a flash
2. the camera sweeps to the zone's landmark
3. the name stamps on
4. the cash counts up
5. the pips light up

Then the camera goes back behind you. If the screen stays busy for more than `WaitMax` seconds, you get the old toast. In Studio only, setting the Workspace attribute `TestZoneFlyover` to a zone number plays that zone's flyover with made-up cash.

## Zone Map board

The board reads the `ZonesFound` number the server puts on your player. Each zone is one bit; [[LaunchMath]] `zoneMask` and `zoneFound` read and write it. The first value just paints the board. A later new zone stamps on the next time the board is on screen.
