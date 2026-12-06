# units_w2.py - the 60 World 2 (Planet Sterilia) disinfectant units: zones 21-40 x small / medium / boss.
# Designs live in units_w2_a.py (zones 21-30) and units_w2_b.py (zones 31-40); World 1 helpers come
# from units.py, which this module never edits. IDs are explicit (unit_21_small ... unit_40_boss),
# not read from the manifest.
#   blender -b -t 2 --python assets/_kit/assetbuild.py -- --designs assets/unit/_build --module units_w2 --out <dir> --tex 1024 --budget 14000
#   blender -b -t 2 --python-exit-code 1 --python assets/_kit/voxel_stud_w2.py -- --category unit --library units_w2 --out assets/voxel-stud/unit-w2 --preview

from units import TIERS
from units_w2_a import ZONES_A
from units_w2_b import ZONES_B

ASSETS = []
for i, fn in enumerate(ZONES_A + ZONES_B):
    for t in range(3):
        ASSETS.append((f"unit_{i + 21:02d}_{TIERS[t]}", (lambda f, tt: lambda: f(tt))(fn, t)))
