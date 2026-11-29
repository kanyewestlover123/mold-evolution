# PlantMotion

#roblox #throw-seeds

`src/ReplicatedStorage/PlantMotion.lua`, in the worktree `Codex/Roblox-collaboration/Claude` (branch `claude/s17-twenty-zones`). Added 2026-11-18 for [[Pre-S24 fixes]] S20-2 and S20-4.

The maths for how garden plants move. It uses plain numbers only (no Roblox objects), so `tools/pre_s24_motion_test.luau` can play it frame by frame outside Studio. PenClient (the garden plants, see [[Critters]]) calls it every frame.

| Function | What it does |
|---|---|
| `ease(weight, target, dt, seconds)` | Moves a 0–1 weight toward 0 or 1 so a full change takes `seconds`. Used for the weather dance (S20-2). |
| `smooth(weight)` | Gives that weight a smooth start and finish. |
| `mix(a, b, weight)` | Blends the normal pose into the dance pose. |
| `yaw`, `direction`, `angleTo` | Facing as one angle, and the shortest turn between two angles. |
| `turn(yaw, target, dt, follow, maxDegrees)` | Turns toward a target. Small turns ease in, and nothing turns faster than `maxDegrees` a second (S20-4). |

**Numbers to tune (Config):**
- `Config.PlantIdle.DanceEase` = 0.3: seconds to ease into and out of the weather dance. 0 = snap (the old way).
- `Config.GardenArt.TurnMaxDegrees` = 270: the fastest a plant may turn, in degrees a second. 0 = no limit (the old way).
- `Config.GardenArt.TurnSpeed` = 6: how quickly small turns catch up (unchanged).
