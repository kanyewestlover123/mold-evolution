# icon_renders.py - transparent hero renders of the real GLBs for the app icon and thumbnails.
#   blender --background --python assets/ui/_build/icon_renders.py -- <out_dir>
# Each shot imports some GLBs, places them, and renders a transparent PNG; icons.py then
# composites them over drawn backgrounds with the title.

import math
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.path.join(ROOT, "assets", "ui", "icons", "_renders")
os.makedirs(OUT, exist_ok=True)


def A(*p):
    return os.path.join(ROOT, "assets", *p)


# shot: name -> (resolution, camera direction (from target), lens, [(glb, (x, y, z), size, yaw_deg)])
#   size = the object's largest bbox side after scaling, in Blender units
SHOTS = {
    "hero_king": ((1024, 1024), (0.35, -1.0, 0.32), 50, [(A("mold", "mold_20_king_cosmic.glb"), (0, 0, 0), 4.0, 18)]),
    "hero_bread": ((1024, 1024), (0.3, -1.0, 0.3), 50, [(A("mold", "mold_01_bread.glb"), (0, 0, 0), 4.0, 15)]),
    "lineup": ((2400, 1000), (0.0, -1.0, 0.18), 60, [
        (A("mold", "mold_01_bread.glb"), (-9.2, 0, 0), 1.3, 20),
        (A("mold", "mold_04_red.glb"), (-6.4, 0, 0), 1.75, 15),
        (A("mold", "mold_09_water.glb"), (-3.2, 0, 0), 2.25, 10),
        (A("mold", "mold_14_slime.glb"), (0.6, 0, 0), 2.8, 0),
        (A("mold", "mold_18_lava.glb"), (4.8, 0, 0), 3.4, -10),
        (A("mold", "mold_20_king_cosmic.glb"), (9.6, 0, 0), 4.3, -18)]),
    "boss": ((1024, 1024), (-0.4, -1.0, 0.25), 50, [(A("unit", "unit_20_boss.glb"), (0, 0, 0), 4.0, -20)]),
    "minions": ((1600, 800), (0.0, -1.0, 0.25), 50, [
        (A("unit", "unit_01_small.glb"), (-3.2, 0.6, 0), 1.2, 30), (A("unit", "unit_03_medium.glb"), (-1.1, 0, 0), 1.7, 15),
        (A("unit", "unit_07_medium.glb"), (1.1, 0, 0), 1.7, -15), (A("unit", "unit_12_small.glb"), (3.2, 0.6, 0), 1.2, -30)]),
    "eggs": ((1800, 900), (0.0, -1.0, 0.2), 50, [
        (A("egg", "egg_01.glb"), (-3.4, 0.4, 0), 2.2, 20), (A("egg", "egg_02.glb"), (0, 0, 0), 2.7, 0), (A("egg", "egg_03.glb"), (3.4, 0.4, 0), 2.2, -20)]),
    "spores": ((2000, 800), (0.0, -1.0, 0.25), 50, [
        (A("spore", "spore_m20_starling_rainbow.glb"), (-6, 0, 0), 1.6, 20), (A("spore", "spore_l17_lava_puff_gold.glb"), (-3, 0, 0), 1.6, 10),
        (A("spore", "spore_s23_void_sporeling.glb"), (0, 0, 0), 1.9, 0), (A("spore", "spore_e15_glow_cap_rainbow.glb"), (3, 0, 0), 1.6, -10),
        (A("spore", "spore_l16_frost_bloom_gold.glb"), (6, 0, 0), 1.6, -20)]),
}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def scene(res):
    sc = bpy.context.scene
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            sc.render.engine = eng
            break
        except Exception:
            continue
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    try:
        sc.view_settings.look = "Medium High Contrast"
    except Exception:
        pass
    w = bpy.data.worlds.new("w")
    sc.world = w
    try:
        w.use_nodes = True
    except Exception:
        pass
    b = w.node_tree.nodes.get("Background")
    b.inputs["Color"].default_value = (0.55, 0.6, 0.8, 1)
    b.inputs["Strength"].default_value = 0.8
    for name, e, rot, col in (("key", 3.6, (50, 0, -35), (1.0, 0.97, 0.9)), ("rim", 2.6, (-55, 0, 160), (0.75, 0.85, 1.0)),
                              ("fill", 1.0, (70, 0, 60), (1.0, 0.85, 1.0))):
        L = bpy.data.objects.new(name, bpy.data.lights.new(name, "SUN"))
        L.data.energy = e
        L.data.color = col
        L.data.angle = math.radians(6)
        L.rotation_euler = tuple(math.radians(a) for a in rot)
        sc.collection.objects.link(L)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.clip_end = 1000
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def place(path, loc, size, yaw):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    for o in list(new):
        if "Marker" in o.name:
            bpy.data.objects.remove(o, do_unlink=True)
            new.remove(o)
    meshes = [o for o in new if o.type == "MESH"]
    bpy.context.view_layer.update()
    lo = Vector((1e9,) * 3)
    hi = Vector((-1e9,) * 3)
    for o in meshes:
        for c in o.bound_box:
            p = o.matrix_world @ Vector(c)
            lo = Vector(map(min, lo, p))
            hi = Vector(map(max, hi, p))
    ext = max(hi - lo)
    root = bpy.data.objects.new("root", None)
    bpy.context.scene.collection.objects.link(root)
    base = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    for o in new:
        if o.parent is None:
            o.parent = root
            o.matrix_parent_inverse.identity()
            o.location = o.location - base
    s = size / ext
    root.scale = (s, s, s)
    root.rotation_euler = (0, 0, math.radians(yaw))
    root.location = loc
    for o in meshes:  # make glow parts actually glow
        for m in o.data.materials:
            if m and m.use_nodes:
                b = m.node_tree.nodes.get("Principled BSDF")
                if b and "Glow" in o.name:
                    b.inputs["Emission Strength"].default_value = 3.0
                if b and "Glass" in o.name:  # glassy eyes read as blank white on a transparent film
                    c = b.inputs["Base Color"].default_value
                    b.inputs["Base Color"].default_value = (c[0] * 0.55, c[1] * 0.65, c[2] * 0.8, 1)
                    b.inputs["Alpha"].default_value = max(0.75, b.inputs["Alpha"].default_value)
    return meshes


def frame(cam, objs, d, lens, res, margin=1.08):
    bpy.context.view_layer.update()
    pts = []
    for o in objs:
        pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    lo = Vector(map(min, *pts)) if len(pts) > 1 else pts[0]
    hi = Vector(map(max, *pts))
    c = (lo + hi) / 2
    d = Vector(d).normalized()
    cam.data.lens = lens
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    # pull back until every bbox corner fits
    dist = 1.0
    for _ in range(60):
        cam.location = c + d * dist
        bpy.context.view_layer.update()
        from bpy_extras.object_utils import world_to_camera_view
        ok = True
        for p in pts:
            v = world_to_camera_view(bpy.context.scene, cam, p)
            k = (margin - 1) / 2
            if not (k < v.x < 1 - k and k < v.y < 1 - k) or v.z <= 0:
                ok = False
                break
        if ok:
            break
        dist *= 1.12


def main():
    for name, (res, d, lens, items) in SHOTS.items():
        reset()
        cam = scene(res)
        objs = []
        for path, loc, size, yaw in items:
            if os.path.exists(path):
                objs += place(path, loc, size, yaw)
            else:
                print("missing", path)
        frame(cam, objs, d, lens, res)
        bpy.context.scene.render.filepath = os.path.join(OUT, f"{name}.png")
        bpy.ops.render.render(write_still=True)
        print("rendered", name)


main()
