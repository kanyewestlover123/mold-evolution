---
tags: [roblox, throw-seeds, design, playtest]
---
# S10 rejection and feel correction

Selim rejected S10 on 2026-11-16. This supersedes readiness language in [[S10 visual finish]] and [[Current state]]. S10 is not accepted. Seed models are the one explicitly praised element and must be preserved.

## Selim's requirements

- The game feels old, wonky, rough and low effort. Smoothness and the emotional excitement of TFFA are the target, not an increase in decoration.
- UI should be cleaner and simpler than the current implementation. Too many unnecessary buttons, poor button design, rough text boxes. No white/cream panel colour scheme. Use the supplied GUI references.
- Remove unsolicited throw information, specifically “Next zone in X studs”. Let the throw, rising luck and eventual plant dominate.
- Throw and training animations need convincing preparation, release and follow-through. Current training and its toss feel weak.
- Luck escalation needs the excitement seen in the TFFA recordings.
- Reveals are too fast and do not meaningfully distinguish normal from exceptionally lucky outcomes. Build suspense, an identifiable payoff and time to appreciate the result.
- Plants need distinct identities, silhouettes, movement and effects; they currently feel too similar.
- Hub should feel calm and spacious, with restrained texture contrast and purposeful shop placement. Current decoration and texture feel aggressive and overstimulating.
- Four gardens must feel adequately separated. Players should spawn in their own garden and immediately understand ownership.
- One unified Sell shop was previously requested. Verify the running experience, rather than assuming the generated object proves it is delivered.
- Trainer upgrading is reported broken.
- **Never expose plant rarity levels to players, including in the reveal or Index. Show mutation names instead.** Audit inventory, announcements, borders, sorting and other indirect tier labels too. Internal rarity can remain for rolls and presentation. This does not request removal of the referenced luck exclamations or numerical odds.
- Play the normal game and compare it with the saved TFFA videos. Open and inspect a 3D viewer before visual changes. No guesswork. Capture the FEEL in everything.

## Evidence collected this session

Read-only source inspection plus freshly extracted frames from both original TFFA videos. This is not a completed live playthrough.

| Area | Evidence | Implication |
| --- | --- | --- |
| White/cream UI | Config.UI.Panel is overridden to RGB 249,245,231 at Config.lua:2018 | Prior finish retained the rejected surface palette. |
| Excess throw text | LaunchClient.client.lua:854 assigns “Next zone in … studs”; distance, luck, zone, zone flashes and landing banner are separate elements | Remove competing information and define one hierarchy per phase. |
| Identical reveal duration | GameMath.growthTimes(cfg), line 323, has no result/tier parameter. Config.Growth.CardHoldSeconds is 1.1. RarityEffects mainly varies counts | Tiered particles did not deliver tiered anticipation or reward pacing. Server/client timing contract needs coordinated work. |
| Visible rarity | CritterUi.client.lua:592 reveal label; :1209 inventory; ProgressUi.client.lua:120 Index; announcement fallback :138 | All are contrary to Selim's explicit latest direction. Check server-supplied announcement strings too. |
| Trainer upgrade | ShopServer.showPlot creates UpgradePrompt only inside the station replacement branch. MapBuilder already builds StationIndex 1 | Likely missing prompt when initial saved station equals baked station. Runtime confirmation outstanding. |
| Spawn | MapBuilder.buildSpawn places the shared spawn at the back walkway. Plots.claim assigns ownership/sign, not a garden spawn | First-entry ownership is not communicated by arrival. Server assignment/respawn change required. |
| Sell stall | MapBuilder.buildLaunch creates one SellStall; four separate Seed Shop stalls are created by buildPlot | Source does contain one Sell stall. Do not claim multiple Sell stalls without observing runtime; location, visibility and selling flow remain disputed. |
| Spacing | Plot row pitch 62, PenSize 34, walkway width 30 | Nominal fence gap is 28 along rows, but yards/shops/trainers compete for that space. Player-scale composition needs review, not a claim that fewer plots solved it. |

Reference review: TFFA short clip samples at approximately 0,2,...22 seconds show an unobstructed travelling item, compact dominant luck display, landing pause and a distinct creature close-up. Longer clip samples at 0,5,...55 seconds show three main edge navigation controls (Index, Shop, Animals), small bottom-left stats, contextual training controls, and open floor around the action. Exact motion must be watched continuously before animation authoring; sampled frames cannot establish smoothness.

Viewed the prior actual-geometry hub render this session. It confirms repetitive stalls, repeated props and many competing small forms. It omits Roblox studs, text, avatars and runtime lighting; it cannot validate the reported live texture quality.

## Inspection tools and limits

- Restored the normal SiegeEngine.rbxl Studio window. Capture failed with `window capture timed out: timed out waiting on channel` after the minimized-window recovery.
- Selim confirmed the desktop is unlocked. Alternate CUA interface could read Studio accessibility but screenshot capture failed with the same timeout.
- Created and opened `References/Views/S10 review.html`, an orbitable geometry-only viewer of the existing S10 hub export, alongside both local videos. Chrome DOM confirms the page opened. Chrome screenshot failed with `Timed out after 5000ms waiting for CDP command Page.captureScreenshot`.
- Viewer uses the existing S10 export, not a fresh live-place extraction. Cuboid geometry only; no Roblox surface studs, GUI, physics, lighting or animation. Do not call it a validated visual replacement or a playtest.
- Local viewer: http://127.0.0.1:8767/Views/S10%20review.html while the local reference server runs. Saved artifact remains in the vault.
- No game source, normal place, seed model, save data, or .obsidian setting changed. No assistant contacted. No integration or publication.

## Correction sequence within the reopened S10

1. Restore reliable live visual observation and record the normal game's spawn → training upgrade → throw → common reveal → lucky reveal → garden → sell loop.
2. Compare equivalent reference beats. Reduce permanent controls and remove rarity exposure and unrequested throw copy. Define explicit resting/aiming/flight/reveal/training UI states.
3. Build and inspect one complete throw/reveal sequence before spreading the treatment across the game. Keep the plant readable through the payoff. Give exceptional results different choreography and pacing, not only larger counts of the same effects.
4. Inspect hub from player height and above, revise calm texture treatment, garden separation and shop placement. Coordinate gameplay anchors/spawn changes through the manual handoff.
5. Integrate only after actual visual inspection and relevant checks. Selim's normal-place playtest remains required. No next milestone.

Gameplay issues are in [[2026-11-16 S10 rejection gameplay blockers]]. No claim of repair or completed playthrough is made.
