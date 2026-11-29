---
tags: [roblox, siege-engine, throw-seeds]
---
# Balls and training

> [!info] S1 (Throw Seeds): the wrecking balls are now **seeds** (`Config.Seeds`: Basic, Sprouty, Golden, Crystal, Cosmic), drawn by `src/ReplicatedStorage/SeedModels.lua` (replaced BallModels; same way of working). The shop, pedestal and toast say Seed Shop. Inside the code and the saves they keep their old "Ball" names (`BallIndex`, `OwnedBalls`, `Balls`) so old saves still work. Crank training is unchanged until S6. See [[S1 Strip and reskin]].

The M4 code: the Ball Shop, crank station upgrades and crank training. Part of [[Siege Engine]], built in [[M4 Wrecking balls and crank training]]. Brief sections 8 and 8b.

## Server (the server decides every purchase, rep and boost)

**ShopServer** (`src/ServerScriptService/ShopServer.lua`)
- Buy any wrecking ball you can afford, without buying the ones before it. A new ball is equipped straight away. Equip any ball you own.
- The pedestal by your Ball Shop shows the **next** ball (the one after the best ball you own), drawn like the real ball. It's see-through until you can afford it, then turns solid and the price reads "BUY! $60". Own every ball and it says "ALL BALLS!".
- Upgrading the crank station swaps it in place for the next one (bigger and flashier) and moves the UPGRADE banner on to the one after. The banner says "MAXED!" at the Dragon Bone Crank.
- Prompts: "Ball Shop" on the stall counter and on the pedestal (opens the panel), "Upgrade" on the banner. Only the plot owner sees them.
- When a player leaves, their plot goes back to the Wooden Crank and the Iron Ball.

**TrainingServer** (`src/ServerScriptService/TrainingServer.lua`)
- Standing on the ring of the crank station **on your own plot** starts training. You can't train while carrying a critter ("Place your critter in your pen first!").
- Every turn of the wheel is one rep and gives the station's XP per rep (times the boost). Enough XP: level up, Crank Power +5. Stronger players crank faster.
- Every 8 to 15 seconds a 2x bubble is sent to your screen. Tap it within 3 seconds: XP per rep doubles for 10 seconds. Tap another while one is running: 4x (the 10 seconds start again).
- Training stops when you press STOP, walk off the ring, or go 15 minutes without touching the screen. After STOP you have to step off the ring and back on to start again.

**MapBuilder** (M4 additions): `SetStation(plot, n)` and `SetPedestal(plot, n)` rebuild those pieces in place. See [[MapBuilder]].

**PlayerData** (M4 additions): saves the balls you own, the equipped ball, your station, your Crank level and XP. See [[PlayerData]].

## Shared

- **BallModels** (`src/ReplicatedStorage/BallModels.lua`): how each ball looks. Rusty is plain, Iron is shiny steel, Spiked has spikes, Fire burns, Frost is ice with crystals and sparkles, Titan is gold with three crossing bands. Used by the slingshot, the flight, the shop cards and the pedestal.
- **GameMath** (M4 additions): Crank Power per level, XP per level, rep speed, the "next ball" and "next station". See [[GameMath]].
- **UiKit** (`src/ReplicatedStorage/UiKit.lua`): shared drawing helpers for the new screens (panel with magenta-purple header and red X, chunky outlined text, buttons).

## Phone scripts (they only show things and send taps)

- **ShopUi**: the Ball Shop panel (a card per ball: name, rarity tag, tier, luck, size, and Equipped / Equip / price), the "NEW BALL UNLOCKED!" toast, the "NEW EQUIPMENT!" toast with its Upgrade button, a big word and sparkle burst when you buy. Each toast shows once per ball or station per session.
- **TrainingUi**: the big red STOP button, the level bar under it ("Level 2  2/5"), "+1 XP" pops, "LEVEL UP!  Crank Power +5", the 2x bubbles with a shrinking ring, the "2x! 7s" timer, the wheel turning and the arms cranking (for everyone who's training), and the "still here" signal for the AFK stop.
- **Hud** (M4 addition): Crank Power with a crank icon, bottom left above the money.
- **LaunchVisuals / LaunchClient** (M4 additions): each ball's look in the slingshot and in flight, and its own landing effect (Iron: bigger dust, Spiked: cracks in the ground, Fire: fire burst with embers, Frost: ice shards, Titan: double gold shockwave). The camera backs off for bigger balls and the landing shake is a bit stronger. See [[Launch client scripts]].

## Messages (Game remote)

| From phone | What it asks |
| --- | --- |
| `BuyBall n`, `EquipBall n`, `BuyStation` | shop |
| `StopTraining`, `TapBubble id`, `Active` | training |

| To phone | What it shows |
| --- | --- |
| `BallBought n`, `StationUpgraded n` | the big word and burst |
| `Rep`, `LevelUp`, `Bubble`, `Boosted`, `TrainingStopped` | training screen |

Player attributes: `OwnedBalls`, `BallIndex`, `StationIndex`, `CrankLevel`, `CrankXp`, `CrankXpNeeded`, `CrankPower`, `Training`, `Boost`, `BoostEnds`.
