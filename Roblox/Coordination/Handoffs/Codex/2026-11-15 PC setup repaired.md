---
tags: [roblox, throw-seeds, collaboration, handoff]
---
# PC setup repaired

The restored PC files passed verification and the local setup issues are repaired. S3 is complete. S4 and sounds are not authorized. See [[Current state]] and [[PC transfer guide]].

## Changes

- Put Documents/Codex/Roblox-collaboration/TransferTools first on the Windows user PATH. Bundled Rojo 7.7.1 and Lune 0.10.5 run successfully.
- Changed only the normal game's Start Siege Engine.bat setup launcher to use bundled Rojo directly, avoiding the failing Rokit shim. No gameplay scripts or saved place changed.
- Filled coordinator Git, Node, Claude and Codex executable paths. Kept workersEnabled false, closed the handoff gate, and added STOP. Updated the S3 checkpoint to complete with the PC place path. Old task records and queues remain preserved and must not be dispatched automatically.
- Added Codex CLI defaults gpt-6.1-sol / medium while preserving other config. Kept Claude's current opus[1m] model choice and auto-compaction setting; added medium effort under modelSettings for claude-opus-5-5. Coordinator Claude settings already pin claude-opus-5-5 / medium.
- Moved the extra RojoManagedPlugin.rbxm out of the Studio Plugins folder into the setup backup. The verified copied Rojo.rbxm and SiegeTools.rbxm remain installed.
- Confirmed Obsidian is now opening C:/Users/Selim/Desktop/Roblox. No Obsidian settings were edited by this repair.

## Verification

The earlier verification checked all 1,384 package checksums and all 1,378 restored manifest files; only expected routing and repaired Git pointers differed. Partner branches match e6bcab1, 86363db and 94cf7e4. Rojo generated the normal project's source map successfully. All four configured coordinator executables exist. Coordinator status reports stopped, no process running, workers disabled, and gate closed. Its computed gate reason still uses legacy S2 wording in coordinator source; the handoff and status records state the current S3 hold. Historical queue statuses are not new work.

Codex TOML parsed successfully and Claude settings JSON parsed with the intended values. Installed Studio plugins match the package. The normal SiegeEngine.rbxl still has SHA256 991307822FF7311A9D75AEC88CFBD796FCA7B92D13DC713955328CE618FE02BB. No worker, paid model request, Git push, merge or publication was started. Studio runtime and live Rojo connection still need the user check below.

## What Selim needs to do

1. Close and reopen Codex and terminals so they can pick up the tool PATH. If an old terminal still finds Rokit Rojo, restart the PC. The repaired launcher already uses the correct executable directly.
2. Open C:/Users/Selim/Desktop/Roblox as the folder in Codex. This chat is attached to the extracted Downloads package.
3. Double-click Coordination/PC transfer/Sign in Claude Code.bat and complete the sign-in yourself. This signs in the command-line tool used by the coordinator; signing in to the separate Claude desktop app alone did not sign in this tool.
4. Open Projects/Siege Engine/SiegeEngine.rbxl in Roblox Studio and press Play. Confirm the transferred S3 game loads and a revealed plant goes into your hands. This is a PC check of completed S3, not authorization for S4.
5. For live sync later, double-click Start Siege Engine.bat, then connect one Rojo plugin connection in Studio. Keep coordinator workers on hold until further authorization.

## Backup

Original settings, launcher, coordinator records, old user PATH, and the extra plugin are preserved under C:/Users/Selim/Documents/Codex/Roblox-collaboration/PC-setup-backup-20261115-142146. The source-map check output is there too. The extracted transfer package was left intact except for a root-level backup-location text file outside its manifest.

Model setting references: [Codex configuration](https://learn.chatgpt.com/docs/config-file/config-basic) and [Claude effort settings](https://code.claude.com/docs/en/model-config#adjust-effort-level).
