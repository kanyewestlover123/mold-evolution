---
tags: [roblox, collaboration, phone]
---
# Phone workflow

## Current PC setup — 15 November 2026

Selim requested remote control for this folder. The active desktop chat already uses `C:/Users/Selim/Desktop/Roblox`. Remote access pairs a device with the PC; continue this chat after pairing to use this folder.

1. On the PC, open the ChatGPT/Codex desktop app's **Settings > Connections > Control this PC** and choose **Set up** or **Add**.
2. Complete the remote-access verification and scan the QR code with your phone.
3. Finish pairing using the same ChatGPT account and workspace on both devices.
4. On the phone, open **Codex** (or **Remote**), choose this PC, then continue this chat in the Roblox project.
5. Keep the PC awake, online, and the desktop app running.

First check from the phone: “Read Coordination/Shared rules.md and Coordination/Current state.md in C:/Users/Selim/Desktop/Roblox and tell me the current milestone. Do not edit anything.” The expected current milestone is S3 complete; S4 is not authorized.

Selim confirmed the phone is paired on 15 November 2026, but cannot find the folder on the phone. The app's project list confirms **Roblox**, path `C:/Users/Selim/Desktop/Roblox`, and this chat is listed as **Set up remote control** within that project. On the phone, choose the paired PC under Codex/Remote, then look for project **Roblox** or existing chat **Set up remote control**. Do not choose Cloud or the separate **Roblox-PC-Transfer-2026-11-15** project. Folder access from the phone still needs verification.

No remote daemon was started and no game files, coordinator workers, or Obsidian settings were changed. Desktop-app setup is the documented mobile route; CLI remote-control commands are not a substitute for the app's mobile setup.

Official reference, checked 15 November 2026: [Remote connections](https://learn.chatgpt.com/docs/remote-connections).

Related: [[Current state]], [[Shared rules]], [[Throw Seeds for Plants]]. #roblox #throw-seeds

## Historical laptop record — 14 November 2026

The paths, Git state, and pending-work details below describe the previous laptop. Use [[Current state]] for current PC paths, milestone status, ownership, and playtest rules.

Phone control for Throw Seeds for Plants
Verified on 14 November 2026 (Africa/Cairo)

What is already connected
- Shared Obsidian vault: C:\Users\OPT\Desktop\Roblox
- Codex game workspace: C:\Users\OPT\Documents\Codex\Roblox-collaboration\Codex (codex/visuals)
- Claude game workspace: C:\Users\OPT\Documents\Codex\Roblox-collaboration\Claude (claude/s2)
- Both workspaces are linked Git worktrees of Roblox-collaboration\Repository. The original Desktop vault is a separate checkout.
- GitHub: https://github.com/costhaven-byte/siege-engine-vault (verified private; account authentication works).
- GitHub main is 8bcef00. The recovery branch backup/laptop-s2-in-progress-2026-11-14 contains 197e0cf. Local agent setup is 2e972f5.
- Codex is clean. Claude has seven modified source files. The Desktop vault has extensive tracked and untracked changes. These are preserved.
- The clean Codex workspace is an earlier baseline, not proof that it contains Claude's latest work.

Connect your phone (requires you at the computer and phone)
1. In the desktop app, open Settings > Connections > Control this Mac or PC > Set up or Add.
2. Scan its QR code using your phone and finish pairing with the same account and workspace.
3. In the ChatGPT phone app, open Codex (or Remote if that is the label shown), select this computer and continue this work chat.
4. Keep the computer awake, online and the desktop app running. Availability depends on the installed app and account rollout; pairing has not been verified here.
5. Use your phone keyboard's microphone to dictate into that connected chat, then send. This does not require continuous Voice mode or an API key. A separate ordinary voice conversation is not established as a connection to this local workspace.
Official setup: https://learn.chatgpt.com/docs/remote-connections

First phone check
Say or dictate: "Read Coordination/Shared rules.md and Coordination/Current state.md in C:\Users\OPT\Desktop\Roblox. Report the Codex and Claude branches and local changes without editing anything."
A successful reply should identify codex/visuals and claude/s2 and report the live state. That is the end-to-end phone verification still needed.

How real edits will work
Give a bounded request in the connected chat, for example: "Review the current mobile garden buttons and propose a larger layout. Preserve Claude's unfinished S2 work."
The connected session reads the shared vault and edits the assigned game workspace. The existing coordinator can relay authorized scoped implementation/review tasks; it does not listen to unrelated chats. This setup task did not start any worker or game feature.

Safe shared Git workflow
- Keep the original vault open in Obsidian. Do not turn copied workspaces into competing live vaults.
- Read Shared rules, Current state, the live build brief and relevant handoffs before each task.
- Inspect status and differences first. Never reset, clean, stash, switch branches or copy over another agent's pending work to make a folder look clean.
- Claude retains unfinished S2 ownership. Review its saved edits and handoff against 197e0cf before integrating or opening the coordinator handoff gate. A file appearing is not authorization.
- Use separate branches/workspaces for independent authorized changes. Commit only reviewed named files; do not use a blanket add-all across the vault.
- Fetch before integration. Integrate reviewed commits on a separate integration branch/worktree. Resolve differences by reviewing source, never by copying entire folders.
- Only one Rojo server may feed a given Studio place. Use separate test saves; .rbxl files cannot be safely assumed to merge.
- User playtests meaningful feature checkpoints and accepts milestones. No main merge, push, pull request or Roblox publication is automatic.
- The older Collaborating.md recommends one-minute Obsidian auto-sync. That advice is superseded for this multi-agent workflow: do not enable it in code workspaces. No community plugin list or plugin directory was found during inspection; no Obsidian settings were edited.

Git safeguards installed locally
Applied to the Desktop vault repository and the shared agent repository (and therefore its Claude/Codex worktrees):
pull.ff=only
push.default=simple
rebase.autoStash=false
merge.autoStash=false
These stop pulls from creating divergence merges and prevent automatic stashing during merge/rebase. They do not lock files, enforce ownership, prevent explicit destructive commands or block all pushes. Inspect and preserve dirty work before any integration. Previous values are retained in this setup chat's local work folder for reversal.

Pending
Phone pairing and the read-only phone check remain unverified. No game source, .rbxl files, .obsidian settings, existing worker state or published branches were changed by this setup. Newer Claude edits remain local; cloud-only work would not see them until a reviewed snapshot is explicitly published.

Related: [[Shared rules]], [[Current state]], [[Throw Seeds for Plants]].


Verification note
Before/after file checks found no changes to existing game files in the original Desktop vault or Codex workspace. Claude's CritterUi.client.lua changed during inspection; this setup did not write it. Treat that workspace as active and inspect again before any handoff or integration. Seven Claude source files remain modified. No phone pairing or end-to-end remote edit has been tested.
