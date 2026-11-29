---
tags: [roblox, siege-engine]
---
# Collaborating on Siege Engine

This vault lives in a private GitHub repo: https://github.com/costhaven-byte/siege-engine-vault
Back to [[Siege Engine]].

## Friend setup (one time, about 10 minutes)

1. **Accept the invite.** Sign in to GitHub and open https://github.com/costhaven-byte/siege-engine-vault/invitations, then click **Accept invitation**.
2. **Install Git.** Download it from https://git-scm.com/download/win and click Next through the installer (the default options are fine).
3. **Download the vault.** Open **GitHub Desktop** (https://desktop.github.com), sign in, choose **File → Clone repository**, pick `siege-engine-vault`, choose a folder (for example your Desktop), and click **Clone**.
4. **Open it in Obsidian.** In Obsidian, choose **Open folder as vault** and select the `siege-engine-vault` folder you just cloned.
5. **Turn on auto-sync.** See below.

## Auto-sync (both of you)

In Obsidian: **Settings → Community plugins → Browse**, search **Git** (by Vinzent), **Install** and **Enable**. Then open its **Options** and set:

- Auto commit-and-sync interval: `1` minute
- Auto commit-and-sync after stopping file edits: **on**
- Pull on startup: **on**
- Auto pull interval: `1` minute

Changes from either of you show up for the other within about a minute while Obsidian is open.

## House rules

- Try not to edit the **same note at the same time**. If you both do, Git may ask you to pick which version to keep.
- Videos in `References/Videos/` are **not** synced (GitHub caps files at 100 MB). Share those over Google Drive.
- Building in Roblox Studio happens in **Team Create** (File → Game Settings → Permissions → add your friend's Roblox name with Edit access). Scripts written by Claude live in `Projects/Siege Engine/` and sync through this repo.
