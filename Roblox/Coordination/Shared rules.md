---
tags: [roblox, collaboration]
---
# Shared rules

Claude Code and Codex build Throw Seeds for Plants through manual handoffs. Selim's
instructions always win. Old versions of these rules are in Coordination/Archive.

## Who builds what

- **Claude builds gameplay and server logic:** throwing, growth, rolls, mutations,
  money, saving player data, shops, anything the server decides.
- **Codex builds the look and the screens:** models, map, animations, visual effects,
  UI and menus, camera feel.
- Selim starts Claude for gameplay, then starts Codex separately for visuals.
- Work stays in the assigned role unless Selim explicitly requests a takeover.

## Manual handoff sequence

1. Selim asks Claude to implement a bounded gameplay change.
2. Claude finishes the gameplay portion and runs its own relevant checks. It uses
   existing visual hooks or minimal functional placeholders where needed; full
   visual work belongs to Codex.
3. Claude saves `Coordination/Handoffs/Claude/YYYY-MM-DD <task> visual handoff.md`
   in the canonical vault, then tells Selim the filename and stops.
4. Selim tells Codex when to start. Codex reads the handoff and implements the
   visual portion using the completed gameplay interfaces.
5. Codex checks its work, records the result in its own handoff, and provides the
   normal-place playtest steps. Selim's playtest determines completion.

Neither assistant contacts or launches the other. No automatic partner reviews,
coordinator dispatch, handoff polling or automatic next stages. A saved file does
not authorize Codex to begin. If Codex needs a gameplay change or Claude needs a
visual decision, record a precise question/blocker for Selim to relay manually.
Each assistant checks its own work; a partner review happens only if Selim asks.
These instructions supersede older routing/review requirements and coordinator
examples. Keep the coordinator stopped, its gate closed and workers disabled.

## Claude's visual handoff contents

Keep the file concise and actionable:

- Task and status: gameplay complete or any remaining blocker; visuals awaiting
  Selim's instruction to Codex.
- What changed, exact source files, workspace/branch and commit if available.
- Missing visual work: UI, models, animation, effects, camera and relevant states.
- Integration contract: exact events, payload fields/types, functions, config keys,
  object names/locations and a short usage example when needed.
- What Codex may edit and which gameplay behavior must be preserved.
- Checks actually run and results; remaining Studio/phone checks and limitations.

If no visual work is needed, state that explicitly. Do not invent a visual task.

## Starting a task (keep it light)

1. Confirm Selim requested this stage, then read [[Current state]] and the newest
   handoff for this task. Do not treat historical authorizations as a new request.
2. Read only the parts of `Design/THROW_SEEDS_BUILD_BRIEF.md` and the milestone note
   that cover this task. Don't reread the whole vault.
3. Use a fresh session per task. Don't keep one long conversation going.

## Handoffs

- Write handoffs only in your own folder: Coordination/Handoffs/Claude or /Codex.
- Keep them short: what you did, files changed, how the parts connect, what's
  tested, what's left. Replace detail with file references.
- The saved handoff is the interface between assistants. Do not inspect the other
  assistant's chats or logs to coordinate work; Selim carries requests between them.
- Codex keeps [[Current state]] up to date. Claude suggests changes in its handoff.

## Code safety

- Each partner edits game code only in its own folder (see [[Current state]]).
- Only one Rojo connection to a Studio place at a time.
- Combine authorized work through Git, never by copying whole folders over each other.
  Integrating the requested stage is allowed; it does not start the other stage.
- Never push to GitHub, merge to main or publish to Roblox without Selim saying so.

## Playtests

- One place to test, always: Selim's normal game (`Projects/Siege Engine` in this
  vault and its `SiegeEngine.rbxl`). No separate preview .rbxl files.
- When the requested stage is ready and its checks pass, combine it into `Projects/Siege Engine`
  first, then tell Selim to open his usual place and press Play. Git keeps the old
  version, so anything that breaks can be rolled back.
- One milestone at a time. When a feature is complete, stop and give Selim a short
  test list. Don't start the next milestone until he says so.
- Claude finishing gameplay does not mean the visual stage is complete.
- Passing checks doesn't mean it works in Studio. Only Selim's playtest approves it.

## Talking to Selim

- Short updates: start, real problems or decisions, ready to playtest. No narration.
- Written replies in English. He doesn't code, so explain Studio steps plainly.
