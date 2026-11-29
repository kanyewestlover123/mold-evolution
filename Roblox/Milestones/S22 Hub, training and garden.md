# S22 Hub, training and garden (Claude), 2026-11-17

#roblox #throw-seeds #milestone

**Passed by Selim on 2026-11-17.** Along with the pass, Selim asked for a faster walk, because walking to a far garden was annoying. That is done in [[S23 Every menu and the HUD]] (walk speed 16 → 22, `Config.Player.WalkSpeed`).

Plan: [[S17-S24 Twenty zones and 1000x cooler plan]] (S22: matrix rows 1, 2 and 8). This also covers the changes you asked for when you passed S21.

The code is in the worktree `Codex/Roblox-collaboration/Claude`, on branch `claude/s17-twenty-zones`. **Nothing is committed, pushed, merged or published.** Code notes: [[S22 hub, training and garden code]].

## Your changes (from the S21 pass)

| You asked for | What changed |
|---|---|
| **Slower climb after zone 1** (1–2 min for zone 1, then about 4, 7, … minutes per zone) | Throw Power levels now cost more XP early on, and the extra fades out by level 500. The test player leaves zone 1 at **1.6 min**, spends **3.9 min** in zone 2, **6.2 min** in zone 3, then 10, 8, 12, 24, 29, 36 … minutes per zone. From about zone 13 it joins the old long-term curve, so zone 20 is still roughly where it was (about 43 hours). The money each zone pays is unchanged; you just get there later. Level 1 now needs 15 XP (was 6). |
| **Garden expansion should be expensive** | Five expansions, each +2 plants: **$5M, $250B, $5Qi, $20Oc, $20Ud**. The test player buys them at about 23 min, 51 min, 2 h 10, 4 h 40 and **9 hours**. All five prices are in `Config.Pen.ExpandPrices`. The Expand Garden sign now shows short money ("$5M", not "$5000000"). |
| **Start with 8 plants, max 18** | `Config.Pen.StartSlots = 8`, `MaxSlots = 18`. |
| **Plants don't roam the garden** | Two causes: plants froze during every weather event (weather is on about half the time), and they only wandered 7 studs from their box. Now they walk the **whole garden** (they pick open spots away from other plants), and they only dance for 4 seconds out of every 12 during weather. |
| **Teleport home after a throw** | When your throw's reveal ends (or you skip it), you're put back inside your own garden gate, facing in, so you can plant right away. |
| **3D plants in the Plants panel** | Every plant card in My Plants shows a little 3D model of the real plant (with its colour mutation, weather and aura) instead of the flat icon. If a 3D model ever fails, the old icon shows instead. |
| **Training throw needs work** | Done as part of S22 (below). |

## S22: what was built

**Training**
- The thrown object is smaller (it used to hide the dummy) and the dummy stands a bit further away.
- The trainer now throws **along the walkway**, not at your garden fence, so the camera doesn't stare at your plants through the fence.
- **Every trainer has its own thrown object** (before, trainers 6–15 reused the first five): pineapple, jackfruit, ice boulder, lava rock, giant gumball, geode, gear, meteor, moon rock and a world seed with a gold ring.
- The dummy reacts: a normal hit wobbles it, a **crit rep** spins it, and a level-up knocks it flat and it springs back up.
- **Crit reps:** 1 rep in 20 is a crit worth 5× XP (the server rolls it). You see "x5 REP!", a shockwave and sparkles.
- **Level-up:** "THROW POWER" counts up over the bar. Every **25 levels** is a milestone with a big gold "LEVEL 50!" banner, extra confetti and your character's cheer (the cheer now only plays on milestones, so it isn't constant).
- 2× bubble: tapping bubbles in a row builds a "COMBO x3" counter.
- The trainer's floating "Acorn Toss +1 XP / rep" label hides while you're training, so it no longer sits behind the STOP button.

**Hub**
- **First-join swoop:** the first time you join, the camera flies in over the valley to the hub (3 s, tap to skip).
- **The hub has things happening:** 3 turning windmills, 2 waterfalls down the back cliff with splash pools, butterflies, birds circling overhead, bobbing flower beds, and arrows on the walkway that light up toward the throw spot.
- **Seed monument** next to the throw spot: a gold statue of the commonest plant from your best zone, on a stone base with "BEST ZONE: …" on it. It changes when you reach a new zone.
- **Winners' podium** under the LONGEST THROW board: the top 3 players stand on it as **gold, silver and bronze statues of their own avatars**, with "#1 name" on the step. It updates with the board (once a minute).
- The Zone Map board was already built in S19.

**Garden**
- **Showcase:** your best plant (most $/s) stands on a small gold-topped stand just outside your gate with "BEST: name" and its $/s, so visitors see it.
- **Border flowers** along the inside of your fence, in your best zone's colours (they change when you reach a new zone).
- Your 3 rarest kinds of plant (for their zone) roam on a little gold pedestal.
- When you plant something new, your other plants turn to look at it for a few seconds.
- The "+$" pops over your plants are bigger for your richest plants.

## What to test (Studio Play)

1. **Pacing:** start fresh. You should get out of zone 1 in about 1–2 minutes, then zone 2 should take a few minutes and zone 3 longer. Tell me if it feels too slow or too fast.
2. **Garden:** you start with 8 boxes. The Expand Garden sign says **$5M**. Plants should wander all over the garden, not stand by their boxes.
3. **Throw:** after your plant is revealed you should land back **inside your own gate**, facing in.
4. **Plants panel:** open Plants. Each card shows a 3D plant.
5. **Training:** stand on the trainer. The dummy should be easy to see, the throw goes along the walkway, and there's no label behind the STOP button. Watch for a "x5 REP!" crit (1 in 20). Level up a few times and watch "THROW POWER" count up. Tap 2× bubbles in a row for the combo.
6. **Hub:** windmills, waterfalls, butterflies, birds and walkway arrows. The gold monument by the throw spot. After a throw, wait up to a minute and your **gold avatar statue** should stand on the podium under LONGEST THROW.
7. **Garden extras:** your best plant on the stand outside your gate, the border flowers, gold pedestals under rare plants.
8. **First-join swoop:** only plays the first time a player joins. In Studio, it plays on every Play because saving is off.

## Checks done

- `rojo build`, check.luau and **all 33 test suites** pass, including the new `tools/s22_test.luau` (pacing per zone, garden 8/18 and prices, roaming, send home, 3D portraits, crits, milestones, 15 thrown objects, hub, podium and showcase).
- Seen live in Studio Play: the swoop with windmills, waterfalls and birds; the seed monument; a real throw that sent me back inside the gate; the podium with a gold statue and "#1" name; the showcase and border flowers; the training view; and all 10 new thrown objects. Screenshots are in `References/Images/S22/`.
- The showcase first stood too tall and crowded the seed-for-sale stand next to the gate. I made it smaller and lower.

## Things to know (changes to earlier systems you asked for)

- Economy: the XP curve changed (level 1 needs 15 XP; early levels cost more). Money per zone is the same, but you reach each zone later, so money at 2 hours is lower than in S21.
- Garden: 8 to 18 plants (was 6 to 30), new expansion prices, and the "expand your garden" quest moved later (after the 5th zone goal), because $5M isn't affordable early.
- Training: the trainer throws along the walkway; the cheer only plays on milestone levels.
- Plants dance less during weather (4 s out of 12) so they roam.

## Questions for you

1. **Extra Garden Slots pass:** it still adds +6 on top of 18 (so 24). Keep it, or change it?
2. In the test, zone 6 is a little quicker than zone 5 (8 min after 10 min). Everything else climbs. Fine, or should I smooth it?
