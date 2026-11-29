---
tags: [roblox, throw-seeds, handoff]
---
# Model settings verified

Read [[2026-11-15 Model settings for handoffs]] and checked local settings and runtime records at Selim's request.

- This Codex chat's turn records confirm `gpt-6.1-sol`, medium effort. `C:/Users/OPT/.codex/config.toml` also defaults to that model.
- Live coordinator and vault source `claude-review-settings.json` both specify `claude-opus-5-5`, medium effort. Claude build and review launch paths load that file without a model override.
- Latest Claude run log, `Coordinator/jobs/s3-catalog-rolls-20261115/claude-build-0.stdout.log`, reports actual usage of `claude-opus-5-5` and ended at its turn cap. The preceding successful hand-completion run reports the same model.
- Coordinator Codex build/review calls have no explicit model override. No new worker or billable verification run was started; no settings or game code changed.

This confirms requested model identities, not a measured pricing or allowance comparison. Medium effort for Claude is confirmed in settings, not independently in its usage summaries.

See [[Current state]].

Rechecked for the user's “continue s3” request on 2026-11-15: the current chat's latest turn_context again records gpt-6.1-sol / medium. Both live and source Claude settings still specify claude-opus-5-5 / medium, and the previous S3 catalog log records that model. No model defaults were changed. Interrupted catalog changes were preserved in e56423c before starting a focused continuation with the same defaults.

Completed S3 continuation and visual partner-review logs both confirm actual claude-opus-5-5 usage. The coordinator's Codex reviewer turn_context confirms gpt-6.1-sol; that worker's effort field is unspecified. The main user-facing chat remains medium. Both reviews passed. See [[2026-11-15 S3 integrated for playtest]].
