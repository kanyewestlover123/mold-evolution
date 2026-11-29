---
tags: [roblox, throw-seeds, design]
---
# S3 plant roster and interfaces

User authorized full S3 on 2026-11-15, including seven finished plants per zone. See [[THROW_SEEDS_BUILD_BRIEF]] and [[S3 Plants and rarity]]. Codex owns models; Claude owns catalog economics and server rolls. Sky Garden remains locked; prepare its seven models without opening the zone.

## Catalog contract

Keep existing Config.Critters schema for compatibility. Each new definition has Shape="Plant", PlantKind from below, Crown from below, Body and Accent colors, plus Id, Name, Band, Rarity, Income, Odds, Size. IDs are the displayed names with spaces removed. Seven entries per band (1–7). All names below are original design proposals selected by Codex under delegated design ownership.

Preserve legacy animal definitions for existing saved records via a separate lookup-only Config.LegacyCritters; never include them in new rolls. Keep old mutation rules unchanged until S7. Use the eight brief rarity labels; retain legacy Mythic lookup compatibility without an extra active rarity. Seven plants cannot cover eight rarities in every zone: early zones omit Prismatic, later zones omit Common. Rarity does not require every tier in every zone.

PlantKind defines silhouette; Crown adds distinctive geometry. All crowns are geometric, no glow. The common body has root feet, leaf arms and a friendly face. Rarity increases scale modestly, within carry/camera limits. No sound.

| Zone | Plant name | PlantKind | Crown | Body / Accent palette |
|---|---|---|---|---|
| Sunflower Fields | Piproot | Carrot | Sprig | orange / leaf green |
| Sunflower Fields | Butterbutton | Flower | Buttons | yellow / cream |
| Sunflower Fields | Rosy Nibble | Berry | Seeds | strawberry / pale yellow |
| Sunflower Fields | Clover Captain | Clover | Cap | emerald / mint |
| Sunflower Fields | Honeywheel | Sunflower | Rays | golden yellow / brown |
| Sunflower Fields | Tulip Tumbler | Tulip | Ribbon | pink / lavender |
| Sunflower Fields | Dawn Duchess | Lotus | Crown | peach / gold |
| Berry Forest | Bilberry Buddy | Berry | Sprig | blueberry / teal |
| Berry Forest | Button Bonnet | Mushroom | Spots | coral / cream |
| Berry Forest | Acorn Scout | Acorn | Cap | tan / chestnut |
| Berry Forest | Fern Fiddler | Fern | Spiral | lime / emerald |
| Berry Forest | Bramble Bunch | Cluster | Thorns | purple / rose |
| Berry Forest | Lantern Morel | Mushroom | Lattice | amber / pale yellow |
| Berry Forest | Elderbloom Sage | Tree | Antlers | violet / lilac |
| Cactus Desert | Pebble Prickle | Cactus | Thorns | sage / cream |
| Cactus Desert | Pear Paddle | Paddle | Blossom | turquoise / pink |
| Cactus Desert | Dune Dancer | Tumble | Ribbon | sand / orange |
| Cactus Desert | Aloe Admiral | Aloe | Cap | mint / sea green |
| Cactus Desert | Barrel Baron | Barrel | Ribs | emerald / yellow |
| Cactus Desert | Oasis Oracle | Palm | Droplets | jade / aqua |
| Cactus Desert | Sunspine Sovereign | Agave | Crown | gold / coral |
| Tropic Jungle | Coco Caper | Coconut | Sprig | chestnut / cream |
| Tropic Jungle | Mango Mambo | Mango | Ribbon | orange / rose |
| Tropic Jungle | Snapleaf | Flytrap | Teeth | lime / pink |
| Tropic Jungle | Papaya Paddle | Papaya | Seeds | tangerine / dark brown |
| Tropic Jungle | Bromelia Belle | Bromeliad | Blossom | magenta / turquoise |
| Tropic Jungle | Monstera Monarch | Monstera | Crown | emerald / gold |
| Tropic Jungle | Dragonfruit Duke | Dragonfruit | Spikes | pink / lime |
| Frost Peaks | Snowbell Sprite | Bell | Droplets | white / ice blue |
| Frost Peaks | Icicle Iris | Iris | Spikes | blue / lilac |
| Frost Peaks | Pine Pompom | Pine | Snow | teal / white |
| Frost Peaks | Cranberry Cozy | Cluster | Scarf | crimson / pink |
| Frost Peaks | Glacier Rosette | Rosette | Crystal | aqua / white |
| Frost Peaks | Aurora Orchid | Orchid | Ribbon | lavender / mint |
| Frost Peaks | Rime Regent | Lotus | Crystal | pale blue / violet |
| Lava Gardens | Pepper Peppy | Pepper | Sprig | scarlet / lime |
| Lava Gardens | Cinder Cone | Cone | Ribs | terracotta / orange |
| Lava Gardens | Saffron Spark | Flower | Rays | orange / yellow |
| Lava Gardens | Magma Maraca | Melon | Lattice | coral / golden yellow |
| Lava Gardens | Obsidian Okra | Okra | Spikes | plum / peach |
| Lava Gardens | Phoenix Petal | Lily | Wings | orange / crimson |
| Lava Gardens | Solstice Sultan | Sunflower | Crown | gold / magenta |
| Sky Garden | Cloudcot | Cotton | Cloud | white / blue |
| Sky Garden | Comet Carambola | Star | Ribbon | yellow / peach |
| Sky Garden | Moonmallow | Bell | Crescent | lilac / cream |
| Sky Garden | Nimbus Nectar | Pitcher | Droplets | aqua / blue |
| Sky Garden | Orbit Olive | Olive | Orbit | mint / purple |
| Sky Garden | Aster Astronaut | Aster | Crystal | lavender / pink |
| Sky Garden | Prism Paragon | Lotus | Prism | pink / cyan |

## Delivery interface

Keep Caught payload and growthTimes names compatible. where="Held" means a hand reward. Client reveal remains at the landing spot and returns the camera; no garden walk or teleport. Server owns Held persistence, carry welding and readiness. Skip must complete delivery once; client never grants a reward.

## Rolls

Zone from authoritative stopping distance. Seed Luck × Perfect multiplier × existing displayed zoneLuck feeds server roll weights. Tune weights in Config to keep high tiers rare even at maximum seed/LUCK; test all seeds and zone boundaries. Catalog incomes remain configurable. No seed-shop expansion or new weather in S3.
