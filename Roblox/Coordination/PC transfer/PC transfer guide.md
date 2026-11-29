---
tags: [roblox, throw-seeds, handoff]
---
# PC transfer guide

Selim confirmed S3 is done on 2026-11-15 and requested moving the Roblox work, notes, and assistant setup from laptop to PC. No USB drive is available. [[Current state]] · [[Throw Seeds for Plants]] · [[S3 Plants and rarity]]

## Move the package

1. Transfer `Roblox-PC-Transfer-2026-11-15.zip` from the laptop Desktop to the PC. Selim prefers GitHub: the existing `costhaven-byte/siege-engine-vault` repository was verified private. Selim authorized uploading the prepared archive as a release attachment on 2026-11-15. Sign in to GitHub on the PC, open that repository's **Releases**, and download the ZIP under **Assets**. A normal clone alone does not include this complete snapshot of local work. Release: https://github.com/costhaven-byte/siege-engine-vault/releases/tag/pc-transfer-s3-2026-11-15 . A private cloud drive is also an option.
2. On the PC, right-click the ZIP and choose **Extract All**. Open the extracted folder. The files must be extracted before restoring.
3. Install Roblox Studio, Obsidian, Git, Codex, and Claude Code if needed. Sign in with your usual accounts. Install Node.js too if you want to use the coordinator. The archive includes the laptop's Rojo and Lune programs and both Studio plugins.
4. Open PowerShell in the extracted folder (right-click the folder background and choose **Open in Terminal**). Paste this line and press Enter:

   `powershell -NoProfile -ExecutionPolicy Bypass -File ".\Restore on PC.ps1"`

5. The helper creates `Desktop/Roblox` and `Documents/Codex/Roblox-collaboration` under your PC user folder, repairs the partner folder links when Git is available, installs the copied tools and missing Studio plugins, and updates current routing paths. It stops if either destination already exists, so existing work is preserved. Close and reopen apps after restoring so they find the tools.
6. In Obsidian, choose **Open folder as vault**, then select the restored `Desktop/Roblox` folder.
7. Open that same folder in Codex. Tell it: **“Read Coordination/Shared rules.md, Coordination/Current state.md, and Coordination/PC transfer/PC transfer guide.md. Check this PC setup and the restored Git folders. S3 is done; do not start S4 yet.”**
8. Open `Projects/Siege Engine/SiegeEngine.rbxl` and press Play to check the transferred game. For live changes, use `Start Siege Engine.bat` after reopening apps, then connect Rojo in Studio as usual. Only one Rojo connection at a time.

Keep the laptop originals until the PC opens the vault, game, and partner folders successfully. This task does not publish anything, push to GitHub, or start S4.

## Included and remaining setup

- Complete vault, including uncommitted files, references, saved place, local Git history, and unchanged Obsidian settings copied as files.
- All five collaboration folders: Repository, Codex, Claude, Integration, Coordinator, including their Git history, unfinished local changes, jobs, and handoff records.
- Rojo and Lune executables, Rojo and SiegeTools Studio plugins, plus a per-file SHA256 manifest for the package contents.
- Project-level assistant instructions, routing, review settings, and coordinator records. Recorded defaults: Codex `gpt-6.1-sol` / medium; Claude `claude-opus-5-5` / medium. Ask the PC assistants to check these after signing in.
- Account passwords, login tokens, global assistant databases/chat history, and installed app binaries are not part of this project package. Sign in separately on the PC. Project progress is recorded in the vault so work can resume from these notes.

The coordinator helper disables workers in the restored copy. Old job logs and historical notes retain their original laptop paths; only current routing files are translated. Before enabling the coordinator, check the PC's app locations, active task state, and gates. No old queued task should be restarted automatically.

The ZIP and its checksum are outside the vault on the laptop Desktop to prevent the backup including itself. The preparation script and restore helper are saved alongside this note.
