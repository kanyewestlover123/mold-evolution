---
tags: [roblox, throw-seeds]
---
# Admin panel and favorite code

The code for [[Admin panel, favorite and idle training 2026-11-19]]. Part of [[Throw Seeds for Plants]].

## New scripts

- **AdminServer** (`src/ServerScriptService/AdminServer.lua`): works out who is the owner/admin (`IsOwner`, `IsAdmin` player attributes), keeps the 👑 OWNER sign on the owner's head (checked once a second, so respawns get it back), and handles the panel's "Admin" requests: `Gift`, `Money`, `LuckyThrows`, `ServerLuck`, `Weather`, `ResetFavorite`. It checks the admin, the target, the plant and every amount on every request, with a cooldown.
- **AdminUi** (`src/StarterPlayerScripts/AdminUi.client.lua`): the ADMIN button and panel (players list, GIFT / MONEY & LUCK / SERVER tabs). Chunky stud buttons, 56 px tall. Sets `AdminOpen`, which pauses throwing like the other menus.
- **FavoriteOffer** (`src/StarterPlayerScripts/FavoriteOffer.client.lua`): the favorite card (luck popups' TFFA look). ⭐ FAVORITE calls Roblox's `AvatarEditorService:PromptSetFavorite`; when Roblox reports Success, it sends "Favorited". The server gives the reward.

## Changed scripts

- **CritterServer**: `CritterServer.Gift` grows a chosen plant (no roll) into My Plants. Gifts are `source = "Gift"`, quiet (no beam, Lucky Aura or chat line), skip quests, and say who gave them (`giftFrom`).
- **CritterUi**: extra (+1 Seed) and gifted plants get a card after the reveal (`showBonusCard`). Same plants arriving together share one card ("x5").
- **MonetizationServer**: "Favorited" gives the free throw once ever (`FavoriteRewarded` in the save); throws use it first (`GameMath.nextLuckThrow`); `AdminServerLuck`, `GiveLuckyThrows`, `ResetFavorite` for the panel.
- **TrainingServer / TrainingUi**: no AFK stop (`GameMath.trainingAfkStop`). After `RejoinIdleMinutes` of Roblox idle while training, the phone sends "AfkRejoin"; the server saves and teleports to a fresh server with `afkTraining` teleport data, then stands the player on their trainer.
- **StoreUi / LuckOffers**: the "Next throw: 25x LUCK (FREE)" line; a waiting free throw counts as luck ready. The old +1 toast is gone.
- **GameMath**: `isOwner`, `isAdmin`, `giftPlant`, `giftCount`, `nextLuckThrow`, `favoriteDue`, `trainingAfkStop`, `afkRejoinDue` (pure, tested headless).
- **PlayerData**: two new save fields, `FavoriteRewarded`, `FavoriteLuckThrows`.

## Owner and admins off the leaderboards (2026-11-19)

Selim: "remove my name from the leaderboards and the podium to make the game look fair to others".
- **LeaderboardServer**: `LeaderboardServer.IsHidden(userId)`. Hidden = the game's owner (`game.CreatorId`; a group game asks Roblox who owns the group), everyone in `Config.Admin.UserIds`, and `Config.LeaderboardHide.UserIds`, plus anyone AdminServer marked `IsOwner`. Hidden players are never saved to the all-servers lists and never shown. Their old rows are removed from each list once per server (`RemoveAsync`), and the board reads a few extra rows so it still shows 10 names.
- **Podium**: no change needed. It stands the top 3 of the Longest Throw board, so a hidden player can't be on it.
- Their own numbers stay in their save. Turn `Config.LeaderboardHide.Owner` (or `Admins`) off and they come back on the boards by themselves.
- Test: `lune run tools/leaderboard_hide_test.luau`.

## Config (all the numbers)

- `Config.Admin`: who is an admin (`UserIds`, `StudioAdmin`), the sign (text, colours, size, height), gift counts and max, money and lucky-throw amounts, cooldown, panel size and colours, button position.
- `Config.BonusCard`: card time (6 s), titles and lines, header colours.
- `Config.Favorite`: 5 minutes, remind every 15, 25x for 1 throw, texts, popup time, Studio timing (30 s).
- `Config.Training`: `AfkMinutes = 0` (never stops), `AntiIdle`, `RejoinIdleMinutes = 17`, `RejoinNotice`.

To add another admin: put their Roblox user id in `Config.Admin.UserIds`, e.g. `UserIds = { 12345678 }`.

## Messages (Game remote)

| From phone | What it asks |
| --- | --- |
| `Admin` {op, target, …} | an admin action (checked on the server) |
| `Favorited` | Roblox said the game was favorited |
| `AfkRejoin` idle seconds | move me to a fresh server (AFK on a trainer) |

| To phone | What it shows |
| --- | --- |
| `Caught` with `source = "Extra"` / `"Gift"` | the bonus / gift card |
| `FavoriteRewarded` | "Thanks! 25x LUCK on your next throw!" |

Test: `lune run tools/admin_favorite_afk_test.luau`.
