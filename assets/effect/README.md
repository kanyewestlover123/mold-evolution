# Effects: +1 Mold Evolution

26 effects: the 20 disinfectant attack effects, the infect aura, the collision hit, unit infected,
level up, rebirth and fuse. Preview sheet: [`previews/_all.png`](previews/_all.png). Every effect also has an
animated preview GIF (`previews/<id>.gif`) and a 4-frame strip (`previews/<id>.png`).

## Install (Studio)

Open `install_effects.luau`, copy everything, paste into **View > Command Bar** and press Enter.
It builds every effect into `ReplicatedStorage/Assets/effect/<id>`. No code changes: `Assets.playEffect`
finds them. Running it again is safe.

**Nothing to upload.** Every texture is one of Roblox's built-in particle textures
(`rbxasset://textures/particles/...`), so the effects work the moment they are installed.

## Training absorb pieces

`install_effects_train.luau` builds the training animation's orb, trail, ring flash, landing pop and
blip (`fx_train_*`, `sfx_train_absorb`). It is written by hand, not generated. Its header says what
the game expects from each piece.

## How an effect works

The game clones the effect into a part (a unit's PrimaryPart, or the character's root), calls
`:Emit(EmitCount)` on each ParticleEmitter, then destroys it. So each effect is **one Attachment named
the ID** holding ParticleEmitters and a PointLight:

- **Bursts** (hit, unit infected, level up, rebirth, fuse) have `Rate = 0` and an `EmitCount` attribute.
  Their multi-beat timing (the rebirth implodes, whites out, then bursts) comes from per-layer
  Transparency and Size delays, so no scripts are needed.
- **Looping effects** (the aura and the 20 attack effects) have a `Rate` and `EmitCount = 0`.
- Player effects sit at the feet (Attachment Position `0, -3, 0`); unit effects sit at the unit's centre.
- **The aura's edge is drawn exactly at the 10-stud reach** (`GameConfig.auraRadius`): the ring
  texture's bright band is measured, and the particle size is set so the band lands on the radius.
  If the aura radius changes, change `AURA_R` in `_build/effects.py` and rebuild.
- Spray and beam attacks (Vinegar Spray, Pressure Washer) emit from the unit's Front face, so they aim
  where the unit is facing.

| ID | Layers | What it looks like | Preview |
| --- | --- | --- | --- |
| `fx_01_attack` | SoapBubbles, Suds, Glints | rainbow soap bubbles, suds trail and glints | [gif](previews/fx_01_attack.gif) |
| `fx_02_attack` | SprayCone, Droplets, AcidFume | acid-yellow spray cone with droplets and fumes, aimed where the unit faces | [gif](previews/fx_02_attack.gif) |
| `fx_03_attack` | SplashLob, Splats, ChlorineFume | lobbed bleach splashes, cyan splat rings, chlorine fumes | [gif](previews/fx_03_attack.gif) |
| `fx_04_attack` | SteamJet, DetergentBubbles, HeatPulse | pulsing steam jet, blue detergent bubbles, heat pulse | [gif](previews/fx_04_attack.gif) |
| `fx_05_attack` | PowderCloud, Glitter, Grains | drifting lilac powder clouds, glitter and falling grains | [gif](previews/fx_05_attack.gif) |
| `fx_06_attack` | Fizz, PopRings, Sparks | rising fizz bubbles that pop into expanding rings | [gif](previews/fx_06_attack.gif) |
| `fx_07_attack` | WaterBeam, Mist, Spatter | a high-pressure water beam with mist and spatter, aimed forward | [gif](previews/fx_07_attack.gif) |
| `fx_08_attack` | Sprinkler, ToxicMist, Leaves | a rotating-sprinkler fountain of green droplets with toxic mist | [gif](previews/fx_08_attack.gif) |
| `fx_09_attack` | Crystals, Ripples, Glint | falling blue crystals, spreading ripples, glints | [gif](previews/fx_09_attack.gif) |
| `fx_10_attack` | SweepDust, AmmoniaFume, CleanSparkle | dust kicked out behind the sweeper, violet ammonia fumes, clean sparkles | [gif](previews/fx_10_attack.gif) |
| `fx_11_attack` | FoamBlobs, SplitBits, SanBubbles | big foam blobs that split into smaller bits, pink bubbles | [gif](previews/fx_11_attack.gif) |
| `fx_12_attack` | UVRays, UVHalo, UVSparkle | ultraviolet rays sweeping out on every side, violet halo | [gif](previews/fx_12_attack.gif) |
| `fx_13_attack` | SteamBurst, HotCore, Condense | scalding steam bursts with a hot orange core and condensation drips | [gif](previews/fx_13_attack.gif) |
| `fx_14_attack` | OzoneWave, Arcs, Haze | teal ozone waves pulsing outward with crackling arcs | [gif](previews/fx_14_attack.gif) |
| `fx_15_attack` | MistBank, MistCore, Toxic | expanding banks of yellow-green chlorine mist | [gif](previews/fx_15_attack.gif) |
| `fx_16_attack` | Thruster, Contrail, ScanBlink | cyan thruster flames, contrails and a red scanner blink | [gif](previews/fx_16_attack.gif) |
| `fx_17_attack` | IceShards, FrostMist, Snowflakes | ice shard volleys, sinking frost mist and snowflakes | [gif](previews/fx_17_attack.gif) |
| `fx_18_attack` | Flames, Embers, Smoke | roaring flame jet with embers and dark smoke | [gif](previews/fx_18_attack.gif) |
| `fx_19_attack` | RadRings, RadGlow, Isotopes | sickly-green radiation rings rotating out, isotope sparks | [gif](previews/fx_19_attack.gif) |
| `fx_20_attack` | MegaRings, MegaFlames, MegaSteam, MegaBubbles, MegaArcs | every earlier pattern at once: crimson-gold rings, flames, steam, bubbles, arcs | [gif](previews/fx_20_attack.gif) |
| `fx_infect_aura` | EdgeRing, EdgeRing2, Pulse, Floor, Spores, Twinkle | the infection reach, drawn exactly at the 10-stud aura radius | [gif](previews/fx_infect_aura.gif) |
| `fx_collision_hit` | Flash, Star, ShockRing, Sparks, Splash, Puff | hit flash: white-hot flash, shock ring, disinfectant splash and sparks | [gif](previews/fx_collision_hit.gif) |
| `fx_unit_infected` | Flash, ToxicWave, ToxicWave2, MoldPuffs, SporeFountain, Sparkles, Bubbles | the unit erupts in mold: green flash, toxic shockwave, spore fountain | [gif](previews/fx_unit_infected.gif) |
| `fx_levelup` | FloorRing, FloorGlow, Pillar, Fountain, Star, Confetti | golden pillar of light, floor ring and a sparkle fountain | [gif](previews/fx_levelup.gif) |
| `fx_rebirth` | Implode, Charge, WhiteOut, RainbowRing, SkyPillar, StarStorm, Nebula, Vortex | cosmic rebirth: implosion, white-out, rainbow rings, star storm and a pillar to the sky | [gif](previews/fx_rebirth.gif) |
| `fx_fuse` | GoldImplode, Gather, Pop, PopStar, RainbowBurst, Ring | five spores collapse into one: gold rings implode, then a rainbow burst | [gif](previews/fx_fuse.gif) |

## Editing

```
python assets/effect/_build/effects.py            # everything
python assets/effect/_build/effects.py fx_rebirth # one effect's previews (the installer is always rebuilt)
```

- `_build/effects.py`: all 26 designs, plus the Luau generator
- `_build/fxsim.py`: a small preview simulator of Roblox ParticleEmitters, using the real built-in textures (`_build/tex/`, converted from the Roblox client). Studio is still the final word on exact looks.
