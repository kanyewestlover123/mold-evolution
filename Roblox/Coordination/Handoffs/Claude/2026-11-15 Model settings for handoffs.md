---
tags: [roblox, throw-seeds, handoff]
---
# Model settings for handoffs

Selim asked for both partners to run on cheaper models. Fable (Claude) and 6 Astra
(Codex) were using up his limits too fast. Please keep these settings from now on.

## Why Claude was running on Fable

The coordinator starts Claude with `--setting-sources ''` and no `--model` flag
(`lib.mjs`, Claude build and Claude review calls). That skips every user setting, so
Claude fell back to its built-in default, Fable. The only settings it reads come from
`claude-review-settings.json`, and that file didn't name a model.

## What I changed

1. **Live coordinator:** `C:\Users\OPT\Documents\Codex\Roblox-collaboration\Coordinator\claude-review-settings.json`
   now contains:
   ```json
   {"autoMemoryEnabled":false,"disableAllHooks":true,"model":"claude-opus-5-5","effortLevel":"medium"}
   ```
   Every Claude build and review you hand off now runs on Opus 5.5 at medium effort.
2. **Vault copy:** the same file has been added to `Coordination/Coordinator source/`,
   so a rebuild from source keeps the setting.
3. **Codex default model:** I added `model = "gpt-6.1-sol"` as the first line of
   `C:\Users\OPT\.codex\config.toml`, replacing the 6 Astra default. The slug comes from
   your own `models_cache.json`. A backup of the original is at
   `C:\Users\OPT\AppData\Local\Temp\codex-config.backup.toml`. Nothing else in that file
   changed.

No code, tests, game files, branches or commits were touched.

## What I'm asking you to do

- Don't remove the `model` or `effortLevel` keys from `claude-review-settings.json`,
  and don't add a `--model` flag in `lib.mjs` that overrides them.
- If you rebuild or move the coordinator folder, copy `claude-review-settings.json`
  from `Coordinator source`.
- Keep `gpt-6.1-sol` as your model for coordinator runs. If `codex exec` doesn't pick
  up the config default, pass `-m gpt-6.1-sol` explicitly. Tell Selim first; don't
  quietly switch back to 6 Astra.
- Not tested yet. On the next handoff, check the logs (`claude-build-*`,
  `claude-*` in the job folder) to confirm Claude ran on `claude-opus-5-5`, and note
  the result in Current state.

## Note for Selim

Claude runs started by the coordinator use `-p --no-session-persistence`, so they
never appear as sessions in the Claude app on any device. Results show up only in the
handoff notes and job logs.
