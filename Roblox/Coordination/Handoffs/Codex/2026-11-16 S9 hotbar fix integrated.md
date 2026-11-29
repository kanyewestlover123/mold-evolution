---
tags: [roblox, throw-seeds, handoff, milestone]
---
# S9 hotbar fix integrated

Selim said Claude handed over a new handoff and to start. Implemented [[2026-11-16 S9 hotbar and extra plant fix visual handoff]] and integrated into normal source and SiegeEngine.rbxl. See [[S9 hotbar presentation correction]] for changed files and checks.

Native named hotbar Tools from Claude are preserved. Added server-confirmed Equipped label that remains visible on the throw pad, reserved native hotbar/phone control space, landscape prompt clearance and clearer extra-plant destination feedback. No server code changed beyond integrating Claude's fix. Single Held record, hand delivery and throw-safe carry behavior preserved. Icons intentionally remain Roblox's plant-name text.

Relevant gameplay, UI, motion, cleanup and compilation checks pass; Rojo build/map bake pass. Final saved place: 44 matching sources, all 17,041 existing map parts preserved. Headless tests use stand-in signals, so real hotbar event firing, default Animate and phone controls need Selim's retest. No live test/capture claimed. No gameplay blocker identified offline; live extra-plant diagnosis remains pending.

Codex `eb6d7a5`; integration `d5164d6`; Claude `6be2a85` integrated as `4288e05`. Eight verified Git paths. Backup/patch: Codex game `build/s9-hotbar-before-integration`. SHA256 `D21FE9298D8648FBBC052FC0726BC594A0446658DF09DD2862954BDDA79BC3A5`.

## Selim's retest
1. Close any older open copy without saving it over this update. Open the usual `Projects/Siege Engine/SiegeEngine.rbxl` fresh and press Play.
2. Tap a named plant in the bottom hotbar. Check its hands model away from the throw pad; tap again to put it away. Switch plants and try My Plants Equip/Unequip too. If slots fill, open Roblox's Backpack for the remaining plants.
3. Stand on the throw pad and equip a plant. The Equipped label should identify it even while the hands model is hidden for throwing. Throw, skip the reveal, and check the new plant is selected and the previous plant stays available.
4. Buy +1 Seed in Store (free Studio test), then throw. Expect two seeds, one growth reveal, two new plants in My Plants and hotbar / Backpack, and the extra-plant notice. The ordinary reward becomes selected after the reveal.
5. Check phone portrait/landscape: hotbar taps, movement/jump, cash/power, Equipped label and throw/place prompts should stay usable. Reset your character and check the Tools rebuild.
6. If an award or equip still fails, open Studio's Output window and send the `[Inventory]` lines for the throw/equip. With +1 Seed expect `throw landed: +1 extra plant(s)` and two `grew` lines.

S9 remains open until Selim passes this retest. No assistant contact, main merge, push, Roblox publication, S10 or sounds.
