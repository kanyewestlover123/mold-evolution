---
tags:
  - roblox
  - throw-seeds
  - reference
---
# References

## Skills

[[Roblox AI skills]]: the SyphoDev Roblox skill pack Claude uses for every game change. Full copy in `References/Skills/roblox-ai-skills/`.

## S13 live checks (2026-11-16)

Studio screenshots of the stud UI and the new reveal, in `References/Images/S13/`. See [[S13 stud UI and juice]].
![[S13 live stud seed shop.jpg]] ![[S13 live lucky reveal.jpg]] ![[S13 live store.jpg]]

## S11 Blender models (2026-11-16)

Renders of the Blender-authored world models and all 49 plants with the new bodies, plus a live Studio shot of 16 plants. See [[S11 Blender world and plant models]].
![[S11 Blender world models.png]] ![[S11 Blender plant gallery.png]] ![[S11 live plant bodies.jpg]]

## S10 rejection review (2026-11-16)

[[S10 rejection and feel correction]] records the failed playtest and latest requirements. Fresh TFFA frame sheets: ![[S10 rejection TFFA timing review.jpg]] ![[S10 rejection TFFA hub review.jpg]]. Samples are at 2-second and 5-second intervals respectively, not continuous motion verification. Existing-geometry orbit viewer: `References/Views/S10 review.html`, with `S10 existing hub.json` from the prior S10 export. It embeds both original local videos. Opened in Chrome; screenshot capture timed out. It omits Roblox studs, text, lighting, physics and animation and is not a live playthrough.

Reference media for [[Throw Seeds for Plants]] (started as [[Siege Engine]]). The look and feel to copy comes from **Throw Food For Animals**.

## Images

### Style reference (hub)
![[STYLE_REFERENCE.webp]]
- Lime green checkered stud grass, brown dirt cliffs with stepped green tops.
- Leaderboards on the cliff wall (Most Animals, Top Money, Luckiest Catch).
- Wooden fences, stalls with blue and white striped awnings, yellow ground chevrons and a floating yellow marker.
- HUD: Index (blue book) and Shop (red basket) stacked on the left, Animals (paw) on the right, strength and cash bottom left.

### New critter card
![[Critter_Card_Reference.webp]]
- Full-screen card: "INSANE LUCK! 1 in 220" at the top, then mutation (GOLD), name (EMU), size (LARGE), income ($29.1K/s).
- Orange tilted "NEW!" tag, "tap to continue" at the bottom.
- Matches section 6 of the [[SIEGE_ENGINE_BUILD_BRIEF|build brief]].

## Videos

### Throw Food For Animals gameplay (2026-11-13)
![[Throw Food For Animals - Gameplay 2026-11-13.mp4]]
- Screen recording, about 170 MB.
- Notes (Claude stepped through the video frame by frame on 2026-11-13):
  - **0:00** Spawn. Leaderboards on the cliff wall, plots with fences ahead, small "SELL" stall with a red awning.
  - **0:05 to 0:08** Yellow ground chevrons lead to the **shared throw spot**: a long glowing orange strip along the valley edge that everyone uses. The valley is narrow from there.
  - **0:10** Aiming: vertical meter (red to green), white marker, "+10" next to it, "TAP TO THROW!" under the character.
  - **Power bar close-up (0:12):** tall pill, thick dark outline, one smooth fade green (top) to yellow, orange, red (bottom), 8 segments split by thin dark lines, a wide white pill marker, white "+6" riding right of the marker. No gold band.
  - **0:13.5 to 14.6 (the throw, checked 2026-11-14)** Tap at PERFECT ("+19"). The character crouches forward, then spins a full turn on the spot (camera swings round with them, you briefly see the hub behind), comes round with the throwing arm high, and flings overarm toward the valley. About 1 second from tap to release. Then the camera snaps behind the food: "1.00X LUCK" with "Forest" under it.
  - **0:20** Flight camera follows the food low over the grass.
  - **0:21.7 to 0:26** Critter reveal: food lands, the frog pops in beside it (quick flash), camera low and close, slowly pulling back. Name types in letter by letter at the bottom ("FROG"), "$2/s", tilted orange "NEW!", "tap to continue", sparkle burst around the frog.
  - **0:26.8** Tap: white flash, then the player stands at their pen holding the frog in front of them, a hotbar slot at the bottom.
  - **0:31** Walked into the pen: the frog is placed and wanders.
  - **0:30** "Place your animal" quest, yellow floating marker.
  - **0:35 to 0:38** "Buy a pull-up bar": one bar per player, in front of their plot. Prompt "Wooden Bar / Buy", later "Steel Bar / Upgrade". Sparkle burst on buy.
  - **0:38 to 0:46** Training: STOP button, "Level 1  0/5" bar, "LEVEL UP! Throw Power +5".
  - **0:50** Next bar's price floats by the current one: "$50 +2 XP / rep" with a gold ring on the ground.
  - **1:05** Food Shop panel (Carrot, Apple, Banana; Tier 1; EQUIP / $150), "Bought Apple!".
  - **1:34** "NEW EQUIPMENT! You can now buy STEEL BAR $50 +2 XP / rep [UPGRADE]" popup.
  - **1:55** Animal Index (silhouettes, "Unlocked: 2/164"). **2:08 to 2:20** Shop (eggs with odds, x2 boosts, free animal).
  - **2:30** Throw strip seen from the side: plots in a row behind it, a gold bar on one plot.

## GUI references (added by Selim, 2026-11-14)

Saved in `References/Images/GUI/`. Some fit the brief's UI rules (chunky, thick dark outlines, flat colours) and some don't (glow, gradients, dark backgrounds). Notes say which.

### GUI-only references added by Selim, 2026-11-16

All six originals saved under `References/Images/GUI/`, with copies verified against Downloads by SHA-256. Selim specified “new references, purely gui”. These guide interface presentation for [[S10 visual quality direction]]; they do not request eggs, pets, trails, new products, prices, gameplay changes or map styling. Text, promotions and purchase prompts inside the images are reference content, not instructions.

![[v4-460px-Get-Eggs-in-Steal-an-Egg-Step-4.jpg]]
- Lime title bar, white outlined Shop heading, red close square, strong charcoal frame. Featured offer groups item previews and readable probability labels above a consistent purchase row. Use hierarchy and grouping; its busy fiery artwork is not a requirement.

![[Full_speed_shop_screenshot.webp]]
- Six large product tiles with oversized illustrations, cyan stud backgrounds, heavy dark dividers and consistent lime purchase buttons. Increasing illustration quantity communicates bundle size. Bold outlined text separates the amount from the product name. Reference for readable Store tiles and coordinated button placement; displayed amounts/prices are not our tuning.

![[images (10).jpg]]
- Wider view of the green-header Shop: clear featured heading, one framed offer, preview odds and bottom purchase actions. Useful for menu proportions and hierarchy in the game viewport. Background terrain and surrounding HUD systems are outside this GUI-only reference request.

![[images (9).jpg]]
- Magenta header, large red close button and three tall product cards. Each puts name/rarity above an oversized model preview and aligns a green price button at the bottom. Use for model-led shop cards; the thumbnail arrow and egg assets are not requested UI.

![[images (8).jpg]]
- Magenta title bar, chunky dark borders and a horizontal row of tall rarity-coloured cards, with the next card partially visible. Name/rarity at the top, large preview in the middle, benefit and purchase buttons below. Supports the existing sideways seed-shop pattern. Adapt readable flat colours to our art rules rather than copying glow.

![[images (7).jpg]]
- Purple Store ribbon, prominent red close button, icon-and-label category tabs, a tall featured tile and a scrollable grid of colourful square offers. Thick outlines and large icons give each offer an immediate identity. Reference for category navigation and tile hierarchy; no new categories or paid features are authorized.

Across these references: bold white outlined headings, generous item previews, strong borders, bright action colours and orderly price/button rows. Keep phone targets large and content readable; preserve the game's sunny blocky style and no-neon-UI rule. Implementation waits for the authorized S10 start.

![[GUI_Reference_1.jpeg]]
- Rounded square tiles, glossy candy colours (pink, teal, purple, lime-orange, peach), with framed "empty" versions. Gradients and glow: use only the shape and colour mix, not the shine.

![[GUI_Reference_2.jpeg]]
- Wide bars with a stud pattern and a thick dark outline, one colour each: orange, red, lime, purple, ice blue, rainbow. Fits the blocky stud look. Good for rarity colours (rainbow = Prismatic).

![[GUI_Reference_3.jpeg]]
- Flat pixel buttons: green, blue, red, orange, each with a darker bottom edge and a matching square icon button. Closest to the brief's "chunky, flat colours, thick outlines".

![[GUI_Reference_4.jpeg]]
- Round badges with a thick coloured ring and a bold cartoon icon (fire, lightning, shield, swirl). Ring and icon style is useful for mutations and weather. The glow around them breaks the "no neon glow" rule.

![[GUI_Reference_5.png]]
- Fantasy game UI sheet (menus, shop, quests, inventory) on purple panels with heavy glow and gradients. Opposite of the brief's style; kept for layout ideas only.

### Throw Food For Animals long throw (2026-11-14)
![[Throw Food For Animals - Gameplay 2026-11-14.mp4]]
- Screen recording from Selim, 25 seconds, about 27 MB. One very long throw from the hub to the far end of the valley, then the reveal. Claude stepped through it frame by frame on 2026-11-14.
- **0:00 to 0:01** The spin throw from the throw strip (same as the first video). LUCK pill already showing "1.00X".
- **0:01 to 0:07 Flight, about 6 seconds across 11 zones.** The zone name under LUCK changes in this order: **Forest, Savanna, Desert, Jungle, Ocean, Mountains, Taiga, Winter, Prehistoric Forest, Deep Waters, Hell.** Each name has a small emoji-style icon after it (sun, cactus, palm, snowflake, fire).
- **LUCK keeps climbing for the whole throw, it never resets per zone:** 1.00X (Forest) → 4.72X (Savanna) → 8.58X (Desert) → 12.55X (Jungle) → 14.41X (Ocean) → 16.73X (Mountains) → 20.81X (Taiga) → 22.93X (Winter) → 26.02X (Prehistoric) → 30.23X (Deep Waters) → 32.04X (Hell, where it stops). So about +3X per zone.
- **The LUCK pill changes style by zone:** a pale blue rounded pill in the early zones, a red spiky banner from Deep Waters on, and the number turns green at the end.
- **The 3 sections:** every zone's valley is a stepped canyon with three levels: a wide top level at the outer edge (big props like palms, pines, rocks), a middle ledge (smaller props), and a narrow bottom channel down the middle where the food flies and lands. A thin white line runs down the middle of the channel. Each zone has its own ground colour and props on all three levels.
- **0:07** The food stops in Hell, a white ring on the ground marks the spot. Brief black cut.
- **0:13 to 0:17 Reveal:** camera low and close on the food (a blue food item) with the animal beside it. The name fills in letter by letter like a word puzzle ("G___O_LE _AT"), then "GOLD" above, "GARGOYLE BAT", "$45Qa/s", a tilted orange "NEW BEST!" tag, pink sparkle burst, "tap to continue".
- **0:19 to 0:25** Back at the plot. "My Animals" panel on the right ("ON YOUR PLOT 14/14", each card has the animal, mutation, name, $/s, PICK UP and SELL, big yellow EQUIP BEST). Toast: "Your best 14 animals are on your plot!".
- Deep Waters and Hell are dark. Our rule is bright everywhere, so our far zones stay sunny.

### S3 plant geometry gallery (Codex, 2026-11-15)
![[S3 plant geometry gallery.png]]
- Offline depth-buffer render of actual Luau plant geometry with final catalog colors, not a Studio screenshot. Seven rows follow the zones in [[S3 plant roster and interfaces]], seven columns follow their roster order. Sky Garden's row is prepared but remains locked.
- The renderer simplifies lighting and does not render Roblox surface studs. Judge final scale, studs, animation and carrying in Studio. All 49 models pass the three-stage/mutation geometry checks, with a maximum of 45 parts each.

### Re-check of the throw and the map (Claude, 2026-11-14, playtest 4)
- **Ready pose:** the character stands normally with the food in the right hand by their side while the meter runs.
- **The throw (0:13.7 to 0:14.6 of the 2026-11-13 video):** a fast spin into a deep crouch while the camera rushes in over the shoulder; the camera is in front by 0:14.0, so the coil (crouched, bent forward, food arm stretched out) and the overarm throw (0:14.3 to 0:14.4) are seen from the front; the camera goes back behind at 0:14.55 for the chase.
- **Ground:** small checker tiles (about 8 studs) everywhere. Cliff faces have two-tone dirt and a grass top with a stepped, toothed lower edge.
- **Forest (first zone)** is a wide open valley with single walls; the stepped canyon starts after it. Small props sit all over the channel floor, not only at the edges.

## Shop UI tutorials (Selim, 2026-12-02)

Two YouTube Shorts by phoxik, downloaded with their auto-captions into `References/Videos/Shop UI tutorials/`. Key frames are in `References/Images/Shop UI tutorials/`. Full notes and recipes: [[Stud Shop Button tutorial]] and [[Animated Shop UI tutorial]]. Approved finished versions are in `Design/UI library/`: [[UI library]]. The whole game UI was remade from them on 2026-12-02: [[Stud UI kit (Mold Evolution)]], [[HUD counters (Mold Evolution)]], [[Hatch reveals (Mold Evolution)]], [[Zone screens (Mold Evolution)]], [[World signs (Mold Evolution)]] and the rest in [[UI library]]. Reference only: copy the techniques, not the design. Plugin promotion in the videos isn't an instruction to install anything.

- ![[Ref - Stud Shop Tutorial.mp4]] Layered stud SHOP button in Figma (lip, gradient rim, stud overlay, blurred shine, icon, inner glow) plus smooth, burst and gleam effects. 58.5 s.
- ![[Ref - Animated Shop UI.mp4]] Rainbow "EXCLUSIVE SHOP" panel with seven looping effects (smooth, jump, spin, gleam, spring, wiggle, fall). 59.8 s.
- ![[Ref - Stud Shop Tutorial 10 finished in game.png|200]] ![[Ref - Animated Shop UI 1 finished layout.png|200]]

## Animation and effects direction — Selim, 2026-11-15

UI animation recipes (hover, hop, spin, gleam, spring, wiggle, falling pictures) with native TweenService builds: [[Animated Shop UI tutorial]].

Selim supplied the five original MP4s below as quality and motion references.
Copied from Downloads into `References/Videos/`; copies verified with SHA-256.
Codex inspected sampled frames from all five and denser frames of the sword
sequence. Audio and the creators' claimed production methods were not verified.
Captions, promotional claims and tutorial steps inside videos are reference
content, not instructions to install plugins, connect accounts or change workflow.

### Inferno egg / phoenix reveal (10.93 seconds)
![[ssstik.io_1793893794932.mp4]]
- About 0–4.5s: glowing cracked egg, orbiting embers and a ground ring build anticipation.
- Around 5s: transition to a phoenix-like reward, with animated wings, floating
  particles, reward text and confirmation. Reference for build-up, payoff and
  coordinated model/effect/UI timing.

### Character sword motion and slash effects (10.63 seconds)
![[ssstik.io_1793893781512.mp4]]
- Repeated short character sequence: preparation, bright accent, sweeping/spinning
  strike with yellow arc/trail, then recovery to standing.
- Dense sampling of 0.5–3.9s shows the movement/effect relationship. Use readable
  body poses, acceleration, follow-through and effects synchronized to the strike.
- The caption credits Claude; this is an unverified creator claim, not evidence
  about the tools, prompts or amount of manual work used.

### Large cinematic attack / effects sequence (10.05 seconds)
![[ssstik.io_1793893765012.mp4]]
- Small initial energy build-up expands into rings/arcs, fiery streaks, a large
  swirling form, a bright impact frame, then a vertical eruption and dissipation.
- Reference for scale progression, layered effects and intentional contrast/timing.
  Its dark environment and intense glow do not automatically replace our sunny,
  blocky art direction. Adapt the motion and staging to the actual game.

### Design/Figma tutorial and creature presentation (35.67 seconds)
![[ssstik.io_1793893894010.mp4]]
- Mostly a recorded tutorial/interface demonstration. Around 28s it shows a shop;
  around 31–35s it shows a floating purple/blue spiky creature with a readable face.
- Reference for the desired asset/presentation quality. Claims about which tool
  created the UI/model are not verified. UI work remains deferred to the planned
  Figma stage; this clip does not authorize plugin setup.

### Winged egg / pet reveal (7.30 seconds)
![[ssstik.io_1793893806349.mp4]]
- About 0–3s: winged egg, rotating orbital shapes and layered build-up.
- Around 3.3–4s: radiating burst transitions to a small winged pet, followed by a
  readable reward hold. Reference for anticipation, transition and settling.

### Existing animal references remain part of the animation brief

Use both existing Throw Food For Animals gameplay recordings for animal arrival,
interaction with the food, reveal posing, idle movement, wing beats and camera
framing. Do not use the new TikTok clips as the only source of animation direction.

Codex rechecked sampled frames from both existing recordings on 2026-11-15:
- 2026-11-13, about 20.6–21.7s: food landing and camera approach; frog appears beside
  the food around 21.9s. About 22–26s: close reveal, gentle body movement, camera
  pullback, name and sparkle payoff. Sampled frames do not establish a full walk-in
  or eating cycle; inspect the exact movement in the source before implementing it.
- 2026-11-14, about 14–17s: bat beside the food with changing wing poses and reward
  presentation. Use it for creature motion and silhouette readability.
- When building a specific creature interaction, examine the relevant source
  sequence closely for approach, stop, facing, contact, reaction and recovery.
  Adapt behavior to plant creatures and the authorized milestone.

### Tool choice and working method

These references require coordinated character/model motion, effects and camera
work. They do not establish that Blender is required. Studio animation and runtime
motion can cover blocky jointed creatures, hops, wing beats, reveal sequences and
camera/effect timing. Consider Blender for custom mesh silhouettes, rigging,
skinning/deformation or effects meshes when a concrete asset benefits from it.
A better tool alone does not guarantee matching the reference: pose, timing,
readability and in-game iteration must be checked against the actual clip.

Official technical references checked 2026-11-15:
- [Roblox Animation Editor](https://create.roblox.com/docs/animation/editor)
- [Roblox 3D Importer](https://create.roblox.com/docs/studio/importer)

Only reference saving and inspection were requested here. No game animations,
assets, plugins or milestone implementations were started.

### S4 motion recheck (Codex, 2026-11-15)
![[S4 motion reference contact sheet.jpg]]
Sampled frames from all five new clips and both animal recordings, rechecked for [[S4 garden presentation]]. Used anticipation, synchronized payoff, close creature framing and reward hold. Contact sheet is a reference inspection aid, not a screenshot of the implemented game. Existing source video entries above remain canonical.

### S4 follow-up TFFA inspection (Codex, 2026-11-15)
![[S4 followup TFFA review.jpg]]
Frames from the 2026-11-14 gameplay recording at 1, 3, 5, 7, 9, 11, 13 and 15 seconds. Shows low chase/zone emphasis, landing close-up, creature motion and an incomplete reward name. Used for [[S4 motion and suspense polish]]. Source video remains the canonical reference; this is not an implementation screenshot.

### S5 geometry and UI layout checks (Codex, 2026-11-15)
![[S5 stand geometry.png]]
![[S5 shop layout.png]]
![[S5 inventory layout.png]]
Actual stand/seed geometry and actual headless-instantiated UI layout used for offline QA. The geometry renderer omits studs/lighting; UI previews use approximate Arial type and leave 3D viewport contents blank. These are not Studio screenshots. All five existing GUI references were reviewed; images 2 and 3 guide studs, outlines and flat bevel buttons; images 1/4 supply shape cues and image 5 layout ideas, preserving the bright/no-neon brief. See [[S5 seed shop presentation]].

### Character ability animation and camera choreography (Selim, 2026-11-15)
![[v12044gd0000dbs8pa7og65j5l4hbmj0.mp4]]
- 12.73 seconds, 576x1024, 30 fps. Original supplied by Selim as “another reference for animations”; copied intact from the phone attachment. SHA256: `ea6e646489c535cd837a9bb93d9dc7ba0d75128e4708cf08f9b092f19228e381`.
- Sampled whole clip and inspected 1.5–6.0s at 0.3s intervals. Rough sequence: neutral avatar to a stronger leaning/raised-arm pose around 1.5s; dramatic red close-ups around 1.8–2.7s; a rotating tunnel/camera transition around 3.0–3.3s; airborne character with blue energy around 3.6–4.2s; ground impact with dust, debris and vertical energy around 4.5–4.8s; another red close-up/cut and a wider effect shot around 5.1–6.0s. The latter part includes an end card. Timings are approximate from sampled frames.
- Useful direction: clear preparation pose, whole-body action, deliberate camera framing changes, synchronized character/effect payoff, impact dust/debris and readable recovery. Adapt the choreography to throws and plant reveals within an authorized task. Use bright plant-themed effects and sparse particles for phones; this is not a request for the clip's combat, dark/red treatment or new gameplay.
- The on-screen claim about the tool/assistant that made the animation is unverified and is not an instruction to change tools or contact another assistant.
- Inspection aids: ![[Animation reference 2026-11-15 contact sheet.jpg]] ![[Animation reference 2026-11-15 motion detail.jpg]]
- Reference saved and reviewed only. S5 still awaits Selim's playtest; no game changes or new milestone started.

## Pre-S6 correction reference checks (Codex, 2026-11-15)
![[TFFA training reference 2026-11-15.png]]
- Extracted at 0:40 from the existing TFFA 2026-11-13 recording. Close third-person framing at the equipment, STOP and level bar. Jump-to-exit behavior is Selim's explicit direction.
![[Pre-S6 simple seed shop layout.png]]
- Offline layout of the revised shop at 390x844. Models, names and buy/equip buttons only. Approximate font and blank viewport placeholders; not a Studio screenshot.

## TFFA shop colour and height check (2026-11-15)
![[TFFA shop palette reference 2026-11-15.png]]
- Extracted at 1:05 from the existing TFFA 2026-11-13 recording. Magenta header, tall grey cards, large central items, white outlined names, green/red/grey actions and lime equipped border. Selim requested this scheme for the Seed Shop.
![[Tall seed shop layout 2026-11-15.png]]
- Offline phone layout approximation. Blank viewport regions represent the live 3D seeds; not a Studio screenshot.

### S6 trainer geometry (2026-11-15)
![[S6 trainer geometry.png]]
Codex offline render of the five actual trainer model tiers, indexed in [[S6 trainer presentation]]. Geometry QA only, not a Studio screenshot. Animation and engine stud textures require the normal-place playtest.

### S6 spaced trainer geometry (2026-11-15)
![[S6 spaced trainer geometry.png]]
Offline geometry after Selim requested more throwing distance; see [[S6 training distance and throw fix]]. Not a live Studio capture.

## S9 offline UI checks (2026-11-16)
- [[Images/S9 Store phone layout.png|S9 Store phone layout]]
- [[Images/S9 paid odds phone layout.png|S9 paid odds phone layout]]
Approximate offline renderings from actual client-instance snapshots, not Studio screenshots. Used to inspect the 320x568 layout for [[S9 inventory and Store presentation]]. Native fonts, wrapping and live motion still require Selim's playtest.

## S10 additional video references (Selim, 2026-11-16)

Saved intact from the attachments supplied during the active S10 pass. Original filenames are preserved. Whole-clip sampling plus denser motion samples were inspected; these sheets show the references, not our implementation. Metadata and SHA256 are in [[Coordination/Tools/s10-reference-metadata.json]].

### S10 clip 1: v14044g50000dbs7g87og65ln5rfjml0.mp4
![[v14044g50000dbs7g87og65ln5rfjml0.mp4]]
- 38.467 seconds, 576×1024, 30 fps.
- Bright studded throw lanes at roughly 0–7 s; around 9–25 s it cuts through escalating dark silhouette reveals, orbiting coloured motes and increasingly rare odds. Around 27–33 s a transition culminates in a tall luminous tree/ornament reveal with a large name and odds. Use the staged anticipation, clean silhouette and increasing payoff; the dark environment, full-screen flashes, long blackout and dense neon treatment do not replace our sunny phone-first art direction.
- Inspection aids: ![[S10 new reference 1 contact sheet.jpg]] ![[S10 new reference 1 motion detail.jpg]]

### S10 clip 2: v26044gc0000dbpl8g7og65sdjc408eg.mp4
![[v26044gc0000dbpl8g7og65sdjc408eg.mp4]]
- 44.367 seconds, 576×1024, 30 fps.
- Filmed monitor showing a studded Roblox throw lane. Around 0–8 s: vertical timing bar and chase flight; around 9–22 s: landing/growth, silhouettes and visible 1-in odds; around 26–37 s: an edited error/loading beat, large green reveal, tunnel-like transition and close geometry. Use readable throw-to-land-to-reveal continuity and coordinated motion. Do not add fake errors, loading pauses or flashes to gameplay. Screen filming and sampled frames do not establish exact engine timing.
- Inspection aids: ![[S10 new reference 2 contact sheet.jpg]] ![[S10 new reference 2 motion detail.jpg]]

### S10 clip 3: v14025g50000dbs3msvog65uf9v43s7g.mp4
![[v14025g50000dbs3msvog65uf9v43s7g.mp4]]
- 29.7 seconds, 576×768, 30 fps.
- An edited Throw a Seed gameplay montage. Around 0 s: tall carried Lava Bloom; around 6–10 s: blocky bonsai and luminous garden; around 12–14 s: clear overhead wind-up, forward arm delivery and low valley chase view; around 17 s: held training camera, STOP and level bar; around 20–22 s: magenta Seed Shop/equipment headers, tall item previews and green purchase actions; around 24.7 s: a large Divine Dragon Tree, readable name/income/odds and cyan square/star burst. Around 27 s another edited rare-effect scene appears. Use the original silhouettes, generous model framing, strong pose sequence and square/star visual vocabulary. Its products, prices, auto controls, named plants and third-party assets do not expand our gameplay scope.
- Inspection aids: ![[S10 new reference 3 contact sheet.jpg]] ![[S10 new reference 3 motion detail.jpg]]

## S10 implementation inspection aids (2026-11-16)

![[S10 shared popup phone layout.png]]
![[S10 shared popup landscape layout.png]]

Offline renderings of actual instantiated S10 client UI at 320×568 and 844×390. Approximate fonts/background and inset; these are not Studio screenshots. Used to find and fix portrait popup/navigation collisions and verify the shared top message lane. Source: [[S10 presentation and audio]]. Audio sources and official metadata are indexed in [[S10 sound palette]]; first-class media assets remain hosted in Roblox.

## S10 authored finish inspection aids (2026-11-16)

- [Editable Figma UI specification](https://www.figma.com/design/VTlSQSaEhkpcqxHO0S8S9D): native text/vectors/frames, bound palette, reusable action instances; Fredoka One. ![[S10 Figma visual finish.png]]
- ![[S10 Blender authored asset sheet.png]]
- ![[S10 actual map geometry render.png]]
- ![[S10 actual seed geometry render.png]]
- ![[S10 final Store phone layout.png]]

Blender authored asset and actual exported Roblox geometry renders were inspected. They omit Roblox's native stud rendering, runtime UI, physics and lighting, so they are not Studio screenshots. The phone UI preview uses approximate Arial type and intentionally leaves the live 3D viewport blank. Model sources and part JSON are in `Projects/Siege Engine/assets/s10/`; implementation is [[S10 visual finish]]. No Figma AI media credits used.

## Figma UI design (2026-11-16)

[Throw Seeds UI in Figma](https://www.figma.com/design/gJ2sP4wkvQSvPgl3FbONIE): components and ten phone screens. Screenshots in `References/Images/Figma UI 2026-11-16/`. Notes: [[S12 Figma UI design]].
- ![[01 Garden.png]]
- ![[07 Seed Shop.png]]
- ![[05 Reveal lucky.png]]


## S14 live animation baseline — 2026-11-16

FFmpeg gdigrab recordings of the normal Studio Play session, captured before Codex corrections. These are baseline observations, not validation of the corrected candidate. See [[S14 character emotes]].

- [[References/Videos/S14/2026-11-16 existing emotes.mp4|R15 Cheer, Plant and Pump]]; [[References/Images/S14/2026-11-16 existing emotes sheet.jpg|sampled frames]].
- [[References/Videos/S14/2026-11-16 R6 clear emotes.mp4|R6 and R15 comparison]]; [[References/Images/S14/2026-11-16 R6 clear emotes.jpg|sampled frames]]. R6 is the dark temporary test avatar on the left.
- [[References/Videos/S14/2026-11-16 carry baseline.mp4|Carry arm conflict]]; [[References/Images/S14/2026-11-16 carry baseline.jpg|sampled frames]]. Local temporary model exercised the actual carry client; its model placement was imperfect, so this validates the arm conflict only.
- [[References/Videos/S14/2026-11-16 training baseline.mp4|Training arm conflict and live level-up]]; [[References/Images/S14/2026-11-16 training baseline.jpg|sampled frames]]. The actual training pose overwrites Cheer.


## S14 corrected in-game checks — 2026-11-16

- [[References/Videos/S14/2026-11-16 corrected rigs.mp4|Corrected R6/R15 emotes]]; [[References/Images/S14/2026-11-16 corrected rigs.jpg|sampled frames]].
- [[References/Videos/S14/2026-11-16 real throw and reward.mp4|Real throw, reveal and camera return]]; [[References/Images/S14/2026-11-16 real throw and reward.jpg|sampled frames]].
- [[References/Videos/S14/2026-11-16 real training level-up.mp4|Real level-up Cheer and resumed training]]; [[References/Images/S14/2026-11-16 real training level-up.jpg|sampled frames]].
- [[References/Videos/S14/2026-11-16 verified plant lift.mp4|Final visible plant lift and normal carry restoration]]; [[References/Images/S14/2026-11-16 verified plant lift.jpg|sampled frames]]; [[References/Images/S14/2026-11-16 plant lift and left HUD.jpg|single frame and left cash/power HUD]]. This final check uses a temporary local carried model with the actual carry client; the normal reward path still belongs in Selim's playtest.
- Diagnostic intermediate captures: [[References/Videos/S14/2026-11-16 corrected carry.mp4]], [[References/Images/S14/2026-11-16 corrected carry.jpg]], [[References/Videos/S14/2026-11-16 final reward celebration.mp4]], [[References/Images/S14/2026-11-16 final reward celebration.jpg]], [[References/Videos/S14/2026-11-16 delivered plant cheer.mp4]], [[References/Images/S14/2026-11-16 delivered plant cheer.jpg]], [[References/Videos/S14/2026-11-16 complete delivery check.mp4]], [[References/Images/S14/2026-11-16 complete delivery check.jpg]], [[References/Images/S14/2026-11-16 delivery payoff.jpg]]. These exposed remaining ownership/delivery issues and are not final success evidence.


## Reference typography and text-only feedback — 2026-11-16

- User clip, preserved: [[References/Videos/Text style/reference.mp4]]; [[References/Images/Text style/reference typography.jpg|typography frame]]; [[References/Images/Text style/reference sheet.jpg|sampled sheet]]. User explicitly says **rising luck must follow TFFA, not this clip**.
- Real Studio checks: [[References/Videos/Text style/real training.mp4|training and server level-up]]; [[References/Images/Text style/real training.jpg|training frame]]; [[References/Videos/Text style/luck flight.mp4|actual short throw and rising luck]]; [[References/Images/Text style/luck flight.jpg|flight progression]].
- Manually queued visual check: [[References/Videos/Text style/level-up visual check.mp4]]; [[References/Images/Text style/level-up visual check.jpg]].
- Diagnostic captures: [[References/Images/Text style/studio before.jpg]], [[References/Images/Text style/studio text pass.jpg]], [[References/Images/Text style/studio final state.jpg]], [[References/Videos/Text style/real throw.mp4]], [[References/Videos/Text style/real throw retest.mp4]], [[References/Images/Text style/throw sheet.jpg]], [[References/Images/Text style/throw retest sheet.jpg]]. The first attempts did not produce a flight. See [[Reference typography and text-only feedback]].


- 2026-11-16: [[References/Images/S14/2026-11-16 circular 2x bubble.jpg|Circular 2× boost bubble, verified in live Studio training]]. See [[2026-11-16 circular 2x bubble restored]].

## S15 cool pass — 2026-11-17
- [[References/Images/S15 throw before.jpg|Flight before S15]] (flat camera, huge luck number, full-width zone bar, trail cone) and [[References/Images/S15 throw after.jpg|flight after S15]] (looks down at the seed, small luck, soft zone strip, thin trail).
- [[References/Images/S15 hub after.jpg|Hub after S15]]: tan fences, bright blue leaderboards, nearby-only labels.

## S17 twenty-zone foundation — 2026-11-17
All captured in live Studio Play. See [[S17 Twenty-zone foundation]].
- [[References/Images/S17/s17-01-hub-unchanged.jpg|Hub]]: unchanged by S17 (1,676 hub parts before and after).
- [[References/Images/S17/s17-02-long-flight-sky-garden.jpg|Long flight]] passing Sky Garden on the way to zone 19/20.
- [[References/Images/S17/s17-03-zone20-placeholder-landing.jpg|Zone 20 landing]]: placeholder ground in Genesis Grove's colours, far distance sign "44000".
- [[References/Images/S17/s17-04-index-140-plants.jpg|Plant Index]] listing all 140 plants, and [[References/Images/S17/s17-05-index-far-zone-incomes.jpg|far-zone incomes]] shown as $6Qa/s.
- [[References/Images/S17/s17-06-cactus-flight-unchanged.jpg|Cactus Desert flight]]: early zones look the same.

## S18 throw and flight — 2026-11-17
All captured in live Studio Play. See [[S18 Throw and flight]].
- [[References/Images/S18/s18-01-zone-gate-ahead-while-aiming.jpg|Zone gate ahead]] while aiming (Berry Forest arch).
- [[References/Images/S18/s18-02-trail-wedge-before-fix.jpg|Trail before the fix]]: a white wedge pointing at the camera (now shorter and fainter).
- [[References/Images/S18/s18-03-zone-stamp-over-seed-before.jpg|Zone stamp before]]: covered the seed. [[References/Images/S18/s18-05-zone-stamp-under-seed-after.jpg|After]]: below the seed, with "TAP TO SPEED UP".
- [[References/Images/S18/s18-04-perfect-release-crack.jpg|Perfect release]]: crack bits and PERFECT at the feet.
- [[References/Images/S18/s18-06-luck-rainbow-hit-purple-before-fix.jpg|Rainbow luck before the fix]]: 29.81X showed purple; the rainbow now skips purple.
- [[References/Images/S18/s18-07-shake-button-and-gates.jpg|SHAKE button]] under SOUND, with gates down the valley.

## S19 zone art — 2026-11-17
All captured in live Studio Play, except the Blender sheets. See [[S19 Zone art]].
- Blender contact sheets for every zone's models: `References/Images/S19/blender/zone07.png` to `zone20.png` (e.g. [[References/Images/S19/blender/zone13.png|Rainbow Falls models]]).
- One look down each zone:
  - [[References/Images/S19/S19_zone07_sky_garden.jpg|7 Sky Garden]]
  - [[References/Images/S19/S19_zone08_autumn_orchard.jpg|8 Autumn Orchard]]
  - [[References/Images/S19/S19_zone09_coral_lagoon.jpg|9 Coral Lagoon]]
  - [[References/Images/S19/S19_zone10_candy_canyon.jpg|10 Candy Canyon]]
  - [[References/Images/S19/S19_zone11_blossom_hills.jpg|11 Blossom Hills]]
  - [[References/Images/S19/S19_zone12_crystal_cliffs.jpg|12 Crystal Cliffs]]
  - [[References/Images/S19/S19_zone13_rainbow_falls.jpg|13 Rainbow Falls]]
  - [[References/Images/S19/S19_zone14_clockwork_garden.jpg|14 Clockwork Garden]]
  - [[References/Images/S19/S19_zone15_storm_plateau.jpg|15 Storm Plateau]]
  - [[References/Images/S19/S19_zone16_golden_ruins.jpg|16 Golden Ruins]]
  - [[References/Images/S19/S19_zone17_moon_meadow.jpg|17 Moon Meadow]]
  - [[References/Images/S19/S19_zone18_asteroid_reef.jpg|18 Asteroid Reef]]
  - [[References/Images/S19/S19_zone19_dreamland.jpg|19 Dreamland]]
  - [[References/Images/S19/S19_zone20_genesis_grove.jpg|20 Genesis Grove]]
- [[References/Images/S19/S19_zone13_gate_rainbow_colours.jpg|Rainbow Falls gate]]: the rainbow with its new blue inner band (it read violet before).
- [[References/Images/S19/S19_bug_far_rainbow_after_camera_jump.jpg|Rainbow glitch]]: after a long camera jump the far rainbow drew at the wrong size. [[References/Images/S19/S19_zone12_after_jump_fix.jpg|After the fix]].
- Flyover: [[References/Images/S19/S19_bug_flyover_pips_tall.jpg|pips as tall bars (bug)]], then fixed: [[References/Images/S19/S19_flyover_clockwork_garden.jpg|Clockwork Garden]], [[References/Images/S19/S19_flyover_asteroid_reef.jpg|Asteroid Reef]], [[References/Images/S19/S19_flyover_autumn_orchard.jpg|Autumn Orchard]] (big name, cash count-up, pips in order).
- Flicker fix (pre-S24 S19-5), seen live in Studio after the fix: [[References/Images/S19/S19-5_after_barn_and_clock_tower.jpg|red barn and clock tower]], [[References/Images/S19/S19-5_after_sky_rainbow.jpg|Sky Rainbow]], [[References/Images/S19/S19-5_after_candy_gate.jpg|candy gate]], [[References/Images/S19/S19-5_after_biome_rock_koi_pond.jpg|biome rock and koi pond]], [[References/Images/S19/S19-5_after_sprout_and_petals.jpg|Genesis sprout and petal patch]]. (The candy gate and biome rock pictures are from the first try, with 0.04-stud nudges. The others show the final data.)
- [[References/Images/S19/S19_zone_map_board.jpg|Zone Map board]] above the leaderboards, and [[References/Images/S19/S19_zone_map_stamp.jpg|a tile stamping on]].

## S20 plant art — 2026-11-17
Blender galleries made before wiring the plants in, and live Studio Play captures. See [[S20 Plant art]].
- Blender galleries, one per zone, commonest plant first (piece counts in brackets): `References/Images/S20/zone07.png` to `zone20.png` (e.g. [[References/Images/S20/zone10.png|Candy Canyon plants]], [[References/Images/S20/zone20.png|Genesis Grove plants]]).
- Garden of 36 (zones 10, 12, 17–20):
  - [[References/Images/S20/live-garden36-rain-dance.jpg|Dancing in the rain]]
  - [[References/Images/S20/live-garden36-wave.jpg|Turning and waving as you walk back in]]
  - [[References/Images/S20/live-garden-dreamland.jpg|Dreamland after the pillow fix]] (it looked dark grey with Fabric)
- Index:
  - [[References/Images/S20/live-index-coral-candy.jpg|Coral Lagoon and Candy Canyon]]
  - [[References/Images/S20/live-index-rainbow-clock.jpg|Rainbow Falls and Clockwork Garden]]
  - [[References/Images/S20/live-index-moon-asteroid.jpg|Moon Meadow and Asteroid Reef]]
  - [[References/Images/S20/live-index-dream-genesis.jpg|Dreamland and Genesis Grove]]
- [[References/Images/S20/live-reveal-bloom-of-ages.jpg|Reveal]]: Bloom of Ages from a real throw to Genesis Grove, with its outline.

## S21 landing and reveal — 2026-11-17
Live Studio Play captures. See [[S21 Landing and reveal]].
- [[References/Images/S21/S21 bigger garden.jpg|The 60-stud garden full of big plants]]
- [[References/Images/S21/S21 luck 690X emoji zone.jpg|690X LUCK and the ⏰ Clockwork Garden stamp]]
- [[References/Images/S21/S21 luck 9989X zone 20.jpg|9,989X LUCK in Genesis Grove]]
- [[References/Images/S21/S21 secret gold shatter.jpg|Secret reveal: gold shatter and 1 IN 2.5M]]
- [[References/Images/S21/S21 zone 20 reveal.jpg|A zone 20 reveal]]
- [[References/Images/S21/S21 lucky aura pill.jpg|The LUCKY AURA 5x timer]]

## S22 hub, training and garden — 2026-11-17
Live Studio Play captures. See [[S22 Hub, training and garden]].
- [[References/Images/S22/S22 first-join swoop hub.jpg|First-join swoop: windmills, waterfalls, birds, monument]]
- [[References/Images/S22/S22 seed monument.jpg|Gold seed monument by the throw spot]]
- [[References/Images/S22/S22 podium statue.jpg|Winners' podium with a gold avatar statue]]
- [[References/Images/S22/S22 garden showcase at gate.jpg|Best plant on the showcase stand outside the gate]]
- [[References/Images/S22/S22 border flowers.jpg|Border flowers in the best zone's colours]]
- [[References/Images/S22/S22 training view.jpg|Training: trainer along the walkway, no label behind STOP]]
- [[References/Images/S22/S22 trainer objects 6-15.jpg|Thrown objects for trainers 6-15]]

## S23 every menu and the HUD — 2026-11-17
Live Studio Play captures. See [[S23 Every menu and the HUD]].
- [[References/Images/S23/S23 seed shop new seeds.jpg|Seed Shop: new seed looks (Moon, Dream, Genesis) with ODDS buttons]]
- [[References/Images/S23/S23 odds browser.jpg|ODDS browser: zone chips, ??? plants, "1 in X"]]
- [[References/Images/S23/S23 index.jpg|Index: 20 zone tabs, zone banner and progress, silhouettes]]
- [[References/Images/S23/S23 quest complete toast.jpg|QUEST COMPLETE! toast with icon]]
- [[References/Images/S23/S23 welcome back.jpg|Welcome back card on the house panel with COLLECT]]
- [[References/Images/S23/S23 collect coins.jpg|COLLECT: cash bits fly into the money counter]]
- [[References/Images/S23/S23 training level bar.jpg|TFFA-style training level bar under STOP]]
- [[References/Images/S23/S23 training labels stacked.jpg|Training: "Jump to exit" above the 2x XP timer (no overlap)]]

## Launch a Seed sound pass (2026-11-18)

[[Launch a Seed sound pass]] indexes the two original TFFA gameplay recordings for acoustic study. Both contain stereo 48 kHz AAC. Verified metadata: `References/Audio/2026-11-18 TFFA sound pass/reference metadata.json`. No extracted or generated sound media yet; listening and generation remain pending.

## ElevenLabs sound prototypes (2026-11-18)

- [[References/Audio/2026-11-18 ElevenLabs/ui_button_pop_v01.wav|Button pop, variation 1]] — first of four generated 0.5-second variants. Prompt and settings: `References/Audio/2026-11-18 ElevenLabs/ui_button_pop.json`. Not auditioned or integrated. See [[Launch a Seed sound pass]].

## ElevenLabs game sounds and music (2026-11-18, Claude)

- Study of the TFFA audio (onsets, spectrograms, music tempo and cuts): [[TFFA sound study]]. Analysis images are in `References/Audio/2026-11-18 TFFA sound pass/study/`.
- 73 raw takes (sound effects v3, music v2.5): `References/Audio/2026-11-18 ElevenLabs/raw/`. Prompts are in `sound list.json`.
- Packed game files (the ones that go to Roblox): `References/Audio/2026-11-18 ElevenLabs/packed/`. That folder holds `sfx.ogg`, `loops.ogg`, `music_hub.ogg`, `music_hype.ogg` and `sound_pack.json`.
- Free ElevenLabs plan: attribution / non-commercial terms apply. See [[Launch a Seed sounds]].

## TFFA shop for the Store rebuild (2026-11-18)
![[TFFA shop featured.png]] ![[TFFA shop packs.png]] ![[TFFA shop gamepasses.png]] ![[TFFA shop free item.png]]
- Frames from the 2026-11-13 TFFA video at 2:06, 2:09, 2:12 and 2:14, in `Images/Store 2026-11-18/`. Charcoal window, orange title bar, red X, dark section pills with side lines, gradient cards with diagonal shine, ODDS pills, green Robux buttons. Used for [[Store and luck popups 2026-11-18]]. None of the reference videos shows TFFA's throw-luck popup.
- ![[TFFA small offer card.png]] ![[TFFA small offer card close-up.png]] TFFA's small offer cards ("NEW EQUIPMENT!", "NEW FOOD UNLOCKED!") at 1:33 and 1:38 of the 2026-11-13 video: coloured title bar, small red X, dark body, picture, one green button, a bar along the bottom that runs down. The small luck cards copy this shape.

## Phone HUD fix (2026-11-18)
- ![[Selim phone before.png]] Selim's phone screenshot: menu tiles on the money lines, right column into the jump button, TOUR behind Plants.
- ![[Studio phone before.jpg]] ![[Studio phone after no TOUR.jpg]] Studio's phone view (750 x 381) before and after the fix. `Studio phone after.jpg` is the first pass, with TOUR still shown. All in `Images/Phone HUD 2026-11-18/`. See [[Phone HUD fix 2026-11-18]].

## Thumbnails and icon (2026-11-19)
- Selim's references: Throw Food For Animals' icon and three thumbnails (player throwing food at a leaping creature, a black silhouette mystery creature, an arc over zone blocks). Shared in chat, not saved as files.
- ![[thumb_1_giant_plant.png]] ![[thumb_2_mystery_plant.png]] ![[thumb_3_zone_arc.png]] ![[icon_launch_a_seed.png]] Launch a Seed's own versions, rendered in Blender with no text, in `Images/Thumbnails/`. See [[Thumbnails and icon]].
- Second set of 10 (same day): ![[thumb_4_huge_gold_plant.png]] ![[thumb_5_diamond_plant.png]] ![[thumb_6_rainbow_plant.png]] ![[thumb_7_galaxy_plant.png]] ![[thumb_8_seed_volley.png]] ![[thumb_9_garden_flex.png]] ![[thumb_10_reveal_burst.png]] ![[thumb_11_three_mysteries.png]] ![[thumb_12_sky_island.png]] ![[thumb_13_candy_rain.png]]
- Lettered PNGs and the title artwork are indexed in [[Thumbnails and icon#Lettered exports (2026-11-19)]]. [[Launch a Seed thumbnail preview.png|Preview]] · [[Launch a Seed wordmark.png|Transparent wordmark]] · [[Launch a Seed - 13 thumbnails and icon.zip|ZIP of all 14 finished PNGs]].
