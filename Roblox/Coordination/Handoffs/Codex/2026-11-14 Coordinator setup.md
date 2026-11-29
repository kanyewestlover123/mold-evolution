---
tags: [roblox, collaboration]
---
# Coordinator setup

Installed the official Claude Code CLI through WinGet and verified subscription
sign-in without copying credentials. Codex CLI sign-in is also verified. Added a
local coordinator under Documents/Codex/Roblox-collaboration/Coordinator with a
closed S2 handoff gate and an empty task queue.

The coordinator routes approved coding tasks to Codex and read-only independent
review to Claude, with at most two fix rounds and bounded worker/task times. It
checks changed-file scope, preserves failed candidates for review, stops on errors
and rate limits, and holds feature checkpoints across service polls. Local commits
may be created only after an approved task passes review. There is no automatic
GitHub push, main merge, Roblox publication, Studio or Rojo launch.

Fourteen tests passed with temporary fixture repositories and fake workers. Tests
cover zero worker calls before handoff acceptance, handoff hash changes, unauthorized
paths, local commit behavior, failed checks, bounded rereview, gate revocation,
reviewer mutation, feature checkpoints, sticky supervisor holds and Windows JSON.
No live model coding/review run was started; the handoff gate remains closed.

Only coordination material and local setup files changed. Game source and Studio
files remain unchanged. The shared rules now group user playtests by complete
feature behavior and keep user communication in ChatGPT/Codex. No agent receives
automatic access to unrelated conversations or private memory.
