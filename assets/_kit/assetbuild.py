# assetbuild.py - generic build / bake / render / export for every Mold Evolution model asset.
#
#   blender --background --python assetbuild.py -- --designs <dir> --module <name> --out <dir>
#           [--only id1,id2] [--tex 512] [--budget 9000] [--res 512] [--bg 0.42,0.52,0.68]
#
# The design module must expose ASSETS = [(id, fn), ...]; fn() returns a moldkit.Mold
# (assets/mold/_build/moldkit.py). Extra Mold attributes read here:
#   m.size    target size in studs of the LARGEST bbox side (default 3)
#   m.detail  micro-detail dict for the bake (same as the molds)
#   m.pivot   "center" (default: bbox centre at the origin) or "base" (bottom centre)
#   m.origin  (x, y, z) design-space point used as the pivot instead; with m.scale
#             (default 1) the design is in studs, e.g. arenas: floor top 0.5 above it
#
# Output per asset: <id>.glb (1 unit = 1 stud, front = Blender -Y = Roblox LookVector),
# <id>_color.png (baked texture), <id>_front.png / <id>_back.png (renders).
# GLB parts: "Body" (textured; a design may add more textured parts), "Glow_<HEX>" (Neon), "Glass_<HEX>_<alpha%>" (Glass),
# plus PivotMarker / FrontMarker / UpMarker for the installer.

import json
import math
import os
import sys
import time

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "..", "mold", "_build"))
import moldkit as K  # noqa: E402


def args():
    a = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    out = {"out": None, "only": None, "tex": 512, "budget": 9000, "res": 512, "render": True,
           "designs": None, "module": None, "bg": (0.42, 0.52, 0.68), "dist": 2.55}
    i = 0
    while i < len(a):
        k = a[i]
        if k in ("--out", "--designs", "--module"):
            out[k[2:]] = a[i + 1]
            i += 1
        elif k == "--only":
            out["only"] = a[i + 1].split(",")
            i += 1
        elif k in ("--tex", "--budget", "--res"):
            out[k[2:]] = int(a[i + 1])
            i += 1
        elif k == "--dist":
            out["dist"] = float(a[i + 1])
            i += 1
        elif k == "--bg":
            out["bg"] = tuple(float(x) for x in a[i + 1].split(","))
            i += 1
        elif k == "--no-render":
            out["render"] = False
        i += 1
    return out


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def bbox_bms(bms):
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for bm in bms:
        for v in bm.verts:
            for i in range(3):
                lo[i] = min(lo[i], v.co[i])
                hi[i] = max(hi[i], v.co[i])
    return lo, hi


def normalize(m):
    bms = [b for b in m.all_bms() if len(b.verts)]
    lo, hi = bbox_bms(bms)
    s = getattr(m, "size", 3.0) / max(hi - lo)
    if getattr(m, "max_x", None):  # e.g. portals in a 10-stud row
        s = min(s, m.max_x / (hi.x - lo.x))
    c = (lo + hi) / 2
    if getattr(m, "pivot", "center") == "base":
        c.z = lo.z
    if getattr(m, "origin", None) is not None:  # fixed pivot + scale (arenas, hub ground)
        c = Vector(m.origin)
        s = getattr(m, "scale", 1.0)
    T = Matrix.Scale(s, 4) @ Matrix.Translation(-c)
    for bm in bms:
        for v in bm.verts:
            v.co = T @ v.co


def to_object(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def decimate(ob, target):
    n = tris(ob)
    if n <= target:
        return n
    mod = ob.modifiers.new("dec", "DECIMATE")
    mod.ratio = target / n
    dg = bpy.context.evaluated_depsgraph_get()
    me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    ob.modifiers.clear()
    old = ob.data
    ob.data = me2
    bpy.data.meshes.remove(old)
    return tris(ob)


def select_only(ob):
    for o in bpy.context.scene.objects:
        o.select_set(False)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def new_mat(name):
    mat = bpy.data.materials.new(name)
    try:
        mat.use_nodes = True
    except Exception:
        pass
    return mat


def detail_nodes(nt, col_socket, det):
    if not det:
        return col_socket
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nz = nt.nodes.new("ShaderNodeTexNoise")
    nz.inputs["Scale"].default_value = det.get("scale", 8.0)
    nz.inputs["Detail"].default_value = 6.0
    nt.links.new(tc.outputs["Object"], nz.inputs["Vector"])
    mr = nt.nodes.new("ShaderNodeMapRange")
    st = det.get("strength", 0.25)
    mr.inputs["To Min"].default_value = 1.0 - st
    mr.inputs["To Max"].default_value = 1.0 + st * 0.6
    mr.inputs["From Min"].default_value = 0.3
    mr.inputs["From Max"].default_value = 0.7
    nt.links.new(nz.outputs["Fac"], mr.inputs["Value"])
    mul = nt.nodes.new("ShaderNodeMix")
    mul.data_type = "RGBA"
    mul.blend_type = "MULTIPLY"
    mul.inputs["Factor"].default_value = 1.0
    nt.links.new(col_socket, mul.inputs[6])
    comb = nt.nodes.new("ShaderNodeCombineColor")
    for k in ("Red", "Green", "Blue"):
        nt.links.new(mr.outputs["Result"], comb.inputs[k])
    nt.links.new(comb.outputs["Color"], mul.inputs[7])
    out = mul.outputs[2]
    if det.get("speck"):
        vz = nt.nodes.new("ShaderNodeTexNoise")
        vz.inputs["Scale"].default_value = det.get("speck_scale", 30.0)
        vz.inputs["Detail"].default_value = 2.0
        nt.links.new(tc.outputs["Object"], vz.inputs["Vector"])
        mr2 = nt.nodes.new("ShaderNodeMapRange")
        a = det.get("speck_amt", 0.15)
        mr2.inputs["From Min"].default_value = 0.72 - a * 0.5
        mr2.inputs["From Max"].default_value = 0.76 - a * 0.5
        nt.links.new(vz.outputs["Fac"], mr2.inputs["Value"])
        mx = nt.nodes.new("ShaderNodeMix")
        mx.data_type = "RGBA"
        nt.links.new(mr2.outputs["Result"], mx.inputs["Factor"])
        nt.links.new(out, mx.inputs[6])
        mx.inputs[7].default_value = (*K.lin(K.hx(det["speck"])), 1.0)
        out = mx.outputs[2]
    return out


def bake_body(ob, size, png_path, det=None):
    select_only(ob)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.003)
    bpy.ops.object.mode_set(mode="OBJECT")
    img = bpy.data.images.new(os.path.basename(png_path)[:-4], size, size, alpha=False)
    mat = new_mat("bake")
    nt = mat.node_tree
    nt.nodes.clear()
    attr = nt.nodes.new("ShaderNodeAttribute")
    attr.attribute_name = K.LAYER
    em = nt.nodes.new("ShaderNodeEmission")
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(detail_nodes(nt, attr.outputs["Color"], det), em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = img
    nt.nodes.active = tn
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 1
    sc.cycles.device = "CPU"
    sc.render.bake.margin = 6
    sc.view_settings.view_transform = "Standard"
    bpy.ops.object.bake(type="EMIT")
    img.filepath_raw = png_path
    img.file_format = "PNG"
    img.save()
    final = new_mat("Body")
    nt = final.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = img
    nt.links.new(tn.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.5
    ob.data.materials.clear()
    ob.data.materials.append(final)


def flat_mat(ob, kind, hexc, alpha):
    mat = new_mat(ob.name)
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    c = (*K.lin(K.hx(hexc)), 1.0)
    bsdf.inputs["Base Color"].default_value = c
    if kind == "glow":
        bsdf.inputs["Emission Color"].default_value = c
        bsdf.inputs["Emission Strength"].default_value = 2.5
        bsdf.inputs["Roughness"].default_value = 0.4
    else:
        bsdf.inputs["Alpha"].default_value = alpha / 100.0
        bsdf.inputs["Roughness"].default_value = 0.1
        try:
            mat.surface_render_method = "BLENDED"
        except Exception:
            mat.blend_method = "BLEND"
    ob.data.materials.clear()
    ob.data.materials.append(mat)


def setup_scene(res, bg):
    sc = bpy.context.scene
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            sc.render.engine = eng
            break
        except Exception:
            continue
    try:
        sc.eevee.use_bloom = True
    except Exception:
        pass
    sc.render.resolution_x = res
    sc.render.resolution_y = res
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w")
    sc.world = w
    try:
        w.use_nodes = True
    except Exception:
        pass
    b = w.node_tree.nodes.get("Background")
    b.inputs["Color"].default_value = (*bg, 1)
    b.inputs["Strength"].default_value = 0.9
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.2
    sun.data.angle = math.radians(8)
    sun.rotation_euler = (math.radians(50), 0, math.radians(-35))
    sc.collection.objects.link(sun)
    rim = bpy.data.objects.new("rim", bpy.data.lights.new("rim", "SUN"))
    rim.data.energy = 1.6
    rim.rotation_euler = (math.radians(-60), 0, math.radians(160))
    sc.collection.objects.link(rim)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = 50
    cam.data.clip_end = 5000
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def bbox_objects():
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH":
            continue
        for v in ob.data.vertices:
            for i in range(3):
                lo[i] = min(lo[i], v.co[i])
                hi[i] = max(hi[i], v.co[i])
    return lo, hi


def render_views(cam, base, dist, views=None):
    lo, hi = bbox_objects()
    c = (lo + hi) / 2
    ext = max(hi - lo)
    views = views or (("front", Vector((0.32, -1.0, 0.3))), ("back", Vector((-0.75, 1.0, 0.45))))
    for tag, d in views:
        d = Vector(d).normalized()
        cam.location = c + d * ext * dist
        cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
        bpy.context.scene.render.filepath = f"{base}_{tag}.png"
        bpy.ops.render.render(write_still=True)


def build_one(aid, fn, opt):
    reset()
    t0 = time.time()
    m = fn()
    normalize(m)
    report = {"id": aid, "parts": []}
    objs = []
    for name, kind, hexc, alpha, bm in m.parts():
        if len(bm.verts) == 0:
            continue
        ob = to_object(name, bm)
        objs.append((ob, kind, hexc, alpha))
    for bm in m.all_bms():
        bm.free()
    out = opt["out"]
    budget = getattr(m, "budget", opt["budget"])
    for ob, kind, hexc, alpha in objs:
        if kind == "tex":  # "Body", plus any extra textured part a design adds (arenas: "Rim")
            report["body_tris_raw" if ob.name == "Body" else f"{ob.name}_tris_raw"] = tris(ob)
            n1 = decimate(ob, budget)
            png = f"{aid}_color.png" if ob.name == "Body" else f"{aid}_{ob.name}_color.png"
            bake_body(ob, getattr(m, "tex_size", opt["tex"]), os.path.join(out, png), getattr(m, "detail", None))
            report["parts"].append({"name": ob.name, "tris": n1})
        else:
            n = tris(ob)
            if n > 19000:
                n = decimate(ob, 19000)
            flat_mat(ob, kind, hexc, alpha)
            report["parts"].append({"name": ob.name, "tris": n})
    report["total_tris"] = sum(p["tris"] for p in report["parts"])
    lo, hi = bbox_objects()
    report["size_studs"] = [round(x, 2) for x in (hi - lo)]
    if opt["render"]:
        cam = setup_scene(opt["res"], getattr(m, "bg", opt["bg"]))
        render_views(cam, os.path.join(out, aid), getattr(m, "cam_dist", opt["dist"]), getattr(m, "views", None))
    for ob, _, _, _ in objs:
        a = ob.data.color_attributes.get(K.LAYER)
        if a:
            ob.data.color_attributes.remove(a)
    for o in list(bpy.context.scene.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    for name, pos in (("PivotMarker", (0, 0, 0)), ("FrontMarker", (0, -1, 0)), ("UpMarker", (0, 0, 1))):
        bmk = K.new_bm()
        K.add_box(bmk, Matrix.Translation(pos) @ Matrix.Scale(0.1, 4))
        ob = to_object(name, bmk)
        bmk.free()
        a = ob.data.color_attributes.get(K.LAYER)
        if a:
            ob.data.color_attributes.remove(a)
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, f"{aid}.glb"), export_format="GLB",
                              use_selection=False, export_apply=True, export_yup=True)
    report["seconds"] = round(time.time() - t0, 1)
    print("REPORT", json.dumps(report))
    return report


def main():
    opt = args()
    sys.path.insert(0, os.path.abspath(opt["designs"]))
    mod = __import__(opt["module"])
    os.makedirs(opt["out"], exist_ok=True)
    reports = []
    for aid, fn in mod.ASSETS:
        if opt["only"] and aid not in opt["only"]:
            continue
        try:
            reports.append(build_one(aid, fn, opt))
        except Exception as e:  # keep going, report at the end
            import traceback
            traceback.print_exc()
            reports.append({"id": aid, "error": repr(e)})
            print("FAILED", aid, repr(e))
    path = os.path.join(opt["out"], f"_build_report_{opt['module']}.json")
    with open(path, "w") as f:
        json.dump(reports, f, indent=1)


if __name__ == "__main__":
    main()
