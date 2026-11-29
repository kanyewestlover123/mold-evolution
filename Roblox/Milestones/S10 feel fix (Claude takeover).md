---
tags: [roblox, throw-seeds, milestone, playtest]
---
# S10 feel fix (Claude takeover)

2026-11-16. Selim asked Claude to take over the [[S10 rejection and feel correction]] after Codex ran out of usage. Every change below was checked live in Studio with screenshots, not guessed.

Code: branch `claude/s10-feel`, commit `0486616`, in the Claude collaboration folder. **Not merged, not pushed, not published.** Rojo serves this branch, so pressing Play in Studio runs it.

## What changed

| Your complaint | What it does now |
| --- | --- |
| Don't spawn in my own garden | You appear just inside your own garden gate (join and respawn), camera behind you. The sign says "<name>'s Garden". |
| Training upgrade broken | The **Upgrade** button on the trainer sign shows up again (it was never made for a fresh garden). |
| Too much text during the throw / "next zone in X studs" | Flight shows only a big luck number ("3.42X"), a small LUCK word and the zone name. No distance, no banners, no "next zone". |
| Luck rising is lackluster | Luck now keeps climbing through every zone (about 1X → 13X), the number warms from white to yellow, orange, pink and purple, pops at every whole X, and the screen edges glow when it gets high. |
| Reveal too fast and the same for every result | Name letters fill in one by one in random order, then a payoff (flash, burst, shake, NEW! sticker, $/s). Luckier results build up longer, fill slower, glow and shake harder and hold longer: an ordinary plant takes about 6 s in total, an "INSANE LUCK" one about 12.5 s (its name finishes at about 7 s instead of 3 s). |
| White UI / sketchy text boxes | Dark charcoal panels, magenta-to-purple headers, white outlined text, square menu tiles on the left (SEEDS, INDEX, PLANTS, STORE, SOUND). |
| Rarity shown to players | Removed everywhere: reveal, My Plants, Index, Store packs, server messages, tool names. Mutation names, luck labels and odds stay. |
| Gardens too close | Gardens are much wider apart (garden width 62 → 96, walkway 30 → 48). |
| One Sell shop | There is exactly one Sell shop, by the throw strip. It's now bigger and has a floating **$ SELL $** sign you can see from your garden. Using it opens My Plants, where you sell. |
| Hub overstimulating | Fewer flowers, hedges and monuments between the gardens, open grass like the reference, and slightly softer colours. Turn it back with `CalmHub = false` in Config. |

All new numbers are in Config: `Config.FlightHud`, `Config.Growth.Drama`, `Config.RevealArt.Payoff`, `Config.Map.CalmHub`, `Config.Map.SellSign...`, `Config.Lighting.Saturation`.

## Not done yet (still open from your list)

- Training animation and its throw still look the same (wind-up and follow-through not reworked).
- Plants don't yet have their own effects or movement (planned with Blender, see [[tools-figma-blender]]).
- UI icons are words on tiles, not drawn icons yet (planned in Figma).
- The garden seed stands are unchanged (one per garden).

## What to test

1. Press Play. You should appear inside **your own** garden, facing out of the gate.
2. Walk to the trainer sign. The Upgrade button should show its price. Get $50 and buy it; the trainer should change.
3. Throw a seed. You should see only the luck number, LUCK and the zone. Does the rising number feel exciting? Does the edge glow show up on long throws?
4. Watch a normal reveal: letters fill in, then a pop with $/s and NEW!. Tap to continue after it finishes.
5. Throw a lot or use a 100x Luck throw. The lucky reveal should feel clearly bigger and slower than a normal one.
6. Open SEEDS, PLANTS, INDEX and STORE. All should be dark with magenta headers and easy-to-read text.
7. Check that no plant rarity word (Common, Rare, Legendary…) appears anywhere.
8. Look around the hub. Are the gardens far enough apart? Is the hub calm enough? Can you spot the **$ SELL $** sign and sell a plant there?
9. On your phone (or a phone size in Studio), check the left tiles and money don't overlap.

## Checks

All offline tests pass: check, s2, s3 rolls, s4 garden, s5 shop and UI, s6 visual, s7, s8 and S8 visual, s9 and S9 visuals, s10, hand delivery. Tests that relied on the old fixed reveal timing were updated. `s7_visual_test` and `s10_visual_test` were already failing before these changes (unchanged).
