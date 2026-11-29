# spores.py - build list for all 23 spores and their Gold / Rainbow variants (69 assets).
#   blender --background --python ../../_kit/assetbuild.py -- --designs . --module spores --out <dir> --tex 512 --budget 9000
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "_kit"))
import variants  # noqa: E402
import spores_a as A  # noqa: E402

try:
    import spores_b as B  # noqa: E402
except ImportError:
    B = None

BASE = [
    ("spore_c01_crumb", A.spore_c01_crumb),
    ("spore_c02_fuzz", A.spore_c02_fuzz),
    ("spore_c03_drip", A.spore_c03_drip),
    ("spore_c04_speck", A.spore_c04_speck),
    ("spore_u05_sponge", A.spore_u05_sponge),
    ("spore_u06_dust_bunny", A.spore_u06_dust_bunny),
    ("spore_u07_damp_patch", A.spore_u07_damp_patch),
    ("spore_u08_old_sock", A.spore_u08_old_sock),
    ("spore_r09_pond_puff", A.spore_r09_pond_puff),
    ("spore_r10_cheese_bit", A.spore_r10_cheese_bit),
    ("spore_r11_wet_boot", A.spore_r11_wet_boot),
    ("spore_r12_rusty_gear", A.spore_r12_rusty_gear),
]
if B:
    BASE += B.BASE

ASSETS = []
for sid, fn in BASE:
    ASSETS.append((sid, fn))
    ASSETS.append((sid + "_gold", (lambda f, i: lambda: variants.gold(f(), i))(fn, sid + "_gold")))
    ASSETS.append((sid + "_rainbow", (lambda f, i: lambda: variants.rainbow(f(), i))(fn, sid + "_rainbow")))
