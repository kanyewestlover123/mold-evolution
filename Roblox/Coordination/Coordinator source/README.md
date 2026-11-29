# Retired from the active workflow — 2026-11-15

Selim now starts Claude and Codex separately and carries saved Markdown handoffs
between them. Do not run this coordinator, enqueue work, dispatch a partner or
start automatic reviews. Keep STOP present, the gate closed and workers disabled.
The canonical Coordination/Shared rules.md replaces the routing and mandatory
partner-review instructions below. The rest is historical technical reference.

# Roblox collaboration coordinator

Claude builds gameplay and server logic; Codex builds visuals and UI. The live vault's Coordination/Shared rules.md and Current state.md are canonical. Read those first, then the newest task handoff and only relevant build brief sections.

## Routing and review

config.json taskRouting maps gameplay/server to Claude and visuals/ui to Codex. Each uses its own configured workspace and branch; a wrong branch or dirty workspace stops the task. Split a feature needing both partners into bounded tasks with agreed event, function and config names in the handoff. No implicit builder fallback is allowed.

Task specifications require domain and riskAreas (an empty array for routine work). Allowed risks: saved_data, purchases, money, rewards, shared_system. Any listed risk requires independentReview: required and a specific reviewReason. The other partner performs one read-only review. Findings stop for a focused fix; no automatic fix/review rounds. maxFixRounds remains zero and the runner enforces one pass even if changed.

Each builder performs relevant checks and reports actual results. Claude implementation has Read, Glob, Grep, Edit, Write and Bash; analysis and Claude review have Read, Glob and Grep. Codex review is read-only. File scope and Git history are checked after execution; these checks are not file-specific OS isolation. Workers use fresh sessions, bounded times and no automatic retries. The coordinator records results in its Codex handoff folder, including the builder and workspace on success.

## Operation and holds

Use the Node path in config.json to run coordinator.mjs:

- status: inspect holds and queue.
- enqueue <spec.json>: queue a directly user-requested task.
- approve-handoff <approval.json>: record a reviewed handoff hash with humanSource, path, sha256 and reviewSummary.
- close-gate: block workers. stop: stop active workers. resume: clear STOP only.
- once or watch: process the queue under gates and an exclusive lock.
- acknowledge <task-id>: record that the front end addressed a blocker or playtest; inspect interrupted jobs first.

This routing update does not release STOP, approve the S2 handoff, enqueue work, or start a worker. Existing gate, timeout, scope, history and feature checkpoint checks remain. Legacy tasks without domain/riskAreas must be classified before running.

Successful changes receive a local commit in the builder's branch. No automatic main merge, push, publication, Studio or Rojo launch occurs. Integration uses Git. Playtests belong in the user's normal Projects/Siege Engine/SiegeEngine.rbxl after integration, never a separate preview place. Feature completion stops for the user's playtest; no next milestone starts automatically.

## Example (documentation only)

```json
{
  "id": "example-gameplay",
  "approvedByUser": true,
  "userRequest": "Record the actual user request; never invent approval",
  "mode": "implementation",
  "domain": "gameplay",
  "riskAreas": ["rewards"],
  "independentReview": "required",
  "reviewReason": "Changes reward delivery",
  "acceptanceCriteria": ["An observable acceptance condition"],
  "allowedPaths": ["Projects/Siege Engine/src/ExactFile.lua"],
  "playtestCheckpoint": "feature"
}
```

## Verification

Run node --test coordinator.test.mjs. Fixture repositories and fake workers test both partner directions, isolation, gates, scope, review and feature holds without live model calls. Auth stays in official tool storage. Legacy run-s2.mjs and finish-s2-client.mjs are historical S2 dispatch scripts, not the queue routing entry point.
