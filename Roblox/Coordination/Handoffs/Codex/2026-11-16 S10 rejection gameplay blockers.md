---
tags: [roblox, throw-seeds, handoff]
---
# S10 rejection gameplay blockers

For Selim to carry manually to Claude. No assistant contacted. S10 failed Selim's playtest; see [[S10 rejection and feel correction]]. No gameplay edits made.

1. **Trainer upgrade reported broken.** Inspect `ShopServer.lua:121` showPlot. UpgradePrompt creation/Triggered binding is nested under missing/different StationIndex. `MapBuilder.buildPlot` already creates StationIndex 1, so a new profile at station 1 can skip prompt creation entirely. Make prompt creation/binding idempotent independently of whether a model replacement is needed. Confirm in normal Studio with fresh and returning profiles, matching and mismatching trainer tier, successful upgrade, max tier, ownership isolation, and insufficient funds. This is a source-derived likely cause, not a live reproduction.
2. **Spawn in owned garden.** `Plots.claim` currently sets PlotId/OwnerUserId/sign only; `MapBuilder.buildSpawn` creates a back-walkway spawn. Implement server-owned initial spawn and respawn at the assigned garden, after ownership/character readiness, with safe no-slot handling. Preserve throw-return/carry behavior. Supply the anchor contract for Codex's visual hub layout.
3. **Result-sensitive reveal timing.** `GameMath.growthTimes(cfg)` uses one global timeline and participates in server delivery/return timing. CardHoldSeconds=1.1; all results share timing. Provide an authoritative per-result presentation timeline/profile so stronger luck outcomes can have longer anticipation, distinct payoff and readable hold without desynchronizing delivery, skip, camera recovery or next throw. Codex owns choreography, effects and camera; do not change odds/economy.
4. **No player-visible plant rarity tiers.** Selim wants mutation names, never Common/Epic/etc., including Index. Codex will remove client tier labels. Audit server-provided announcements, notices and quest text for rarity disclosure; preserve internal rarity and exact roll results. Luck exclamations and odds are distinct from named rarity tiers.
5. **Unified Sell shop.** Selim reports the earlier request remains unmet. Current generator has one Map.Launch.SellStall; confirm its actual runtime selling flow and interaction. Do not infer a duplicate merely from four Seed Shop stalls. Supply any interaction/anchor changes needed for a clearly unified Sell destination.

Live playthrough blocked: both native Studio capture interfaces timed out despite an unlocked desktop; Chrome screenshots timed out too. No runtime verification or fix completion claimed. Codex will inspect actual visuals before game changes, preserve the seed models, and wait for Selim's explicit start on any new Claude handoff.
