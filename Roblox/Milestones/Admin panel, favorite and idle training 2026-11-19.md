---
tags: [roblox, throw-seeds, milestone]
---
# Admin panel, favorite popup and idle training (2026-11-19)

Selim asked for four changes. Skills used: **roblox-code** (server decides everything, pure rules in GameMath, a headless test that fails on the old code, the build/lint/format checks) and **roblox-ui** (phones first, 44 px+ taps, no purple, nothing touching). Code notes: [[Admin panel and favorite code]].

## What was built

1. **Admin panel, OWNER sign, gifting plants**
   - An orange **ADMIN** button on the left edge, under the Index tile. Only admins see it: the game's owner (Selim), anyone added to `Config.Admin.UserIds`, and every test player in Studio.
   - The panel: **PLAYERS** on the left (who gets it), three tabs:
     - **GIFT**: pick a zone (◀ ▶), a plant, a mutation, a weather mutation, x1 / x5 / x10, then GIFT. The player gets a **GIFT!** card with the plant's 3D picture, and it goes to their My Plants. Gifts don't light the sky beam or the chat message, and don't count for quests.
     - **MONEY & LUCK**: +$1K / +$1M / +$1B / +$1T, +1 or +5 100x Lucky Throws, and RESET FAVORITE REWARD (for testing the favorite popup again).
     - **SERVER**: start a Server Luck Boost or any of the 7 weather events.
   - The server checks on every press that it's an admin asking, that the target is in the server, and that the plant and amounts are allowed.
   - A **👑 OWNER** sign floats above the owner's head for everyone (yellow-orange, chunky text). It comes back after every respawn.
2. **+1 Seed per Throw now shows both plants.** After the throw's normal reveal, a **+1 SEED BONUS!** card shows the second plant: 3D picture, name with mutations, money per second, and "Saved safely in My Plants" (or "No room! Sold for…"). It closes by itself after 6 s (tap or OK closes it sooner), so it never blocks the next throw for long. The old small "+1 plant" toast is gone.
3. **Favorite popup.** After 5 minutes of play, a small card in the luck popups' look: "FAVORITE THE GAME! FREE ON YOUR NEXT THROW 25x LUCK" with a green ⭐ FAVORITE button. It opens **Roblox's own "Do you want to add Launch A Seed to favorites?" box**. Yes = free 25x LUCK on the next throw, once ever. No or closed = it asks again 15 minutes later. Already a favorite = the button says CLAIM. The free 25x is used before any bought 500x/100x throws, and "Next throw: 25x LUCK (FREE)" shows while it's waiting.
4. **Training is idle-safe.**
   - Training no longer stops when you're away (it already trained by itself; the 15-minute AFK stop is off: `Config.Training.AfkMinutes = 0`).
   - Roblox disconnects anyone idle for 20 minutes, and games can't stop that timer (tested: Roblox refuses it, "lacking capability LocalUser"). So after 18 minutes idle while training, the game saves and moves the player to a fresh server, and puts them straight back on their trainer, where training starts again by itself ("Still training while you're away!").

## Checks

- New test `tools/admin_favorite_afk_test.luau` (fails on the old code) passes, as do `s10_test` and rojo build. `check.luau`'s AFK line was updated to the new rule.
- Selene: 0 warnings in the three new scripts and no new ones in edited files. StyLua: clean.
- 19 other test files and one check.luau line fail **with or without these changes**: they count plants, and Selim's unfinished new-plants work has 256 plants in Config. Left alone on purpose.

## Seen live in Studio (Play)

- Selim's account is detected as the owner and admin. OWNER sign seen above the head; it comes back after a respawn.
- Admin panel opened and used by clicking: picked Dawn Duchess + Shocked, GIFT → the GIFT! card showed "Shocked Dawn Duchess, +$2.25K/s, Saved safely in My Plants". The money button works.
- A real throw with +1 Seed on: the main plant got its reveal, then the +1 SEED BONUS! card showed the second plant (Cinder Cone) and closed itself after 6 s.
- Favorite popup appeared on time. ⭐ FAVORITE opened Roblox's real favorite box. **No** gave nothing. The reward path (what Yes sends) gave 25x once, a second claim did nothing, and the next throw used it.
- Fixed during the live check: the OWNER sign never appeared (a respawn hook that never fired in Studio; now a once-a-second check); the ADMIN button touched the Zone line (moved up) and showed over cards (now hides); purple plant tiles in the panel (now blue).
- The favorite test was undone in Selim's save (RESET FAVORITE REWARD), so the popup works for him again.

## Not checked

- Pressing **Yes** in Roblox's favorite box (it would favorite the game on Selim's real account; left for him).
- The fresh-server move: Roblox can't teleport in Studio, so it only works in the real game. It needs 18+ minutes AFK on a trainer to see.
- A real phone; a second player receiving a gift; a group-owned game.

## What to test (Selim)

1. **Admin + sign:** join the real game: the 👑 OWNER sign is over your head, and a friend can see it. A friend must NOT have the ADMIN button.
2. **Gift:** ADMIN → pick your friend → GIFT tab → pick a plant, a mutation, x1 → GIFT. Your friend gets a GIFT! card and the plant in My Plants.
3. **+1 Seed:** with the pass, throw: after the reveal a +1 SEED BONUS! card shows the second plant.
4. **Favorite:** play 5 minutes (30 s in Studio) → the card → ⭐ FAVORITE → Roblox's box → Yes → "Thanks! 25x LUCK on your next throw!" → throw. To try again: ADMIN → MONEY & LUCK → RESET FAVORITE REWARD (and un-favorite the game on Roblox).
5. **AFK training:** stand on your trainer and don't touch anything for 20+ minutes (real game, not Studio). You should end up in a new server, back on your trainer and still training, instead of being disconnected.

## Where

Vault project `Projects/Siege Engine`, **uncommitted**. Before copies in `Projects/Siege Engine/build/admin-favorite-afk-before/`. Studio has every changed script (Rojo synced); the place isn't saved: press Ctrl+S.
