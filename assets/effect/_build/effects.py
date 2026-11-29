# effects.py - the 26 Mold Evolution effects: 20 disinfectant attack effects, the infect aura,
# collision hit, unit infected, level up, rebirth and fuse.
#
# CONTRACT (src/shared/Assets.luau playEffect): the game clones ReplicatedStorage/Assets/effect/<id>
# into a part (the unit's PrimaryPart or the character's root), calls :Emit(EmitCount attribute)
# on every ParticleEmitter, and destroys it after `life` seconds (3 by default; the aura and the
# attack effects live until the zone ends). So every effect is ONE Attachment named the ID holding
# ParticleEmitters (+ a PointLight). Bursts use Rate 0 and EmitCount; continuous effects use Rate
# and EmitCount 0. Multi-beat timing (implode, then burst) comes from per-layer Transparency
# delays, so no scripts are needed. Every texture is a built-in rbxasset particle texture, so
# nothing has to be uploaded and the effects work the moment they are installed.
#
#   python assets/effect/_build/effects.py           -> assets/effect/install_effects.luau + previews/

import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import fxsim as S  # noqa: E402

OUT = os.path.normpath(os.path.join(HERE, ".."))

SP, SM, GL, RING, BUB = "sparkles_main", "smoke_main", "explosion01_implosion_main", "explosion01_shockwave_main", "forcefield_vortex_main"
FIRE, CORE, SQ, SPK = "fire_main", "explosion01_core_main", "SquareParticle", "fire_sparks_main"
TEXPATH = {n: f"rbxasset://textures/particles/{n}.dds" for n in (SP, SM, GL, RING, BUB, FIRE, CORE, SPK)}
TEXPATH[SQ] = "rbxasset://textures/particles/SquareParticle.png"
# the ring textures' bright band sits at this fraction of the particle's width, from the centre:
RING_R, BUB_R = 0.22, 0.41


def fade(a_in=0.1, a_out=0.35, base=0.0):
    return [(0, 1), (a_in, base), (1 - a_out, base), (1, 1)]


def grow(a, b, mid=None):
    return [(0, a), (1, b)] if mid is None else [(0, a), (0.5, mid), (1, b)]


def delay(at, base=0.0, out=0.3):
    """Invisible until `at` (fraction of life), then visible, then fade: a later beat."""
    return [(0, 1), (max(0.001, at - 0.001), 1), (at, base), (1 - out, base), (1, 1)]


def E(name, tex, **p):
    p["Name"], p["Texture"] = name, tex
    p.setdefault("LightInfluence", 0)
    return p


G = (0, -30, 0)  # particle gravity that reads well at Roblox scale


# ------------------------------------------------------- attack effects ---
def attack(zid, name, emitters, light=None, desc=""):
    return dict(id=f"fx_{zid:02d}_attack", kind="attack", desc=desc, offset=(0, 0, 0), emitters=emitters, light=light)


ATTACKS = [
    attack(1, "Dish Soap", [
        E("SoapBubbles", BUB, Rate=9, EmitCount=0, Lifetime=(1.4, 2.4), Speed=(1, 3), SpreadAngle=(70, 70), Acceleration=(0, 2.5, 0), Drag=0.6,
          Size=grow(0.5, 1.5, 1.3), Transparency=fade(0.15, 0.25, 0.05), Color=[(0, "#9EF6FF"), (0.5, "#FFB3F0"), (1, "#C9FF9E")], Brightness=1.6,
          LightEmission=0.6, RotSpeed=(-60, 60), Rotation=(0, 360)),
        E("Suds", SM, Rate=16, EmitCount=0, Lifetime=(0.7, 1.2), Speed=(0.3, 1.2), SpreadAngle=(180, 180), Drag=1,
          Size=grow(0.9, 2.4), Transparency=fade(0.08, 0.6, 0.25), Color="#FFFFFF", Brightness=1.2, Rotation=(0, 360), RotSpeed=(-40, 40)),
        E("Glints", SP, Rate=5, EmitCount=0, Lifetime=(0.3, 0.5), Speed=(0, 0.5), SpreadAngle=(180, 180), Size=[(0, 0), (0.4, 1.4), (1, 0)],
          Color="#E8FFFF", Brightness=3, LightEmission=1, Rotation=(0, 90)),
    ], light=("#9EF6FF", 1.2, 8), desc="rainbow soap bubbles, suds trail and glints"),
    attack(2, "Vinegar Spray", [
        E("SprayCone", SM, Rate=26, EmitCount=0, EmissionDirection="Front", Lifetime=(0.45, 0.7), Speed=(9, 13), SpreadAngle=(22, 22), Drag=2.5,
          Size=grow(0.6, 3.6), Transparency=fade(0.05, 0.6, 0.35), Color=[(0, "#FFFFFF"), (1, "#E9FF8A")], Brightness=1.3, LightEmission=0.3,
          Rotation=(0, 360), RotSpeed=(-90, 90)),
        E("Droplets", GL, Rate=22, EmitCount=0, EmissionDirection="Front", Lifetime=(0.5, 0.8), Speed=(13, 18), SpreadAngle=(14, 14),
          Acceleration=G, Size=grow(0.45, 0.2), Transparency=fade(0.02, 0.3), Color="#F4FFB0", Brightness=2.2, LightEmission=0.8),
        E("AcidFume", SM, Rate=5, EmitCount=0, Lifetime=(1.2, 1.8), Speed=(0.5, 1.2), Acceleration=(0, 1.5, 0), SpreadAngle=(40, 40),
          Size=grow(1, 3), Transparency=fade(0.2, 0.5, 0.6), Color="#D7FF5A", Rotation=(0, 360)),
    ], light=("#E9FF8A", 1, 7), desc="acid-yellow spray cone with droplets and fumes, aimed where the unit faces"),
    attack(3, "Bleach", [
        E("SplashLob", GL, Rate=14, EmitCount=0, Lifetime=(0.8, 1.1), Speed=(10, 14), SpreadAngle=(35, 35), Acceleration=(0, -40, 0),
          Size=grow(0.7, 0.35), Transparency=fade(0.02, 0.25), Color="#E6FBFF", Brightness=2.4, LightEmission=0.7),
        E("Splats", RING, Rate=2.5, EmitCount=0, Orientation="VelocityPerpendicular", Speed=0.01, Lifetime=0.6, Size=grow(2, 9),
          Transparency=fade(0.05, 0.7, 0.1), Color="#7FF4FF", Brightness=3, LightEmission=1, Rotation=(0, 360)),
        E("ChlorineFume", SM, Rate=7, EmitCount=0, Lifetime=(1, 1.6), Speed=(0.5, 1.5), Acceleration=(0, 2, 0), SpreadAngle=(60, 60),
          Size=grow(1.2, 3.2), Transparency=fade(0.2, 0.5, 0.55), Color="#BFF8FF", Brightness=1.3, Rotation=(0, 360)),
    ], light=("#BFF8FF", 1.2, 8), desc="lobbed bleach splashes, cyan splat rings, chlorine fumes"),
    attack(4, "Hot-Wash Detergent", [
        E("SteamJet", SM, Rate=20, EmitCount=0, Lifetime=(0.8, 1.2), Speed=(7, 11), SpreadAngle=(9, 9), Drag=1.5,
          Size=grow(0.8, 5), Transparency=fade(0.05, 0.6, 0.2), Color=[(0, "#FFFFFF"), (1, "#BFE3FF")], Brightness=1.4, Rotation=(0, 360), RotSpeed=(-50, 50)),
        E("DetergentBubbles", BUB, Rate=7, EmitCount=0, Lifetime=(1, 1.6), Speed=(2, 5), SpreadAngle=(50, 50), Drag=1, Acceleration=(0, 2, 0),
          Size=grow(0.3, 0.9), Transparency=fade(0.1, 0.3), Color="#7FC8FF", Brightness=2, LightEmission=0.7, RotSpeed=(-90, 90)),
        E("HeatPulse", GL, Rate=1.6, EmitCount=0, Speed=0, Lifetime=0.6, Size=grow(2, 5), Transparency=fade(0.1, 0.8, 0.5),
          Color="#4FA8FF", Brightness=2.5, LightEmission=1),
    ], light=("#7FC8FF", 1.4, 9), desc="pulsing steam jet, blue detergent bubbles, heat pulse"),
    attack(5, "Borax Powder", [
        E("PowderCloud", SM, Rate=9, EmitCount=0, Lifetime=(1.6, 2.4), Speed=(1, 3), SpreadAngle=(180, 180), Drag=1.2, Acceleration=(0, -0.6, 0),
          Size=grow(1.5, 6), Transparency=fade(0.15, 0.55, 0.3), Color=[(0, "#FFFFFF"), (1, "#E3D6FF")], Brightness=1.25, Rotation=(0, 360), RotSpeed=(-25, 25)),
        E("Glitter", SP, Rate=14, EmitCount=0, Lifetime=(0.5, 0.9), Speed=(1, 4), SpreadAngle=(180, 180), Drag=1.5, Size=[(0, 0), (0.3, 0.7), (1, 0)],
          Color="#E9DBFF", Brightness=3, LightEmission=1, Rotation=(0, 90), RotSpeed=(-120, 120)),
        E("Grains", SQ, Rate=12, EmitCount=0, Lifetime=(0.6, 1), Speed=(2, 5), SpreadAngle=(80, 80), Acceleration=G, Size=(0.12),
          Transparency=fade(0.02, 0.2), Color="#FFFFFF", Brightness=1.5, Rotation=(0, 90), RotSpeed=(-300, 300)),
    ], light=("#E3D6FF", 1, 7), desc="drifting lilac powder clouds, glitter and falling grains"),
    attack(6, "Hydrogen Peroxide", [
        E("Fizz", BUB, Rate=24, EmitCount=0, Lifetime=(0.9, 1.5), Speed=(3, 6), SpreadAngle=(25, 25), Size=grow(0.25, 0.7),
          Transparency=fade(0.05, 0.25, 0.05), Color="#E6FFFF", Brightness=2, LightEmission=0.6, RotSpeed=(-90, 90), Acceleration=(0, 2, 0)),
        E("PopRings", RING, Rate=2.2, EmitCount=0, Speed=0.01, Lifetime=0.55, Size=grow(1.5, 10), Transparency=fade(0.03, 0.8, 0.05),
          Color="#9AF4FF", Brightness=3, LightEmission=1, Orientation="VelocityPerpendicular", Rotation=(0, 360)),
        E("Sparks", SP, Rate=10, EmitCount=0, Lifetime=(0.25, 0.4), Speed=(3, 7), SpreadAngle=(180, 180), Size=[(0, 0.6), (1, 0)],
          Color="#FFFFFF", Brightness=3, LightEmission=1),
    ], light=("#9AF4FF", 1.2, 8), desc="rising fizz bubbles that pop into expanding rings"),
    attack(7, "Pressure Washer", [
        E("WaterBeam", GL, Rate=55, EmitCount=0, EmissionDirection="Front", Lifetime=(0.3, 0.4), Speed=(38, 46), SpreadAngle=(2, 2),
          Orientation="VelocityParallel", Squash=[(0, 2.5), (1, 1.5)], Size=grow(0.6, 0.9), Transparency=fade(0.02, 0.3, 0.05),
          Color=[(0, "#FFFFFF"), (1, "#3FA9FF")], Brightness=2.5, LightEmission=0.8),
        E("Mist", SM, Rate=18, EmitCount=0, EmissionDirection="Front", Lifetime=(0.5, 0.8), Speed=(14, 20), SpreadAngle=(8, 8), Drag=3,
          Size=grow(0.8, 3.5), Transparency=fade(0.05, 0.6, 0.4), Color="#D6EEFF", Brightness=1.3, Rotation=(0, 360)),
        E("Spatter", GL, Rate=16, EmitCount=0, Lifetime=(0.4, 0.7), Speed=(4, 8), SpreadAngle=(70, 70), Acceleration=G, Size=0.25,
          Transparency=fade(0.02, 0.2), Color="#9CD3FF", Brightness=2, LightEmission=0.6),
    ], light=("#3FA9FF", 1.5, 10), desc="a high-pressure water beam with mist and spatter, aimed forward"),
    attack(8, "Fungicide Spray", [
        E("Sprinkler", GL, Rate=40, EmitCount=0, Lifetime=(0.7, 1), Speed=(10, 14), SpreadAngle=(70, 70), Acceleration=(0, -34, 0),
          Size=grow(0.4, 0.25), Transparency=fade(0.02, 0.2), Color="#B9FF5C", Brightness=2.4, LightEmission=0.8, Orientation="VelocityParallel", Squash=1.2),
        E("ToxicMist", SM, Rate=8, EmitCount=0, Lifetime=(1.2, 1.8), Speed=(2, 4), SpreadAngle=(180, 20), Drag=1.5, Size=grow(1.5, 4.5),
          Transparency=fade(0.15, 0.5, 0.5), Color="#8BE04A", Brightness=1.2, Rotation=(0, 360)),
        E("Leaves", SQ, Rate=5, EmitCount=0, Lifetime=(1, 1.4), Speed=(3, 6), SpreadAngle=(90, 90), Acceleration=(0, -6, 0), Drag=0.6,
          Size=0.3, Color="#5FD13A", Brightness=1.4, Rotation=(0, 360), RotSpeed=(-200, 200), Transparency=fade(0.05, 0.3)),
    ], light=("#B9FF5C", 1.2, 9), desc="a rotating-sprinkler fountain of green droplets with toxic mist"),
    attack(9, "Copper Sulfate", [
        E("Crystals", SQ, Rate=12, EmitCount=0, Lifetime=(0.9, 1.3), Speed=(7, 11), SpreadAngle=(30, 30), Acceleration=(0, -30, 0),
          Size=grow(0.55, 0.35), Transparency=fade(0.02, 0.15), Color=[(0, "#9FE8FF"), (1, "#1E6BFF")], Brightness=2.4, LightEmission=0.5,
          Rotation=(0, 360), RotSpeed=(-240, 240)),
        E("Ripples", RING, Rate=3, EmitCount=0, Speed=0.01, Lifetime=0.9, Size=grow(2, 13), Transparency=fade(0.05, 0.8, 0.05),
          Color="#3D8BFF", Brightness=3, LightEmission=1, Orientation="VelocityPerpendicular", Rotation=(0, 360)),
        E("Glint", SP, Rate=7, EmitCount=0, Lifetime=(0.3, 0.5), Speed=(0, 2), SpreadAngle=(180, 180), Size=[(0, 0), (0.4, 1.2), (1, 0)],
          Color="#BFF3FF", Brightness=3.5, LightEmission=1, Rotation=(0, 90)),
    ], light=("#3D8BFF", 1.6, 10), desc="falling blue crystals, spreading ripples, glints"),
    attack(10, "Ammonia Cleaner", [
        E("SweepDust", SM, Rate=18, EmitCount=0, EmissionDirection="Back", Lifetime=(0.6, 1), Speed=(3, 6), SpreadAngle=(45, 10), Drag=2.5,
          Size=grow(1, 3.5), Transparency=fade(0.05, 0.6, 0.3), Color="#C9C9E8", Brightness=1.1, Rotation=(0, 360), RotSpeed=(-60, 60)),
        E("AmmoniaFume", SM, Rate=6, EmitCount=0, Lifetime=(1.4, 2), Speed=(1, 2), Acceleration=(0, 2.2, 0), SpreadAngle=(30, 30),
          Size=grow(1, 3.5), Transparency=fade(0.2, 0.5, 0.55), Color="#C7A8FF", Brightness=1.3, Rotation=(0, 360)),
        E("CleanSparkle", SP, Rate=8, EmitCount=0, Lifetime=(0.3, 0.5), Speed=(1, 3), SpreadAngle=(180, 180), Size=[(0, 0), (0.4, 1.1), (1, 0)],
          Color="#F2E6FF", Brightness=3, LightEmission=1, Rotation=(0, 90)),
    ], light=("#C7A8FF", 1, 8), desc="dust kicked out behind the sweeper, violet ammonia fumes, clean sparkles"),
    attack(11, "Sanitizer Foam", [
        E("FoamBlobs", SM, Rate=10, EmitCount=0, Lifetime=(1, 1.5), Speed=(2, 5), SpreadAngle=(180, 180), Drag=1.5, Acceleration=(0, -2, 0),
          Size=[(0, 0.5), (0.25, 2.6), (1, 1.8)], Transparency=fade(0.05, 0.4, 0.05), Color="#FFFFFF", Brightness=1.6, Rotation=(0, 360), RotSpeed=(-30, 30)),
        E("SplitBits", SM, Rate=14, EmitCount=0, Lifetime=(0.5, 0.8), Speed=(5, 9), SpreadAngle=(180, 180), Drag=3, Size=grow(0.9, 0.3),
          Transparency=fade(0.05, 0.4), Color="#FFE3F4", Brightness=1.5, Rotation=(0, 360)),
        E("SanBubbles", BUB, Rate=7, EmitCount=0, Lifetime=(1, 1.6), Speed=(1, 3), SpreadAngle=(90, 90), Acceleration=(0, 1.5, 0),
          Size=grow(0.4, 1), Transparency=fade(0.1, 0.3), Color="#FF9FE0", Brightness=2, LightEmission=0.6, RotSpeed=(-60, 60)),
    ], light=("#FF9FE0", 1, 8), desc="big foam blobs that split into smaller bits, pink bubbles"),
    attack(12, "UV Lamps", [
        E("UVRays", GL, Rate=30, EmitCount=0, EmissionDirection="Right", Lifetime=(0.25, 0.35), Speed=(26, 32), SpreadAngle=(4, 180),
          Orientation="VelocityParallel", Squash=4, Size=grow(0.8, 1.4), Transparency=fade(0.05, 0.5, 0.15),
          Color=[(0, "#FFFFFF"), (1, "#9B3BFF")], Brightness=3, LightEmission=1),
        E("UVHalo", GL, Rate=3, EmitCount=0, Speed=0, Lifetime=0.8, Size=grow(4, 7), Transparency=fade(0.2, 0.6, 0.55),
          Color="#A64DFF", Brightness=3, LightEmission=1),
        E("UVSparkle", SP, Rate=10, EmitCount=0, Lifetime=(0.4, 0.7), Speed=(2, 6), SpreadAngle=(180, 180), Drag=2, Size=[(0, 0), (0.3, 1.2), (1, 0)],
          Color="#E2B8FF", Brightness=3.5, LightEmission=1, Rotation=(0, 90), RotSpeed=(-90, 90)),
    ], light=("#A64DFF", 2.5, 12), desc="ultraviolet rays sweeping out on every side, violet halo"),
    attack(13, "Steam Pasteurizer", [
        E("SteamBurst", SM, Rate=9, EmitCount=0, Lifetime=(1.2, 1.7), Speed=(6, 10), SpreadAngle=(18, 18), Drag=1.6,
          Size=grow(1.5, 7), Transparency=fade(0.05, 0.55, 0.15), Color=[(0, "#FFFFFF"), (1, "#FFE0D1")], Brightness=1.4, Rotation=(0, 360), RotSpeed=(-40, 40)),
        E("HotCore", GL, Rate=4, EmitCount=0, Speed=(0, 1), Lifetime=0.5, Size=grow(1.5, 3.5), Transparency=fade(0.1, 0.6, 0.3),
          Color="#FF8A3D", Brightness=3, LightEmission=1),
        E("Condense", GL, Rate=10, EmitCount=0, Lifetime=(0.5, 0.8), Speed=(4, 8), SpreadAngle=(60, 60), Acceleration=G, Size=0.25,
          Transparency=fade(0.02, 0.3), Color="#FFF3E6", Brightness=2, LightEmission=0.5),
    ], light=("#FF8A3D", 1.5, 9), desc="scalding steam bursts with a hot orange core and condensation drips"),
    attack(14, "Ozone Machines", [
        E("OzoneWave", RING, Rate=2.4, EmitCount=0, Speed=0.01, Lifetime=1, Size=grow(2, 18), Transparency=fade(0.05, 0.75, 0.05),
          Color=[(0, "#E6FFFF"), (1, "#18E0D0")], Brightness=3, LightEmission=1, Orientation="VelocityPerpendicular", Rotation=(0, 360)),
        E("Arcs", SPK, Rate=28, EmitCount=0, Lifetime=(0.12, 0.25), Speed=(6, 12), SpreadAngle=(180, 180), Orientation="VelocityParallel",
          Squash=2, Size=grow(1.2, 0.4), Color="#9FFFF6", Brightness=5, LightEmission=1, Rotation=(0, 360)),
        E("Haze", GL, Rate=2, EmitCount=0, Speed=0, Lifetime=1, Size=grow(5, 8), Transparency=fade(0.3, 0.6, 0.75), Color="#18E0D0", Brightness=2, LightEmission=1),
    ], light=("#18E0D0", 2, 11), desc="teal ozone waves pulsing outward with crackling arcs"),
    attack(15, "Chlorine Mist", [
        E("MistBank", SM, Rate=6, EmitCount=0, Lifetime=(2.2, 3), Speed=(1.5, 3), SpreadAngle=(180, 25), Drag=0.8,
          Size=grow(3, 10), Transparency=fade(0.25, 0.5, 0.45), Color=[(0, "#F4FFB8"), (1, "#C6F25A")], Brightness=1.15, Rotation=(0, 360), RotSpeed=(-12, 12)),
        E("MistCore", SM, Rate=8, EmitCount=0, Lifetime=(1, 1.5), Speed=(0.5, 1.5), SpreadAngle=(180, 180), Size=grow(1.5, 4),
          Transparency=fade(0.1, 0.5, 0.3), Color="#E8FF8A", Brightness=1.3, Rotation=(0, 360)),
        E("Toxic", SP, Rate=6, EmitCount=0, Lifetime=(0.5, 0.9), Speed=(1, 3), SpreadAngle=(180, 180), Size=[(0, 0), (0.4, 0.9), (1, 0)],
          Color="#F4FF7A", Brightness=3, LightEmission=1, Rotation=(0, 90)),
    ], light=("#C6F25A", 1, 9), desc="expanding banks of yellow-green chlorine mist"),
    attack(16, "Cleaning Drones", [
        E("Thruster", FIRE, Rate=45, EmitCount=0, EmissionDirection="Bottom", Lifetime=(0.18, 0.3), Speed=(8, 12), SpreadAngle=(8, 8),
          Size=grow(1.1, 0.2), Transparency=fade(0.02, 0.4), Color=[(0, "#FFFFFF"), (0.4, "#5FE8FF"), (1, "#1E5BFF")], Brightness=3, LightEmission=1),
        E("Contrail", SM, Rate=20, EmitCount=0, Lifetime=(0.6, 0.9), Speed=(0, 0.5), Size=grow(0.7, 1.8), Transparency=fade(0.05, 0.6, 0.4),
          Color="#DDF2FF", Brightness=1.2, Rotation=(0, 360)),
        E("ScanBlink", SP, Rate=3, EmitCount=0, Speed=0, Lifetime=0.25, Size=[(0, 0), (0.3, 2.4), (1, 0)], Color="#FF3B3B", Brightness=4, LightEmission=1),
    ], light=("#5FE8FF", 1.6, 9), desc="cyan thruster flames, contrails and a red scanner blink"),
    attack(17, "Cryo Blasters", [
        E("IceShards", SQ, Rate=20, EmitCount=0, Lifetime=(0.5, 0.8), Speed=(7, 12), SpreadAngle=(180, 180), Drag=1.5,
          Orientation="VelocityParallel", Squash=2.2, Size=grow(0.5, 0.2), Transparency=fade(0.02, 0.25), Color=[(0, "#FFFFFF"), (1, "#8FDFFF")],
          Brightness=2.5, LightEmission=0.6),
        E("FrostMist", SM, Rate=10, EmitCount=0, Lifetime=(1.2, 1.8), Speed=(1, 3), SpreadAngle=(180, 180), Acceleration=(0, -1.5, 0), Drag=1,
          Size=grow(1.5, 4.5), Transparency=fade(0.15, 0.5, 0.35), Color="#CFF3FF", Brightness=1.35, Rotation=(0, 360)),
        E("Snowflakes", SP, Rate=10, EmitCount=0, Lifetime=(0.8, 1.2), Speed=(1, 3), SpreadAngle=(180, 180), Acceleration=(0, -2, 0),
          Size=[(0, 0), (0.25, 0.8), (1, 0.3)], Color="#FFFFFF", Brightness=3, LightEmission=1, Rotation=(0, 90), RotSpeed=(-90, 90)),
    ], light=("#8FDFFF", 1.5, 9), desc="ice shard volleys, sinking frost mist and snowflakes"),
    attack(18, "Flame Jets", [
        E("Flames", FIRE, Rate=36, EmitCount=0, Lifetime=(0.45, 0.75), Speed=(5, 9), SpreadAngle=(12, 12), Acceleration=(0, 4, 0),
          Size=[(0, 1.6), (0.4, 2.6), (1, 0.4)], Transparency=fade(0.05, 0.4), Color=[(0, "#FFF6C2"), (0.35, "#FFB02E"), (1, "#FF3D00")],
          Brightness=2.6, LightEmission=0.85, Rotation=(0, 360), RotSpeed=(-90, 90)),
        E("Embers", SPK, Rate=18, EmitCount=0, Lifetime=(0.8, 1.4), Speed=(4, 9), SpreadAngle=(35, 35), Acceleration=(0, 3, 0), Drag=0.8,
          Size=grow(0.5, 0.1), Color="#FFB347", Brightness=4, LightEmission=1, Rotation=(0, 360)),
        E("Smoke", SM, Rate=8, EmitCount=0, Lifetime=(1.2, 1.8), Speed=(4, 6), SpreadAngle=(15, 15), Acceleration=(0, 2, 0),
          Size=grow(1.5, 5), Transparency=delay(0.2, 0.5, 0.4), Color="#3A3330", Rotation=(0, 360)),
    ], light=("#FF7A1A", 3, 13), desc="roaring flame jet with embers and dark smoke"),
    attack(19, "Radiation Sterilizer", [
        E("RadRings", RING, Rate=2.6, EmitCount=0, Speed=0.01, Lifetime=0.9, Size=grow(2, 15), Transparency=fade(0.05, 0.7, 0.05),
          Color=[(0, "#FFFFFF"), (0.3, "#E8FF3D"), (1, "#5BFF2E")], Brightness=3.5, LightEmission=1, Orientation="VelocityPerpendicular", Rotation=(0, 360)),
        E("RadGlow", GL, Rate=3, EmitCount=0, Speed=0, Lifetime=0.7, Size=grow(3, 6), Transparency=fade(0.2, 0.6, 0.45), Color="#C8FF2E", Brightness=3, LightEmission=1),
        E("Isotopes", SP, Rate=14, EmitCount=0, Lifetime=(0.6, 1), Speed=(2, 5), SpreadAngle=(180, 180), Drag=1.2, Size=[(0, 0), (0.3, 0.9), (1, 0)],
          Color="#EFFF8A", Brightness=4, LightEmission=1, Rotation=(0, 90), RotSpeed=(-180, 180)),
    ], light=("#C8FF2E", 2.5, 12), desc="sickly-green radiation rings rotating out, isotope sparks"),
    attack(20, "Mega Sterilizer", [
        E("MegaRings", RING, Rate=2.5, EmitCount=0, Speed=0.01, Lifetime=0.9, Size=grow(3, 20), Transparency=fade(0.05, 0.7, 0.0),
          Color=[(0, "#FFFFFF"), (0.3, "#FFD23F"), (1, "#FF1F3D")], Brightness=4, LightEmission=1, Orientation="VelocityPerpendicular", Rotation=(0, 360)),
        E("MegaFlames", FIRE, Rate=24, EmitCount=0, Lifetime=(0.4, 0.7), Speed=(4, 8), SpreadAngle=(25, 25), Acceleration=(0, 4, 0),
          Size=[(0, 1.4), (0.4, 2.4), (1, 0.4)], Transparency=fade(0.05, 0.4), Color=[(0, "#FFFFFF"), (0.4, "#FF5A3D"), (1, "#9B00FF")],
          Brightness=2.8, LightEmission=0.9, Rotation=(0, 360)),
        E("MegaSteam", SM, Rate=8, EmitCount=0, Lifetime=(1, 1.5), Speed=(3, 6), SpreadAngle=(180, 40), Drag=1.5, Size=grow(1.5, 5),
          Transparency=fade(0.1, 0.5, 0.35), Color="#FFE0E6", Brightness=1.3, Rotation=(0, 360)),
        E("MegaBubbles", BUB, Rate=6, EmitCount=0, Lifetime=(1, 1.5), Speed=(2, 5), SpreadAngle=(70, 70), Acceleration=(0, 2, 0),
          Size=grow(0.4, 1.1), Transparency=fade(0.1, 0.3), Color=[(0, "#9EF6FF"), (1, "#FFB3F0")], Brightness=2, LightEmission=0.6, RotSpeed=(-60, 60)),
        E("MegaArcs", SPK, Rate=20, EmitCount=0, Lifetime=(0.12, 0.22), Speed=(8, 14), SpreadAngle=(180, 180), Orientation="VelocityParallel",
          Squash=2, Size=grow(1.3, 0.4), Color="#FFE680", Brightness=5, LightEmission=1, Rotation=(0, 360)),
    ], light=("#FF1F3D", 3, 14), desc="every earlier pattern at once: crimson-gold rings, flames, steam, bubbles, arcs"),
]


# ------------------------------------------------------- player effects ---
FEET = (0, -3, 0)  # the character root sits 3 studs above the floor (R15 HipHeight 2 + half the root)
AURA_R = 10  # GameConfig.auraRadius: the visible edge must match the real reach exactly

PLAYER = [
    dict(id="fx_infect_aura", kind="aura", offset=FEET, desc="the infection reach, drawn exactly at the 10-stud aura radius", light=("#7CFF3A", 1.4, 14), emitters=[
        E("EdgeRing", BUB, Rate=1.6, EmitCount=1, Speed=0.01, Lifetime=1.6, Orientation="VelocityPerpendicular", LockedToPart=True,
          Size=AURA_R * 2 / (2 * BUB_R), Transparency=[(0, 1), (0.25, 0.2), (0.75, 0.2), (1, 1)], Color="#9CFF4A", Brightness=1.6,
          LightEmission=1, Rotation=(0, 360), RotSpeed=(18, 26)),
        E("EdgeRing2", BUB, Rate=1.6, EmitCount=1, Speed=0.01, Lifetime=1.6, Orientation="VelocityPerpendicular", LockedToPart=True,
          Size=AURA_R * 2 / (2 * BUB_R) * 0.97, Transparency=[(0, 1), (0.25, 0.45), (0.75, 0.45), (1, 1)], Color="#E6FF5A", Brightness=1.4,
          LightEmission=1, Rotation=(0, 360), RotSpeed=(-30, -20)),
        E("Pulse", RING, Rate=1.1, EmitCount=1, Speed=0.01, Lifetime=1.1, Orientation="VelocityPerpendicular", LockedToPart=True,
          Size=grow(2 * 2 / (2 * RING_R), AURA_R * 2 / (2 * RING_R)), Transparency=fade(0.15, 0.3, 0.3), Color="#B6FF3B", Brightness=2,
          LightEmission=1, Rotation=(0, 360)),
        E("Floor", GL, Rate=1, EmitCount=1, Speed=0.01, Lifetime=2.2, Orientation="VelocityPerpendicular", LockedToPart=True,
          Size=AURA_R * 2.15, Transparency=[(0, 1), (0.3, 0.9), (0.7, 0.9), (1, 1)], Color="#5BE33A", Brightness=1, LightEmission=1),
        E("Spores", GL, Rate=22, EmitCount=0, Lifetime=(1.2, 2), Speed=(3, 12), SpreadAngle=(90, 90), Drag=2, Acceleration=(0, 1.8, 0),
          LockedToPart=True, Size=[(0, 0), (0.2, 0.45), (1, 0)], Color=[(0, "#E6FF5A"), (1, "#5BE33A")], Brightness=3, LightEmission=1),
        E("Twinkle", SP, Rate=8, EmitCount=0, Lifetime=(0.4, 0.7), Speed=(4, 12), SpreadAngle=(90, 90), Drag=2.5, Acceleration=(0, 3, 0),
          LockedToPart=True, Size=[(0, 0), (0.4, 0.9), (1, 0)], Color="#F4FFB0", Brightness=3, LightEmission=1, Rotation=(0, 90)),
    ]),
    dict(id="fx_collision_hit", kind="burst", offset=(0, 0, 0), desc="hit flash: white-hot flash, shock ring, disinfectant splash and sparks", light=("#FF3B5C", 3, 10), emitters=[
        E("Flash", GL, EmitCount=1, Speed=0, Lifetime=0.16, Size=grow(4, 8), Transparency=[(0, 0.1), (1, 1)], Color="#FFFFFF", Brightness=3, LightEmission=1),
        E("Star", SP, EmitCount=2, Speed=0, Lifetime=0.22, Size=[(0, 3), (0.3, 7), (1, 0)], Color="#FFE3E8", Brightness=5, LightEmission=1, Rotation=(0, 90)),
        E("ShockRing", RING, EmitCount=1, Speed=0, Lifetime=0.35, Size=grow(3, 20), Transparency=fade(0.02, 0.7), Color="#FF5A7A", Brightness=4, LightEmission=1),
        E("Sparks", GL, EmitCount=26, Lifetime=(0.2, 0.4), Speed=(25, 40), SpreadAngle=(180, 180), Drag=5, Orientation="VelocityParallel",
          Squash=3, Size=grow(0.9, 0.3), Color=[(0, "#FFFFFF"), (1, "#FF3B5C")], Brightness=4, LightEmission=1),
        E("Splash", GL, EmitCount=18, Lifetime=(0.4, 0.7), Speed=(10, 18), SpreadAngle=(70, 70), Acceleration=(0, -40, 0), Size=grow(0.6, 0.2),
          Transparency=fade(0.02, 0.3), Color="#7FF4FF", Brightness=2.5, LightEmission=0.7),
        E("Puff", SM, EmitCount=6, Lifetime=(0.4, 0.6), Speed=(4, 7), SpreadAngle=(180, 180), Drag=4, Size=grow(1.5, 3.5),
          Transparency=fade(0.02, 0.6, 0.3), Color="#FFD6DE", Brightness=1.5, Rotation=(0, 360)),
    ]),
    dict(id="fx_unit_infected", kind="burst", offset=(0, 0, 0), desc="the unit erupts in mold: green flash, toxic shockwave, spore fountain", light=("#7CFF3A", 3, 14), emitters=[
        E("Flash", GL, EmitCount=1, Speed=0, Lifetime=0.2, Size=grow(5, 10), Transparency=[(0, 0.1), (1, 1)], Color="#E6FFB0", Brightness=3, LightEmission=1),
        E("ToxicWave", RING, EmitCount=1, Speed=0.01, Lifetime=0.7, Orientation="VelocityPerpendicular", Size=grow(4, 36), Transparency=fade(0.02, 0.6),
          Color="#9CFF4A", Brightness=4, LightEmission=1, Rotation=(0, 360)),
        E("ToxicWave2", RING, EmitCount=1, Speed=0, Lifetime=0.5, Size=grow(3, 18), Transparency=fade(0.02, 0.6), Color="#E6FF5A", Brightness=4, LightEmission=1),
        E("MoldPuffs", SM, EmitCount=16, Lifetime=(0.8, 1.3), Speed=(6, 11), SpreadAngle=(180, 180), Drag=3.5, Acceleration=(0, 1.5, 0),
          Size=grow(2, 5.5), Transparency=fade(0.03, 0.5, 0.15), Color=[(0, "#B6FF3B"), (1, "#3E8E2A")], Brightness=1.5, Rotation=(0, 360), RotSpeed=(-60, 60)),
        E("SporeFountain", GL, EmitCount=30, Lifetime=(0.8, 1.3), Speed=(10, 18), SpreadAngle=(55, 55), Acceleration=(0, -28, 0), Size=[(0, 0.7), (1, 0.2)],
          Color=[(0, "#F4FF7A"), (1, "#5BE33A")], Brightness=3, LightEmission=1),
        E("Sparkles", SP, EmitCount=18, Lifetime=(0.5, 0.9), Speed=(6, 14), SpreadAngle=(180, 180), Drag=3, Size=[(0, 0), (0.25, 1.4), (1, 0)],
          Color="#F4FFB0", Brightness=4, LightEmission=1, Rotation=(0, 90), RotSpeed=(-180, 180)),
        E("Bubbles", BUB, EmitCount=8, Lifetime=(0.8, 1.2), Speed=(3, 6), SpreadAngle=(180, 180), Drag=2, Acceleration=(0, 3, 0), Size=grow(0.6, 1.4),
          Transparency=fade(0.05, 0.3), Color="#B6FF3B", Brightness=2.5, LightEmission=0.8),
    ]),
    dict(id="fx_levelup", kind="burst", offset=FEET, desc="golden pillar of light, floor ring and a sparkle fountain", light=("#FFD23F", 3, 14), emitters=[
        E("FloorRing", RING, EmitCount=1, Speed=0.01, Lifetime=0.8, Orientation="VelocityPerpendicular", Size=grow(4, 34), Transparency=fade(0.02, 0.6),
          Color="#FFD23F", Brightness=4, LightEmission=1, Rotation=(0, 360)),
        E("FloorGlow", GL, EmitCount=1, Speed=0.01, Lifetime=1.2, Orientation="VelocityPerpendicular", Size=grow(6, 12), Transparency=fade(0.05, 0.6, 0.3),
          Color="#FFE57F", Brightness=3, LightEmission=1),
        E("Pillar", GL, EmitCount=40, Lifetime=(0.5, 0.9), Speed=(18, 30), SpreadAngle=(6, 6), Orientation="VelocityParallel", Squash=[(0, 4), (1, 2)],
          Size=grow(1.1, 0.5), Transparency=fade(0.02, 0.4), Color=[(0, "#FFFFFF"), (1, "#FFC928")], Brightness=4, LightEmission=1),
        E("Fountain", SP, EmitCount=30, Lifetime=(0.9, 1.5), Speed=(8, 16), SpreadAngle=(40, 40), Acceleration=(0, -10, 0), Drag=0.8,
          Size=[(0, 0), (0.2, 1.3), (1, 0)], Color=[(0, "#FFFFFF"), (1, "#FFD23F")], Brightness=4, LightEmission=1, Rotation=(0, 90), RotSpeed=(-180, 180)),
        E("Star", SP, EmitCount=1, Speed=0, Lifetime=0.5, Size=[(0, 0), (0.25, 12), (1, 0)], Color="#FFF3A6", Brightness=5, LightEmission=1),
        E("Confetti", SQ, EmitCount=24, Lifetime=(1, 1.6), Speed=(10, 16), SpreadAngle=(45, 45), Acceleration=(0, -14, 0), Drag=1,
          Size=0.35, Color=[(0, "#FFD23F"), (0.5, "#FF80AB"), (1, "#7CF7FF")], Brightness=1.8, Rotation=(0, 360), RotSpeed=(-400, 400), Transparency=fade(0.02, 0.2)),
    ]),
    dict(id="fx_rebirth", kind="burst", offset=FEET, desc="cosmic rebirth: implosion, white-out, rainbow rings, star storm and a pillar to the sky", light=("#E040FB", 4, 20), emitters=[
        E("Implode", RING, EmitCount=2, Speed=0.01, Lifetime=0.45, Orientation="VelocityPerpendicular", Size=grow(40, 2), Transparency=fade(0.05, 0.1, 0.05),
          Color="#E9B3FF", Brightness=4, LightEmission=1, Rotation=(0, 360)),
        E("Charge", GL, EmitCount=1, Speed=0, Lifetime=0.5, Size=grow(14, 2), Transparency=fade(0.1, 0.05, 0.2), Color="#B388FF", Brightness=4, LightEmission=1),
        E("WhiteOut", GL, EmitCount=1, Speed=0, Lifetime=0.9, Size=grow(5, 16), Transparency=delay(0.48, 0.15, 0.5), Color="#FFFFFF", Brightness=3, LightEmission=1),
        E("RainbowRing", RING, EmitCount=3, Speed=0.01, Lifetime=1.3, Orientation="VelocityPerpendicular", Size=grow(4, 60), Transparency=delay(0.35, 0.0, 0.55),
          Color=[(0, "#FF5252"), (0.2, "#FFD740"), (0.4, "#69F0AE"), (0.6, "#40C4FF"), (0.8, "#E040FB"), (1, "#FF5252")], Brightness=4, LightEmission=1, Rotation=(0, 360)),
        E("SkyPillar", GL, EmitCount=60, Lifetime=(0.9, 1.3), Speed=(30, 50), SpreadAngle=(5, 5), Orientation="VelocityParallel", Squash=[(0, 5), (1, 3)],
          Size=grow(1.6, 0.8), Transparency=delay(0.38, 0.0, 0.4), Color=[(0, "#FFFFFF"), (0.5, "#E040FB"), (1, "#40C4FF")], Brightness=5, LightEmission=1),
        E("StarStorm", SP, EmitCount=70, Lifetime=(1.4, 2), Speed=(14, 28), SpreadAngle=(180, 180), Drag=2.5, Acceleration=(0, 2, 0),
          Size=[(0, 0), (0.25, 0), (0.32, 1.8), (1, 0)], Color=[(0, "#FFFFFF"), (0.4, "#FFD740"), (0.7, "#E040FB"), (1, "#40C4FF")], Brightness=5, LightEmission=1,
          Rotation=(0, 90), RotSpeed=(-200, 200)),
        E("Nebula", SM, EmitCount=14, Lifetime=(1.4, 2), Speed=(6, 12), SpreadAngle=(180, 40), Drag=2, Size=grow(4, 10), Transparency=delay(0.25, 0.35, 0.5),
          Color=[(0, "#B388FF"), (1, "#40C4FF")], Brightness=1.6, LightEmission=0.4, Rotation=(0, 360), RotSpeed=(-30, 30)),
        E("Vortex", BUB, EmitCount=4, Speed=0, Lifetime=1.2, Size=grow(4, 22), Transparency=delay(0.4, 0.1, 0.5), Color="#E9B3FF", Brightness=3, LightEmission=1,
          Rotation=(0, 360), RotSpeed=(-120, 120)),
    ]),
    dict(id="fx_fuse", kind="burst", offset=FEET, desc="five spores collapse into one: gold rings implode, then a rainbow burst", light=("#FFD23F", 3, 14), emitters=[
        E("GoldImplode", RING, EmitCount=3, Speed=0.01, Lifetime=0.6, Orientation="VelocityPerpendicular", Size=grow(30, 1), Transparency=fade(0.08, 0.05, 0.05),
          Color="#FFD23F", Brightness=4, LightEmission=1, Rotation=(0, 360)),
        E("Gather", GL, EmitCount=1, Speed=0, Lifetime=0.6, Size=grow(9, 1.5), Transparency=fade(0.15, 0.05, 0.2), Color="#FFE57F", Brightness=4, LightEmission=1),
        E("Pop", GL, EmitCount=1, Speed=0, Lifetime=1, Size=grow(3, 12), Transparency=delay(0.55, 0.15, 0.4), Color="#FFFFFF", Brightness=3, LightEmission=1),
        E("PopStar", SP, EmitCount=1, Speed=0, Lifetime=1, Size=[(0, 0), (0.55, 0), (0.62, 14), (1, 0)], Color="#FFF3A6", Brightness=5, LightEmission=1),
        E("RainbowBurst", SP, EmitCount=40, Lifetime=(1.3, 1.8), Speed=(3, 6), SpreadAngle=(180, 180), Drag=0.5, Acceleration=(0, 1, 0),
          Size=[(0, 0), (0.42, 0), (0.48, 1.5), (1, 0)], Color=[(0, "#FF5252"), (0.25, "#FFD740"), (0.5, "#69F0AE"), (0.75, "#40C4FF"), (1, "#E040FB")],
          Brightness=4, LightEmission=1, Rotation=(0, 90), RotSpeed=(-200, 200)),
        E("Ring", RING, EmitCount=1, Speed=0.01, Lifetime=1.1, Orientation="VelocityPerpendicular", Size=grow(2, 30), Transparency=delay(0.55, 0.0, 0.4),
          Color="#FF80AB", Brightness=4, LightEmission=1),
    ]),
]

EFFECTS = ATTACKS + PLAYER


# ------------------------------------------------------------- to Luau ---
ENUMS = {"EmissionDirection": "NormalId", "Orientation": "ParticleOrientation"}


def lua_ns(v):
    if isinstance(v, (int, float)):
        return f"NumberSequence.new({float(v):g})"
    ks = [f"NumberSequenceKeypoint.new({t:g}, {float(x):g})" for t, x in v]
    return "NumberSequence.new({" + ", ".join(ks) + "})"


def lua_c3(h):
    c = S.hx(h)
    return f"Color3.fromRGB({int(round(c[0] * 255))}, {int(round(c[1] * 255))}, {int(round(c[2] * 255))})"


def lua_cs(v):
    if isinstance(v, str):
        return f"ColorSequence.new({lua_c3(v)})"
    return "ColorSequence.new({" + ", ".join(f"ColorSequenceKeypoint.new({t:g}, {lua_c3(c)})" for t, c in v) + "})"


def lua_nr(v):
    if isinstance(v, (list, tuple)):
        return f"NumberRange.new({v[0]:g}, {v[1]:g})"
    return f"NumberRange.new({float(v):g})"


def emitter_lua(e):
    props = []
    for k, v in e.items():
        if k in ("Name", "EmitCount", "ShapeRadius"):
            continue
        if k == "Texture":
            props.append(f'Texture = "{TEXPATH[v]}"')
        elif k in ("Size", "Transparency", "Squash"):
            props.append(f"{k} = {lua_ns(v)}")
        elif k == "Color":
            props.append(f"Color = {lua_cs(v)}")
        elif k in ("Lifetime", "Speed", "Rotation", "RotSpeed"):
            props.append(f"{k} = {lua_nr(v)}")
        elif k == "SpreadAngle":
            props.append(f"SpreadAngle = Vector2.new({v[0]:g}, {v[1]:g})")
        elif k == "Acceleration":
            props.append(f"Acceleration = Vector3.new({v[0]:g}, {v[1]:g}, {v[2]:g})")
        elif k in ENUMS:
            props.append(f"{k} = Enum.{ENUMS[k]}.{v}")
        elif isinstance(v, bool):
            props.append(f"{k} = {'true' if v else 'false'}")
        else:
            props.append(f"{k} = {float(v):g}")
    if "Rate" not in e:
        props.append("Rate = 0")
    body = ", ".join(props)
    return f'{{ "{e["Name"]}", {e.get("EmitCount", 0)}, {{ {body} }} }}'


def effect_lua(fx):
    o = fx["offset"]
    em = ",\n\t\t\t".join(emitter_lua(e) for e in fx["emitters"])
    light = "nil"
    if fx.get("light"):
        c, b, r = fx["light"]
        light = f"{{ Color = {lua_c3(c)}, Brightness = {b:g}, Range = {r:g}, Shadows = false }}"
    return (f'\t{{\n\t\tid = "{fx["id"]}",\n\t\toffset = Vector3.new({o[0]:g}, {o[1]:g}, {o[2]:g}),\n\t\tlight = {light},\n'
            f'\t\temitters = {{\n\t\t\t{em},\n\t\t}},\n\t}},\n')


INSTALL_HEAD = '''-- install_effects.luau  (GENERATED by assets/effect/_build/effects.py - edit that, not this)
-- Builds the 26 Mold Evolution effects into ReplicatedStorage/Assets/effect, replacing any
-- placeholders. Paste into View > Command Bar and press Enter (or run it through the Studio MCP).
-- Safe to run again. Nothing in src/ changes: Assets.playEffect(id, part) finds them.
--
-- Each effect is ONE Attachment named the ID: the game clones it into a part (a unit's
-- PrimaryPart, or the character's root), calls :Emit(EmitCount) on every ParticleEmitter and
-- destroys it later. Bursts have Rate 0 and an EmitCount; looping effects (the infect aura and
-- the 20 attack effects) have a Rate and EmitCount 0. Every texture is a built-in rbxasset
-- particle texture, so nothing needs uploading.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EFFECTS = {
'''

INSTALL_TAIL = '''}

local assets = ReplicatedStorage:FindFirstChild("Assets")
if not assets then
	assets = Instance.new("Folder")
	assets.Name = "Assets"
	assets.Parent = ReplicatedStorage
end
local folder = assets:FindFirstChild("effect")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "effect"
	folder.Parent = assets
end

local n = 0
for _, fx in EFFECTS do
	local root = Instance.new("Attachment")
	root.Name = fx.id
	root.Position = fx.offset
	root:SetAttribute("Designer", "Selim")
	for _, spec in fx.emitters do
		local pe = Instance.new("ParticleEmitter")
		pe.Name = spec[1]
		for k, v in spec[3] do
			(pe :: any)[k] = v
		end
		pe:SetAttribute("EmitCount", spec[2])
		pe.Parent = root
	end
	if fx.light then
		local l = Instance.new("PointLight")
		l.Name = "Glow"
		for k, v in fx.light do
			(l :: any)[k] = v
		end
		l.Parent = root
	end
	local old = folder:FindFirstChild(fx.id)
	if old then
		old:Destroy()
	end
	root.Parent = folder
	n += 1
end
print(("[install_effects] installed %d effects into ReplicatedStorage.Assets.effect"):format(n))
'''


# ------------------------------------------------------------ previews ---
W, H = 480, 300


def scene(fx):
    """Camera, proxy and motion for a preview."""
    k = fx["kind"]
    if k == "attack":
        cam = S.Cam((0, 8, 16), (0, 2.5, 0), W, H)

        def motion(t):
            a = t * 0.9
            return np.array([math.sin(a) * 5, 2.0, math.cos(a) * 3 - 1]), a + math.pi / 2
        return cam, motion, [((0, 2, 0), 1.6, "#5A6B86", "unit")], 1.2, 2.4
    if k == "aura":
        cam = S.Cam((0, 17, 25), (0, 0, -1), W, H)
        return cam, (lambda t: (np.array([0, 3.0, 0]), 0.0)), [((0, 1.6, 0), 1.6, "#5BE33A", "mold")], 1.6, 2.4
    if fx["offset"] == FEET:
        cam = S.Cam((0, 9, 26), (0, 5, 0), W, H)
        return cam, (lambda t: (np.array([0, 3.0, 0]), 0.0)), [((0, 1.6, 0), 1.6, "#5BE33A", "mold")], 0.0, 2.4
    cam = S.Cam((0, 7, 17), (0, 2.2, 0), W, H)
    prox = [((0, 2, 0), 1.6, "#5BE33A" if fx["id"] == "fx_collision_hit" else "#5A6B86", "x")]
    return cam, (lambda t: (np.array([0, 2.0, 0]), 0.0)), prox, 0.0, 1.8


def preview(fx):
    cam, motion, prox, warm, dur = scene(fx)
    bg0 = S.background(cam, W, H)
    frames, strip = [], []
    strip_t = [warm + dur * f for f in (0.05, 0.18, 0.4, 0.7)] if fx["kind"] in ("burst",) else [warm + dur * f for f in (0.1, 0.4, 0.7, 0.95)]
    if fx["kind"] == "burst":
        strip_t = [0.08, 0.3, 0.6, 1.1]
    step = 0
    for t, ep, parts in S.simulate(fx, warm + dur, motion=motion):
        step += 1
        want_gif = t >= warm - 1e-6 and (step % 3 == 0)
        want_strip = any(abs(t - s) < 1 / 120 for s in strip_t)
        if not (want_gif or want_strip):
            continue
        bg = bg0.copy()
        for pos, r, col, _ in prox:
            if fx["kind"] == "attack":
                pos = (ep[0], 2.0, ep[2])
            S.proxy(bg, cam, pos, r, col)
        lights = []
        if fx.get("light"):
            c, b, rng = fx["light"]
            lights.append((ep, c, b, rng))
        im = S.render_frame(bg, cam, parts, lights)
        if want_gif:
            frames.append(im)
        if want_strip:
            strip.append((t, im))
    return frames, strip[:4]


def main():
    only = set(sys.argv[1:])
    lua = INSTALL_HEAD + "".join(effect_lua(fx) for fx in EFFECTS) + INSTALL_TAIL
    with open(os.path.join(OUT, "install_effects.luau"), "w", encoding="utf-8", newline="\n") as f:
        f.write(lua)
    prev = os.path.join(OUT, "previews")
    os.makedirs(prev, exist_ok=True)
    font = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 15)
    for fx in EFFECTS:
        if only and fx["id"] not in only:
            continue
        frames, strip = preview(fx)
        small = [f.resize((360, 225), Image.LANCZOS).quantize(colors=96, method=Image.MEDIANCUT, dither=Image.NONE) for f in frames[::2]]
        small[0].save(os.path.join(prev, f"{fx['id']}.gif"), save_all=True, append_images=small[1:], duration=100, loop=0, optimize=True)
        sw = Image.new("RGB", (W * 4 // 2, H // 2 + 22), (16, 18, 28))
        d = ImageDraw.Draw(sw)
        for i, (t, im) in enumerate(strip):
            sw.paste(im.resize((W // 2, H // 2)), (i * W // 2, 22))
        d.text((6, 3), f"{fx['id']}  -  {fx['desc']}", fill=(235, 235, 245), font=font)
        sw.save(os.path.join(prev, f"{fx['id']}.png"))
        print("preview", fx["id"], len(frames), "frames")
    # contact sheet: one strip per effect
    tiles = [Image.open(os.path.join(prev, f"{fx['id']}.png")) for fx in EFFECTS if os.path.exists(os.path.join(prev, f"{fx['id']}.png"))]
    if tiles:
        sheet = Image.new("RGB", (tiles[0].width * 2, tiles[0].height * ((len(tiles) + 1) // 2)), (16, 18, 28))
        for i, tl in enumerate(tiles):
            sheet.paste(tl, ((i % 2) * tl.width, (i // 2) * tl.height))
        sheet.save(os.path.join(prev, "_all.png"))
    print("lua", len(lua))


if __name__ == "__main__":
    main()
