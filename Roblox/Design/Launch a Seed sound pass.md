---
tags: [roblox, throw-seeds, design, audio]
---
# Launch a Seed sound pass

Requested by Selim on 2026-11-18: the game is officially finished; only small additions remain, starting with sounds. Study the TFFA reference videos and create similar original effects covering the game. This authorizes sound work now and supersedes historical notes saying sounds are not authorized. Preserve accepted gameplay and visuals.

## Status

**2026-11-18 (Claude): built and wired; upload waiting on Selim's folder approval.** The TFFA audio was studied in [[TFFA sound study]] (onsets, spectrograms, music tempo and cuts). All sounds and both music tracks were generated in ElevenLabs, packed into 4 files, and wired into every moment in the table below. The music state machine follows the TFFA hub, hype, cut and calm pattern. Results, tuning, licence flag and playtest are in [[Launch a Seed sounds]]; code notes are in [[Sounds]]. The paragraphs below are the older preparation notes.

Preparation only. No new sound files, uploads, game edits or publication. Both original TFFA recordings were located and their audio streams verified (AAC, stereo, 48 kHz; durations 153.515 s and 25.267 s). Metadata is in `References/Audio/2026-11-18 TFFA sound pass/reference metadata.json`.

No direct audio generation or audio listening/analysis tool is exposed in this session. Plugin discovery found Runway with sound-effect generation; installation/connection was suggested but has not been confirmed. Do not describe metadata inspection, existing reference notes, or proposed prompts as listening to the recordings. Acoustic study and reference matching remain pending.

## References to study

- [[References/Videos/Throw Food For Animals - Gameplay 2026-11-13.mp4]]
- [[References/Videos/Throw Food For Animals - Gameplay 2026-11-14.mp4]]
- [[References]] has existing visual/event timings for the longer clip: throw around 13.5–14.6 s, landing/reveal 21.7–26 s, delivery around 26.8 s, planting around 31 s, trainer purchase 35–38 s, training 38–46 s, shop around 65 s. These are previous visual observations, not audio onset measurements.

## Coverage and direction to validate against audio

Build a cohesive original palette with short, readable interactions and distinct rewards. Match the reference's timing, texture and energy after listening. Avoid copying its recording into released assets. Prioritize frequent actions so repeated training, menus and flight do not become tiring. All tuning belongs in Config.Sounds; retain the saved mute setting.

| Family | Coverage |
| --- | --- |
| Throw and flight | Aim start, wind-up/release, Perfect accent, flight air, zone crossing/rush, distance rings, fast-forward, landing tiers, new best and new zone |
| Growth and reveal | Ground crack/build, sprout, bud, wake, common through Secret reveal tiers, new plant, lucky result, mutation accents, sky beam, delivery and extra plant |
| Training | Repeated throw/contact, critical rep, level-up, milestone level, trainer upgrade, boost bubble appear/pop, stop |
| Garden and money | Plant placement, sale, explicit money collection, offline COLLECT, expansion, important showcase events; avoid a constant sound from every passive income tick |
| Menus and shop | Click/open/close, equip, seed purchase, insufficient funds, purchase confirmation, pack opening, Index/zone completion |
| Progress and world | Quest completion, announcement, weather start/end, individual weather/mutation identities, server boost and Lucky Aura |

Later-feature cues are coverage requirements to audit against the latest source, not claims that those hooks already exist. Garden idle actions and weather ambience should be judged for usefulness; do not add repetitive noise just to give every animation a sound. Music has not been separately requested.

## Existing canonical cue inventory

The vault's existing system uses six unique Roblox assets across the cues below, with volume/pitch variants. See [[S10 sound palette]] and [[Sounds]]. This inventory comes from the vault Config, which may lag the latest S24 working source; reconcile before integration.

| Cue | Existing asset ID |
| --- | --- |
| AimStart | 9113651645 |
| Throw | 9113841825 |
| PerfectThrow | 9119802009 |
| SeedWhoosh | 9113841825 |
| SeedLand | 9114084427 |
| NewBest | 9119834851 |
| NewZone | 9119834851 |
| Ready | 9113651645 |
| Sprout | 9114084427 |
| Bud | 9113651645 |
| Wake | 9119802009 |
| RevealCommon | 9119802009 |
| RevealRare | 9119834851 |
| RevealEpic | 9125644410 |
| RevealLegendary | 9125644410 |
| RevealDivine | 9125644410 |
| NewPlant | 9119802009 |
| Mutation | 9125644410 |
| Lucky | 9119834851 |
| Delivered | 9113651645 |
| ExtraPlant | 9119802009 |
| Planted | 9114084427 |
| Sold | 9119834851 |
| WelcomeBack | 9119834851 |
| SeedBought | 9119834851 |
| SeedEquipped | 9113651645 |
| NotEnoughMoney | 9113651645 |
| TrainerUpgraded | 9119834851 |
| TrainRep | 9114084427 |
| LevelUp | 9119802009 |
| BubbleAppear | 9113651645 |
| BubblePop | 9113651645 |
| TrainingStop | 9113651645 |
| QuestDone | 9119834851 |
| Announce | 9119802009 |
| WeatherStart | 9125644410 |
| WeatherEnd | 9119802009 |
| ServerBoost | 9125644410 |
| Purchased | 9119834851 |
| PackOpen | 9125644410 |
| Notice | 9113651645 |
| Click | 9113651645 |
| Open | 9113651645 |
| Close | 9113651645 |

## Continue when audio access is available

1. Listen to the reference recordings and log audible events, actual onsets, length, texture, pitch movement, layering and overlap. Separate music/ambience from effects.
2. Generate and audition a small representative batch (menu, throw/Perfect, training, common reveal, rare reveal) before extending the whole palette. Save originals and edited exports in this vault.
3. Reconcile current S24 source into Codex's assigned workspace through the existing Git safety workflow. Current state records the newest game in Claude's uncommitted worktree; do not edit that workspace or replace it with Codex's older source.
4. Map every asset and new client presentation hook; preserve server results. Record any missing authoritative event for Selim to relay manually.
5. New local audio needs Roblox audio assets and experience access before SoundId integration. Upload/publication is a later explicit action; do not present local WAVs as already playable in the game.
6. Run focused sound lifecycle/timing/mute checks, integrate the authorized change into the usual place, and stop for Selim's phone/headphone and speaker playtest.

Related: [[Current state]], [[Throw Seeds for Plants]], [[Launch a Seed sounds]].

2026-11-18 connection follow-up: Runway tools are now exposed, including sound-effect generation, but the authentication check returned USER_NOT_LOGGED_IN. Selim requested connection; sign-in must be completed by Selim. No generation attempted or credits spent.

2026-11-18 generation follow-up: Runway authentication succeeded for the personal workspace. Its Free plan exposes no sound-effect models, so generation is blocked by the plan. Displayed the Runway upgrade options. No generation submitted, no credits spent, no assets created. This supersedes the prior connection blocker.

## ElevenLabs generation started (2026-11-18)

Selim requested ElevenLabs. No direct plugin was found; used the signed-in website. Created four 0.5-second button-pop variations (v3, loop off, influence 50%, displayed price 20 credits; initial balance 1,924, resulting balance unverified). Explore sharing disabled for generation; UI explicitly confirmed it would not share the results. History: https://elevenlabs.io/app/sound-effects/history?id=2QpcaTYr1pn7xoRGqxkm .

First WAV export did succeed despite the browser download event timing out: `References/Audio/2026-11-18 ElevenLabs/ui_button_pop_v01.wav`. Media metadata and exact prompt are alongside it in `ui_button_pop.json`. Three other variants remain in history. Browser automation timed out on recovery as well, so further browser input stopped. No purchase, Roblox upload or game change. The sound and TFFA reference audio have not been auditioned: this is a prototype, not a verified TFFA match or completed sound pass.

2026-11-18 continuation: confirmed actual remaining ElevenLabs balance 1,904 (20 credits used by first four button variants). Browser extension connection absent. Native Chrome fallback reached ElevenLabs but reports simultaneous user input and blocks editing. Asked Selim to leave Chrome idle and reply ready. No further generation submitted. Prepared 33 original effect prompts and intended cue coverage in `References/Audio/2026-11-18 ElevenLabs/generation queue.json`; these are ungenerated proposals, not acoustic matches to the reference.
