---
tags: [roblox, ui, reference, tutorial, figma]
---
# Stud Shop Button tutorial

> **Reference only.** Copy the techniques and the feel, not the creator's exact design. Our buttons use Mold Evolution's own colours, icons and words.

## Source

| | |
| --- | --- |
| Title | "I Built a Juicy Roblox SHOP Button in Figma" (YouTube Short) |
| Creator | phoxik (@phoxik) |
| Link | https://www.youtube.com/shorts/UMFd-I0jDcs |
| Uploaded | 2026-11-02 |
| Length | 58.5 s, 1080×1920, 60 fps |
| Added to the vault | 2026-12-02 |
| Local video | [[References/Videos/Shop UI tutorials/Ref - Stud Shop Tutorial.mp4]] |
| Captions | [[References/Videos/Shop UI tutorials/Ref - Stud Shop Tutorial.en.vtt]] (YouTube auto-captions, saved as downloaded) |
| SHA-256 | `b4419b7496a7069243069a25d5a04797c7b252450f27cad1c53c0e7017c164fc` |

The creator is promoting their own Figma plugin (Framewisp). The design steps work in plain Figma. The animation step uses the plugin's tags, so the Roblox section below rebuilds those effects natively instead.

## The finished result

A chunky 300×100 red "SHOP" button with:

- a thick black outline
- a dark red lip along the bottom
- a pink-to-red gradient rim
- a red face that gets lighter toward the bottom
- a faint stud pattern
- two soft diagonal shine streaks
- a faded basket icon behind white pixel lettering
- a soft white inner glow

In game it grows on hover, shrinks on press, throws out a burst of red cube particles on click, and a light sweeps across the word.

![[Ref - Stud Shop Tutorial 1 before and after.png|300]] ![[Ref - Stud Shop Tutorial 10 finished in game.png|300]]

## What's said and shown (timestamped)

Spoken words are paraphrased. The full auto-captions are in the `.vtt` file above. Big white words under the video are karaoke captions of the voice-over.

| Time | Voice-over (paraphrased) | Shown on screen |
| --- | --- | --- |
| 0:00–0:04 | Intro: this will make your button far better | Roblox scene, "without effects" plain SHOP over "made with framewisp" SHOP. Pinned header: "FREE plugins: framewisp.com / Discord: framewisp.com/discord" |
| 0:04–0:07 | Draw a rectangle in Figma | Rectangle dragged 200×100 → 252×100 |
| 0:07–0:09 | Round the corners | W 300, H 100. Corner radius 0 → 15 |
| 0:09–0:10 | Add a black outside stroke | Stroke 000000 100%, Inside 1 → Outside 4 |
| 0:10–0:11 | Duplicate it | Copy resized 300×92, then 300×95 |
| 0:11–0:13 | Bright gradient stroke on the edge | Stroke paint Linear: 0% FFC9C9, 100% 666666 → FF0000 |
| 0:13–0:16 | Pink-to-red linear gradient on the front | Fill Linear: D9D9D9/737373 → FF4D4D/FFA1A1 → FF4D4D/FF9393 → **FF1414 / FF9393** |
| 0:16–0:21 | Pick the pixel font, black stroke | Text "SHOP": Press Start 2P, Regular, 64 → 48, box 256×64 → 192×48, fill FFFFFF, stroke 000000 Outside 1 → 3 |
| 0:21–0:24 | Open the plugin's library, add the stud texture | Library panel "Your next building block.", filters All / Surfaces / Halftone / Speed lines / Sunburst / Patterns / Effects, "Showing 120 of 178". Picks **Universal Stud**. Others: Studs, Inlet Stud 1×1, Inlet Studs 4×4, Weld Surface, Baseplate Che…, Baseplate 2021, 3d Bit Pixel Art, Circle Thinner |
| 0:24–0:27 | Switch it to tile and use overlay | Image fill mode Tile, scale 100% → 10% → **12%**. Layer blend Pass through → **Overlay**. Layer 300×100 |
| 0:27–0:31 | A few soft diagonal highlights, layer blur | Rectangle 35×187, rotated (about 20°, estimated). Second, wider streak (about 86×187, estimated). Effect Layer blur, Uniform, 4 → **7.4** |
| 0:32–0:35 | Icon behind the text | Basket image 190×190 placed under the text |
| 0:35–0:36 | (no line) | Inner shadow X 0, Y 0, Blur 4, Spread 0, 000000 25% → **FFFFFF 100%**, Blur → **7** |
| 0:36–0:40 | Smooth for hover and press | Plugin tab "Effects". Tag `_smooth`: Hover scale **1.08**, Press scale **0.9**, Hover/Click sound ID default |
| 0:40–0:45 | Burst tag on the group | Tag `_burst` on "Group 1_smooth": How many **12**, From "Centre, evenly around", Seconds in the air **0.6**, Reach (button heights) **0.6**, Transparency at start **0**, Smallest 12 → **40** px, Largest 12 → 49 → **66** px, Shrink as they fade **On**, custom particle picture (a red cube) |
| 0:45–0:49 | Gleam tag on the text | Tag `_gleam` on "SHOP": Sweep time 0.8 → **1.8** s, Pause between sweeps **2** s |
| 0:49–0:54 | Convert to Roblox, copy the code | Convert tab "Export to Roblox", Lifetime, 6 images, "Convert to Roblox" → import code, "Convert unsupported text to images" On |
| 0:52–0:55 | Paste into Studio and import | Studio plugin "Framewisp v4.7 — Import": Placement Exact artboard, Live Sync On, Auto-sync, Bake into one script |
| 0:55–0:58 | That button is worth clicking | Button in game: hover grow, cube burst, gleam |

## Recipe (Figma, no plugin needed for the look)

Canvas units are pixels at 100%. Every value was read off the screen unless it says (estimated).

1. **Base shape (the back).** Rectangle tool, then set **W 300, H 100**. Corner radius **15**. Fill stays the default **#D9D9D9** for now.
2. **Outline.** Add a stroke: **#000000, 100%, Outside, weight 4**.
3. **Duplicate for the face.** Ctrl+D. Resize the copy to **300×95**, keeping its top edge on the original's top edge (drag the bottom handle up). The back now shows a 5 px strip under the face. That strip is the button's lip.
4. **Lip colour.** Give the back a deep red fill, about **#5A0408** (estimated: sampled off the frame; the step isn't shown).
5. **Edge rim on the face.** Change the face's stroke paint to **Linear gradient, 0% #FFC9C9 → 100% #FF0000**, running top to bottom so the rim is pale pink on top and pure red at the bottom. Position **Inside**, weight about **3** (estimated: the panel isn't shown; measured off the rim). The back keeps the black outline, so the black wraps the face and the lip together.
6. **Face fill.** Change the face fill to **Linear gradient, 0% #FF1414 (top) → 100% #FF9393 (bottom)**. Sampled from the frame it runs #FF1D21 at the top to #FF7C7F at the bottom.
7. **Label.** Text "SHOP", font **Press Start 2P, Regular, 48**, line height Auto, letter spacing 0%, fill **#FFFFFF**. Stroke **#000000, Outside, 3**. Centre it horizontally, about 3 px above the vertical centre (top at y 21 on the 95 px face; box 192×48).
8. **Stud texture.** Add a **300×100** rectangle on top of the face, below the text. Image fill: a stud tile (the video uses the plugin's "Universal Stud"; any seamless embossed-stud PNG works). Fill mode **Tile**, scale **12%**. Layer blend mode **Overlay**. Clip it to the face (put it in a frame or mask with the face shape). Lower the layer to about **50% opacity** (rebuild fix: at 100% the studs wash the red out). The 12% scale only fits the plugin's large tile. What matters is the result: about **10 studs across the 300 px button (about 30 px per stud)**. With a 128 px tile that's 25%.
9. **Diagonal shine.** Draw a **35×187** rectangle, fill white (shown as the default #D9D9D9 while drawing; looks white once blurred), rotate it about 20° (estimated), and place it across the left third. Add a second, wider streak (about **86×187**, estimated) further right. Add **Layer blur, Uniform, 7.4** to both. Clip them to the face. Keep them see-through: streak 1 at about **55%** opacity, streak 2 at about **22%** (rebuild fix: opaque white streaks turn the whole face pink; in the video the right side stays red).
10. **Icon behind the text.** Place a **190×190** icon (a basket) centred under the text, above the face and studs. Tilt it about **-12°** and set it to about **70%** opacity (estimated from the frames; rebuild check: at 55% and upright it was too faint compared with the video).
11. **Inner glow.** Add **Inner shadow: X 0, Y 0, Blur 7, Spread 0, #FFFFFF 100%** (the frames don't show which layer; the face is the best match for the glow seen in game, estimated).
12. **Group** everything as the button ("Group 1" in the video).

### Interaction (what the plugin tags do, so we can rebuild them)

- **`_smooth`** (on the group): grows to **1.08×** on hover, shrinks to **0.9×** on press, eases back on release. Optional hover and click sounds.
- **`_burst`** (on the group): on each click, **12** particles leave from behind the button, spread evenly around the centre. Each flies about **0.6 button heights** out over **0.6 s**, starts opaque, shrinks as it fades, and is **40–66 px** in size, using a custom picture (a red cube).
- **`_gleam`** (on the text): a light band sweeps across the text and its outline over **1.8 s**, then waits **2 s**, then repeats.

## Rebuild check (FigCraft, 2026-12-02)

Rebuilt from this note alone in FigCraft (`design/figcraft/Shop UI tutorial rebuilds.figcraft`), then compared with the video frame at 0:34.9.

- **v1 problems, now fixed in the recipe above:** the face was washed out pink (opaque shine streaks, studs at full strength), the text sat about 3 px low, and the icon was too faint.
- **Still different on purpose:** the icon is our own placeholder basket, not the creator's art. The stud tile is our own drawing (square bevel), not the plugin's "Universal Stud".
- **FigCraft quirk:** Press Start 2P renders at about 56% of its size in FigCraft, so a 48 px Figma label needs font size **85** with line height 48 there to get the same 192 px width. Figma and Roblox use 48.
- Press Start 2P isn't installed on Windows. Roblox ships it (`content/fonts/PressStart2P-Regular.ttf` in the Roblox install), and FigCraft loads it with `text.loadFont`.

## Layer stack (bottom to top)

| # | Layer | Size | Paint and effects |
| --- | --- | --- | --- |
| 1 | Back / lip | 300×100, r15 | Fill #5A0408 (estimated). Stroke #000000 Outside 4 |
| 2 | Face | 300×95, r15, top-aligned | Fill linear #FF1414→#FF9393. Stroke linear #FFC9C9→#FF0000, Inside about 3 (estimated). Inner shadow #FFFFFF blur 7 (estimated layer) |
| 3 | Stud texture | 300×100, clipped to face | Image, Tile (about 30 px studs), blend Overlay, opacity about 50% |
| 4 | Shine streak 1 | 35×187, rotated | White about 55%, layer blur 7.4, clipped |
| 5 | Shine streak 2 | about 86×187, rotated | White about 22%, layer blur 7.4, clipped |
| 6 | Icon | 190×190, tilted about -12° | Basket image, about 70% opacity (estimated) |
| 7 | Text "SHOP" | 192×48 | Press Start 2P 48, #FFFFFF, stroke #000000 Outside 3. Gleam |

Key frames:

![[Ref - Stud Shop Tutorial 2 duplicate makes the bottom lip.png|200]] ![[Ref - Stud Shop Tutorial 3 gradient edge stroke.png|200]] ![[Ref - Stud Shop Tutorial 4 face gradient.png|200]]
![[Ref - Stud Shop Tutorial 5 pixel font and black stroke.png|200]] ![[Ref - Stud Shop Tutorial 6 stud texture tile overlay.png|200]] ![[Ref - Stud Shop Tutorial 7 diagonal highlights and layer blur.png|200]]
![[Ref - Stud Shop Tutorial 8 icon behind text and white inner shadow.png|200]] ![[Ref - Stud Shop Tutorial 9 burst settings.png|200]]

## Rebuilding it in Roblox

| Figma part | Roblox |
| --- | --- |
| Back + black outline | `Frame` (or `ImageButton`) 300×100 offset, `UICorner` 15 px, `UIStroke` Thickness 4, Color 0,0,0, `ApplyStrokeMode = Border`. `UIStroke` draws centred on the edge in Roblox, so 4 px reads about the same as Figma's Outside 4. Check it at phone size. |
| Face | Child `Frame` 300×95 at the top, `UICorner` 15, `UIGradient` Rotation 90, ColorSequence #FF1414 → #FF9393 |
| Gradient rim | Second `UIStroke` on the face (Thickness 3) with its own child `UIGradient` (Rotation 90, #FFC9C9 → #FF0000). A `UIStroke` can hold its own `UIGradient`. |
| Stud texture | `ImageLabel` with `ScaleType = Tile`, `TileSize` about 36×36 px (estimated from 12% of the tile), `ImageTransparency` about 0.6 (estimated). Roblox has no Overlay blend, so use a white-and-dark stud tile at low opacity, or bake the overlay into an exported image. |
| Shine streaks | Blur doesn't exist on GUI objects. Export the two blurred streaks as one transparent PNG (export at 2× and keep it under 1024 px), or use a `Frame` with a `UIGradient` whose Transparency fades 1 → 0.4 → 1 across the width, rotated about 20°. |
| Icon | `ImageLabel` 190×190 behind the text, `ImageTransparency` about 0.45 (estimated) |
| Inner white glow | No inner shadow in Roblox. Use a 9-slice `ImageLabel` (`ScaleType = Slice`) with a soft white inner-edge PNG, or skip it. |
| Text | `TextLabel` with Font `PressStart2P` (`Enum.Font` has no Press Start 2P; use `Font.new("rbxasset://fonts/families/PressStart2P.json")`, which ships with Roblox), TextSize 48, white, `UIStroke` Thickness 3 black with `ApplyStrokeMode = Contextual` |
| Clipping | Put streaks, studs and icon inside the face with `ClipsDescendants = true`. Note that `ClipsDescendants` clips to the rectangle, not the rounded corners, so keep anything that crosses a corner very faint. |

**Image size limits.** Uploaded decals are capped at 1024×1024 and downscaled if bigger. Export shine and glow PNGs at 2× (600×200), never larger than 1024 on a side. Keep the stud tile small (64–128 px square) and tile it.

**Effects, natively (no plugin):**

- **Smooth:** a `UIScale` on the button. On `MouseEnter`, tween Scale to 1.08 (TweenInfo 0.12 s, Quad Out). On `MouseButton1Down`, tween to 0.9 (0.08 s). On release or leave, tween back to 1 (or 1.08 while still hovered). Hover is mouse-only, so phones only get the press.
- **Burst:** on `Activated`, clone 12 small `ImageLabel`s at the button centre, behind it (lower ZIndex), angle = i × 30°. Tween Position out to 0.6 × button height along that angle and Size from 40–66 px down to 0, with ImageTransparency 0 → 1, over 0.6 s, Quad Out. Destroy after the tween. Parent them outside any `ClipsDescendants` frame.
- **Gleam:** a `UIGradient` on the `TextLabel` (and one on its `UIStroke`) with a white band: Transparency keypoints 1 / 0.2 at the middle / 1, band about 0.2 wide. Loop: tween `Offset` from (-1, 0) to (1, 0) over 1.8 s (Linear or Sine InOut), wait 2 s, reset, repeat.

## New Figma tricks from this video

The vault has no Figma cheat sheet yet, so the tricks live here.

- Duplicate and shorten the copy to get a "3D lip" instead of drawing a second shape.
- A gradient stroke (light on top, saturated on the bottom) reads as a bevelled rim.
- Tiled image fill at a small scale (about 12%) with Overlay blend gives a texture that takes on the colour underneath.
- Blurred, rotated rectangles make soft shine streaks. Layer blur about 7 on a 35 px wide bar.
- White inner shadow (blur 7, spread 0) gives a soft inner glow.
- A faded icon behind the label fills a wide button without adding clutter.

## Values I estimated or couldn't see

- The back layer's fill colour (#5A0408 is sampled, not read from a panel).
- The face's rim stroke weight and position (about 3, Inside).
- The shine streaks' fill, opacity, exact angle and the second streak's size.
- The icon's opacity, and which layer got the white inner shadow.
- The stud tile's in-game opacity and tile size (Roblox has no Overlay blend).
- Tween easing and timing for `_smooth`: the plugin shows only the scales. 0.12 s and 0.08 s are my choice.

Related: [[UI library]], [[Animated Shop UI tutorial]], [[References]], [[S13 stud UI and juice]].
