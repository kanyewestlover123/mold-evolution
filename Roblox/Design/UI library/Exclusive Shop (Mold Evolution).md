# Exclusive Shop (Mold Evolution)

Approved 2026-12-02. #ui #roblox

![[UI library - Exclusive Shop (Mold Evolution).png]]

The shop from [[Animated Shop UI tutorial]] copied 1:1 in layout and motion, with Mold Evolution content. Compared with the reference here: ![[UI library - Exclusive Shop side by side.png]]

**Recipe (sizes in Roblox pixels, estimated from the video)**
1. **Panel:** 820×530, #2B2B2B, black stroke 6.
2. **Header:** 712×96 rainbow with studs, "EXCLUSIVE SHOP" in Press Start 2P 40. **X button** 96×96, magenta gradient (#FF6CF5 to #D400D4).
3. **Basket badge:** 121×121 over the top-left corner. Wiggle.
4. **Featured card:** 792×222 rainbow with studs, clips its children.
   - Title "EXCLUSIVE EGG", Press Start 2P 28, with gleam.
   - Exclusive Egg 163×164 on the left, with spring.
   - Mini eggs fall behind everything.
   - Six odds tiles with their bottoms lined up: four 70×70 (20% each), one 100×100 (15%), one 126×126 (5%) with spinning rays behind the spore.
   - Buy row: three sets of a 40×40 magenta gift button plus a 150×40 lime price button with a pack tag (10x, 3x, 1x).
5. **Coin packs:** three 258×176 rainbow cards, each with an amount title, a coin pile, and a 222×38 lime price bar.
6. **Stud SHOP button** below the panel (recipe above).

**Content:**
- Exclusive Egg (`egg_exclusive`).
- Odds: Frost Bloom, Lava Puff, Mycelian, Moon Dust 20% each; Starling 15%; Void Sporeling 5%.
- Egg packs: 2,999 / 999 / 350 Robux.
- Coin packs: +100,000 / +200,000 / +500,000 coins for 99 / 199 / 299 Robux.

**Effects:**

| Effect | Where | Values |
| --- | --- | --- |
| Smooth | gift, price, coin cards, X, SHOP | hover 1.08, press 0.9 |
| Jump | gift icon | 8 px hop, done above clipping |
| Spring | Exclusive Egg | tilt 10°, follows the cursor, 1.05 scale on hover |
| Spin | rays behind the 5% tile | 50°/s (estimated) |
| Gleam | card title | 3 s sweep, 2 s pause, width 0.22 |
| Wiggle | basket badge | 12°, rests 2 s (estimated) |
| Fall | featured card | 12 mini eggs, 6 s, transparency 0.75 |

**Roblox build:** [[Shop UI tutorial effects demo.client.luau]]. Art is placeholders named by manifest ID, loaded through `Assets.get(id)`.

**Preview:** [[Shop UI tutorial effects preview.html]] through the `vault-static` launch entry.

**Pictures:** spore cutouts, the egg stand-in and the coin are in `design/figcraft/assets/shop/`.

**Before it goes in the game:**
- The Exclusive Egg picture is a stand-in (Egg 3 tinted gold) until the real egg is modelled.
- **Lord has to agree first.** The design doc fixes the game at 3 eggs and has no coin packs among the Robux products. Change the design doc first, then the manifest, then the code.

Related: [[UI library]], [[References]], [[S13 stud UI and juice]], [[Throw Seeds for Plants]]
