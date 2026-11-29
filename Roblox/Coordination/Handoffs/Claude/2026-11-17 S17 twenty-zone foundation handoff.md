# S17 twenty-zone foundation (Claude) — 2026-11-17

#roblox #throw-seeds #handoff

Claude builds the S17–S24 visuals too (Selim's choice), so Codex has nothing to build for S17. Full notes: [[S17 Twenty-zone foundation]].

Code: worktree `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`. Uncommitted, not pushed, merged or published.

Changed source files:

- Shared modules (`src/ReplicatedStorage/`): `Config.lua`, `GameMath.lua`, `LaunchMath.lua`.
- Server scripts (`src/ServerScriptService/`):
  - `LaunchServer.lua`
  - `CritterServer.lua`
  - `LeaderboardServer.lua`
  - `MapBuilder.lua`
  - `PlayerData.lua`
  - `TrainingServer.lua`
- Client scripts (`src/StarterPlayerScripts/`):
  - `LaunchClient.client.lua`
  - `LaunchVisuals.client.lua`
  - `ProgressUi.client.lua`
  - `CritterUi.client.lua`
- Tools (`tools/`): `pacing.luau`, `check.luau`, `bake.luau`, the new `s17_test.luau`, and updated test suites:
  - `s3_rolls_test.luau`
  - `s3_models_test.luau`
  - `s5_ui_test.luau`
  - `s8_test.luau`
  - `s8_visual_test.luau`
  - `s9_test.luau`

New messages on the existing `Remotes.Launch` RemoteEvent:

- From the player's device to the server: `"FastForward"`.
- From the server to everyone: `"FastForward"` with `{ userId, at, seconds }`.
- From the server to the player who threw: `"ZoneDiscovered"` with `{ userId, band, reward, zoneName }`.

New saved field: `DiscoveredZones`. New player attribute: `ZonesComplete`.

Suggested Current state line: *S17 twenty-zone foundation built by Claude on claude/s17-twenty-zones (uncommitted); checks green and seen live in Studio; waiting for Selim's playtest. See [[S17 Twenty-zone foundation]].*
