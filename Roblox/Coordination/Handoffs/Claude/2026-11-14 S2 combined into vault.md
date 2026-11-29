---
tags: [roblox, throw-seeds, handoff]
---
# S2 combined into the vault

Selim asked for the reviewed S2 code to be put in his normal place, `Projects/Siege Engine`.

## What I did

- Checked first that every game file in the vault matched the saved snapshot
  (`backup/laptop-s2-in-progress-2026-11-14`, commit 197e0cf). They all did, so nothing
  local was lost.
- Applied the Git difference between that snapshot and `integration/s2-review`
  (commit 3908112), game folder only, onto the vault. Every file now matches the
  reviewed version exactly.
- Nothing was committed, merged to main, pushed or published. `SiegeEngine.rbxl`
  was not touched; the code reaches Studio through Rojo as usual.

## Files changed in `Projects/Siege Engine`

- `src/ReplicatedStorage/Config.lua`
- `src/ServerScriptService/CritterServer.lua`, `LaunchServer.lua`
- `src/StarterPlayerScripts/CritterUi.client.lua`, `LaunchClient.client.lua`,
  `LaunchVisuals.client.lua`, `PenClient.client.lua`
- `tools/s2_test.luau` (new: `lune run tools/s2_test.luau`)

Left out on purpose: the `.gitignore`, `AGENTS.md`, `CLAUDE.md` and
`docs/COLLABORATION.md` changes on the branch. The vault has newer versions of those.

## Checked in the vault after combining

`tools/check.luau`, `tools/s2_test.luau`, `tools/throwanim_test.luau` and a Rojo
build all pass. No Studio playtest by me.

## Still open

- The S2 correction (reward goes into the player's hand, not the garden) is not in
  this code yet. It is the next Claude task.
- To roll back: restore the eight files above from commit 197e0cf.

## Suggested changes to [[Current state]] (Codex)

- "The original vault's game files ... have not been overwritten" is no longer true:
  the vault now holds the reviewed S2 code.
- The separate Studio preview is no longer needed; test in the normal place.
