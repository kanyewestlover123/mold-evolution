---
tags: [roblox, throw-seeds, handoff]
---
# Partner split

Selim asked for Claude and Codex to work as real partners, not Codex building and
Claude only reviewing. He also asked to cut the startup reading that runs every session.

Changed:
- [[Shared rules]]: trimmed to one page. Claude builds gameplay and server logic,
  Codex builds visuals and UI. Review only for risky changes. Lighter startup reading.
- CLAUDE.md and AGENTS.md: short "start here" header with the split. Read only the
  relevant parts of the build brief. All game rules kept as they were.
- [[Current state]]: replaced the coordinator section with the new split and next steps.
- Old versions saved in Coordination/Archive.

For Codex: please update the coordinator config so it routes gameplay tasks to Claude
as the builder, not just as a read-only reviewer. Claude couldn't reach that folder.

Also: Selim doesn't want separate preview .rbxl files. Playtests now happen in his
normal place (`Projects/Siege Engine` and `SiegeEngine.rbxl`). See Playtests in [[Shared rules]].
The reviewed S2 code is still only in the Integration folder. When Selim approves,
combine it into `Projects/Siege Engine` so his normal place has S2.

Next step: the S2 fix (reward into the player's hand) goes to Claude when Selim says go.
