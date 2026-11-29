# combine.py - pack every <id>.glb into ONE all_molds.glb for a single Studio import.
#
#   blender --background --python combine.py -- --dir <folder with mold_*.glb> --out <all_molds.glb>
#
# Every part is renamed "<id>__<part>" (mold_07_orange__Body, mold_07_orange__Glow_FFE14D,
# mold_07_orange__PivotMarker, ...) so install_molds.luau can regroup them whatever
# hierarchy the importer keeps. Molds are laid out on a grid so they don't overlap.

import os
import sys

import bpy
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1 :]
src = a[a.index("--dir") + 1]
out = a[a.index("--out") + 1]

bpy.ops.wm.read_factory_settings(use_empty=True)
files = sorted(f for f in os.listdir(src) if f.startswith("mold_") and f.endswith(".glb"))
SPACING = 6.0  # studs
for k, f in enumerate(files):
    mid = f[:-4]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(src, f))
    new = [o for o in bpy.data.objects if o not in before]
    root = bpy.data.objects.new(mid, None)
    bpy.context.scene.collection.objects.link(root)
    root.location = Vector(((k % 5) * SPACING, (k // 5) * SPACING, 0))
    for o in new:
        if o.parent is None:
            o.parent = root
        if o.type == "MESH":
            o.name = f"{mid}__{o.name.split('.')[0]}"
            o.data.name = o.name
    print("packed", mid, len(new))

bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=False, export_apply=True, export_yup=True)
print("wrote", out, os.path.getsize(out))
