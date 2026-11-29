# combine.py - pack many <id>.glb into ONE file for a single Studio Import 3D.
#
#   blender --background --python combine.py -- --dir <folder> --prefix spore_ --out all_spores.glb [--spacing 6]
#
# Every mesh is renamed "<id>__<part>" so the installer can regroup them whatever
# hierarchy the importer keeps. Assets are laid out on a grid so they don't overlap.
import os
import sys

import bpy
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1 :]
src = a[a.index("--dir") + 1]
out = a[a.index("--out") + 1]
prefixes = a[a.index("--prefix") + 1].split(",")
spacing = float(a[a.index("--spacing") + 1]) if "--spacing" in a else 6.0

bpy.ops.wm.read_factory_settings(use_empty=True)
files = sorted(f for f in os.listdir(src) if f.endswith(".glb") and any(f.startswith(p) for p in prefixes) and not f.startswith("all_"))
cols = max(1, int(len(files) ** 0.5 + 0.999))
for k, f in enumerate(files):
    aid = f[:-4]
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(src, f))
    new = [o for o in bpy.data.objects if o not in before]
    root = bpy.data.objects.new(aid, None)
    bpy.context.scene.collection.objects.link(root)
    root.location = Vector(((k % cols) * spacing, (k // cols) * spacing, 0))
    for o in new:
        if o.parent is None:
            o.parent = root
        if o.type == "MESH":
            o.name = f"{aid}__{o.name.split('.')[0]}"
            o.data.name = o.name
    print("packed", aid, len(new))

bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=False, export_apply=True, export_yup=True)
print("wrote", out, os.path.getsize(out))
