# S17 Twenty-zone foundation (Claude) — 2026-11-17

#roblox #throw-seeds #milestone

Plan: [[S17-S24 Twenty zones and 1000x cooler plan]] (S17 only). Your four answers: 20 zones total, rarity names stay hidden, Claude builds all visuals, and only existing sounds are reused.

Code: worktree `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`. **Not committed, pushed, merged or published.**

## What was built

- **20 zones.** Sky Garden is open, and 13 new zones run to 45,000 studs: Autumn Orchard, Coral Lagoon, Candy Canyon, Blossom Hills, Crystal Cliffs, Rainbow Falls, Clockwork Garden, Storm Plateau, Golden Ruins, Moon Meadow, Asteroid Reef, Dreamland and Genesis Grove.
- **Placeholder ground for zones 7–20.** Each zone has its own colours but no props yet (props come in S19). Distance signs are every 500 studs past 5,500.
- **91 new plants** (140 total). Seven per zone, with incomes ×8 per zone.
- **5 new hidden tiers**: Cosmic, Celestial, Eternal, Infinite and Secret. Secret plants are only in zones 18–20.
- **10 new seeds and 10 new trainers** (15 of each). The first 5 of each are unchanged.
- **Faster pacing.** All 20 zone times were retuned. A pretend player reaches:

  | Zone | Reached at |
  |---|---|
  | Berry Forest | 0:48 |
  | Cactus Desert | 2:00 |
  | Tropic Jungle | 5:42 |
  | Frost Peaks | 10:42 |
  | Lava Gardens | 14:48 |
  | Sky Garden | 21:30 |
  | Autumn Orchard | 42 min |
  | Coral Lagoon | 69 min |
  | Clockwork Garden | 5.7 h |
  | Moon Meadow | 13 h |
  | Genesis Grove | 43 h |

  Every zone lands within 20% of its plan target except Cactus (see Problems). A level-up comes at least every 31 s of training, even at the end.
- **Longer flights to far zones**, capped at 12 s. Zones 1–6 fly exactly as before.
- **Fast-forward.** Tap during a long flight to a new zone, after 2 s in the air, and the seed lands 0.8 s later. Same spot, same plant. The server decides and checks the timing.
- **Streaming.** The server loads the landing spot while you wind up the throw.
- **Zone discovery.** Your first landing in a new zone pays cash: 5 minutes of that zone's commonest plant, for every new zone you reached. It shows as "NEW ZONE REACHED! Zone name +$X". It is saved. Old saves get their zones filled in from their best throw, with no cash.
- **Zone completion.** Find all 7 plants of a zone in the Index and your garden earns +5% more, permanently, per zone. My Plants shows "ZONE BONUS +X%".
- **Richest board.** Money can now pass what Roblox's lists can store, so Richest saves a compressed number in a **new list** and shows real money again. The Longest Throw and Most Plants boards are unchanged.
- **Far zones stay calm.**
  - A far zone's everyday plant gets a normal reveal.
  - Only each zone's top two plants are announced to the server.
  - Only Secret plants get the "SECRET!!" luck label.
  - Zones 1–7 behave exactly as before.
- **Test switch:** `Config.Testing.StudioMaxPower` throws at max power, in Studio only. It is off.
- **Index** shows big incomes short ($6Qa/s, not 6e+15).
- Every number is in Config. See [[Config]] → "Handy S17 tweaks".

## Checked

- `check.luau` passes, along with all 27 test suites, including the new `tools/s17_test.luau`. It checks:
  - every zone target
  - the level-up speed
  - the luck caps: rarest plant 1.74% and Secret 0.37% at max luck
  - the flight cap and fast-forward
  - discovery, completion and old saves
  - the Richest board
- I updated old tests where S17 changes the rule they check:
  - 6 zones → 20; 49 plants → 140; 5 seeds and trainers → 15
  - Sky Garden is now open
  - the new early pacing and the gentler luck curve
  - new plants borrow existing bodies until S20
- All 49 old plants and the first 5 seeds and trainers are unchanged (compared with the S16 code).
- Map:
  - builds in 0.8 s in Studio and 1.5 s in the offline build
  - each placeholder zone is at most 657 parts
  - the hub is 1,676 parts, the same as before
  - the whole map is 23,310 parts, up from 17,215
- **Live in Studio Play:**
  - A max-power throw reached zone 20 (44,988 studs) in a 12 s flight. It paid discovery cash for zones 2–20 and grew a zone 20 plant, at 60 fps with no script errors.
  - A fast-forward tap 3 s in landed the seed 0.8 s later, at the same spot.
  - The zone 19 throw showed the toast without cash, which is correct because zone 19 was already found.
  - The Index opened with all 140 plants.
- Captures: `References/Images/S17/`, listed in [[References]].

## Problems in the plan, and what I did

1. **"About +20 studs per level, zone 20 near level 2,100" and "a level every 3–10 s" can't both hold.** Zone 20 would need up to 2 minutes of training per level.
   - What I did: levels still add 20 studs up to Sky Garden, then 8, then 4 (`Config.Crank.PowerSteps`). Zone 20 is now around level 6,400 and a level comes at least every 31 s.
   - Suggested fix: keep it like this.
2. **Early levels come faster than 3 s** (2.4 s on average in the first 15 minutes). Berry at 0:45 needs 11 levels in under a minute, so 3 s per level is impossible there.
   - What I did: the test checks "no gap over 10 s" instead.
   - Suggested fix: accept it, or move the Berry target to about 1:30.
3. **Cactus comes at 2:00, not 2:30.** The pretend player buys three upgrades with the Berry discovery cash, and the timing jumps between 2:00 and 3:20 with no in-between.
   - What I did: kept 2:00, since the plan says "fast early".
   - Suggested fix: playtest it.
4. **Luck matters less at the start.** The plan's caps (rarest plant under 2%, Secret under 0.5% at max luck) need a gentler luck curve. A Golden Seed now helps much less than before. Max luck in zone 20 still makes the rarest plant about 200× likelier.
   - Suggested fix: playtest whether early seeds still feel worth buying. If not, I can add a separate boost for early seeds.
5. **Secret plants are 1 in 56,000 at base luck** (Odds 0.025) to stay under 0.5% at max luck. They exist only in zones 18–20.
6. **The Richest board starts empty** because it uses a new list. Old Richest numbers are not carried over.

## For S18–S23 (noted, not done)

- The fast-forward tap has no on-screen hint yet. The plan puts the hint in S18.
- The 91 new plants borrow existing plant bodies until S20.
- The Index builds 140 3D previews when opened. It may be heavy on mid-range phones; S23 should page it by zone.
- "1 IN 1" shows for very common plants at high luck. This was already there before S17; flagging it for S21.
- `hand_delivery_test` sometimes fails at random, as before S17. It passed every time in the final runs.

## What to test (plain steps)

1. In Studio, use the window that is already connected to Rojo (it has the S17 code). Two copies of SiegeEngine.rbxl are open; the other one has old code.
2. Press **Play**. Throw normally. **Does Berry Forest come in under a minute?**
3. Keep playing. **Does Cactus Desert come at about 2–2½ minutes?** Does training still feel quick?
4. Long throws: when you reach a new zone you should see "NEW ZONE REACHED! … +$…". Cash is added.
5. **Max-power test:**
   1. Stop Play.
   2. In the code folder, open `src/ReplicatedStorage/Config.lua`.
   3. Search for `StudioMaxPower = false`, change it to `true` and save.
   4. Press Play and throw. **Can you reach Genesis Grove (zone 20)?**
   5. During a long flight to a new zone, tap after 2 s. It should land quickly.
   6. **Set it back to `false` afterwards.**
6. **Old saves:** saving only works in a published game, so this needs a published test place. Your plants and money should still be there, and the zones you had reached should count as found, with no cash paid again for them.
7. Open **Index**: all 20 zones are listed. Open **Plants**: once you've found all 7 plants of a zone it shows "ZONE BONUS +5%".

Stop here for your playtest. S18 isn't started.

## Playtest result

Passed: Selim, 2026-11-17 ("s17 and 18 passed"). S19 started: [[S19 Zone art]].
