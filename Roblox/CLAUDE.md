## Claude owns the whole game — effective 2026-11-17

Codex no longer works on this game. Claude builds everything: gameplay, server
logic, visuals, models, map, UI, animations, effects and camera. No visual
handoff files for Codex, and nothing to carry to another assistant. Lines in
Coordination/Shared rules.md, Current state.md or AGENTS.md that give Codex
ownership are out of date. Keep Git safety, self-checks, live Studio checks
and the user playtest stop after each milestone.

# Start here

Read Coordination/Current state.md first for where the game stands.

# Claude instructions for this vault

This folder is an Obsidian vault for **Launch a Seed** (renamed 2026-11-18 from **Throw Seeds for Plants**, which started as **Siege Engine**), a Roblox simulator. Notes and briefs that say "Throw Seeds for Plants" mean this game; the home note keeps that file name so links work. Everything Claude builds goes here.

## Saving to the vault (every time, without being asked)

- Every design doc, note, plan, script and reference the user shares or Claude makes gets saved in this vault.
- `Design/`: design docs. `References/Images/` and `References/Videos/`: reference media, each listed in [[References/References]].
- `Projects/Siege Engine/`: game code (Luau scripts, config), with a Markdown note explaining each part. The folder keeps its old name so the Studio and Rojo setup keeps working.
- `Milestones/`: one note per milestone (what was built, what to test, playtest results).
- Use Obsidian `[[wikilinks]]` and tags (`#roblox`, `#throw-seeds`, `#milestone`). Keep [[Throw Seeds for Plants]] (the home note) up to date.
- Never edit or delete anything inside `.obsidian/` (Obsidian's own settings).

## Throw Seeds for Plants: rules for Claude Code

- The full plan is in `Design/THROW_SEEDS_BUILD_BRIEF.md`. Read the parts that cover your task, not the whole thing every time.
- The game switched from Siege Engine to Throw Seeds for Plants. THROW_SEEDS_BUILD_BRIEF.md replaces SIEGE_ENGINE_BUILD_BRIEF.md, SIEGE_ENGINE_ADDENDUM_1.md and the Claude Docs design doc. Ignore those old files unless I point you to them.
- Don't restart from scratch. The brief lists what to keep and reskin from the Siege build and what to remove.
- `References/Images/STYLE_REFERENCE.webp` shows the look to match: Throw Food For Animals' voxel stud style.
- Build one milestone at a time. When a milestone is done, stop, list what to test, and wait for me to playtest. Don't start the next milestone until I say so.
- I don't code. Explain anything I need to do in Roblox Studio in plain steps, no jargon.
- Put every number (prices, distances, odds, income, timers, mutation multipliers) in one config module so I can tune the game without touching code.
- The server decides every result (rolls, mutations, money). The client only shows things.
- Phones first: big buttons, one thumb, no tap spamming, stays smooth on a mid-range phone.
- Bright, sunny and blocky everywhere. No dark areas, no neon glow UI.
- Never change a system from an earlier milestone unless the brief or I ask for it. If something in the brief doesn't work, tell me and suggest a fix instead of quietly changing it.
- Sound effects come last, after all milestones. Don't add sounds until I ask.
