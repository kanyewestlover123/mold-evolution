---
tags: [roblox, throw-seeds, milestone]
---
# Economy and HUGE mutants (2026-11-18)

Selim asked: "something about it doesnt make me want to keep playing ... getting a good rare plant is rarer than id like, in tffa id be excited often because the rare animals or mutations showed alot more often ... this game feels too grindy, i want players to feel rewarded ALL the time in the first 30 minutes, ESPECIALLY in the first 5 minutes". Then: "all the mutated plants have to feel and look HUGE".

## Selim's choices (asked before building)
- **Zone pace:** zones a bit sooner. Zones 3 to 8 come about 25% earlier. Trainer prices stay the same.
- **First throws:** guarantees, with nothing on screen that says so. Throw 1 is Rare or better and Big. Throw 2 is Epic or better. Throw 3 is Gold. Throw 5 is Legendary or better. Beginner Luck fades over the first 30 throws, also hidden.
- **Mutant size:** Big is 3x, and the rarer mutations go up to 5x.
- **Skills:** roblox-code, roblox-vfx, roblox-ui, roblox-animation.

## What was wrong
Luck barely changed what you got early on. In zone 1 with the Basic Seed, a Rare or better came on about 1 throw in 13, and a mutation on about 1 in 10. A new player saw almost nothing exciting in the first 5 minutes, and money was slow because rare plants pay the most.

## What was built
- **Rarer plants come much more often, in every zone.** A new odds table (`Config.Rolls.StepOdds`) makes each rarer step more likely. Luck's strength (`LuckPower`) was lowered to match, so the very best odds at the highest luck stay where they were: the top plant is at most 1.82%, and Secret at most 0.385%. The late game isn't any easier.
- **Mutations are much more common:** Big about 1 in 5 (was 1 in 10), Gold 1 in 20 (was 1 in 100), Rainbow 1 in 100 (was 1 in 1,000), Diamond 1 in 667 (was 1 in 10,000), Galaxy 1 in 3,333 (was 1 in 50,000).
- **Beginner Luck** (`Config.BeginnerLuck`): throw 1 has 1.6x luck on each rarity step, and it fades a little each throw until it's gone at throw 31. It applies only to the throw's own plant, never to +1 Seed or packs.
- **Starter Throws** (`Config.StarterThrows`): the guarantees above. The plant is still picked fairly among the plants that good, and its "1 in X" is the real odds.
- **HUGE mutants.** Every mutation now makes the plant 3x to 5x bigger (`Scale` on each mutation in `Config.Mutations`; weather mutations too). Big is 3x, Gold 3.4x, Rainbow 4x, Diamond 4.5x and Galaxy 5x. A plant with a mutation and a weather mutation takes the bigger one, x1.15. Past 10x the normal size it grows more slowly (`HugeCap`), so nothing gets silly.
- **The pump-up reveal** (`Config.HugeReveal`): a mutated plant grows at its normal size and opens its eyes. Then it **pumps up in 3 beats** to its full size. Each beat has a ground thump: screen shake, a dust ring and soil cubes. It bounces once and settles. On the last beat a yellow **HUGE!** stamp slams on with "x3.4 SIZE" under it. The camera backs off only half as much as the plant grows and sinks lower, so the plant towers over you. The aura and sparkles appear after the pump, at the full size.
- **Garden:** a mutated plant may be up to 30 studs wide before the garden shrinks it (`GardenMaxWidthMutated`; other plants stay at the old limit).

## What a new player gets now (150 simulated players, real rolls)
| | Before | Now |
|---|---|---|
| First 5 min: Rare or better | 10% of throws | 84% |
| First 5 min: mutated | 11% | 64% |
| First 30 min: Rare or better | 12% | 44% |
| First 30 min: Epic or better | 3% | 24% |
| First 30 min: Legendary or better | 0.8% | 12% |
| First 30 min: mutated | 10% | 35% |
| Has a Legendary by minute 10 | not measured | every player |
| Money per second at 5 min | about $53 | about $1.7K |

Zone arrival times: Berry Forest 1.6 min, Cactus Desert 5.1, Tropic Jungle 9.1, Frost Peaks 15.4, Lava Gardens 23.3, Sky Garden 33.7, Autumn Orchard 58 (was 66). Zone 20 still takes about 43 hours, so the long game is unchanged.

## Checks
- rojo build and all 38 test files pass. The new `tools/economy_rewards_test.luau` checks the odds caps, Beginner Luck, every starter throw (4,000 rolls each), the new-player numbers above, and the pump-up frame by frame at 60 and 30 fps (no pop bigger than 1.27x in one frame at 60 fps).
- Older tests that pinned the old numbers were updated to the new design (old values kept in comments).
- selene found one real bug (the HUGE! stamp was used before it existed in one spot). Fixed. No new warnings. stylua: the new lines are formatted.
- **Live in Studio:** the six changed scripts were copied in and match the files byte for byte. In Play (saving is off in Studio, so it was a brand-new player), **throw 1 gave a Rare (Rosy Nibble), and with the test switch it was Gold at 3.4x its normal size**. No errors in Output.
- **Not seen with eyes:** Studio's window was hidden, so it stopped drawing and screenshots failed. The pump-up, the stamp and the camera are checked by numbers only. Your playtest is the real check.

## What to test (Selim)
Studio's scripts already have the change (Rojo wasn't connected). To keep it, press **Ctrl+S** in Studio, or click **Connect** in the Rojo plugin.
1. Press **Play**. Studio doesn't save progress, so you're a new player each time.
2. Throw 5 times. Throw 1 should be Rare or better and Big, throw 2 Epic or better, throw 3 Gold, and throw 5 Legendary or better.
3. Watch a mutated plant grow. Does it pump up in 3 thumps, with HUGE! at the end? Does it feel huge? Is the camera OK, and can you still see the whole plant?
4. Keep playing for 5 to 10 minutes. Does it feel rewarding? Are you excited often? Does money come quickly enough?
5. Put a mutated plant in the garden. Does it look big there without covering the other boxes?
6. To see a rarer mutation's reveal: in **ReplicatedStorage > Config**, find `StudioMutation = ""` near the bottom and put `"Galaxy"` or `"Diamond"` between the quotes. Set it back to `""` afterwards.
7. Phone check: on the **Test** tab pick a phone and press Play. Is HUGE! readable without covering the buttons?

Every number is in Config: `Config.Mutations` (Chance, Scale), `Config.Rolls.StepOdds` and `LuckPower`, `Config.BeginnerLuck`, `Config.StarterThrows`, `Config.HugeReveal`, and `Config.PlantSize` (HugeCap, MutationStack, GardenMaxWidthMutated).

## Skills used
- **roblox-code:** all four gates (rojo build, lune tests, selene, stylua). The server decides every roll; the client only shows things.
- **roblox-vfx:** the beat effects (dust ring, soil cubes, shake) are built from the existing Juice effects, with no new glow. The aura goes on after the pump, because scaling a model also scales anything already on it.
- **roblox-animation:** the pump-up curve is checked frame by frame at 60 and 30 fps (no pops, the beats in order, exactly full size at the end).
- **roblox-ui:** the HUGE! stamp uses the game's own label style (bright yellow and white with a dark outline, no neon), sized as a share of the screen so it fits phones.
- Not used: roblox-map, 3d-model, texture-gen and sfx (no map, models, textures or sounds changed), and the orchestrator, create-game and setup (not a full build).

## Later, if wanted
- Weather mutations still come on 1 plant in 4 during an event. They could be tuned the same way.
- The "LUCK" labels by the throw counter use the old thresholds. They still read fine, but they could be re-tuned to the new odds.

## Where
Worktree `Codex/Roblox-collaboration/Claude`, branch `claude/s17-twenty-zones`, **uncommitted**. Before copies of every changed file are in `build/economy-rewards-before/`. Code: [[Economy and HUGE mutants code]].

## Playtest results
(waiting for Selim)
