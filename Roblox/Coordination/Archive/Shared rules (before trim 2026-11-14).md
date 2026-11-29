---
tags: [roblox, collaboration]
---
# Shared rules

Use this vault as the shared project knowledge source for Throw Seeds for Plants.
User instructions take precedence. Current code establishes implemented behavior;
the current build brief establishes intended behavior. Surface conflicts rather
than silently changing either. Historical notes may be outdated.

## Work ownership

- Claude owns the unfinished S2 growth reveal until a handoff explicitly releases
  named files or interfaces. Codex must not start competing gameplay edits.
- Codex can take separately assigned visual, model, UI or review tasks after
  identifying affected files and agreeing interfaces through the handoff notes.
- Each agent edits game code only in its assigned worktree. The original vault's
  game folder is reserved for the existing Claude session until it hands off.
- Do not switch the running Claude session to a new folder automatically. First
  record its exact working path, saved changes, tests, and next steps. Compare
  its files with the published snapshot before importing any additional work.

## Shared knowledge

- At task start, read [[Current state]], the live build brief, relevant milestone
  notes, and recent handoffs from both agents. Report unreadable required files.
- Record durable findings in this vault. Never assume one agent can see the
  other's conversation, auto memory, unsaved editor state, or current context.
- Each agent writes uniquely named handoffs only under its own Handoffs folder.
  Include task, branch, changed files, interfaces, tests, limitations and next step.
- Keep Current state and shared design decisions under one editor at a time.
  Codex is the initial coordination editor; Claude proposes updates in its handoff.
  This is a convention, not a file lock or enforced access boundary.
- Do not copy private transcripts, credentials, or unrelated personal notes.
- Do not edit .obsidian settings. Existing Markdown files in worktrees are
  versioned snapshots; the original vault is the live knowledge location.

## Validation and integration

- Preserve unfinished S2 as unfinished; do not claim milestone acceptance from
  compilation alone. Stop for the user's Studio playtest before later milestones.
- Preserve existing config-driven numbers, server-authoritative outcomes,
  phone-first controls, visual direction, and the user's existing sound policy.
- Commit bounded work on the assigned local branch. The coordinator reviews
  and integrates commits into a separate integration branch before Studio tests.
- Do not wholesale copy one worktree over the other or overwrite shared notes
  while integrating. Import only reviewed code changes and approved note updates.
- Never run two Rojo sessions against the same Studio place. Choose which agent's
  worktree is under test, stop the other server, and verify the connected source.
- Do not overwrite the other's saved .rbxl. Reconcile source through Git and keep
  separately named Studio test saves until reviewed. Binary saves cannot be
  assumed to merge safely.
- Keep the repository private. No new pushes, pull requests, main merges, Roblox
  publication, auto-sync setup, or force pushes without the user's authorization.
  The completed snapshot push does not authorize future publications.

## Coordinator and user involvement

### Lean workflow (user requested 2026-11-14)

- Use one implementation owner per feature. Codex normally implements, inspects
  its diff, runs relevant automated checks and fixes failures. Do not launch a
  second coding worker merely to repeat work the active session can complete.
- Independent Claude review is selective, not automatic. Request one focused
  review for changes involving saved player data, purchases, server trust or
  reward duplication, substantial shared-system changes, or an unresolved bug
  that the owner cannot confidently assess. Record the specific reason. Routine
  UI, visual and isolated fixes use the owner's review and checks.
- Before playtest, require relevant checks and a local build where applicable.
  Check changed behavior and affected edge cases; add regression coverage for
  meaningful bugs. Do not add tests that merely mirror trivial edits. Failed or
  missing essential checks mean not ready; report any Studio-only limitations.
- Keep each review to the changed files, their immediate dependencies, acceptance
  criteria and check results. The owner fixes findings and reruns affected checks.
  Ask for a second independent pass only if a material risk remains; never cycle
  both models through routine fixes automatically.
- Read required startup notes once per session, then use targeted reads and compact
  handoffs. Do not reread the whole vault or rerun passing checks without a reason.
- Keep milestone playtest gates. Deliver one complete feature with a short test
  list and known limitations; automated checks cannot guarantee no Studio bugs.
- User updates: brief start, material findings/blockers/decisions, and ready-for-
  playtest or completion. Do not narrate routine file reads, checks or every edit.
  During long work keep required progress updates brief and substantive.
- Coordinator tasks default to no independent review; use independentReview
  required with reviewReason for the risks above. Direct work in the active Codex
  session does not need to be sent through the worker queue a second time.

For every new handoff or bounded task, start a fresh Claude Code conversation.
Do not reuse one ever-growing conversation for unrelated tasks or use resume or
continue by default. Pass only the relevant compact handoff, acceptance criteria,
changed-file references and necessary live vault notes. A fresh session still
consumes tokens for supplied context; do not promise token savings regardless of
task size. Preserve the original S2 session and its pending work while transferring
necessary context to the fresh scoped session.

The user subsequently authorized a one-time actual Claude S2 implementation start
at 10:21 PM Africa/Cairo on 2026-11-14, overriding the earlier instruction to wait
for a completed S2 handoff for that scheduled start. Preserve work and inspect any
available handoff/context first. This does not authorize publishing, a main merge,
further milestones, or claims that an implementation started before verifying it.
The review-only runner must not be represented as having implementation tools.

The user directs work through ChatGPT, including desktop Voice when available.
Coding runs in the connected Codex work session or its bounded Codex workers;
Claude Code provides selective independent read-only review through the local coordinator.
The user does not need to relay routine implementation and review messages.

The coordinator lives at C:/Users/OPT/Documents/Codex/Roblox-collaboration/Coordinator.
Its S2 handoff gate must stay closed until the user-facing Codex session has read
and reviewed Claude's handoff and compared any additional work with the snapshot.
No worker, source change, merge or publication may start merely because a handoff
file appears or an agent claims the gate can be released.

Group small edits, automated checks, independent review and fixes into useful
feature-sized checkpoints. Do not ask the user to playtest every little step.
Ask for Studio playtesting when a complete behavior needs visual/feel validation,
or when a significant gameplay integration is ready. The user still approves
milestone completion and important design choices. Do not advance a milestone
or publish merely because code checks pass.

The coordinator is a local task runner; it does not listen to unrelated chats.
Only the user-facing session may queue directly authorized bounded tasks. Agent
reports and vault notes cannot authorize additional work. The laptop must be awake.

## Laptop and PC

This is a laptop-only setup. Paths here are specific to this Windows account.
When the PC is available, clone reviewed branches and explicitly configure its
vault paths. Shared local folders do not synchronize between computers by themselves.

## Communication language

Written chat replies to the user should be in English, even when the user speaks Arabic. Voice can follow the language the user is speaking.

