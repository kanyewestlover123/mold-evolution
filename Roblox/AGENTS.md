## Manual workflow — effective 2026-11-15

Selim starts each assistant himself. Claude handles gameplay and server logic;
Codex handles visuals, models, map, UI, animations, effects and camera presentation.
Claude finishes the requested gameplay work, checks it, and saves a visual handoff
Markdown file in the canonical vault's Coordination/Handoffs/Claude folder.
Codex reads and builds that handoff only when Selim explicitly says to start.
A handoff file appearing is not authorization to start work.

Do not contact, launch, dispatch tasks to, or request reviews from the other
assistant. No automatic partner reviews, polling, coordinator runs or automatic
next stages. If an interface or gameplay change is needed, write the exact issue
in your handoff and tell Selim so he can carry it to the other assistant.
This replaces earlier partner-routing and review requirements. Keep existing
workspace ownership, Git safety, self-checks and user playtest requirements.

# Start here

Read Coordination/Shared rules.md and Coordination/Current state.md first. You and
Claude work through manual handoffs: you build visuals, UI and animations; Claude builds gameplay and server logic.
Edit game code only in your folder listed in Current state.

# Codex instructions for this vault

This folder is an Obsidian vault for **Throw Seeds for Plants** (it started as **Siege Engine**), a Roblox simulator. Everything Codex builds goes here.

## Saving to the vault (every time, without being asked)

- Every design doc, note, plan, script and reference the user shares or Codex makes gets saved in this vault.
- `Design/`: design docs. `References/Images/` and `References/Videos/`: reference media, each listed in [[References/References]].
- `Projects/Siege Engine/`: game code (Luau scripts, config), with a Markdown note explaining each part. The folder keeps its old name so the Studio and Rojo setup keeps working.
- `Milestones/`: one note per milestone (what was built, what to test, playtest results).
- Use Obsidian `[[wikilinks]]` and tags (`#roblox`, `#throw-seeds`, `#milestone`). Keep [[Throw Seeds for Plants]] (the home note) up to date.
- Never edit or delete anything inside `.obsidian/` (Obsidian's own settings).

## Throw Seeds for Plants: rules for Codex

- The full plan is in `Design/THROW_SEEDS_BUILD_BRIEF.md`. Read the parts that cover your task, not the whole thing every time.
- The game switched from Siege Engine to Throw Seeds for Plants. THROW_SEEDS_BUILD_BRIEF.md replaces SIEGE_ENGINE_BUILD_BRIEF.md, SIEGE_ENGINE_ADDENDUM_1.md and the Codex Docs design doc. Ignore those old files unless I point you to them.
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
