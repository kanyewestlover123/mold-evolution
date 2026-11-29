---
tags: [roblox, throw-seeds, milestone]
---
# S14 character emotes

**Latest: integrated and ready for Selim's playtest.** The candidate/blocker sections below are historical. The connection was completed; final corrections were verified live and saved into the usual place. See [[2026-11-16 S14 emotes and left HUD integrated]] for exact checks, limitations and tests.


2026-11-16: Selim explicitly started [[2026-11-16 S14 character emotes handoff]]. He then required seeing the work in the actual game before implementation. This requirement also applies to further visual work; offline tests and geometry viewers are insufficient. Selim suggested FFmpeg, which successfully captured the desktop after both native screenshot tools timed out.

## Observed live before corrections

In the usual SiegeEngine.rbxl, played Claude's existing Cheer, Plant and Pump on the real R15 character and a temporary R6 avatar. Recorded clear R6/R15 comparisons and separate carry/training checks, indexed in [[References]]. Carry held the arms cupped during Cheer; training held the arms on its toss; R6's upward hop was reduced. Temporary avatars, local test model and camera were Play-only, and Play was stopped. The native asset errors already visible in Studio included a sound asset type mismatch and SSL asset-load failures.

## Candidate in Codex workspace only

Claude prerequisites imported with a Git patch as `90ea472`; S14 corrections committed as `9c935c0`. Config, ThrowAnimation, CarryPresentation, CritterUi, ShopUi and TrainingUi contain: arm arbitration; carried plant following animated palms; full upward R6 hop while retaining shallow crouches; outward cheer arms; reveal cheer after the camera returns; missing seed purchase and training level-up hooks; disabled-speed handling; exact joint release and throw priority. Placement distance and training cheer speed are in Config.Emotes.

Meaningful tests cover R15/R6/upgraded joints, emote completion/reset, Aim return, throw priority, disabled settings, real reward handlers, carry palm following and trainer pause/resume. Existing 24/25 suites passed; new S14 UI suite also passes (25/26 overall). The pre-existing s7_visual_test excerpt harness still fails with a nil call in Juice. Compile and Rojo build pass. Candidate build uses actual WorldArt/WorldArtData dependencies and roundtrips 55 sources and 25,455 map parts; it remains internal build output, not a second preview place.

## Required next step

**Corrections have not been verified live or integrated into canonical source/the usual saved place. S14 is incomplete.** Rojo is serving the Codex project on localhost:34872; the old server was stopped so only one is active. Studio remains in edit mode with a Rojo connection error and an **Okay** button. Selim needs to click Okay, then connect to localhost:34872. Automated native clicks fail because screenshot geometry is unavailable; keyboard command-bar access and FFmpeg capture work.

After connection, restart Play and record the corrected R6/R15 emotes, visible overhead held plant, real training level-up and resumed toss, purchase/sale/placement hooks, real throw/reveal camera return and skip. Fix any observed defects, then integrate through Git, rebuild the usual place and give Selim a short playtest list. No next milestone, server relay, assistant contact, push, main merge or publication. Emotes remain local; showing them to other clients needs a separate server relay request carried by Selim.

See [[2026-11-16 S14 live baseline and pending retest]].


2026-11-16 follow-up: Selim requested the 2× bubble be circular. Corrected its overlay, verified the circle live and integrated it into the normal place. See [[2026-11-16 circular 2x bubble restored]].
