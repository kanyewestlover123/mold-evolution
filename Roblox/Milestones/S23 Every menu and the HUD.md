# S23 Every menu and the HUD (Claude), 2026-11-17

#roblox #throw-seeds #milestone

**Passed by Selim on 2026-11-17.** The questions at the end are still open.

Plan: [[S17-S24 Twenty zones and 1000x cooler plan]] (S23: matrix rows 9, 10, 11, 12 and 17). This also covers the walk-speed change Selim asked for when passing [[S22 Hub, training and garden]], and the three changes Selim asked for while S23 was being checked.

The code is in the worktree `Codex/Roblox-collaboration/Claude`, on branch `claude/s17-twenty-zones`. **Nothing is committed, pushed, merged or published.** A copy of the S22-passed code is in `build/s22-passed-backup/`. Code notes: [[S23 menus and HUD code]].

## Your changes

| You asked for | What changed |
|---|---|
| Walk faster (the walk to a far garden is annoying) | Walk speed 16 → **22** (`Config.Player.WalkSpeed`). |
| No "next zone in X studs" (you never asked for it) | Removed. The HUD now shows only **"🌻 Zone 1/20"** above Throw Power. |
| The Welcome back card looked AI-made and didn't match our UI | Rebuilt on the **same panel as the Seed Shop and Index**: green stud header, red X, dark body, the green cash-stack icon from the HUD, and a big green stud **COLLECT** button. The amount counts up from $0. COLLECT sends the usual cash bits flying into your money counter. The full-screen coin rain and the blue tint are gone. |
| Fix the two older layout problems the check found | **Fixed.** On small phones, money and Throw Power are now 8 px apart (`Config.HotbarArt.StatsRowGap` 12 → 16). In training, the labels above STOP are stacked so they never cover each other: the 2× XP timer just above STOP, "Jump to exit" above it, and the THROW POWER count on top (`Config.TrainingBar.BoostAbove / ExitHintAbove / PowerAbove`). Before, "Jump to exit" covered the 2× XP timer. |
| A training level bar like TFFA's | A wide bar under STOP: dark green track with a black outline, **blue fill**, **"Level 2"** on the left and **"6/18"** on the right. The fill slides on every rep. It stays on screen on a 375 px phone. (The text-only pass on 2026-11-16 had hidden the old bar; this brings a real one back because you asked.) |

## What was built (matrix)

| Row | Built |
|---|---|
| 9 Money | ✅ Money rolls smoothly to every new value. Spending floats a red "-$500" and wobbles the counter. Income counts up and pops when it rises. Welcome back counts up (see above). |
| 10 Seed Shop | ✅ All 15 seeds have their own model (10 new looks: Ember, Frostbite, Harvest, Pearl, Candy, Geode, Thunder, Moon, Dream, Genesis), their own idle motion (float, hop, spin, wobble, flip) and a trail preview of dots. The next seed to buy glows gold, hops and has a **NEXT!** tag; the shop opens scrolled to it. Each card has an **ODDS** button: odds for all 20 zones, plants shown as ??? until you find them, only "1 in X" (normal throw at the zone start / Perfect at its end). No rarity names. |
| 11 Index | ✅ 20 zone tabs ("0/7", "✓" when complete, "?" when not found yet). A banner per zone with its progress bar and "Find all 7: +5% income". Found plants spin; unfound plants are black silhouettes. Completing a zone slams a **COMPLETE!** stamp. |
| 12 HUD | ✅ Zone count strip. Toasts stamp in with a shine and an icon: **NEW ZONE DISCOVERED!**, **NEW SEED!**, **ZONE COMPLETE!**, **QUEST COMPLETE!**, NEW TRAINER!. The quest pill's bar slides, and a finished quest fills gold, pops a ✓, bursts, then shows the toast. |
| 17 Quests | ✅ The quest chain now runs to zone 20 (about 41 new steps after the old 26): discover zones 7–20, complete a zone, Perfect throws in a row, find 45 and 55 plants, more seeds and trainers. The last step is "discover zone 20". Players already past step 26 are moved onto the new steps without repeating ones they've done. |

Not done: the plan said the seed stands at the throw spot should extend to 15. You had the hub seed stands removed earlier, so I left them out.

## What to test (Studio Play)

1. **Walk:** walk from the hub to your garden. Does it feel quicker but not silly?
2. **HUD:** bottom left shows "🌻 Zone 1/20". Buy something and watch a red "-$" float off the money. Watch income count up when it rises.
3. **Seed Shop:** open Seeds. It should open at the next seed, with a gold glow, a hop and NEXT!. Scroll to the end and look at the new seeds. Tap **ODDS** on any seed, tap a few zone chips, then BACK.
4. **Index:** open Index. Tap through the 20 zone tabs. Found plants spin.
5. **Quests:** throw your first seed. The quest pill fills gold, shows ✓, then the QUEST COMPLETE! toast.
6. **Welcome back:** you'll only see it on the real game after being away (saving is off in Studio). Look at it there and tap COLLECT.
7. **Training:** stand on the trainer. The new bar is under STOP. Watch it fill and reset on level up. Tap a 2× bubble: "2x XP 30s" shows just above STOP, with "Jump to exit" above it, not on top of it.
8. **Phone:** try the Seed Shop, ODDS, Index and training with Studio's phone view (about 375 px wide). Is everything easy with one thumb?

Playtest questions from the plan: **Is there always something to chase? Is every menu easy with one thumb?**

## Checks done

- check.luau, `rojo build` and **all 33 test suites** pass, including the new `tools/s23_test.luau`.
- Seen live in Studio Play: zone strip, the Seed Shop with NEXT!, the new seed models, the ODDS browser, the Index, a QUEST COMPLETE! toast, the new Welcome back card and COLLECT coins, and the new training bar. No script errors (only the old sound-ID warnings). Screenshots are in `References/Images/S23/`.
- **roblox-ui layout check** (`verify_ui.py`, after you asked whether the Roblox skills were used): the Welcome back card, the training bar and the zone strip were written up as specs at the smallest phone size (640×360, `tools/ui_check/`) and checked for text that gets too small, buttons too small to tap, things touching or spilling out, and the phone thumb zones. It found 3 problems in the new S23 parts, now fixed: the zone text was 9pt on small phones (now taller, 11pt+), the long "away" line shrank to under half size (now "(max)" instead of "(the most it saves)"), and COLLECT sat 6px under the amount (now 12px+). After the fixes: 0 failures. It also found two older problems (money and Throw Power 6 px apart on small phones; "Jump to exit" on top of the 2× XP timer). You said fix both: done, and the checker flags the old training layout (24 px overlap) and passes the new one. The checker's own self-test passes (each check goes red when broken on purpose). Font widths are approximate (the checker has no Gotham Black), so Studio stays the final word; both fixes were looked at live.
- Not seen live: a real ZONE COMPLETE! stamp (it needs a whole zone found) and the phone view; those were checked in the tests only.

## Changes to earlier systems

- **Quests:** the list is longer (new steps after step 26), with a safe move-over for players past the old end. Tests for quest kinds were updated.
- **Index:** shows one zone at a time with tabs, instead of all zones in one long list. Its old test was updated.
- **Toasts:** "NEW ZONE REACHED!" is now "NEW ZONE DISCOVERED!"; all toasts got the stamp-in. Old tests updated.
- **Training bar:** visible again at your request (it was text-only since 2026-11-16).
- **Shop camera:** a little higher, so the new seeds' details show.
- **HUD row on small phones** (gap 12 → 16) and **training labels above STOP** (restacked), both at your request after the layout check.

## Questions for you


1. **Some old "find plants" quests stall.** In a simulation, "Find 8 plants" takes about 22 min, "Find 15" about 43 min, "Find 25" about 2 h and "Find 35" about 3.5 h, while you reach zone 6 at about 30 min. Want me to lower them to 6, 10, 15 and 20?
2. **Completing zones 1–16 almost never happens.** Even your weakest throws land past the early zones, so you can't go back and find the rest of their plants. Only zones 12–19 got completed in the simulation. Ideas: a "pick your zone" option so you can aim a throw at any zone you've already found, or make weak throws land shorter. Want one of these?
3. **Seed stands at the throw spot:** keep them removed?
