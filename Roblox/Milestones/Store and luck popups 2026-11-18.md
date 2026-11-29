---
tags: [roblox, throw-seeds, milestone]
---
# Store and luck popups (2026-11-18)

Selim asked: make the Store exactly like TFFA's (no stud style on it), and sell luck in popups like TFFA: **500x LUCK for 28 Robux** when you go to throw, and **3 throws of 100x LUCK for 38 Robux** when you leave the throw area.

## Selim's choices (asked before building)
- **Colours:** TFFA's look, but no purple. TFFA's purple cards are pink or orange.
- **Old 8 Robux 100x Luck Throw:** keep it in the Store too.
- **How often:** every time, except when a lucky throw is already ready.
- **Skills:** roblox-ui, roblox-code and roblox-vfx (sparkles on the lucky cards).

## What TFFA's shop looks like (studied frame by frame)
From the 2026-11-13 TFFA video, 2:05 to 2:20. Frames saved in `References/Images/Store 2026-11-18/`.
- A dark charcoal window with a thick dark frame and an orange-yellow title bar ("Shop" in white), a red X.
- Sections with a dark pill title and thin lines either side: Featured, Packs, Gamepasses, Free Item.
- Bright gradient cards with diagonal light stripes, white outlined text, a dark "ODDS" pill.
- Green buttons with the Robux icon and the price.
- None of the reference videos shows TFFA's luck popup itself. The small card copies TFFA's "NEW EQUIPMENT!" / "NEW FOOD UNLOCKED!" cards from the same video (1:31 to 1:41): `TFFA small offer card.png`. Its spot (top right while aiming) follows Selim's description.

## What was built
- **Store** rebuilt in the TFFA look (`StoreUi.client.lua`, new `ShopLook.lua`). No studs anywhere in it.
  - **Featured: LUCKY THROWS.** Pink-to-orange card with the Genesis seed, sparkles, "Ready" count, an ODDS pill and three buy buttons: 500x for 28, 100x x3 for 38, 100x for 8.
  - **Boosts:** Server Luck, Summon Rain, Seed Pack (with ODDS), tall cards in 3 columns (2 on phones).
  - **Gamepasses:** 2x Money, 2x Training, +1 Seed, Extra Slots, each with a round icon and an x2/+1/+6 chip (2 columns, 1 on phones).
  - The odds page has a button to switch between the three lucky offers.
- **Luck popups: small and easy to ignore** (Selim, mid-build: "the popup should be small and ignorable", "a little to the top right when a player is about to throw"). Both are small cards in the shape of TFFA's "NEW FOOD UNLOCKED!" card: a coloured title bar with a small red X, a dark body with the seed picture, a short line, the big LUCK, "Rarer plants!" and one green Robux button. A thin bar along the bottom runs down and the card **goes away by itself after 7 seconds**. No ODDS on the cards (the Store still has them).
  - **Throw card** (orange bar, "LUCKY THROW!", 500x LUCK, 28): in the top-right corner while you aim, kept clear of the power bar and its "+20". Tapping anywhere else still throws. It closes when you throw or walk off. On a phone in landscape it shrinks to fit beside the power bar, and the BUY button moves under the LUCK line (still thumb sized).
  - **Leave card** (blue bar, "3 LUCKY THROWS!", 100x LUCK for 3 throws, 38): walking off the strip without throwing shows it at the top right, next to the right-hand buttons (not over them).
- Neither shows when you already have a lucky throw ready, while a menu is open, while training, or during a reveal.
- Fixed while checking live: the Store's sparkles were invisible (the star glyph isn't in the game font), so they are now drawn from shapes; the Extra Garden Slots icon was blank (🪴 is too new for Roblox), so it is now 🌻.
- **Server:** two new dev products. A 500x throw is used before any 100x throws. The "Next throw" line under the quest says 500x or 100x, and "500x LUCK!" flashes on a 500x throw. Luck still never changes distance.
- All numbers are in Config: `Config.Monetization` (MegaLuck 500, LuckyBundleThrows 3, the two products), `Config.LuckOffers` (which offer each popup shows, on/off), `Config.ShopLook` (colours, sizes, icons, sparkles; the cards: `PopupWidth`/`PopupHeight`, `PopupSeconds` 7, `PopupThrowRight`, `PopupRight`, `PopupTop`, `PopupMeterGap`, `PopupBars`).

## Before it goes live: Selim's steps on the Creator Dashboard
The two new products need their Robux numbers from Roblox (they say "isn't set up yet" until then; Studio test purchases work without them).
1. Open create.roblox.com, pick Launch A Seed, then Monetization, then Developer Products.
2. Create "500x Luck Throw", price 28. Copy its ID.
3. Create "3 Lucky Throws", price 38. Copy its ID.
4. Send me both IDs and I'll put them in Config (or paste them yourself: `Config.Monetization.Products`, the `Id = 0` on the MegaLuckThrow and LuckyThrowBundle lines).

## Checks
- roblox-code: rojo build passes; all 37 test files pass, including the new `tools/luck_offers_test.luau` (48 checks: small card, top right, goes by itself, an old timer never closes a newer card, never covers the power bar on 844x390 / 1274x635 / 1440x900, buttons thumb sized and inside the card; proven to fail when the "only after leaving without throwing" rule or the top-right placement is broken). `s9_test` has 11 new server checks. `s9_visual_test` was updated for the new layout and now also checks exact 500x odds and the 28/38 prices.
- selene (Roblox std): 0 warnings in all changed files (the old Store had 92). stylua: the three new or rewritten files are clean; the edited server files show nothing new.
- roblox-ui: thumb-sized buttons (44+ px) and windows that fit at 320x568, 390x844, 844x390 and 1440x900; text shrinks to fit with a minimum size; the shine stripes are drawn as gradient steps, not rotated frames.
- roblox-vfx (applied in 2D): each sparkle peaks in the first quarter of its life, eases in and out, turns slightly, and they start at different times. One loop drives them, only while they are on screen.
- **Checked live in Studio (Play, 1274x635):** the Store (all sections, Robux icon, emoji icons, sparkles after the fix); the throw card in the corner beside the power bar; the leave card beside the right-hand buttons; buying from the throw card (Studio test purchase) closed it and readied one 500x throw; a tap elsewhere threw, and the 500x throw was used (0 left). No errors from the new code in the Output.
- Not seen live: a real phone (the phone layouts are checked by the tests only). In Studio the throw card covers the Studio-only TOUR button while it shows; real players never have TOUR.
- Studio note: Rojo's connection dropped when the place was reopened, so the changed scripts were copied into Studio by hand and checked byte for byte against the files. Reconnecting Rojo in Studio is safe; nothing differs.

## What to test
1. Open the Store: does it look like TFFA's (dark window, orange bar, gradient cards, green Robux buttons)? No studs?
2. Buy each lucky offer in Studio (free there). Does "Ready" count go up? Throw: the 500x one should go first ("500x LUCK!" flashes).
3. Walk onto the throw strip: a small orange card appears in the top-right corner. Ignore it: it should go away by itself after 7 seconds, and tapping elsewhere still throws.
4. Walk onto the strip and off again without throwing: a small blue "3 LUCKY THROWS!" card appears at the top right.
5. With a lucky throw ready, neither card should show.
6. Are the cards small enough? (Size, time on screen and position are all in `Config.ShopLook`: `PopupWidth`, `PopupSeconds`, `PopupThrowRight`, `PopupTop`.)
7. On a phone: the throw card stays beside the power bar, and BUY is easy to hit.

## Where
Worktree `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`, **uncommitted**. Before copies in `build/store-luck-popups-before/`. Code notes: [[Store and luck popups code]].
