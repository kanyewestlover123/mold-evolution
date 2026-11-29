---
tags: [roblox, throw-seeds, milestone]
---
# S9 hotbar presentation correction

Selim explicitly started [[2026-11-16 S9 hotbar and extra plant fix visual handoff]] on 2026-11-16. Part of [[S9 Inventory and monetization]]. S9 remains open for his retest.

## Built and integrated
- Claude's server-owned plant Tools are integrated unchanged from `6be2a85` (Codex cherry-pick `4288e05`). Native Roblox named hotbar slots remain, including the Backpack overflow UI; no invented icons or uploaded assets.
- `Hud.client.lua` shows a read-only **Equipped: plant name** label only when the character's plant Tool matches a replicated Held record. It stays visible while aiming, when the carry model must remain hidden to protect the throw animation. It clears during menus, training, reveal/flight, unequip and respawn. The client never creates, moves, renames or destroys Tools.
- Cash/income/power are grouped in Stats. Small viewports place a scaled group on the right above the phone control area. Large desktop viewports keep it left above the hotbar. The status label narrows and lifts in landscape to clear throw/place prompts. `Config.HotbarArt` holds the new layout tuning.
- `LaunchClient.client.lua` lifts its skip hint above the hotbar. `StoreUi.client.lua` names the extra plant and says it was added to the hotbar / Backpack; full-inventory sale wording remains. No extra growth reveal, new gameplay result, or sounds.
- `s5_ui_test.luau` follows the grouped HUD; `s9_hotbar_ui_test.luau` checks confirmed selection, pad visibility, busy/unequip/respawn cleanup and four viewport rectangles (320x568, 390x844, 844x390, 1440x900).

## Checks and limits
Passed: check/compilation, S2, S4 garden, S5 shop and UI, S8 gameplay, S9 gameplay/visual/motion/hotbar UI, hand delivery, launch cleanup, training view, interaction pose and throw animation. Rojo build and map bake pass. Canonical S9 gameplay/hotbar UI/compile checks pass after integration. The final usual place has 44 matching sources and all 17,041 pre-existing map parts preserved by name, transform, size and color.

These are headless checks. Native Roblox hotbar events, default Animate behavior with handle-less Tools, actual phone safe areas, appearance and performance still require Selim's Studio/phone retest. No live Studio test or screenshot was taken in this pass. The extra-plant failure's live cause remains unconfirmed; Claude's offline path awards two plants, and Studio's `[Inventory]` log is available to diagnose the retest.

Visual commit `eb6d7a5`, Codex branch `codex/visuals`; integration branch `integration/s3-review` at `d5164d6`. Eight game paths were checked against `3820dbe` and applied to canonical source through a Git patch. Backup/patch/original place: Codex game `build/s9-hotbar-before-integration`; repeatable integration helper `build/integrate_s9_fix.py`. Final place SHA256: `D21FE9298D8648FBBC052FC0726BC594A0446658DF09DD2862954BDDA79BC3A5`.

See [[2026-11-16 S9 hotbar fix integrated]] for the retest. No assistant contact, main merge, push, publication, S10 or sounds.
