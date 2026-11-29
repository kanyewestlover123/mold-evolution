# S22 hub, training and garden code

#roblox #throw-seeds

Milestone: [[S22 Hub, training and garden]]. Code lives in the worktree `Codex/Roblox-collaboration/Claude` (branch `claude/s17-twenty-zones`, uncommitted).

## New files

| File | Side | What it does |
|---|---|---|
| `StarterPlayerScripts/HubLife.client.lua` | phone | Windmills, waterfalls, butterflies, birds, bobbing flower beds, walkway chevrons, seed monument, first-join swoop. One Heartbeat; does nothing while the camera is far from the hub. Numbers: `Config.HubLife`. |
| `StarterPlayerScripts/GardenShow.client.lua` | phone | Showcase stand outside every garden gate (owner's best plant, name, $/s) and border flowers in the owner's best-zone colours. Polls twice a second. Numbers: `Config.GardenShow`. |
| `ServerScriptService/PodiumServer.lua` | server | Podium under the LONGEST THROW board; top 3 as gold/silver/bronze avatar statues (`Players:CreateHumanoidModelFromUserId`, recoloured, anchored; block statue if the avatar can't load). Started and updated by LeaderboardServer. Numbers: `Config.Podium`. |
| `tools/s22_test.luau` | test | Pacing per zone, garden sizes and prices, roaming, send home, portraits, crits, milestones, 15 thrown objects, hub, podium, showcase. |

## Changed

- **GameMath**: `xpToNext` adds `Config.Crank.XpEarly` (extra XP early, fading out by level 500); `expandPrice` reads `Config.Pen.ExpandPrices`.
- **Config**: Crank XP numbers, Pen (8/18, ExpandPrices), quests (garden quest later), GardenArt roaming, PlantIdle dance window, Launch send-home, PlantsPanel 3D portraits, TrainerArt (seed size, dummy reactions, along-walkway), Training crits and milestones, Emotes cheer on milestones only, new GardenShow, HubLife, Podium.
- **Plots.SendHome** + **LaunchServer**: send the thrower back inside their gate when the reveal ends or is skipped.
- **PenClient**: whole-garden roaming, dance only in short windows, gold pedestals for rare plants, look at a new arrival, income-scaled coin pops.
- **CritterUi**: 3D plant portraits (ViewportFrame) in the Plants panel, falling back to the icon.
- **CritterServer**: Expand Garden sign uses short money text.
- **MapBuilder**: trainers face along the walkway; trainer N uses `TrainerSeedN` (1–15).
- **WorldArtData**: `TrainerSeed6`–`TrainerSeed15` (pineapple … world seed).
- **TrainerMotion**: dummy reactions (Spin, Flat) pivot from the dummy's feet.
- **TrainingServer**: server-rolled crit reps; LevelUp message carries `milestone`.
- **TrainingUi**: POWER count-up, milestone banner, crit pop, combo counter, trainer labels hidden while training.
- **TrainingView**: camera on the walkway side.
- **LeaderboardServer**: starts the podium and passes it the Longest Throw rows.
- **tools/pacing.luau**: the garden grows with bought expansions; crit XP counted.
