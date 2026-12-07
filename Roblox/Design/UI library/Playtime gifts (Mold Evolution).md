# Playtime gifts (Mold Evolution)

Built 2026-12-07 for Lord, waiting for review. #ui #roblox #mold-evolution #retention

![[UI library - Playtime gift boxes.png]]

Twelve free gifts for staying in the game. The first opens at 5 minutes and the last at 3.5 hours, and each one beats the last of its kind. Every countdown is visible from the start, so there is always a next gift close by and a big one to stay for. Manifest ID: `ui_rewards`.

## The gifts (placeholders, `Rewards` tab of `balance/balance.xlsx`)

| Gift | Play time | Inside |
| --- | --- | --- |
| 1 | 5 min | coins x2 |
| 2 | 10 min | 1 Egg 1 hatch |
| 3 | 20 min | coins x4 |
| 4 | 30 min | 3 Egg 1 hatches |
| 5 | 45 min | coins x8 |
| 6 | 1 h | 3 Egg 2 hatches |
| 7 | 1 h 20 | coins x15 |
| 8 | 1 h 40 | a Legendary spore |
| 9 | 2 h | coins x25 |
| 10 | 2 h 30 | a Gold Legendary spore |
| 11 | 3 h | coins x50 |
| 12 | 3 h 30 | a Mythic spore |

"Coins x8" means 8 cash-outs of the player's best cleared zone, with their coin boost and VIP. So coin gifts stay worth opening at every stage of the game.

## Rules

1. **Play time is saved.** Leaving, a crash or a server restart never loses progress. All time in the game counts, training included.
2. **A new set comes 20 hours after the current one started** (`Params`: "Playtime gifts reset after (hours)"). 20 and not 24, so someone who plays at the same time every day always finds a fresh set. A fixed midnight reset would cut evening sessions in half somewhere in the world.
3. **Nothing earned is lost.** Gifts that were ready but not opened are added when the set changes.
4. **Gifts open in the hub only.** The hatch animation would cover a fight. The countdown and the "gift is ready" message still show during a run.
5. No strength in the gifts: only training raises strength.

## Recipe

1. **HUD tile:** first in the dock, magenta, box art, gold countdown to the next gift. When one is ready it says CLAIM! with a red badge that counts them.
2. **Menu:** the kit's dark panel with a Rainbow FREE GIFTS header and 6 x 2 cards. Lime, Blue, Purple, Gold, then Rainbow with rays for the last.
3. **Card:** box, what is inside, then the countdown, a CLAIM button or CLAIMED (grey plate, faded box).
4. **Opening:** coins show a toast. Eggs and spores play the hatch animation; guaranteed spores say OPENING GIFT N and show no odds.

**Files:** `src/shared/Core/Rewards.luau` (rules), `src/server/Services/RewardService.luau`, `src/client/Controllers/RewardsController.luau`, `tests/Rewards.spec.luau`, `assets/ui/gifts/` (Blender art).

Related: [[UI library]], [[Stud UI kit (Mold Evolution)]], [[Egg hatch (Mold Evolution)]], [[Mold Evolution color theory]]
