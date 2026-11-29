---
tags: [roblox, throw-seeds, handoff, milestone]
---
# S7 visuals integrated for playtest

Selim started S7 on 2026-11-15. Claude gameplay f3fd68c and Codex visuals 525b6fe are combined through Git into integration/s3-review f7e5d35, canonical source and the usual SiegeEngine.rbxl. S6 passed per Claude's handoff and the current home/milestone record. See [[S7 weather presentation]] for source map, contracts and detailed checks.

Built server-timed weather banners, sunny event sky/clouds/rain/meteor scenes, final-beat TFFA luck labels and huge result odds, both mutation names, shared Wet/Shocked/Starry effects across reveal/carry/garden, and correct weather sell prices. Numbers stay in Config; server rolls/timing/grace, save IDs and existing gameplay stay intact. No gameplay blocker to relay.

17 relevant suites, Rojo build and map bake pass. Model combinations: 1,764, max 48 parts. Weather late-join/transition/expiry/cleanup and card construction across four viewports/all luck tiers pass. Actual inventory names and server price checked. Final place: 36 matching sources; all 17,041 existing map parts preserved. SHA256: C223CC68DC62636BAA78670946810D1E4505205C2CF67081E38CD378E5EC0AC9. Backup/patch: Codex game build/s7-before-integration.

Studio window capture failed twice: `window capture timed out: timed out waiting on channel`. Live visuals, physics and phone smoothness remain unverified. Studio has the older normal place open. No assistant contacted; no main merge, push, Roblox publication, S8 or sounds.

## Selim playtest
1. Close the older open Studio place without saving it over the update. Open the usual Projects/Siege Engine/SiegeEngine.rbxl fresh and press Play.
2. Wait about 20 seconds. Check the weather banner/countdown and sky/effects. Studio events last 60 seconds and return after 60–90 seconds. Test Rain, Thunderstorm and Meteor Shower over several events; the scene should stay readable and clear properly afterward.
3. Throw during weather. About 1 in 4 results get that event's mutation. Check luck text appears at the reveal beat above the large odds, and both mutations show when stacked. Check Wet/Shocked/Starry looks in the reveal, hands and garden.
4. Open My Plants: check both mutation names, income and sell price. A Big + Shocked plant earns x30 compared with the same plain plant. Use two-tap sell only on a plant you want to sell.
5. Check phone portrait/landscape readability and smoothness, normal throwing/training/jump exit, garden placement and shop. Rejoin during an event if possible: banner and remaining time should already be correct.

Stop here for Selim's playtest. Does the weather event make you want to throw immediately?
