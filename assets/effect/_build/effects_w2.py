# effects_w2.py - the 20 World 2 (Planet Sterilia) disinfectant attack effects, fx_21_attack ...
# fx_40_attack. Same contract, helpers and simulator as World 1 (effects.py, fxsim.py): every
# effect is ONE Attachment named the ID holding looping ParticleEmitters (Rate > 0, EmitCount 0)
# and a PointLight. The game clones it into each unit's PrimaryPart and leaves it running while
# the unit lives (FightController: Assets.playEffect(info.attackFxId, model.PrimaryPart, 1e9)).
# Every texture is a built-in rbxasset particle texture, so nothing has to be uploaded.
#
# Each effect is tinted by its zone colour from "Roblox/Design/Mold Evolution World 2 theme.md"
# and stays inside World 1's per-unit particle budget (checked by budget() below), so 7 units on
# a phone cost no more than they do in World 1.
#
#   python assets/effect/_build/effects_w2.py               -> install_effects_w2.luau + previews
#   python assets/effect/_build/effects_w2.py fx_28_attack  -> one effect's previews (installer always rebuilt)
#
# Writes only World 2 files: assets/effect/install_effects_w2.luau, previews/fx_21..40_attack.{png,gif}
# and previews/_all_w2.png. World 1's install_effects.luau and _all.png are never touched.

import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import effects as W1  # noqa: E402
from effects import (  # noqa: E402
    BUB, GL, RING, SM, SP, SPK, SQ, E, attack, effect_lua, fade, grow,
)

S = W1.S
OUT = W1.OUT
G = W1.G

# zone -> (theme colour, motion key from the theme note's "Key" column)
ZONE = {
    21: ("#45C2F7", "lines"), 22: ("#5B45F7", "lob"), 23: ("#ED45F7", "pulse"), 24: ("#F7456F", "drift"),
    25: ("#F7AE45", "sweep"), 26: ("#AEF745", "lanes"), 27: ("#45F76F", "volley"), 28: ("#45EEF7", "rotate"),
    29: ("#455BF7", "conveyor"), 30: ("#C245F7", "drift"), 31: ("#F7459B", "rings"), 32: ("#F78245", "sweep"),
    33: ("#DAF745", "lanes"), 34: ("#48F745", "lines"), 35: ("#45F7D5", "pulse"), 36: ("#4587F7", "lob"),
    37: ("#9645F7", "rotate"), 38: ("#F745C7", "volley"), 39: ("#F75645", "rings"), 40: ("#F7E945", "combined"),
}

ATTACKS = [
    # 21 Crash Crater: Dust Bunnies, vacuum critters that zip in straight lines (sky blue)
    attack(21, "Dust Bunnies", [
        E("DustTrail", SM, Rate=20, EmitCount=0, EmissionDirection="Back", Lifetime=(0.6, 1), Speed=(4, 7), SpreadAngle=(20, 12), Drag=2.5,
          Size=grow(1, 3.6), Transparency=fade(0.05, 0.6, 0.25), Color=[(0, "#FFFFFF"), (1, "#8FD3FF")], Brightness=1.25,
          Rotation=(0, 360), RotSpeed=(-80, 80)),
        E("ZipLines", GL, Rate=24, EmitCount=0, EmissionDirection="Back", Lifetime=(0.18, 0.28), Speed=(22, 30), SpreadAngle=(6, 6),
          Orientation="VelocityParallel", Squash=[(0, 3.5), (1, 2)], Size=grow(0.6, 0.3), Transparency=fade(0.02, 0.4, 0.1),
          Color=[(0, "#FFFFFF"), (1, "#45C2F7")], Brightness=3, LightEmission=1),
        E("Fluff", SQ, Rate=9, EmitCount=0, Lifetime=(0.7, 1.1), Speed=(2, 5), SpreadAngle=(70, 70), Drag=1.2, Acceleration=(0, -4, 0),
          Size=grow(0.35, 0.15), Transparency=fade(0.05, 0.3), Color=[(0, "#FFFFFF"), (1, "#7FD8FF")], Brightness=1.6,
          Rotation=(0, 360), RotSpeed=(-260, 260)),
    ], light=("#45C2F7", 1.4, 9), desc="dust trail and speed lines streaming behind a zipping vacuum critter"),

    # 22 Suds Swamp: Soap Toads hop and lob suds arcs (indigo violet)
    attack(22, "Soap Toads", [
        E("SudsLob", SM, Rate=10, EmitCount=0, Lifetime=(0.9, 1.2), Speed=(11, 15), SpreadAngle=(30, 30), Acceleration=(0, -34, 0),
          Size=[(0, 0.8), (0.3, 1.6), (1, 1.2)], Transparency=fade(0.03, 0.2, 0.0), Color=[(0, "#FFFFFF"), (1, "#C2B5FF")], Brightness=1.6,
          LightEmission=0.2, Rotation=(0, 360), RotSpeed=(-120, 120)),
        E("SudsBubbles", BUB, Rate=9, EmitCount=0, Lifetime=(0.9, 1.2), Speed=(10, 14), SpreadAngle=(34, 34), Acceleration=(0, -30, 0),
          Size=grow(0.7, 1.1), Transparency=fade(0.03, 0.2, 0.0), Color=[(0, "#E9E3FF"), (1, "#7A5CFF")], Brightness=2.6,
          LightEmission=0.8, Rotation=(0, 360), RotSpeed=(-120, 120)),
        E("SudsPlop", RING, Rate=2, EmitCount=0, Orientation="VelocityPerpendicular", Speed=0.01, Lifetime=0.6, Size=grow(2, 9),
          Transparency=fade(0.05, 0.7, 0.1), Color="#9C8BFF", Brightness=3, LightEmission=1, Rotation=(0, 360)),
    ], light=("#5B45F7", 1.6, 9), desc="white suds blobs and violet bubbles lobbed in arcs, plop rings"),

    # 23 Bleach Falls: Bleach Geysers pulse on a rhythm (magenta)
    attack(23, "Bleach Geysers", [
        E("GeyserJet", SM, Rate=18, EmitCount=0, Lifetime=(0.7, 1.1), Speed=(10, 14), SpreadAngle=(7, 7), Drag=1.6,
          Size=grow(0.8, 4.2), Transparency=fade(0.04, 0.55, 0.15), Color=[(0, "#FFFFFF"), (1, "#F9B8FF")], Brightness=1.4,
          Rotation=(0, 360), RotSpeed=(-60, 60)),
        E("FizzDrops", GL, Rate=16, EmitCount=0, Lifetime=(0.8, 1.2), Speed=(11, 16), SpreadAngle=(18, 18), Acceleration=(0, -32, 0),
          Size=grow(0.45, 0.25), Transparency=fade(0.02, 0.25), Color=[(0, "#FFFFFF"), (1, "#ED45F7")], Brightness=2.4, LightEmission=0.8),
        E("PulseRing", RING, Rate=1.5, EmitCount=0, Orientation="VelocityPerpendicular", Speed=0.01, Lifetime=0.7, Size=grow(2, 12),
          Transparency=fade(0.03, 0.75, 0.05), Color=[(0, "#FFFFFF"), (1, "#ED45F7")], Brightness=3.5, LightEmission=1, Rotation=(0, 360)),
    ], light=("#ED45F7", 1.8, 10), desc="a pulsing magenta bleach geyser with fizzing drops and rhythm rings"),

    # 24 Bubble Reef: Bubble Jellies drift toward you (coral pink)
    attack(24, "Bubble Jellies", [
        E("JellyBell", BUB, Rate=2.5, EmitCount=0, Lifetime=(1.8, 2.4), Speed=(2.5, 3.5), SpreadAngle=(30, 30), Drag=1.2, Acceleration=(0, -0.4, 0),
          Size=[(0, 0.8), (0.3, 2.6), (0.65, 2.1), (1, 2.5)], Transparency=fade(0.12, 0.3, 0.0), Color=[(0, "#FFE3EA"), (1, "#F7456F")],
          Brightness=2.6, LightEmission=0.8, Rotation=(0, 360), RotSpeed=(-20, 20)),
        E("JellyGlow", GL, Rate=2.5, EmitCount=0, Lifetime=(1.8, 2.4), Speed=(2.5, 3.5), SpreadAngle=(30, 30), Drag=1.2, Acceleration=(0, -0.4, 0),
          Size=[(0, 0.6), (0.3, 2), (0.65, 1.6), (1, 1.9)], Transparency=fade(0.12, 0.3, 0.3), Color="#FF7A9C", Brightness=2.4, LightEmission=1),
        E("Tendrils", GL, Rate=16, EmitCount=0, EmissionDirection="Bottom", Lifetime=(0.8, 1.2), Speed=(1.5, 3), SpreadAngle=(25, 25),
          Orientation="VelocityParallel", Squash=2.5, Size=grow(0.5, 0.2), Transparency=fade(0.05, 0.4, 0.1),
          Color=[(0, "#FFE3EA"), (1, "#FF5C86")], Brightness=2.4, LightEmission=1),
    ], light=("#F7456F", 1.5, 9), desc="glowing coral jelly bells pulsing up and drifting, with trailing tendrils"),

    # 25 Sponge Jungle: Scrub Sponges sweep side to side (amber orange)
    attack(25, "Scrub Sponges", [
        E("SudsRight", SM, Rate=12, EmitCount=0, EmissionDirection="Right", Lifetime=(0.5, 0.8), Speed=(7, 10), SpreadAngle=(25, 12), Drag=3,
          Size=grow(0.8, 3), Transparency=fade(0.05, 0.55, 0.25), Color=[(0, "#FFF0CC"), (1, "#FFA640")], Brightness=1.5, LightEmission=0.25,
          Rotation=(0, 360), RotSpeed=(-90, 90)),
        E("SudsLeft", SM, Rate=12, EmitCount=0, EmissionDirection="Left", Lifetime=(0.5, 0.8), Speed=(7, 10), SpreadAngle=(25, 12), Drag=3,
          Size=grow(0.8, 3), Transparency=fade(0.05, 0.55, 0.25), Color=[(0, "#FFF0CC"), (1, "#FFA640")], Brightness=1.5, LightEmission=0.25,
          Rotation=(0, 360), RotSpeed=(-90, 90)),
        E("ScrubBits", SQ, Rate=14, EmitCount=0, Lifetime=(0.5, 0.8), Speed=(6, 10), SpreadAngle=(80, 30), EmissionDirection="Right",
          Acceleration=G, Size=grow(0.5, 0.25), Transparency=fade(0.02, 0.25), Color=[(0, "#FFE08A"), (1, "#FF9A2E")], Brightness=2,
          Rotation=(0, 360), RotSpeed=(-300, 300)),
    ], light=("#F7AE45", 1.3, 9), desc="amber suds flung to both sides by a scrubbing sponge, with scrub bits"),

    # 26 Mop Marsh: Mop Golems wade across in lanes (lime)
    attack(26, "Mop Golems", [
        E("MopDrips", GL, Rate=18, EmitCount=0, Lifetime=(0.5, 0.8), Speed=(1, 3), SpreadAngle=(180, 180), Acceleration=(0, -36, 0),
          Orientation="VelocityParallel", Squash=1.4, Size=grow(0.4, 0.25), Transparency=fade(0.02, 0.2),
          Color=[(0, "#F4FFC2"), (1, "#AEF745")], Brightness=2.2, LightEmission=0.7),
        E("Wake", SM, Rate=14, EmitCount=0, EmissionDirection="Back", Lifetime=(0.7, 1.1), Speed=(3, 6), SpreadAngle=(55, 6), Drag=2,
          Acceleration=(0, -2, 0), Size=grow(1, 3.8), Transparency=fade(0.05, 0.6, 0.3), Color=[(0, "#FFFFFF"), (1, "#D9FF8F")],
          Brightness=1.25, Rotation=(0, 360), RotSpeed=(-50, 50)),
        E("Ripples", RING, Rate=2.4, EmitCount=0, Orientation="VelocityPerpendicular", Speed=0.01, Lifetime=0.9, Size=grow(2, 11),
          Transparency=fade(0.05, 0.75, 0.1), Color="#C6FF5C", Brightness=3, LightEmission=1, Rotation=(0, 360)),
    ], light=("#AEF745", 1.3, 9), desc="a dripping lime mop wading through its lane, with a wake and ripples"),

    # 27 Citrus Grove: Lemon Polish Drops fall in volleys (green grove, lemon drops)
    attack(27, "Lemon Polish Drops", [
        E("CitrusDrops", GL, Rate=18, EmitCount=0, Lifetime=(0.9, 1.2), Speed=(12, 16), SpreadAngle=(28, 28), Acceleration=(0, -30, 0),
          Orientation="VelocityParallel", Squash=0.5, Size=grow(1.3, 0.8), Transparency=fade(0.02, 0.2), Color=[(0, "#FFFBD1"), (0.3, "#FFE83D"), (1, "#C8F745")],
          Brightness=2.6, LightEmission=0.6),
        E("ZestMist", SM, Rate=7, EmitCount=0, Lifetime=(1.2, 1.8), Speed=(0.5, 1.5), SpreadAngle=(180, 180), Acceleration=(0, 1.2, 0),
          Size=grow(1.4, 3.6), Transparency=fade(0.2, 0.5, 0.5), Color=[(0, "#F9FF9E"), (1, "#8CFFA6")], Brightness=1.3, Rotation=(0, 360)),
        E("PolishShine", SP, Rate=8, EmitCount=0, Lifetime=(0.3, 0.5), Speed=(0, 2), SpreadAngle=(180, 180), Size=[(0, 0), (0.4, 1.3), (1, 0)],
          Color="#FFFBD1", Brightness=3.5, LightEmission=1, Rotation=(0, 90)),
    ], light=("#45F76F", 1.4, 9), desc="lemon-yellow polish drops lobbed in volleys, zesty mist and shine"),

    # 28 Wax Peaks: Wax Polishers, rotating polisher discs (cyan)
    attack(28, "Wax Polishers", [
        E("SpinDisc", BUB, Rate=1.4, EmitCount=0, Orientation="VelocityPerpendicular", Speed=0.01, Lifetime=1, LockedToPart=True,
          Size=[(0, 4), (0.5, 6.5), (1, 7)], Transparency=fade(0.15, 0.35, 0.15), Color=[(0, "#E8FFFF"), (1, "#45EEF7")], Brightness=2.2,
          LightEmission=1, Rotation=(0, 360), RotSpeed=(300, 420)),
        E("WaxFlecks", SQ, Rate=20, EmitCount=0, EmissionDirection="Right", Lifetime=(0.4, 0.7), Speed=(9, 14), SpreadAngle=(180, 6), Drag=1.5,
          Orientation="VelocityParallel", Squash=1.6, Size=grow(0.32, 0.12), Transparency=fade(0.02, 0.3),
          Color=[(0, "#FFFFFF"), (1, "#45EEF7")], Brightness=2, LightEmission=0.4, Rotation=(0, 360)),
        E("Gloss", SP, Rate=8, EmitCount=0, Lifetime=(0.3, 0.5), Speed=(1, 3), SpreadAngle=(180, 180), Size=[(0, 0), (0.4, 1.3), (1, 0)],
          Color="#E0FFFF", Brightness=3.5, LightEmission=1, Rotation=(0, 90)),
    ], light=("#45EEF7", 1.6, 10), desc="a spinning cyan polisher disc flinging wax flecks, glossy sparkles"),

    # 29 Rinse River: Rinse Jets ride the current (blue)
    attack(29, "Rinse Jets", [
        E("JetStream", GL, Rate=40, EmitCount=0, EmissionDirection="Back", Lifetime=(0.3, 0.45), Speed=(20, 28), SpreadAngle=(5, 5),
          Orientation="VelocityParallel", Squash=[(0, 2.5), (1, 1.5)], Size=grow(0.7, 1), Transparency=fade(0.02, 0.35, 0.05),
          Color=[(0, "#FFFFFF"), (1, "#455BF7")], Brightness=2.5, LightEmission=0.8),
        E("RinseWake", SM, Rate=12, EmitCount=0, EmissionDirection="Back", Lifetime=(0.6, 0.9), Speed=(6, 10), SpreadAngle=(14, 8), Drag=2.5,
          Size=grow(0.8, 3.2), Transparency=fade(0.05, 0.6, 0.35), Color=[(0, "#FFFFFF"), (1, "#B3C0FF")], Brightness=1.3, Rotation=(0, 360)),
        E("RinseBubbles", BUB, Rate=8, EmitCount=0, Lifetime=(0.8, 1.3), Speed=(1, 3), SpreadAngle=(180, 180), Acceleration=(0, 2.5, 0),
          Size=grow(0.25, 0.6), Transparency=fade(0.1, 0.3), Color="#9FB0FF", Brightness=2, LightEmission=0.7, RotSpeed=(-60, 60)),
    ], light=("#455BF7", 1.8, 10), desc="a jet of blue rinse water streaming behind, wake foam and bubbles"),

    # 30 Sanitizer Dunes: Sand Scrubbers drift with the dunes (purple gel sand)
    attack(30, "Sand Scrubbers", [
        E("SandPlume", SM, Rate=10, EmitCount=0, EmissionDirection="Back", Lifetime=(1.2, 1.8), Speed=(2, 4), SpreadAngle=(70, 15), Drag=1,
          Acceleration=(0, -0.8, 0), Size=grow(1.4, 5), Transparency=fade(0.15, 0.55, 0.3), Color=[(0, "#F3DCFF"), (1, "#D27DFF")],
          Brightness=1.25, Rotation=(0, 360), RotSpeed=(-25, 25)),
        E("GelGrains", SQ, Rate=16, EmitCount=0, Lifetime=(0.6, 1), Speed=(2, 5), SpreadAngle=(80, 80), Acceleration=G,
          Size=0.22, Transparency=fade(0.02, 0.2), Color=[(0, "#FFFFFF"), (1, "#C245F7")], Brightness=1.8, Rotation=(0, 90), RotSpeed=(-300, 300)),
        E("GelGlint", SP, Rate=9, EmitCount=0, Lifetime=(0.4, 0.7), Speed=(1, 3), SpreadAngle=(180, 180), Drag=1.5,
          Size=[(0, 0), (0.3, 0.9), (1, 0)], Color="#F2C9FF", Brightness=3, LightEmission=1, Rotation=(0, 90), RotSpeed=(-120, 120)),
    ], light=("#C245F7", 1.3, 9), desc="drifting purple sanitizer-sand plumes, gel grains and glints"),

    # 31 Steam Springs: Steam Mops, steam rings pop out from vents (hot pink)
    attack(31, "Steam Mops", [
        E("SteamRings", RING, Rate=2.2, EmitCount=0, Orientation="VelocityPerpendicular", Lifetime=0.9, Speed=(5, 6), Drag=1.5,
          Size=grow(1.5, 8), Transparency=fade(0.05, 0.6, 0.1), Color=[(0, "#FFFFFF"), (1, "#F7459B")], Brightness=3, LightEmission=1,
          Rotation=(0, 360)),
        E("SteamPuff", SM, Rate=12, EmitCount=0, Lifetime=(0.9, 1.4), Speed=(4, 7), SpreadAngle=(20, 20), Drag=1.5, Acceleration=(0, 2, 0),
          Size=grow(1, 4.5), Transparency=fade(0.05, 0.55, 0.25), Color=[(0, "#FFFFFF"), (1, "#FFC2DE")], Brightness=1.35,
          Rotation=(0, 360), RotSpeed=(-50, 50)),
        E("Condense", GL, Rate=10, EmitCount=0, Lifetime=(0.5, 0.8), Speed=(4, 8), SpreadAngle=(60, 60), Acceleration=G, Size=0.25,
          Transparency=fade(0.02, 0.3), Color="#FFD6EA", Brightness=2, LightEmission=0.6),
    ], light=("#F7459B", 1.5, 9), desc="pink steam rings popping upward out of a puffing steam mop"),

    # 32 Filter Forest: Air Purifiers, fans that sweep side to side (orange)
    attack(32, "Air Purifiers", [
        E("FanBlades", BUB, Rate=1.5, EmitCount=0, EmissionDirection="Front", Orientation="VelocityPerpendicular", Speed=0.01, Lifetime=0.9,
          LockedToPart=True, Size=grow(6.5, 7.5), Transparency=fade(0.15, 0.35, 0.05), Color=[(0, "#FFE0C7"), (1, "#F78245")], Brightness=2.6,
          LightEmission=1, Rotation=(0, 360), RotSpeed=(360, 480)),
        E("Gust", SM, Rate=14, EmitCount=0, EmissionDirection="Front", Lifetime=(0.5, 0.8), Speed=(12, 16), SpreadAngle=(30, 8), Drag=2.5,
          Size=grow(0.8, 3.4), Transparency=fade(0.05, 0.6, 0.4), Color=[(0, "#FFF0E3"), (1, "#FFA06B")], Brightness=1.45, LightEmission=0.2,
          Rotation=(0, 360), RotSpeed=(-90, 90)),
        E("Airflow", GL, Rate=22, EmitCount=0, EmissionDirection="Front", Lifetime=(0.25, 0.4), Speed=(20, 26), SpreadAngle=(30, 8),
          Orientation="VelocityParallel", Squash=3, Size=grow(0.5, 0.3), Transparency=fade(0.05, 0.4, 0.15),
          Color=[(0, "#FFFFFF"), (1, "#F78245")], Brightness=2.6, LightEmission=1),
    ], light=("#F78245", 1.4, 9), desc="a spinning orange fan blowing a gust and airflow streaks forward"),

    # 33 Squeegee Glassworks: Squeegee Bots slide in lanes (lemon lime)
    attack(33, "Squeegee Bots", [
        E("SoapSheet", SM, Rate=14, EmitCount=0, EmissionDirection="Back", Lifetime=(0.5, 0.8), Speed=(5, 8), SpreadAngle=(70, 3), Drag=2.5,
          Size=grow(1.2, 3.8), Transparency=fade(0.05, 0.6, 0.15), Color=[(0, "#FCFFE0"), (1, "#E3FF4F")], Brightness=1.6, LightEmission=0.3,
          Rotation=(0, 360)),
        E("WipeStreaks", GL, Rate=22, EmitCount=0, EmissionDirection="Back", Lifetime=(0.2, 0.32), Speed=(16, 22), SpreadAngle=(55, 2),
          Orientation="VelocityParallel", Squash=2.5, Size=grow(0.5, 0.3), Transparency=fade(0.02, 0.4, 0.1),
          Color=[(0, "#FFFFFF"), (1, "#DAF745")], Brightness=2.6, LightEmission=1),
        E("Squeak", SP, Rate=5, EmitCount=0, Lifetime=(0.35, 0.55), Speed=(0, 1), SpreadAngle=(180, 180), Size=[(0, 0), (0.35, 2.2), (1, 0)],
          Color="#FFFFE0", Brightness=4, LightEmission=1, Rotation=(0, 90)),
    ], light=("#DAF745", 1.4, 9), desc="a wide lime soap sheet wiped behind the squeegee, squeaky-clean stars"),

    # 34 Chrome Canyon: Chrome Scrubbers race in straight lines (green)
    attack(34, "Chrome Scrubbers", [
        E("GrindSparks", GL, Rate=30, EmitCount=0, EmissionDirection="Back", Lifetime=(0.25, 0.45), Speed=(10, 18), SpreadAngle=(35, 30),
          Acceleration=(0, -24, 0), Orientation="VelocityParallel", Squash=2.5, Size=grow(0.55, 0.2), Color=[(0, "#FFFFFF"), (0.3, "#D9FF8A"), (1, "#48F745")],
          Brightness=3.5, LightEmission=1),
        E("RaceLines", GL, Rate=20, EmitCount=0, EmissionDirection="Back", Lifetime=(0.2, 0.3), Speed=(26, 34), SpreadAngle=(4, 8),
          Orientation="VelocityParallel", Squash=[(0, 4), (1, 2.5)], Size=grow(0.6, 0.3), Transparency=fade(0.02, 0.4, 0.1),
          Color=[(0, "#E9FFE0"), (1, "#48F745")], Brightness=3, LightEmission=1),
        E("ChromeGlint", SP, Rate=6, EmitCount=0, Lifetime=(0.25, 0.4), Speed=(0, 1), SpreadAngle=(180, 180), Size=[(0, 0), (0.35, 1.8), (1, 0)],
          Color="#EFFFEF", Brightness=4, LightEmission=1, Rotation=(0, 90)),
    ], light=("#48F745", 1.6, 9), desc="green grinding sparks and race lines behind a speeding chrome scrubber"),

    # 35 Ion Storm Plains: Ionizers, ion pulses ripple outward (aqua mint)
    attack(35, "Ionizers", [
        E("IonRipple", RING, Rate=2.4, EmitCount=0, Orientation="VelocityPerpendicular", Speed=0.01, Lifetime=1, Size=grow(2, 17),
          Transparency=fade(0.04, 0.75, 0.05), Color=[(0, "#FFFFFF"), (1, "#45F7D5")], Brightness=3.5, LightEmission=1, Rotation=(0, 360)),
        E("IonZaps", SPK, Rate=22, EmitCount=0, Lifetime=(0.12, 0.22), Speed=(6, 12), SpreadAngle=(180, 180), Orientation="VelocityParallel",
          Squash=2, Size=grow(1.1, 0.4), Color="#B8FFF2", Brightness=5, LightEmission=1, Rotation=(0, 360)),
        E("IonMotes", GL, Rate=12, EmitCount=0, Lifetime=(0.8, 1.2), Speed=(2, 4), SpreadAngle=(180, 180), Drag=1.5,
          Size=[(0, 0), (0.3, 0.55), (1, 0)], Color=[(0, "#FFFFFF"), (1, "#45F7D5")], Brightness=3, LightEmission=1),
    ], light=("#45F7D5", 2, 11), desc="aqua ion pulses rippling outward with crackling zaps and charged motes"),

    # 36 Antiseptic Abyss: Antiseptic Eels lob acid arcs from the dark (deep blue, glowing acid)
    attack(36, "Antiseptic Eels", [
        E("AcidLob", GL, Rate=12, EmitCount=0, Lifetime=(0.8, 1.1), Speed=(11, 15), SpreadAngle=(32, 32), Acceleration=(0, -36, 0),
          Size=grow(1.2, 0.7), Transparency=fade(0.02, 0.2), Color=[(0, "#E6FFFB"), (0.5, "#5CF2FF"), (1, "#4587F7")], Brightness=2.6,
          LightEmission=1),
        E("AcidSplat", RING, Rate=2.2, EmitCount=0, Orientation="VelocityPerpendicular", Speed=0.01, Lifetime=0.6, Size=grow(2, 9),
          Transparency=fade(0.05, 0.7, 0.1), Color="#5CF2FF", Brightness=3, LightEmission=1, Rotation=(0, 360)),
        E("Biolume", SP, Rate=10, EmitCount=0, Lifetime=(0.7, 1.1), Speed=(0.5, 2), SpreadAngle=(180, 180), Acceleration=(0, 1, 0),
          Size=[(0, 0), (0.3, 0.8), (1, 0)], Color=[(0, "#B8FFF7"), (1, "#6BA3FF")], Brightness=3.5, LightEmission=1,
          Rotation=(0, 90), RotSpeed=(-90, 90)),
    ], light=("#4587F7", 1.8, 10), desc="glowing blue antiseptic acid lobbed in arcs, splat rings, bioluminescent motes"),

    # 37 Plasma Fields: Plasma Cleaners, rotating plasma beams (violet)
    attack(37, "Plasma Cleaners", [
        E("PlasmaBeams", GL, Rate=28, EmitCount=0, EmissionDirection="Right", Lifetime=(0.22, 0.32), Speed=(24, 30), SpreadAngle=(180, 4),
          Orientation="VelocityParallel", Squash=4, Size=grow(0.8, 1.3), Transparency=fade(0.05, 0.5, 0.1),
          Color=[(0, "#FFFFFF"), (0.4, "#D9A6FF"), (1, "#9645F7")], Brightness=3, LightEmission=1),
        E("PlasmaCore", GL, Rate=3, EmitCount=0, Speed=0, Lifetime=0.7, Size=grow(3, 5.5), Transparency=fade(0.2, 0.6, 0.4),
          Color="#B07AFF", Brightness=3, LightEmission=1),
        E("PlasmaArcs", SPK, Rate=18, EmitCount=0, Lifetime=(0.12, 0.22), Speed=(8, 14), SpreadAngle=(180, 180), Orientation="VelocityParallel",
          Squash=2, Size=grow(1.2, 0.4), Color="#E9CCFF", Brightness=5, LightEmission=1, Rotation=(0, 360)),
    ], light=("#9645F7", 2.5, 12), desc="violet plasma beams spinning out flat around a hot plasma core, arcs"),

    # 38 Laser Maze: Laser Scrubbers fire laser bolts in volleys (hot pink)
    attack(38, "Laser Scrubbers", [
        E("LaserBolts", GL, Rate=16, EmitCount=0, EmissionDirection="Front", Lifetime=(0.3, 0.4), Speed=(40, 48), SpreadAngle=(10, 3),
          Orientation="VelocityParallel", Squash=6, Size=grow(0.9, 0.7), Transparency=fade(0.02, 0.2),
          Color=[(0, "#FFFFFF"), (1, "#F745C7")], Brightness=3.5, LightEmission=1),
        E("Muzzle", SP, Rate=6, EmitCount=0, Speed=0, Lifetime=0.18, Size=[(0, 0), (0.3, 2.6), (1, 0)], Color="#FFC2EE", Brightness=5,
          LightEmission=1, Rotation=(0, 90)),
        E("LaserHeat", GL, Rate=3, EmitCount=0, Speed=0, Lifetime=0.6, Size=grow(2.5, 4.5), Transparency=fade(0.2, 0.6, 0.45),
          Color="#F745C7", Brightness=2.5, LightEmission=1),
    ], light=("#F745C7", 2, 11), desc="hot-pink laser bolts fired forward in volleys with muzzle flashes"),

    # 39 Sterile Citadel: Clean Knights march in rings (coral red, holy gold)
    attack(39, "Clean Knights", [
        E("MarchRing", RING, Rate=1.8, EmitCount=0, Orientation="VelocityPerpendicular", Speed=0.01, Lifetime=1.1, Size=grow(3, 14),
          Transparency=fade(0.05, 0.7, 0.05), Color=[(0, "#FFF3C2"), (0.4, "#FFB36B"), (1, "#F75645")], Brightness=3.2, LightEmission=1,
          Rotation=(0, 360)),
        E("Shield", BUB, Rate=1.2, EmitCount=0, Speed=0, Lifetime=1.2, LockedToPart=True, Size=grow(4.5, 5.5), Transparency=fade(0.2, 0.4, 0.35),
          Color=[(0, "#FFD9C7"), (1, "#F75645")], Brightness=2, LightEmission=1, Rotation=(0, 360), RotSpeed=(-40, 40)),
        E("Valor", SP, Rate=12, EmitCount=0, Lifetime=(0.7, 1.1), Speed=(2, 4), SpreadAngle=(50, 50), Acceleration=(0, 2, 0), Drag=1,
          Size=[(0, 0), (0.3, 0.9), (1, 0)], Color=[(0, "#FFFFFF"), (1, "#FFD24F")], Brightness=3.5, LightEmission=1,
          Rotation=(0, 90), RotSpeed=(-120, 120)),
    ], light=("#F75645", 1.8, 10), desc="coral march rings stamping outward, a knight's shield glow, golden valor sparks"),

    # 40 Queen Cleanser's Throne: all earlier patterns combined (royal gold, the grandest)
    attack(40, "Queen Cleanser", [
        E("CrownHalo", BUB, Rate=1.2, EmitCount=0, Orientation="VelocityPerpendicular", Speed=0.01, Lifetime=1.4, LockedToPart=True,
          Size=grow(6.5, 7.5), Transparency=fade(0.2, 0.35, 0.15), Color=[(0, "#FFF3A6"), (0.5, "#F7E945"), (1, "#FFB347")], Brightness=1.6,
          LightEmission=1, Rotation=(0, 360), RotSpeed=(120, 160)),
        E("RoyalRings", RING, Rate=2.4, EmitCount=0, Orientation="VelocityPerpendicular", Speed=0.01, Lifetime=0.95, Size=grow(3, 20),
          Transparency=fade(0.05, 0.7, 0.05), Color=[(0, "#FFF7C2"), (0.3, "#F7E945"), (0.7, "#F745C7"), (1, "#9645F7")], Brightness=2.8,
          LightEmission=1, Rotation=(0, 360)),
        E("RoyalBeams", GL, Rate=20, EmitCount=0, EmissionDirection="Right", Lifetime=(0.22, 0.32), Speed=(24, 30), SpreadAngle=(180, 4),
          Orientation="VelocityParallel", Squash=4, Size=grow(0.8, 1.3), Transparency=fade(0.05, 0.5, 0.1),
          Color=[(0, "#FFFFFF"), (0.5, "#F7E945"), (1, "#F745C7")], Brightness=3.2, LightEmission=1),
        E("RoyalLob", BUB, Rate=7, EmitCount=0, Lifetime=(0.9, 1.2), Speed=(11, 15), SpreadAngle=(35, 35), Acceleration=(0, -32, 0),
          Size=grow(0.8, 0.5), Transparency=fade(0.03, 0.2, 0.05), Color=[(0, "#9EF6FF"), (0.5, "#FFB3F0"), (1, "#F7E945")], Brightness=2.2,
          LightEmission=0.7, Rotation=(0, 360), RotSpeed=(-120, 120)),
        E("CrownSparks", SPK, Rate=20, EmitCount=0, Lifetime=(0.12, 0.22), Speed=(8, 14), SpreadAngle=(180, 180), Orientation="VelocityParallel",
          Squash=2, Size=grow(1.3, 0.4), Color="#FFF3A6", Brightness=5, LightEmission=1, Rotation=(0, 360)),
    ], light=("#F7E945", 1.8, 14), desc="the queen: a spinning golden crown halo, royal rings, beams, suds lobs and sparks"),
]

EFFECTS = ATTACKS
W2_IDS = [f"fx_{z:02d}_attack" for z in range(21, 41)]
assert [fx["id"] for fx in EFFECTS] == W2_IDS, "World 2 must define exactly fx_21_attack .. fx_40_attack, in order"


# --------------------------------------------------------------- budget ---
def _stats(fx):
    def mean(v):
        return (v[0] + v[1]) / 2 if isinstance(v, (list, tuple)) else v
    rate = sum(e.get("Rate", 0) for e in fx["emitters"])
    alive = sum(e.get("Rate", 0) * mean(e.get("Lifetime", (1, 2))) for e in fx["emitters"])
    return len(fx["emitters"]), rate, alive


def budget():
    """Every World 2 attack must stay inside World 1's worst attack on every axis."""
    w1 = [_stats(fx) for fx in W1.ATTACKS]
    cap = tuple(max(s[i] for s in w1) for i in range(3))
    cap_light = max(fx["light"][2] for fx in W1.ATTACKS)
    bad = []
    for fx in EFFECTS:
        n, rate, alive = _stats(fx)
        e_max_rate = max(e.get("Rate", 0) for e in fx["emitters"])
        if n > cap[0] or rate > cap[1] or alive > cap[2] or fx["light"][2] > cap_light or e_max_rate > 55:
            bad.append((fx["id"], n, rate, round(alive, 1)))
        print(f"budget {fx['id']}: {n} layers, {rate:g}/s, ~{alive:.1f} alive  (W1 cap {cap[0]}, {cap[1]:g}/s, ~{cap[2]:.1f})")
    if bad:
        raise SystemExit(f"over World 1's particle budget: {bad}")


# ------------------------------------------------------------- to Luau ---
INSTALL_HEAD = '''-- install_effects_w2.luau  (GENERATED by assets/effect/_build/effects_w2.py - edit that, not this)
-- Builds the 20 World 2 (Planet Sterilia) attack effects fx_21_attack .. fx_40_attack into
-- ReplicatedStorage/Assets/effect, replacing any placeholders. Run it after (or without)
-- install_effects.luau: it only touches the World 2 IDs. Paste into View > Command Bar and press
-- Enter (or run it through the Studio MCP). Safe to run again. Nothing in src/ changes:
-- Assets.playEffect(id, part) finds them.
--
-- Each effect is ONE Attachment named the ID: the game clones it into a unit's PrimaryPart and
-- calls :Emit(EmitCount) on every ParticleEmitter. These are looping effects (a Rate, EmitCount 0)
-- that run while the unit lives. Every texture is a built-in rbxasset particle texture, so
-- nothing needs uploading.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EFFECTS = {
'''


# ------------------------------------------------------------ previews ---
W, H = W1.W, W1.H


def motion_for(zid):
    """Preview path per attack key. Yaw is set so the unit's Front faces the way it moves
    (as FightController does with CFrame.lookAt), so Front / Back emitters read correctly."""
    key = ZONE[zid][1]

    def facing(vx, vz):
        return math.atan2(-vx, -vz)  # local Front (0, 0, -1) -> (vx, vz)

    def path(t):
        if key in ("lines", "lanes", "conveyor"):
            span, spd = 6.0, (9.0 if key == "lines" else 5.0)
            period = 4 * span / spd
            ph = (t % period) / period
            if ph < 0.5:
                x, vx = -span + 4 * span * ph, 1.0
            else:
                x, vx = span - 4 * span * (ph - 0.5), -1.0
            return np.array([x, 2.0, -1.0]), facing(vx, 0.0)
        if key == "sweep":  # strafes left-right while facing the camera (the player)
            x = math.sin(t * 2.2) * 5
            return np.array([x, 2.0, 0.0]), facing(0.0, 1.0)
        if key == "drift":  # slow wander toward the viewer
            x, z = math.sin(t * 0.7) * 3, -2 + math.sin(t * 0.45) * 2
            return np.array([x, 2.0, z]), facing(math.cos(t * 0.7) * 2.1, 0.9 * math.cos(t * 0.45) + 0.3)
        a = t * 0.9  # lob, pulse, volley, rotate, rings, combined: the World 1 orbit, facing forward
        vx, vz = 5 * math.cos(a), -3 * math.sin(a)
        return np.array([math.sin(a) * 5, 2.0, math.cos(a) * 3 - 1]), facing(vx, vz)
    return path


def zid_of(fx):
    return int(fx["id"][3:5])


def preview(fx):
    zid = zid_of(fx)
    cam = S.Cam((0, 8, 16), (0, 2.5, 0), W, H)
    motion = motion_for(zid)
    warm, dur = 1.6, 2.4
    bg0 = S.background(cam, W, H, tint=("#26314F", "#121828"), floor="#1F5C5A")  # Sterilia teal moss floor
    frames, strip = [], []
    strip_t = [warm + dur * f for f in (0.1, 0.4, 0.7, 0.95)]
    step = 0
    for t, ep, parts in S.simulate(fx, warm + dur, motion=motion):
        step += 1
        want_gif = t >= warm - 1e-6 and (step % 3 == 0)
        want_strip = any(abs(t - s) < 1 / 120 for s in strip_t)
        if not (want_gif or want_strip):
            continue
        bg = bg0.copy()
        S.proxy(bg, cam, (ep[0], 2.0, ep[2]), 1.6, "#6B7FA8")
        c, b, rng = fx["light"]
        im = S.render_frame(bg, cam, parts, [(ep, c, b, rng)])
        if want_gif:
            frames.append(im)
        if want_strip:
            strip.append((t, im))
    return frames, strip[:4]


def main():
    only = set(sys.argv[1:])
    budget()
    lua = INSTALL_HEAD + "".join(effect_lua(fx) for fx in EFFECTS) + W1.INSTALL_TAIL
    with open(os.path.join(OUT, "install_effects_w2.luau"), "w", encoding="utf-8", newline="\n") as f:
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
        d.rectangle([W * 2 - 26, 4, W * 2 - 8, 18], fill=ZONE[zid_of(fx)][0])  # zone colour chip
        d.text((6, 3), f"{fx['id']}  -  {fx['desc']}", fill=(235, 235, 245), font=font)
        sw.save(os.path.join(prev, f"{fx['id']}.png"))
        print("preview", fx["id"], len(frames), "frames")
    tiles = [Image.open(os.path.join(prev, f"{i}.png")) for i in W2_IDS if os.path.exists(os.path.join(prev, f"{i}.png"))]
    if tiles:
        sheet = Image.new("RGB", (tiles[0].width * 2, tiles[0].height * ((len(tiles) + 1) // 2)), (16, 18, 28))
        for i, tl in enumerate(tiles):
            sheet.paste(tl, ((i % 2) * tl.width, (i // 2) * tl.height))
        sheet.save(os.path.join(prev, "_all_w2.png"))
    print("lua", len(lua))


if __name__ == "__main__":
    main()
