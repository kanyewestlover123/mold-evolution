# arenas.py - the 20 zone arenas + hub_ground, built in studs (see arenakit.py).
#   blender --background --python assets/_kit/assetbuild.py -- --designs assets/zone_arena/_build --module arenas --out <dir>

import importlib
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

ASSETS = []
for mod, name in (("arenas_a", "ASSETS_A"), ("arenas_b", "ASSETS_B"), ("arenas_c", "ASSETS_C"), ("arenas_d", "ASSETS_D"), ("hub_ground", "ASSETS_H")):
    try:
        ASSETS += getattr(importlib.import_module(mod), name)
    except ImportError as e:
        print(f"{mod} not available:", e)
