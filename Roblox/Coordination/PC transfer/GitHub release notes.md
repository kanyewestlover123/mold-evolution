# S3 complete — laptop-to-PC transfer

Complete local project snapshot, including the Obsidian vault, saved Roblox place, partner folders with Git history and local changes, coordinator records, Rojo/Lune, Studio plugins, and restore helper.

On the PC:
1. Download **Roblox-PC-Transfer-2026-11-15.zip** from Assets below (not GitHub's automatically generated Source code downloads).
2. Right-click the ZIP and select **Extract All**.
3. Read **READ ME FIRST.md** in the extracted folder. Install Git before running the restore helper.
4. Open Terminal in that folder and run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\Restore on PC.ps1"
```

The helper restores into your Windows user folder and stops if either project destination already exists. It leaves coordinator workers disabled.

Account sign-ins and installed apps must be set up separately. Keep the laptop originals until the game and partner folders are verified on the PC. S3 is complete; S4 has not started.

This release tag points at the existing main commit. The complete transfer is the ZIP asset, not the tag's source tree. No branches were merged or main updated. Restore was tested locally; package contents were checked against per-file SHA256 hashes. The adjacent checksum file verifies the ZIP.