# arenas_w2.py - World 2 (Planet Sterilia) zone arenas 21-40 + hub2_ground, built in studs
# with arenakit.py exactly like World 1's arenas.py. World 1 modules are not edited.
#   blender -b -t 2 --python assets/_kit/assetbuild.py -- --designs assets/zone_arena/_build --module arenas_w2 --out <dir>

import importlib
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

ASSETS = []
for mod, name in (
    ("arenas_w2_a", "ASSETS_A"),  # zones 21-25
    ("arenas_w2_b", "ASSETS_B"),  # zones 26-30
    ("arenas_w2_c", "ASSETS_C"),  # zones 31-35
    ("arenas_w2_d", "ASSETS_D"),  # zones 36-40
    ("hub2_ground", "ASSETS_H"),  # World 2 hub floor
):
    try:
        ASSETS += getattr(importlib.import_module(mod), name)
    except ImportError as e:
        print(f"{mod} not available:", e)
