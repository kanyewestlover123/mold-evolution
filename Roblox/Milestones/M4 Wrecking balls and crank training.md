---
tags: [roblox, siege-engine, milestone]
---
# M4. Wrecking balls and crank training

Status: **Built, waiting for playtest** (2026-11-13)

Brief: sections 8 and 8b. See [[SIEGE_ENGINE_BUILD_BRIEF|Build brief]]. Builds on [[M3 Castles and critters]]. Code notes: [[Balls and training]].

## What was built

**Wrecking balls (luck)**
- **Ball Shop panel**, opened from the Ball Shop stall or the pedestal on your plot. One card per ball: a 3D picture of the ball, its name, a rarity tag, tier, Luck and size, and an **Equipped**, **Equip** or price button (green when you can afford it). You can buy any ball you can afford without buying the ones before it. A new ball is equipped straight away.
- **Pedestal:** the next ball (the one after your best ball) sits on it, see-through until you can afford it, then solid with "BUY! $60" over it.
- **"NEW BALL UNLOCKED!"** slides in at the top when you can afford the next ball.
- **All 6 balls look different** in the slingshot and in flight: Rusty (dull), Iron (shiny steel), Spiked (spikes), Fire (on fire), Frost (ice with crystals and sparkles), Titan (gold with three bands). Each is bigger than the last (Titan is 4 times the Rusty Ball).
- **Each ball lands differently:** Iron makes a bigger dust cloud, Spiked cracks the ground, Fire bursts into flames and embers, Frost shatters into ice shards, Titan sends out a double gold shockwave. Bigger balls shake the screen a bit harder, and the camera backs off so a big ball doesn't fill the screen.

**Crank training (distance)**
- **Walk onto the ring** of the crank station on your plot and training starts by itself. You face the wheel and crank it. Every turn of the wheel is one rep and gives XP ("+1 XP").
- **Big red STOP button** at the bottom middle, with the **level bar** under it ("Level 2  2/5").
- **LEVEL UP!  Crank Power +5** pops at the top. **Crank Power** shows bottom left with a crank icon, and it sets how far you shoot.
- **The crank turns faster** as your Crank Power rises.
- **2x bubbles:** every 8 to 15 seconds a round "2x" bubble pops up somewhere on screen. Tap it within 3 seconds (a ring around it shrinks to show the time) for double XP for 10 seconds, with a sparkle burst and a "2x! 7s" timer next to the bar. Tap another while it's running: 4x. Missing one costs nothing.
- **UPGRADE banner:** stand near it and press **Upgrade** to buy the next station. It swaps in place for a bigger, flashier one, with a burst of sparkles. The banner then shows the one after (and "MAXED!" at the end).
- **"NEW EQUIPMENT!"** slides in at the top with an **Upgrade** button when you can afford the next station.
- Training stops if you press STOP, walk off the ring, or don't touch the screen for 15 minutes.
- **Saved:** balls owned, equipped ball, station, Crank level and XP.

Checked outside Studio with Lune: all scripts compile, all 138 checks pass (ball and station prices, luck and sizes match the brief, levels, "level 3 + a Green shot reaches Forest", the "next ball" rules, bubble and boost numbers), and every station, pedestal and ball builds.

## Things to know (my calls, tell me if you want them different)

- **Shop cards show Luck, not damage.** The brief's section 8 says "damage", but since the M3 playtest balls only give luck (11d), so the card shows Luck and size.
- **Rarity tags on balls** (Common for Rusty up to Mythic for Titan) are my addition, so the cards have the rarity the brief asks for. Change them in `Config.WreckingBalls` (`Rarity`).
- **Stacking 2x:** a second bubble while one is running makes it 4x and starts the 10 seconds again. When the time runs out it goes straight back to normal.
- **After STOP**, step off the ring and back on to train again (otherwise you'd start again the moment you let go of STOP).
- **No training while carrying a critter** ("Place your critter in your pen first!"), same as the slingshot. The brief doesn't say either way.
- **Only you see the shop and Upgrade buttons on your plot.** Other players see your station and pedestal but can't use them.
- **The pedestal ball is never wider than 7 studs** (`Config.Map.PedestalBallMax`), so the Frost and Titan Balls don't poke into the Ball Shop stall. In the slingshot and in flight they're full size.
- **Each toast shows once per ball or station per session.** If you can already afford something when you join, you get the toast once.
- **The castle HP question from 11c is gone:** castles have no HP since the M3 playtest, so nothing to fix.

## Training speed (first guess, all in Config)

Level 1 needs 5 XP, each level needs 10% more, each level is +5 Crank Power. Minutes of training to reach each zone with a Green shot, without 2x bubbles (catching every bubble makes it almost twice as fast):

| Zone | Crank Power | Level | Wooden | Iron | Steel | Gold | Dragon Bone |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Forest | 27 | 3 | 0.2 | 0.1 | 0.1 | 0 | 0 |
| Desert | 78 | 13 | 1.7 | 0.9 | 0.5 | 0.3 | 0.2 |
| Snow | 145 | 26 | 7 | 3.6 | 1.9 | 0.9 | 0.5 |
| Volcano | 229 | 43 | 32 | 16 | 8.3 | 3.5 | 1.6 |
| Cloud | 334 | 64 | 181 | 91 | 46 | 18.5 | 7.6 |

So the station upgrades really matter: Volcano is out of reach without at least a Steel Crank, and Cloud really needs the Gold or Dragon Bone Crank. Money is the gate there, and that depends on critter incomes, which we can tune after this playtest.

## What to test

Rojo picks up the changes by itself. There are **six new scripts** (ShopServer, TrainingServer, BallModels, UiKit, ShopUi, TrainingUi), so if anything looks old: close the black Rojo window, double-click **Start Siege Engine.bat** again, then in Studio click **Plugins > Rojo > Connect**.

**To test the expensive balls and stations without grinding:** in Studio, open **ReplicatedStorage > Config**, find `Config.Testing` near the bottom, and change `StudioMoney = 0` to `StudioMoney = 10000000`. Press Play and you'll have $10M. This only works in Studio, never in the real game. Set it back to 0 when you're done.

The brief's questions: **does each new ball feel stronger, not just bigger numbers? Is training fun to sit in for a minute, with the 2x bubbles keeping you watching?**

Press **Play** and:
1. Look at the HUD: bottom left should show your **Crank Power (20)** with an orange crank icon, above your money.
2. Walk onto the glowing ring of the crank station on your plot. Do you turn to face the wheel and start cranking? Does the wheel spin? Do you see "+1 XP", the red **STOP** button and "Level 1  0/5"?
3. Keep training to level 3. Does **LEVEL UP!  Crank Power +5** pop each time, and the Crank Power number go up?
4. Wait for a **2x** bubble (8 to 15 seconds) and tap it. Sparkles, "2x! 10s" by the bar, "+2 XP" pops in yellow? Tap a second one while it's running: 4x? Let one go: it should just fade.
5. Press **STOP**. Training ends. Step off the ring and back on: it starts again. Also try just walking off: it stops.
6. Go to the launch pad and fire a Green shot. At level 3 it should now reach **Forest**.
7. Catch critters until you have $50 (or use the Studio money). "NEW EQUIPMENT! Iron Crank" with an **Upgrade** button should slide in at the top. Press it: the station swaps for the Iron Crank with sparkles, and the banner moves on to the Steel Crank. Try the banner's own **Upgrade** button too.
8. Get $60: "NEW BALL UNLOCKED! Iron Ball". The Iron Ball on the pedestal should turn solid with "BUY! $60".
9. Walk to the Ball Shop stall and press **Ball Shop**. Buy the Iron Ball. Does the card say "Equipped"? Go fire: is the ball shinier and bigger in the slingshot and in flight?
10. With Studio money: buy each ball in turn and fire with it. Spiked should crack the ground, Fire burst into flames, Frost shatter into ice, Titan send a gold shockwave. Does each one **feel** stronger? Is the camera OK with the Titan Ball?
11. In the shop, tap **Equip** on an older ball. Does the slingshot use it?
12. Phone check (Test tab, pick a phone): STOP button, 2x bubbles, the Upgrade button on the toast and the shop buttons easy to hit with a thumb? Still smooth while training?
13. Two players (Test tab, **Clients and Servers**, 2 players): can you see the other player cranking their wheel? You should **not** see a Ball Shop or Upgrade button on their plot.
14. Optional, with saving on: stop, play again. Same level, station and balls?
