---
tags: [roblox, throw-seeds, handoff]
---
# PC transfer prepared

Selim confirmed S3 complete, then requested moving the Roblox project, notes, and assistant setup to his PC. No USB drive is available; Selim asked about using GitHub. [[PC transfer guide]] · [[Current state]]

Prepared a complete Desktop transfer ZIP: vault and all five collaboration folders with Git history and local changes, Rojo/Lune executables, both Studio plugins, restore helper, and file checksums. Global credentials, assistant databases/chat history, and installed apps are outside this project package. Laptop originals and Obsidian settings were not edited by migration tooling. No game code changed.

Validated restoration into a separate temporary user folder, including translated routing paths, repaired partner Git links, all five collaboration repositories' Git connectivity, and exact saved-place SHA256 equality. This is a local restore check, not a PC or Studio playtest. Original partner Git links remain pointed at the laptop folders.

GitHub CLI is signed in as costhaven-byte. Existing `costhaven-byte/siege-engine-vault` is private. Proposed upload: complete transfer ZIP plus its checksum attached to a private GitHub release, without changing main or merging partner branches. Selim explicitly authorized uploading the archive to the private repository on 2026-11-15. Upload is being performed in this task. No main merge, Roblox publication, next milestone, or coordinator worker is authorized.

On the PC, restore into fresh destinations, install/sign in to the apps, inspect coordinator executable paths and old state, and verify the usual game opens. Restored coordinator workers are disabled. Keep laptop originals until PC verification succeeds.
