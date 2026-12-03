---
tags: [roblox, throw-seeds]
aliases: [Launch a Seed]
---
# Launch a Seed

**UI tutorials (2026-12-02):** two shop-UI tutorial Shorts studied frame by frame, for the Mold Evolution UI remake: [[Stud Shop Button tutorial]] and [[Animated Shop UI tutorial]]. Approved finished versions: [[UI library]]. The full Mold Evolution UI remake (approved 2026-12-02) starts at [[Stud UI kit (Mold Evolution)]], with one note per screen in [[UI library]] and a live [[Mold Evolution UI remake preview.html]]. #ui

**Shorts (2026-11-18):** [[Shorts plan]] has the research, 10 player-POV short scripts with subtitles, and how to film and post. [[Shorts maker]] turns a clip into a finished vertical short with burned-in subtitles. First two shorts made from Studio recordings on 2026-11-19 (9,989X luck, Galaxy plant); re-cut the same day with no game name (so people comment "game name?") and ending on the plant. The reveal camera that hid the plant in zone 20's end wall is fixed ([[Critters]]). #marketing

**Thumbnails and icon (2026-11-19):** [[Thumbnails and icon]] has the 13 lettered thumbnails and square icon, plus the original Blender renders and the thumbnail research. [[Launch a Seed thumbnail preview.png|Preview]] · [[Launch a Seed - 13 thumbnails and icon.zip|Download the PNGs]]. #marketing

**Description and purchases (2026-11-18):** ready-to-paste [[Launch a Seed description]]. All six dev products and four gamepasses are connected after Selim's explicit Codex takeover request, including corrected +1 Seed per Throw ID 2092419085. Source, usual local place and open Studio place updated; saved as draft version 14, not published. Checks pass; purchase playtest awaits Selim. See [[Purchase hookup 2026-11-18]].

**Current status (2026-11-18):** Selim declared the game complete. Small additions begin with TFFA-inspired sounds: [[Launch a Seed sound pass]] and [[Launch a Seed sounds]]. All sounds and music are made (ElevenLabs), packed and wired in. They are uploaded to Roblox and waiting for the playtest. #milestone

**More plants, money fix, forgiving throw (2026-11-19):** 116 new plants (zones 3-20 now have 8 to 15) and 8 new rarities (Luminous to Omega); going deeper into a zone secretly opens its rarer plants; later zones start at higher rarities and every plant shows its zone; and bad throws only lose a little distance (Perfect is now the luck shot, x1.5 LUCK). Waiting for Selim's playtest: [[More plants, money fix and forgiving throw 2026-11-19]]. #milestone

**Admin panel, favorite popup, idle training (2026-11-19):** an ADMIN panel (only for Selim and listed admins) that gifts any plant with any mutation to a player, gives money and Lucky Throws, and starts Server Luck or weather; a 👑 OWNER sign over Selim's head; the +1 Seed plant now gets its own card after the reveal; a favorite popup at 5 minutes (Roblox's own favorite box, free 25x LUCK on the next throw); and training never stops or disconnects for AFK. Checked live in Studio; waiting for Selim's playtest: [[Admin panel, favorite and idle training 2026-11-19]]. #milestone

**Playtest fixes (2026-11-18):** never the same plant 4 times in a row and flatter odds; the PC layout on PC; slo-mo only for a new zone from zone 4; seed prices that rise steadily; a harder Perfect (top 4% of the bar); a smaller, floatier seed; and a Sell Plants menu at the Sell stall with SELL ALL (garden plants kept). Waiting for Selim's playtest: [[Playtest fixes 2026-11-18]]. #milestone

**Phone HUD fix (2026-11-18):** on phones the menu tiles, money lines, SOUND/SHAKE and the jump button no longer overlap. The tiles really shrink now, the money lines sit just above the stick, and SOUND/SHAKE sit side by side under Store. The Studio-only TOUR button is gone on phones. Passed by Selim: [[Phone HUD fix 2026-11-18]]. #milestone

**Economy and HUGE mutants (2026-11-18):** rare plants and mutations come far more often (a new player gets Rare or better on most throws in the first 5 minutes), the first throws are secretly guaranteed to be good, money comes about 30x faster early on, and every mutated plant is 3x to 5x bigger and pumps up with a HUGE! stamp. Waiting for the playtest: [[Economy and HUGE mutants 2026-11-18]]. #milestone

**Store and luck popups (2026-11-18):** the Store now looks like TFFA's (no studs), and two small luck cards (TFFA style, top right, they go away by themselves) sell 500x LUCK (28 Robux) on the throw strip and 3 x 100x LUCK (38 Robux) when you leave it. Checked live in Studio; waiting for the playtest: [[Store and luck popups 2026-11-18]]. #milestone
**Store icons (2026-11-18):** 512 x 512 icons for the 4 gamepasses and 6 dev products, ready to upload on the Creator Dashboard: [[Store icons]].

**New name (2026-11-18):** the game is now called **Launch a Seed**. It was "Throw Seeds for Plants", but Throw Seeds and Throw a Seed already exist on Roblox. This note keeps its old file name so every link still works. See [[Game name options 2026-11-18]].

Latest visual correction: [[Reference typography and text-only feedback]] integrated into the usual game, awaiting playtest. Heavy outlined text, unboxed feedback and TFFA rising luck. See [[Current state]].

A Roblox simulator: train your arm at the Seed Toss Trainer, throw a seed down a huge valley, and a plant creature bursts out of the ground where the seed stops. After the reveal it should go into your hand; garden plants earn money, even while you're offline. Better seeds and longer throws grow rarer plants.

Started as [[Siege Engine]] (slingshot and castles). The code, map, meter, training, pen and shop from that build are being reskinned, not rebuilt.

- Plan: [[THROW_SEEDS_BUILD_BRIEF|Build brief]] (replaces the Siege brief and Addendum 1)
- Look and feel: [[References]]
- Visual polish and tool plan: [[Visual polish and asset tools]]
- Claude's Roblox skills (used on every game change): [[Roblox AI skills]]
- S10 quality target: [[S10 visual quality direction]]
- Rules for Claude: [[CLAUDE]]
- Code and setup: [[Setup and tools]] (start here to open the game), [[Config]], [[MapBuilder]], [[LaunchMath]], [[LaunchServer]], [[Launch client scripts]], [[ThrowAnimation]] (the throw and its camera cuts), [[Balls and training]] (seeds and training), [[Critters]], [[PlayerData]], [[GameMath]], [[Plots]], [[Format]]. Removed castle code: [[Castles]] (in the archive folder).
- Working with a friend: [[Collaborating]]

## S10 rejected; correction required

Selim rejected the feel, UI and hub after S10. Preserve the seed models; simplify controls, remove white/cream panels and all visible plant rarity tiers, and rebuild the presentation around the TFFA reference experience. See [[S10 rejection and feel correction]] and [[2026-11-16 S10 rejection gameplay blockers]]. Claude took over the correction on 2026-11-16 and checked it live in Studio: [[S10 feel fix (Claude takeover)]] (branch `claude/s10-feel`, waiting for Selim's playtest, not merged).

S14: [[S14 character emotes]] — emotes and the left cash/power HUD are integrated after live Studio checks; awaiting Selim’s playtest. See [[2026-11-16 S14 emotes and left HUD integrated]]. Selim requires actual game observation before visual implementation.
S15: [[S15 cool pass]] — TFFA-level pass on the power bar, throw, reveal, My Plants and hub; checked live, awaiting Selim's playtest. See [[S15 Cool pass]].
S17: [[S17 Twenty-zone foundation]] — 20 zones (placeholder ground for 7–20), 140 plants, 15 seeds and trainers, faster early zones, discovery cash, zone completion bonus, fast-forward; passed (2026-11-17; branch `claude/s17-twenty-zones`, uncommitted).
S18: [[S18 Throw and flight]] — Perfect slow motion, crack and camera whip, hand glow, 15 seed trails, zone gates with name stamps, Zone Rush, 1,000-stud rings, NEW BEST flag moment, shaking/rainbow luck, TAP TO SPEED UP, SHAKE setting, far zones joined up; passed (2026-11-17; same branch, uncommitted).
S19: [[S19 Zone art]] — zones 7–20 dressed with 96 Blender models (props, a landmark and a skyline piece each), built on the phone near the camera under 1,800 parts per zone; 2.5 s new-zone flyover; Zone Map board above the leaderboards; **passed** by Selim on 2026-11-17. Code notes: [[ZoneArt]].
S20: [[S20 Plant art]] — 98 Blender plants for zones 7–20 with a material language per zone, tier auras by place in the zone (outline, twinkles, orbiting stars, halos, gold for Secret), and garden life (blink, look at you, wave, dance in weather, float); checked live, **passed by Selim** (2026-11-17). Code notes: [[Plant art]].
S21: [[S21 Landing and reveal]] — tiered landings with bounce scuffs, an honest rarity-coloured crack, 5 reveal levels with 5 signature effects (gold shatter for Secret), a "1 in X" count-up, server-wide sky beams and chat lines, and the **Lucky Aura** (a Secret plant gives everyone 5× luck for 2 minutes). Also Selim's extras: big money numbers sooner (about Qi/s at 2 hours), LUCK up to 10,000X in zone 20, emojis by zone names with smaller text, a 60-stud garden, and plants about 2× bigger and brighter. **Passed** by Selim (2026-11-17; same branch, uncommitted).
S22: [[S22 Hub, training and garden]] — living hub (windmills, waterfalls, birds, butterflies, walkway arrows, first-join swoop), seed monument, winners' podium with gold/silver/bronze avatar statues, 15 themed trainer objects, dummy reactions, crit reps, milestone levels, garden showcase and border flowers. Also Selim's S21 asks: slower climb per zone, pricey garden expansions, 8→18 plants, plants roam the whole garden, sent home after a throw, 3D plants in the Plants panel. **Passed** by Selim (2026-11-17; same branch, uncommitted). Code notes: [[S22 hub, training and garden code]].
S23: [[S23 Every menu and the HUD]]
- [[S24 Weather and mutations]] (built, waiting for playtest) — money that rolls and counts up, 15 seeds with their own looks, idles and trails, NEXT! seed, ODDS browser for all 20 zones, Index with 20 zone tabs and a COMPLETE! stamp, stamped toasts, quest pill celebration, quests to zone 20, faster walk, Welcome back card with COLLECT, and a TFFA-style training level bar. **Passed** by Selim (2026-11-17; same branch, uncommitted). Code notes: [[S23 menus and HUD code]].
Skill re-checks for S19 and S20 (prompts to run in a separate chat): [[Skill check prompts S19 and S20]]. Problems found and their suggested fixes, to settle before S24: [[Pre-S24 fixes]] (S19 and S20 checked 2026-11-17: 12 S19 findings and 8 S20 findings. The 9 cheap fixes, S19-5 (flicker on 54 zone models) and, on 2026-11-18, S19-3 and S19-6 (no more lilac, a bold blue Sleeping Creature, S17 ground and S7 weather colours included) are done and pass every test. On 2026-11-18 S20-2 and S20-4 (smooth dance start and end, steady plant turning) are done too, and S19-2 (no tree in the zone 9 gate) and S20-3 (aura rings in the Index and My Plants). 5 still wait for Selim, plus a question about purple Epic rings, including the new S19-13 (other zones' pinks look mauve in the game's light). Zones 10 and 12–20 still to see live).
Plan: [[S17-S24 Twenty zones and 1000x cooler plan]] — S17–S23 passed (2026-11-17); S24 not started.

## Milestones

| # | Milestone | Status |
| --- | --- | --- |
| S1 | [[S1 Strip and reskin\|Strip and reskin]] | Fixes from playtest 4 (throw rebuilt, canyon valley, open hub, 4 plots) built, waiting for playtest |
| S2 | [[S2 Growth reveal\|Growth reveal]] | Passed; hand delivery correction accepted with S3 |
| S3 | Plants and rarity | Passed after retest, confirmed 2026-11-15 |
| S4 | [[S4 Garden\|Garden]] | Passed |
| S5 | [[S5 Seed Shop and seed stands\|Seed Shop and seed stands]] | Pre-S6 corrections passed; taller TFFA seed shop awaiting appearance check |
| S6 | [[S6 Training rework\|Training rework]] | Passed (2026-11-15) |
| S7 | [[S7 Mutations and weather\|Mutations and weather]] | Passed (Selim, 2026-11-15) |
| S8 | [[S8 Index, quests, leaderboards, server messages\|Index, quests, leaderboards, server messages]] | Gameplay + visuals integrated; awaiting Selim playtest (2026-11-16) |
| S9 | [[S9 Inventory and monetization\|Inventory and monetization]] (no rebirth, per Selim) | Hotbar gameplay + visual correction integrated; awaiting retest (2026-11-16) |
| S10 | [[S10 Polish and sounds\|Polish and sounds]] | Rejected 2026-11-16; [[S10 feel fix (Claude takeover)\|feel fix]] ready for playtest |

Phone and shared Git setup: [[Coordination/Phone workflow|Phone workflow]] (phone paired 2026-11-15; locating Roblox on the phone remains pending).

Latest S10 pass: [[S10 presentation and audio]] · [[2026-11-16 S10 visuals and audio integrated]]. Three additional clips saved in [[References]]. Open the usual place fresh for the S10 playtest.

Latest: [[S11 Blender world and plant models]] (models, not merged) · [[S12 Figma UI design]] (UI design in Figma, not built in game yet).

Latest S9 correction: [[S9 hotbar presentation correction]] Â· [[2026-11-16 S9 hotbar fix integrated]]. Reopen the usual place fresh for the hotbar/+1 Seed retest.

Usage explanation after S2: [[Coordination/2026-11-14 Usage explanation|Why both AI allowances drained quickly]].

Current working process: [[Coordination/Shared rules|Manual handoffs]]: Claude finishes gameplay and saves a visual `.md`; Selim tells Codex when to build visuals, UI and animations. No automatic assistant contact or reviews.



Historical coordinator routing (superseded by manual handoffs): [[2026-11-15 Partner routing]].

Model defaults and runtime records checked: [[2026-11-15 Model settings verified]].

S3 integrated for playtest: [[S3 implementation]] Â· [[2026-11-15 S3 integrated for playtest]].

Moving to the PC: [[PC transfer guide]] (project, notes, partner workspaces and setup).

PC setup repaired: [[2026-11-15 PC setup repaired]] (tools, coordinator hold, and remaining sign-in and Play steps). [[2026-11-15 S3 playtest fixes|S3 fixes]] passed Selim's retest on 2026-11-15. S4 integrated for playtest: [[S4 Garden]] Â· [[S4 garden presentation]] Â· [[2026-11-15 S4 visuals integrated]].

Claude Code sign-in verified: [[2026-11-15 Claude sign-in check]] (signed in, Pro).


S4 passed; pre-S5 visual follow-up: [[S4 motion and suspense polish]] - [[2026-11-15 S4 motion polish integrated]]. S5 and the requested existing UI reference pass are now integrated; reopen the normal place fresh before testing. See [[S5 seed shop presentation]] and [[2026-11-15 S5 visuals and UI integrated]].

Latest correction: [[Pre-S6 corrections]] Â· [[Pre-S6 training view and shop cleanup]].

Shop visual follow-up: [[Seed shop TFFA height and palette]].

S6 visual implementation and checks: [[S6 trainer presentation]].

S6 playtest correction: [[S6 training distance and throw fix]].

Latest S6 correction: [[S6 grounded training correction]].

S7 implementation and playtest: [[S7 weather presentation]] Â· [[2026-11-15 S7 visuals integrated]].

S8 implementation and playtest: [[S8 quest and Index presentation]] Â· [[2026-11-16 S8 visuals integrated]].

S9 implementation and playtest: [[S9 inventory and Store presentation]] Â· [[2026-11-16 S9 visuals integrated]].

S9 playtest issues and manual relay: [[2026-11-16 S9 playtest failures for Claude]].


Latest small correction: [[2026-11-16 circular 2x bubble restored|2× training bubble restored to a circle]], verified live and integrated; awaiting playtest.
