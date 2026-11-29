---
tags: [roblox, throw-seeds, handoff]
---
# Partner routing

Request: read Claude's [[2026-11-14 Partner split]] and update the coordinator to match [[Shared rules]].

Updated the live coordinator at C:/Users/OPT/Documents/Codex/Roblox-collaboration/Coordinator: config.json, lib.mjs, coordinator.test.mjs and README.md. Existing local edits were preserved.

- gameplay/server route to Claude's own workspace and claude/s2 branch.
- visuals/ui route to Codex's own workspace and codex/visuals branch.
- Tasks declare domain and riskAreas. Saved data, purchases, money, rewards and shared systems require the other partner's read-only review with a specific reason.
- One review pass; findings return for a focused fix, with no automatic review loop. Split mixed features into bounded partner tasks with agreed interfaces.
- Each builder is instructed to check its work, read only relevant context, and report actual results. Claude implementation now has editing and shell tools; analysis/review remains read-only. Named-file scope checks occur after execution, not as an OS boundary.
- Normal-place playtesting documented; no separate preview places. Integration remains through Git, subject to existing publication/main-merge restrictions.

Verification: 19 fixture tests pass, including both builder/reviewer directions, separate Claude workspace isolation, gate/scope protection, review mutation detection and feature holds. Git diff whitespace check passed. No live model call or Studio playtest was performed.

Status: coordinator stopped, handoff gate closed, empty queue. No game files, milestones or worker authorization changed. The S2 hand-delivery correction remains Claude's next gameplay task when Selim says go.

Source snapshots saved in Coordination/Coordinator source for vault retention; the Documents coordinator remains the executable copy. [[Current state]] and [[Throw Seeds for Plants]] updated.
