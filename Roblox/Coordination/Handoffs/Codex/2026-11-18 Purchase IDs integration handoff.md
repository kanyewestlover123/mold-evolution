---
tags: [roblox, throw-seeds, handoff, monetization]
---
# 2026-11-18 Purchase IDs integration handoff

## Request and status

**Completed after explicit Codex takeover authorization:** Selim said to hook up the purchases because Claude ran out of usage. All ten IDs are integrated into canonical source, the normal saved place and the open Studio place. Saved as Roblox draft version 14; not published. See [[Purchase hookup 2026-11-18]] for commits, checks, backups and playtest steps. No assistant contacted or launched. Description saved in [[Launch a Seed description]].

Selim confirmed `2094417152` is **Extra Garden Slots**, then supplied `2092419085` for **+1 Seed per Throw**. All ten IDs are now supplied and distinct within their respective purchase types.

## Exact config mapping

Latest source inspected read-only:
`C:/Users/Selim/Documents/Codex/Roblox-collaboration/Claude/Projects/Siege Engine/src/ReplicatedStorage/Config.lua`

All ten entries had `Id = 0` in this source at the initial inspection. Claude's source remains untouched; the completed hookup is in the canonical vault and the isolated Codex worktree named in [[Purchase hookup 2026-11-18]].

Set only the corresponding `Id` values in `Config.Monetization`:

| Table | Key | Display name | Supplied ID |
| --- | --- | --- | --- |
| Products | LuckyThrowBundle | 3 Lucky Throws | 3733065037 |
| Products | MegaLuckThrow | 500x Luck Throw | 3733064886 |
| Products | SeedPack | Seed Pack | 3733064679 |
| Products | WeatherSummon | Summon Rain | 3733064575 |
| Products | ServerLuck | Server Luck Boost | 3733064470 |
| Products | LuckyThrow | 100x Luck Throw | 3733064351 |
| Passes | DoubleMoney | 2x Money | 2092671182 |
| Passes | DoubleTraining | 2x Training | 2092971101 |
| Passes | ExtraSlots | Extra Garden Slots | 2094417152 |
| Passes | ExtraThrow | +1 Seed per Throw | 2092419085 |

## Integration contract and checks

- Existing `MonetizationServer.lua` already reads these keys, prompts purchases, checks pass ownership and processes dev-product receipts. Store UI and luck cards reference the same config. An additional client purchase handler is unnecessary.
- `Config.LuckOffers.ThrowOffer = "MegaLuckThrow"`; `LeaveOffer = "LuckyThrowBundle"`. Preserve these keys and existing rewards.
- Preserve receipt saving/retry behavior and all prices, balance values and other current changes. Product names supplied by Selim are mapped above to existing internal keys.
- `Config.Testing.StudioFakePurchases = true` in inspected source: a simulated Studio purchase does not verify these Roblox IDs. Validate real prompts with simulation disabled for that check, then restore the intended testing setting.
- Verify product/pass identity and game association, unique positive IDs, both luck-card prompts, Store prompts, canceled purchases granting nothing, actual purchase rewards, and pass ownership after rejoin. Never acknowledge a receipt from the client.
- Run existing monetization/luck-offer checks and the normal build. Integrate through the established Git workflow into the normal vault game; preserve the current uncommitted gameplay work. No publication unless Selim requests it.

## User test

In the normal game, check Store buttons and both luck offers open the matching Roblox purchase prompt. Confirm purchased boosts/passes apply correctly and persist as intended. End at this requested integration stage; no next milestone.
