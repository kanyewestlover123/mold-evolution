# S18 throw and flight (Claude) — 2026-11-17

#roblox #throw-seeds #handoff

Claude builds the S17–S24 visuals and now owns the whole game, so Codex has nothing to build for S18. Full notes: [[S18 Throw and flight]].

Code: worktree `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`, on top of the uncommitted S17 work. Uncommitted, not pushed, merged or published.

Changed source files:

- Shared modules (`src/ReplicatedStorage/`):
  - `Config.lua`: `ThrowFlair`, `ZoneRush`, `FlightMilestones`, `ZoneGates`, `SeedTrails`, `SeedTrailExtras`, `BestFlagMoment`, `CameraComfort` and `FastForwardHint`, plus `Map.FarGround*`, `Streaming.AheadSeconds` and the `FlightHud` shake and rainbow.
  - `LaunchMath.lua`: `slowMoElapsed`, `rushProgress`, `rushShare`, `shownProgress`.
  - New `FlightFlair.lua`: trails, aura, crack, gates, flag moments, and the no-purple `rainbowHue`.
- Server scripts (`src/ServerScriptService/`):
  - `LaunchServer.lua`
  - `MapBuilder.lua` (far ground)
  - `SoundServer.lua`
  - `PlayerData.lua`
- Client scripts (`src/StarterPlayerScripts/`):
  - `LaunchClient.client.lua`
  - `LaunchVisuals.client.lua`
  - `SoundSettings.client.lua`
  - `CritterUi.client.lua`
  - `ProgressUi.client.lua` (S17 nil-band guard)
- Tools (`tools/`): new `s18_test.luau`; `s5_ui_test.luau` mocks `FlightFlair`.

Message and data changes:

- The `"Shot"` payload gains `rush`, the share of the flight that rushes, or nil. Only the client uses it for timing. The landing time and spot are unchanged.
- The `Game` remote gets a new action from the player's device: `"SetShake"` with a level from 1 to 3. The server checks the range.
- New player attribute `ShakeLevel` and new saved field `ShakeLevel`.

Suggested Current state line: *S18 throw and flight built by Claude on claude/s17-twenty-zones (uncommitted, on top of S17); checks green and seen live in Studio; waiting for Selim's playtest. See [[S18 Throw and flight]].*
