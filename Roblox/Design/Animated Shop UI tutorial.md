---
tags: [roblox, ui, reference, tutorial, figma, animation]
---
# Animated Shop UI tutorial

> **Reference only.** Copy the techniques and the feel, not the creator's exact design. Mold Evolution's shop uses our own art, items and prices.

## Source

| | |
| --- | --- |
| Title | "Roblox Shop UI That Animates Itself" (YouTube Short) |
| Creator | phoxik (@phoxik) |
| Link | https://www.youtube.com/shorts/H3KeeuUxFAY |
| Uploaded | 2026-10-27 |
| Length | 59.8 s, 576×1024, 30 fps |
| Added to the vault | 2026-12-02 |
| Local video | [[References/Videos/Shop UI tutorials/Ref - Animated Shop UI.mp4]] |
| Captions | [[References/Videos/Shop UI tutorials/Ref - Animated Shop UI.en.vtt]] (YouTube auto-captions, saved as downloaded) |
| SHA-256 | `34f85be79e04f89b9c2d05409c55440fa772aa8b102022253ebe115348ac56d4` |

The video promotes the creator's Framewisp plugin: each animation is a name tag on a Figma layer that the plugin turns into Roblox code. The effects table below says how to build each one natively, so we don't depend on the plugin. The shop's static design isn't built step by step in this video. Its look is described from the frames.

## The finished result

An "EXCLUSIVE SHOP" panel:

- **Header:** a rainbow header bar with pixel lettering, a pink basket badge hanging off the top-left corner, and a red-pink X close button on the right.
- **Featured card ("PREMIUM LUCKY BLOCK"):** a hot rainbow card with a big lucky block on the left and a row of lock icons with odds (20%, 20%, 20%, 20%, 15%, 5%). Each lock has buy rows underneath: a magenta gift button plus a Robux price (2999, 999, 350) and a tilted "10x / 5x / 1x" tag.
- **Bottom row:** three rainbow cash cards ("+100,000 CASH", "+200,000 CASH", "+500,000 CASH"), each with a cash-stack picture and a lime price bar (99, 199, 299).
- **Frame:** the whole panel sits in a dark grey frame with a black outline.

Everything moves on its own: the gift button hops, rays spin behind the 5% lock, light sweeps across the title, the lucky block leans toward the cursor, the basket swings, and small lucky blocks rain down inside the cash cards.

![[Ref - Animated Shop UI 1 finished layout.png|300]] ![[Ref - Animated Shop UI 9 finished in game.png|300]]

## What's said and shown (timestamped)

Spoken words are paraphrased. The full auto-captions are in the `.vtt` file above.

| Time | Voice-over (paraphrased) | Shown on screen |
| --- | --- | --- |
| 0:00–0:05 | Whole shop animated with seven tags | In-game shop, camera panning. Pinned text: "FREE plugins: framewisp.com / Discord: framewisp.com/discord", "⚠ without writing code yourself ⚠" |
| 0:05–0:07 | (no line) | Same design in Figma |
| 0:07–0:12 | Smooth on the gift button for hover and press | Gift button **40×40** selected. Tag `_smooth` on "Group 115". Plugin text: grows on hover, shrinks on press, with sounds |
| 0:12–0:16 | Jump on the gift icon, hop above clipping | Tag `_jump` on "Gift Box Flat Black 1": Hop above clipping **Above clipping** (from Respect clipping), Turn during hop **0°**, Hop height **8 px**, Delay after hover **0 s** |
| 0:17–0:22 | Spin the light rays behind the lock | 5% lock card. Rays layer **126×126** ("Rectangle 53"). Tag `_spin`, section "Rotation" (speed field cut off) |
| 0:22–0:29 | Gleam on the title, sweep time 3 s | Text "PREMIUM LUCKY BLOCK", Press Start 2P, Regular, **24**. Tag `_gleam`: Sweep time 0.8 → **3** s, Pause between sweeps **2** s, Wave width **0.22** |
| 0:29–0:35 | Spring on the lucky block so it follows the cursor | Lucky block **163×164** ("Rectangle 56"). Tag `_spring`, "Spring interaction": Pointer tilt **10°**. Plugin text: grows gently and darkens on hover, follows the pointer with damped rotation and a small held movement, press impulses by side, soft release |
| 0:35–0:41 | Wiggle on the basket so it swings | Basket **121.43×121.43** ("Rectangle 44"). Tag `_wiggle`: Swing angle **12°** (interval cut off). Plugin text: swings side to side, settles, repeats at an interval |
| 0:41–0:50 | Fall on the rainbow card, upload a lucky block picture | Card **689×180** ("Rectangle 46"). Tag `_fall`, "Falling images": What falls 0/4 → 1/4 (lucky block picture), Copy count **12**, Fall duration **6 s** (slight speed variation), Copy transparency **0.75** |
| 0:50–0:54 | Open convert, press convert to Roblox | "Export to Roblox", 111 images, "Convert to Roblox" |
| 0:54–0:60 | Every effect works in Roblox without code | In-game shop with all effects running |

Other plugin tags seen in its search list but not used: `_grid`, `_scroll`, `_squish`, `_select`, `_swing`, `_pop`, `_unfold`.

## Recipe

### A. Static shop layout (estimated from frames; there are no build steps in the video)

1. **Panel frame.** Dark grey (#3A3A3A, estimated) rectangle with a 4 px black outline. Content inset about 12 px.
2. **Header bar.** Full width, about 70 px tall. Fill: a saturated rainbow linear gradient (red → orange → yellow → green → cyan → blue → magenta) with a faint stud overlay (the same trick as [[Stud Shop Button tutorial]] step 8). Black 3 px outline. Title "EXCLUSIVE SHOP" in Press Start 2P, white, 3 px black stroke, about 36 px.
3. **Close button.** Square about 60×60 at the header's right end, red-to-pink gradient, white "X" with a black stroke.
4. **Basket badge.** About 121×121 basket image hanging off the panel's top-left corner, rotated about -10° (estimated).
5. **Featured card.** About 689 px wide. Rainbow gradient (hot reds on the left, cool blues on the right), black outline. Title "PREMIUM LUCKY BLOCK", Press Start 2P 24, white with a black stroke.
   - Left: a lucky block image, 163×164.
   - Right: six lock tiles (odds labels 20/20/20/20/15/5%). The 5% tile is larger, with a spinning ray burst (126×126) behind the lock.
   - Under the tiles: buy rows. Each has a magenta 40×40 gift button, a Robux price pill (2999, 999, 350) and a tilted "10x / 5x / 1x" tag.
6. **Cash cards.** Three cards, each about 210×180 (the tagged container is 689×180 across all three). Each is a rainbow gradient with a stud overlay, a "+N CASH" title, a cash-stack image, and a lime-to-yellow price bar with a Robux icon and price.

### B. Animations (values shown in the video)

| Layer | Tag | Settings shown |
| --- | --- | --- |
| Gift button group (40×40) | `_smooth` | Hover grow and press shrink. Scales not shown here; the [[Stud Shop Button tutorial]] uses 1.08 / 0.9 |
| Gift icon inside the button | `_jump` | Above clipping. Turn 0°. Height 8 px. Delay 0 s |
| Ray burst behind 5% lock (126×126) | `_spin` | Continuous rotation around the centre. Speed not visible |
| Title "PREMIUM LUCKY BLOCK" | `_gleam` | Sweep 3 s. Pause 2 s. Wave width 0.22 |
| Lucky block (163×164) | `_spring` | Pointer tilt 10°. Damped follow, hover grow and darken, press impulse |
| Basket badge (121×121) | `_wiggle` | Swing angle 12°. Repeat interval not visible |
| Cash card container (689×180) | `_fall` | 1 picture (lucky block). 12 copies. 6 s fall. Copy transparency 0.75 |

## Layer stack (bottom to top, estimated from frames)

| # | Layer | Notes |
| --- | --- | --- |
| 1 | Panel frame | Dark grey, black outline |
| 2 | Header bar | Rainbow gradient + stud overlay, black outline |
| 3 | Title text | "EXCLUSIVE SHOP", pixel font, black stroke |
| 4 | Close button | Red-pink square, white X |
| 5 | Featured card background | Rainbow gradient, outline |
| 6 | Ray burst (`_spin`) | Behind the 5% lock, clipped to its tile |
| 7 | Lock tiles + odds labels | |
| 8 | Lucky block (`_spring`) | |
| 9 | Buy rows: gift button (`_smooth`) → gift icon (`_jump`, above clipping), price pill, multiplier tag | |
| 10 | Card title (`_gleam`) | |
| 11 | Cash cards: background → falling lucky blocks (`_fall`, behind content) → cash image → title → price bar | |
| 12 | Basket badge (`_wiggle`) | Topmost, hangs outside the panel |

Key frames:

![[Ref - Animated Shop UI 2 smooth on gift button.png|200]] ![[Ref - Animated Shop UI 3 jump above clipping.png|200]] ![[Ref - Animated Shop UI 4 spinning rays behind lock.png|200]]
![[Ref - Animated Shop UI 5 gleam on title.png|200]] ![[Ref - Animated Shop UI 6 spring follows cursor.png|200]] ![[Ref - Animated Shop UI 7 wiggle basket.png|200]]
![[Ref - Animated Shop UI 8 falling blocks in rainbow card.png|200]]

## Effects table: building each one natively in Roblox

| Effect | What it does | Settings in the video | Native Roblox build |
| --- | --- | --- | --- |
| Smooth | Button grows on hover, shrinks on press, eases back | Hover and press, with sounds | `UIScale` on the button. Hover: TweenService to 1.08 (0.12 s, Quad Out). Press: 0.9 (0.08 s). Release: back to hover or 1 (0.15 s, Back Out). Hover is mouse-only, so phones only get the press. |
| Jump | Icon hops once on hover and can rise past its clipped parent | Above clipping, 0° turn, 8 px, 0 s delay | Tween the icon's Position up 8 px (0.12 s, Quad Out), then down (0.18 s, Bounce Out or Quad In). To go "above clipping", reparent it during the hop to a non-clipping overlay frame at the same AbsolutePosition, then put it back after landing. Ignore new hovers while a hop runs. |
| Spin | Continuous rotation of a ray image | Speed not shown (looks about 1 turn every 6–8 s, estimated) | `RunService.RenderStepped` (or a looping tween): `rays.Rotation = (rays.Rotation + dt * 50) % 360`. Rays are an `ImageLabel` inside a frame with `ClipsDescendants = true` so they stay inside the tile. GUI rotation doesn't clip correctly inside a rotated parent, so keep the parent unrotated. |
| Gleam | A light band sweeps across text and its outline | Sweep 3 s, pause 2 s, width 0.22 | `UIGradient` on the `TextLabel` (and one on its `UIStroke`). Color: white everywhere. Transparency keypoints (0, 1), (0.39, 1), (0.5, 0), (0.61, 1), (1, 1) for a 0.22-wide band. Loop: tween Offset X from -1 to 1 over 3 s (Linear), wait 2 s, reset. The band brightens the text; on white text, tint it pale yellow so it shows. |
| Spring | Object leans toward the cursor with damping, grows and darkens slightly on hover | Pointer tilt 10° | Every frame, read the mouse offset from the object's centre (`UserInputService:GetMouseLocation()` minus GUI inset). Target rotation = clamp(dx / halfWidth, -1, 1) × 10°. Target offset = a few px toward the cursor. Integrate with a critically damped spring (stiffness about 200, damping about 2×√stiffness, estimated) or lerp with `1 - exp(-12·dt)`. Hover: `UIScale` to 1.05, darken with `ImageColor3` about 0.9. Phones have no cursor, so use a press tilt only. |
| Wiggle | Swings side to side, settles, waits, repeats | Swing angle 12° | Rotation sequence +12° → -10° → +6° → -3° → 0 (each about 0.1 s, Sine InOut), then wait about 2 s (estimated) and repeat. Set `AnchorPoint` to the pivot (0.5, 0 for a handle swing, or the centre). |
| Fall | Small copies of a picture rain down inside a card, behind content | 1 picture, 12 copies, 6 s, transparency 0.75 | Card frame with `ClipsDescendants = true`. Spawn 12 `ImageLabel`s at random X, staggered start Y above the top. Each tweens Position Y from -size to card height + size over 6 s × random(0.85–1.15), Linear, with slight rotation, `ImageTransparency` 0.75 and ZIndex below the card's content. On completion, respawn at the top with a new X. Size 20–32 px (estimated). |

## Rebuilding the static parts in Roblox

| Figma part | Roblox |
| --- | --- |
| Rainbow header and card fills | `UIGradient` with a 7-key ColorSequence (Roblox allows up to 20 keypoints), Rotation 0 for left-to-right |
| Stud overlay on bars and cards | Tiled `ImageLabel` (`ScaleType = Tile`, 64–128 px tile) at `ImageTransparency` about 0.7 |
| Black outlines | `UIStroke` Thickness 3–4, `ApplyStrokeMode = Border` |
| Rounded tiles and pills | `UICorner` (4–8 px on tiles, 0.5 scale on pills) |
| Pixel titles | `TextLabel` with `Font.new("rbxasset://fonts/families/PressStart2P.json")`, white, `UIStroke` 3 px black (Contextual) |
| Item pictures (lucky block, basket, gift, cash stack, locks) | Exported PNG `ImageLabel`s. Keep each under 1024×1024 and export at 2× of the on-screen size (a 163 px block → 326 px) |
| Ray burst | Exported PNG with transparent gaps (256 or 512 square) |
| Multiplier tags ("10x") | `TextLabel` with `Rotation` about -15°. Rotated GUI isn't clipped by `ClipsDescendants`, so keep tags out of clipped frames. |
| Layout | `UIListLayout` / `UIGridLayout` for the cash cards and lock row, `UIPadding` for insets, `UIAspectRatioConstraint` on the panel so it scales on phones |

## Our version: the same shop for +1 Mold Evolution (2026-12-02)

The layout and motion are copied 1:1 from the reference. The content is rewritten for our game:

| Reference | Ours | Effect it keeps |
| --- | --- | --- |
| EXCLUSIVE SHOP header, magenta X | same | — |
| Pink basket badge | same basket (`ui_store`) | `_wiggle` 12° |
| PREMIUM LUCKY BLOCK | **EXCLUSIVE EGG** (`egg_exclusive`) | `_spring` tilt 10°, `_gleam` on the title |
| Lucky blocks falling behind the card | mini Exclusive Eggs falling | `_fall` 12 copies, 6 s, transparency 0.75 |
| Lock tiles 20 / 20 / 20 / 20 / 15 / 5 % | the spores the egg can hatch: Frost Bloom, Lava Puff, Mycelian, Moon Dust 20 % each; Starling 15 %; Void Sporeling 5 % | `_spin` rays behind the 5 % tile |
| Lucky block packs 2999 (10x) / 999 (5x) / 350 (1x) with gift buttons | egg packs 2,999 (10x) / 999 (3x) / 350 (1x) with gift buttons | `_smooth` on the gift, `_jump` above clipping on the icon |
| +100,000 / +200,000 / +500,000 CASH for 99 / 199 / 299 | +100,000 / +200,000 / +500,000 COINS for 99 / 199 / 299 | `_smooth` |
| Stud SHOP button | same | `_smooth`, `_burst`, `_gleam` |

![[Side by side - Animated Shop UI (Mold Evolution).png]]

- The browser preview, [[Shop UI tutorial effects preview.html]], plays the reference video next to our version. Run it through the `vault-static` entry in `.claude/launch.json`, then open `http://127.0.0.1:8765/Roblox/Design/Shop%20UI%20tutorial%20effects%20preview.html`. It's a browser stand-in, not Roblox's renderer.
- Spore pictures are Selim's renders from `assets/spore/previews`, cut out into `design/figcraft/assets/shop/`. The Exclusive Egg picture is a **stand-in** (Egg 3 render with a gold hue) until the real egg is modelled. The coin pile uses the coin from the `ui_coins` art.
- Every price and odd is a **placeholder**. In the game they come from config, never from the UI script.
- **Needs Lord before it goes in the game:** CLAUDE.md fixes the egg list at 3 eggs and has no coin packs in the Robux list. An Exclusive Egg (a Robux egg) and coin packs both change those contracts, so the design doc, then the manifest (`egg_exclusive`), then the code need updating in that order.
- Measured in the preview: spring leans 9.3° and about 6 px toward the pointer at 1.05 scale; wiggle peaks at 11.1° (target 12°); spin 50°/s; jump peaks at -8 px after about 0.12 s and lands by about 0.34 s; gift hover reaches 1.08.
- Differences left from the reference: the reference card and coin titles use a chunkier font than Press Start 2P; the reference coin art is a cash stack picture (ours is a placeholder pile); the reference tiles have a soft inner glow we don't draw; the reference panel is wider than the screen and pans, ours fits in one view.

## Native effects demo

[[Shop UI tutorial effects demo.client.luau]] builds the Mold Evolution shop above with all seven effects (smooth, jump above clipping, spin, gleam, spring, wiggle, fall), plus the stud SHOP button with smooth, burst and gleam. It uses only TweenService, UIGradient, UIScale, UIStroke, ClipsDescendants and RenderStepped. Art is placeholder frames named by manifest ID, so `Assets.get(id)` can swap in the real pictures. It passes selene and stylua. It hasn't been run in Studio, because the project rule keeps Studio sessions off Selim's computer. Its motion was checked in the browser preview instead.

Lessons from writing it:
- White text can't get brighter, so a gleam on white text has to be a coloured tint band (pale yellow), not a white one.
- Burst particles must live outside any `ClipsDescendants` frame, and shouldn't have a `UIStroke`: the stroke doesn't fade with BackgroundTransparency.

## New Figma tricks from this video

The vault has no Figma cheat sheet yet, so the tricks live here.

- Name-tag layers to describe behaviour (`Name_effect`). It's a clean way to mark which layers will animate, even without the plugin. We can use the same naming as a handoff convention so code knows what to animate.
- Put the hover effect on the group and the hop on the child icon, so they don't fight.
- A ray burst behind one card (the 5% item) makes the rarest item pop without extra colour.
- Rain small copies of the product picture inside a card at 0.75 transparency for a living background.

## Values I estimated or couldn't see

- The whole static layout: colours, the header height, card sizes other than 689×180 for the cash row, outline weights.
- `_smooth` scales for the gift button (not shown here).
- Spin speed and wiggle repeat interval (fields cut off in the video).
- Spring stiffness and damping (the plugin only exposes pointer tilt).
- Fall picture size range and rotation.
- Easing curves for every effect (the plugin shows none). Mine are suggestions.

Related: [[UI library]], [[Stud Shop Button tutorial]], [[References]], [[S13 stud UI and juice]].
