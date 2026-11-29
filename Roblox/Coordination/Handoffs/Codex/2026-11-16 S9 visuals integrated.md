---
tags: [roblox, throw-seeds, handoff, milestone]
---
# S9 visuals integrated

Selim started S9 on 2026-11-16. His scope: no rebirth or Auto Throw; inventory equip; 8-Robux one-throw 100x Luck. Gameplay and visuals are integrated through Git into the usual game and SiegeEngine.rbxl. Codex `3820dbe`, integration/s3-review `b1e012a`; Claude S9 `2e6b21c`. See [[S9 inventory and Store presentation]] for source contracts, changed files, validation and limitations.

Built Equip/Unequip, throw-safe carried plants, swap feedback, Store with OWNED/Robux states and per-plant odds, lucky status, two-seed flight, extra-plant feedback, three actual Seed Pack previews and named/timed server boost/weather banners. Quest guidance now works while holding. Server purchase/roll/save behavior is unchanged. Six-row 36-slot layout checked inside the unchanged pen.

22 suites, Rojo build and map bake pass. Final normal-place verification: 44 matching sources and all 17,041 saved map parts preserved. Four viewport layouts plus carry/extra flight cleanup checked headlessly. Canonical gameplay/UI/compilation checks pass after integration. SHA256: 4592A5D0627AD8AACC3474A031E1503C8C306105FD268C04D210BCE274DE3B76. Backup/patch: Codex game build/s9-before-integration.

Studio screenshot capture failed twice with `window capture timed out: timed out waiting on channel`. Live look, physics, phone performance and real Robux purchases remain unverified. The older usual place is still open; close without saving over this update and reopen fresh. Purchases are free in Studio. Production IDs are still 0; real purchases require setup. No assistant contact, main merge, push, publication, S10 or sounds.

## Selim playtest
1. Close the older Studio copy without saving. Open the usual Projects/Siege Engine/SiegeEngine.rbxl fresh and press Play.
2. In My Plants, Equip a stored or garden plant, then Unequip it. Throw while holding one: the throw motion should be clear, the old plant returns to My Plants, the new one comes to your hands, and nothing is lost.
3. Open Store on the left. Check scrolling, prices and View odds in portrait/landscape. Buy 100x Luck Throw (free in Studio): see one ready throw, use it, and confirm the following throw is normal. Buy permanent passes and check OWNED.
4. With +1 Seed, throw and look for two seeds, one reveal and +1 plant in My Plants. Buy Seed Pack: check three actual plant previews, inventory gains and close controls.
5. Buy Server Luck and Summon Rain: check your name, countdown and Rain coming next when already raining. Extra Garden Slots should add six usable slots, up to 36; check the last row stays within the fence. Fill your garden and check Equip Best puts the best leftover into your hands.
6. Check phone text/buttons, swiping and smoothness. Do the paid items feel useful without feeling pushy?

Stop for Selim's playtest.
