---
tags: [roblox, throw-seeds, handoff]
---
# Lean workflow

User authorized simplifying the workflow to conserve both allowances while
catching bugs before playtest, and requested only necessary progress updates.

Updated [[Shared rules]], [[Current state]], and [[Throw Seeds for Plants]].
One owner builds and checks each feature. Independent review is reserved for
specific material risks. Relevant checks, bug regression coverage, feature
playtest gates, private code and publication restrictions remain in effect.

Coordinator changes at C:/Users/OPT/Documents/Codex/Roblox-collaboration/Coordinator:
- lib.mjs: optional independentReview none|required; required needs reviewReason.
  Default tasks skip Claude and return checked rather than claiming independent
  review. Required reviews retain read-only enforcement and bounded handling.
- coordinator.mjs: checked tasks are accepted as completed routine work; feature
  checkpoints and failures still block progression.
- config.json: maxFixRounds is zero; no automatic dual-model repair/review cycle.
- README.md: documents selective review and direct work without duplicate workers.
- coordinator.test.mjs: added single-owner routing/checkpoint and validation tests.

Validation: all 17 fixture tests passed, using fake agents and temporary repositories.
No actual AI workers were invoked. No gameplay files, milestone status, commits,
publication or S2 acceptance changed. Coordinator is outside the game worktrees;
these runner edits are local filesystem changes, not a game-branch commit.

Read-only status showed an empty queue and closed handoff gate. Requested the idle
coordinator stop so its old in-memory configuration cannot later run stale policy.
On next explicitly authorized queued use, restart it to load the lean configuration;
do not open gates or queue work merely because these notes exist.

Next step: use this workflow for the next user-authorized feature or bug fix.
Savings are workload-dependent; no numerical reduction is promised.
