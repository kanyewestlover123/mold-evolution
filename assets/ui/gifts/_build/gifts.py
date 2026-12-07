# gifts.py - the five playtime gift boxes (Lord, 7 December 2026).
#
# Modelled in Blender, rendered as 256 px icons for the Rewards menu and the HUD tile.
#
#   blender --background --python assets/ui/gifts/_build/gifts.py
#   python assets/ui/gifts/_build/outline.py
#
# The first writes ../gift<N>.glb and _renders/gift<N>.png (transparent, 1024 px).
# The second adds the ink outline of the other HUD icons and writes ../gift<N>.png.
#
# Each box is better than the last:
#   1 lime, plain bow            gifts 1-3
#   2 blue, gold corner studs    gifts 4-6
#   3 purple, mushroom on top    gifts 7-9
#   4 gold, crown                gifts 10-11
#   5 rainbow, crown and stars   gift 12 (3.5 hours)

import math
import os

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.dirname(HERE)
RENDERS = os.path.join(HERE, "_renders")
os.makedirs(RENDERS, exist_ok=True)

RAINBOW = ["FF2E3A", "FF8A00", "FFD91A", "3FD92F", "14B8FF", "7A3CFF"]


def linear(hexc):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4

    return tuple(ch(int(hexc[i : i + 2], 16)) for i in (0, 2, 4)) + (1.0,)


MATS = {}


def mat(hexc, rough=0.35, glow=0.0):
    key = (hexc, rough, glow)
    if key not in MATS:
        m = bpy.data.materials.new(f"Gift_{hexc}")
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = linear(hexc)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Emission Color"].default_value = linear(hexc)
        b.inputs["Emission Strength"].default_value = glow
        MATS[key] = m
    return MATS[key]


def finish(ob, material, bevel=0.0, smooth=True):
    ob.data.materials.append(material)
    if bevel:
        mod = ob.modifiers.new("bevel", "BEVEL")
        mod.width, mod.segments = bevel, 4
    if smooth:
        for p in ob.data.polygons:
            p.use_smooth = True
        if bevel:
            ob.modifiers.new("normals", "WEIGHTED_NORMAL")
    return ob


def box(size, loc, material, bevel=0.06, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    ob = bpy.context.object
    ob.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(ob, material, bevel)


def stud(loc, r, h, material, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=28, radius=r, depth=h, location=loc, rotation=rot)
    return finish(bpy.context.object, material, min(r, h) * 0.3)


def ball(loc, r, material, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=r, location=loc)
    ob = bpy.context.object
    ob.scale = scale
    return finish(ob, material)


def star(loc, r, material, rot=(math.pi / 2, 0, 0)):
    verts, n = [], 5
    for z in (-r * 0.22, r * 0.22):
        for k in range(n * 2):
            a = math.pi / 2 + math.pi * k / n
            q = r if k % 2 == 0 else r * 0.5
            verts.append((math.cos(a) * q, math.sin(a) * q, z))
    m = n * 2
    faces = [tuple(reversed(range(m))), tuple(range(m, 2 * m))]
    faces += [(k, (k + 1) % m, m + (k + 1) % m, m + k) for k in range(m)]
    me = bpy.data.meshes.new("star")
    me.from_pydata(verts, [], faces)
    ob = bpy.data.objects.new("star", me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location, ob.rotation_euler = loc, rot
    return finish(ob, material, r * 0.12, smooth=False)


def loop(side, z, material, size=1.0):
    """One teardrop loop of the bow, a fat ribbon band."""
    cu = bpy.data.curves.new("bow", "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = 0.15 * size
    cu.bevel_resolution = 6
    sp = cu.splines.new("NURBS")
    pts = [(0.0, 0.0), (0.35, 0.5), (0.95, 0.72), (1.12, 0.3), (0.8, 0.04), (0.3, 0.02), (0.0, 0.0)]
    sp.points.add(len(pts) - 1)
    for p, (x, h) in zip(sp.points, pts):
        p.co = (side * x * size, 0, z + h * size, 1)
    sp.use_endpoint_u = True
    sp.order_u = 4
    ob = bpy.data.objects.new("bow", cu)
    bpy.context.scene.collection.objects.link(ob)
    ob.scale = (1, 1.9, 1)  # wide like a ribbon
    cu.materials.append(material)
    return ob


def bow(z, material, knot, size=1.0):
    for s in (-1, 1):
        loop(s, z, material, size)
    ball((0, -0.06, z + 0.14 * size), 0.27 * size, knot, (1, 1.15, 0.85))


def crown(z, gold, gems):
    bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=0.62, depth=0.5, location=(0, 0, z + 0.25))
    finish(bpy.context.object, gold, 0.05)
    for k in range(6):
        a = math.pi / 2 + math.pi + k * math.pi / 3
        x, y = math.cos(a) * 0.5, math.sin(a) * 0.5
        bpy.ops.mesh.primitive_cone_add(vertices=20, radius1=0.29, radius2=0.04, depth=0.62, location=(x, y, z + 0.7))
        finish(bpy.context.object, gold)
        ball((x * 1.04, y * 1.04, z + 1.04), 0.13, mat(gems[k % len(gems)], 0.15, 0.3))
        ball((x * 1.22, y * 1.22, z + 0.24), 0.12, mat(gems[(k + 1) % len(gems)], 0.15, 0.3))


def mushroom(z):
    stud((0, 0, z + 0.2), 0.2, 0.46, mat("FFF3D6"))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=20, radius=0.58, location=(0, 0, z + 0.4))
    cap = bpy.context.object
    for v in cap.data.vertices:
        v.co.z = max(v.co.z, -0.06)
    cap.scale = (1, 1, 0.86)
    finish(cap, mat("FF3DB4", 0.25))
    for x, y, h, r in ((0.0, -0.46, 0.28, 0.13), (-0.34, -0.2, 0.36, 0.1), (0.32, -0.26, 0.3, 0.1), (0.04, -0.12, 0.49, 0.11)):
        ball((x, y, z + 0.4 + h), r, mat("FFFFFF", 0.3), (1, 1, 0.8))


def gift(n):
    body, lid, ribbon = {
        1: ("4FD621", "7DF04A", "FF3D9A"),
        2: ("1F7BFF", "4FA6FF", "FFC81A"),
        3: ("8A35F5", "AC66FF", "39E0C8"),
        4: ("FFA800", "FFC93A", "E8203A"),
        5: (None, None, "FFFFFF"),
    }[n]
    H, W = 1.5, 2.0
    if n == 5:  # rainbow: six upright stripes
        w = W / 6
        for i, c in enumerate(RAINBOW):
            box((w + 0.002, W, H), (-W / 2 + w * (i + 0.5), 0, H / 2), mat(c), 0.02)
            lw = (W + 0.28) / 6
            box((lw + 0.002, W + 0.28, 0.5), (-(W + 0.28) / 2 + lw * (i + 0.5), 0, H + 0.2), mat(c), 0.03)
        rib, knot = mat("FF4FC3", 0.24), mat("FF4FC3", 0.2)
    else:
        box((W, W, H), (0, 0, H / 2), mat(body), 0.1)
        box((W + 0.28, W + 0.28, 0.5), (0, 0, H + 0.2), mat(lid), 0.1)
        rib, knot = mat(ribbon, 0.28), mat(ribbon, 0.2)

    # ribbon cross: up the front and side, over the lid
    top = H + 0.45
    r = 0.46
    box((r, W + 0.1, H), (0, 0, H / 2), rib, 0.03)
    box((W + 0.1, r, H), (0, 0, H / 2), rib, 0.03)
    box((r, W + 0.38, 0.58), (0, 0, H + 0.2), rib, 0.04)
    box((W + 0.38, r, 0.58), (0, 0, H + 0.2), rib, 0.04)

    # toy-brick studs on the lid corners and the box faces
    lid_mat = lambda sx: mat(RAINBOW[0 if sx < 0 else 5]) if n == 5 else mat(lid)
    for sx in (-1, 1):
        for sy in (-1, 1):
            stud((sx * 0.72, sy * 0.72, top + 0.08), 0.24, 0.2, mat("FFD21A", 0.22) if n in (2, 5) else lid_mat(sx))
        face = mat("FFD21A", 0.22) if n >= 2 and n != 4 else (mat("FFE07A", 0.22) if n == 4 else mat(lid))
        for h in ((0.75,) if n == 1 else (0.42, 1.0)):
            stud((sx * 0.62, -W / 2 - 0.03, h), 0.17, 0.12, face, (math.pi / 2, 0, 0))
            stud((W / 2 + 0.03, sx * 0.62, h), 0.17, 0.12, face, (0, math.pi / 2, 0))

    top += 0.04
    if n == 1:
        bow(top, rib, knot)
    elif n == 2:
        bow(top, rib, knot, 1.12)
    elif n == 3:
        bow(top, rib, knot, 1.05)
        mushroom(top + 0.18)
    else:
        bow(top, rib, knot, 1.25)
        crown(top + 0.22, mat("FFC400", 0.18), ["FF2E6A", "14B8FF", "3FD92F"])
    if n == 5:
        for x, z, s in ((-1.3, 3.35, 0.36), (1.95, 3.85, 0.32)):
            star((x, -0.9, z), s, mat("FFE03A", 0.3, 0.6), (math.radians(78), math.radians(12 * (1 if x > 0 else -1)), math.radians(18)))


def setup():
    sc = bpy.context.scene
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            sc.render.engine = eng
            break
        except TypeError:
            continue
    sc.render.resolution_x = sc.render.resolution_y = 1024
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("w")
    sc.world = world
    world.use_nodes = True
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.8, 0.86, 1.0, 1)
    bg.inputs["Strength"].default_value = 0.6
    for energy, rot, col in (
        (2.2, (42, 0, 28), (1.0, 0.97, 0.9)),
        (0.8, (65, 0, -50), (0.85, 0.9, 1.0)),
        (1.4, (-50, 0, 170), (1.0, 1.0, 1.0)),
    ):
        sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        sun.data.energy, sun.data.color, sun.data.angle = energy, col, math.radians(8)
        sun.rotation_euler = tuple(math.radians(a) for a in rot)
        sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def shoot(cam, path):
    d = Vector((0.5, -1.0, 0.55)).normalized()
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    bpy.context.view_layer.update()
    inv = cam.rotation_euler.to_matrix().inverted()
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in bpy.context.scene.objects:
        if o.type in ("MESH", "CURVE"):
            e = o.evaluated_get(dg)
            me = e.to_mesh()
            pts += [inv @ (e.matrix_world @ v.co) for v in me.vertices]
            e.to_mesh_clear()
    lo = [min(p[i] for p in pts) for i in range(2)]
    hi = [max(p[i] for p in pts) for i in range(2)]
    mid = cam.rotation_euler.to_matrix() @ Vector(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, 0))
    cam.location = mid + d * 20
    cam.data.ortho_scale = max(hi[0] - lo[0], hi[1] - lo[1]) * 1.14  # room for the outline
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


for n in range(1, 6):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    cam = setup()
    gift(n)
    shoot(cam, os.path.join(RENDERS, f"gift{n}.png"))
    bpy.ops.object.select_all(action="DESELECT")
    for o in bpy.context.scene.objects:
        o.select_set(o.type in ("MESH", "CURVE"))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, f"gift{n}.glb"), use_selection=True, export_apply=True)
    print("built gift", n)
