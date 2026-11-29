# build.py - build, bake, render and export the Mold Evolution molds.
#
#   blender --background --python build.py -- --out <dir> [--only mold_01_bread,...] [--tex 1024]
#
# Per mold it writes <id>.glb (Roblox-ready, 1 unit = 1 stud) and <id>_front.png / <id>_back.png.
# GLB contents: "Body" (one textured MeshPart), "Glow_<HEX>" (set Material = Neon),
# "Glass_<HEX>_<alpha%>" (set Transparency = 1 - alpha). See README in this folder.

import json
import math
import os
import sys
import time

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import molds_all as designs  # noqa: E402
import moldkit as K  # noqa: E402

STUD_M = 1.0  # Roblox Import 3D reads 1 file unit as 1 stud (default Stud unit)
BODY_TRI_BUDGET = 16000


def args():
    a = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    out = {"out": os.path.join(HERE, "..", ""), "only": None, "tex": 1024, "render": True, "res": 640}
    i = 0
    while i < len(a):
        if a[i] == "--out":
            out["out"] = a[i + 1]
            i += 1
        elif a[i] == "--only":
            out["only"] = a[i + 1].split(",")
            i += 1
        elif a[i] == "--tex":
            out["tex"] = int(a[i + 1])
            i += 1
        elif a[i] == "--res":
            out["res"] = int(a[i + 1])
            i += 1
        elif a[i] == "--no-render":
            out["render"] = False
        i += 1
    return out


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def bbox_all(m):
    lo = Vector((1e9, 1e9, 1e9))
    hi = Vector((-1e9, -1e9, -1e9))
    for bm in m.all_bms():
        for v in bm.verts:
            for i in range(3):
                lo[i] = min(lo[i], v.co[i])
                hi[i] = max(hi[i], v.co[i])
    return lo, hi


def normalize(m):
    lo, hi = bbox_all(m)
    ext = max(hi - lo)
    s = m.size / ext
    cx = (lo.x + hi.x) / 2
    T = Matrix.Translation((-cx * s, 0, -1.5 - m.seat * s)) @ Matrix.Scale(s, 4)
    for bm in m.all_bms():
        for v in bm.verts:
            v.co = T @ v.co
    return s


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
    """Micro detail on top of the vertex colours, at texel resolution."""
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
    sc.render.bake.margin = 8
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
    bsdf.inputs["Roughness"].default_value = 0.55
    ob.data.materials.clear()
    ob.data.materials.append(final)
    return img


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


def setup_scene(res):
    sc = bpy.context.scene
    for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            sc.render.engine = eng
            break
        except Exception:
            continue
    sc.render.resolution_x = res
    sc.render.resolution_y = res
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w")
    sc.world = w
    try:
        w.use_nodes = True
    except Exception:
        pass
    bg = w.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.42, 0.52, 0.68, 1)
    bg.inputs["Strength"].default_value = 0.9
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
    sc.collection.objects.link(cam)
    sc.camera = cam
    return cam


def render_views(cam, m, base):
    lo, hi = bbox_all_objects()
    c = (lo + hi) / 2
    ext = max(hi - lo)
    for tag, d in (("front", Vector((0.32, -1.0, 0.3))), ("back", Vector((-0.75, 1.0, 0.45)))):
        d = d.normalized()
        cam.location = c + d * ext * 2.55
        cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
        bpy.context.scene.render.filepath = f"{base}_{tag}.png"
        bpy.ops.render.render(write_still=True)


def bbox_all_objects():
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


def mean_check(ob, img):
    """Compare mean vertex colour with mean baked texel (sRGB) as a linear/sRGB trap check."""
    import numpy as np

    px = np.array(img.pixels[:]).reshape(-1, 4)[:, :3]
    mask = px.sum(axis=1) > 0.003
    tex_mean = px[mask].mean(axis=0)
    attr = ob.data.color_attributes.get(K.LAYER)
    vals = np.array([d.color[:3] for d in attr.data]) if attr else None
    if vals is None:
        return None
    srgb = np.where(vals > 0.0031308, 1.055 * np.power(np.clip(vals, 0, None), 1 / 2.4) - 0.055, vals * 12.92)
    return [round(float(x), 3) for x in tex_mean], [round(float(x), 3) for x in srgb.mean(axis=0)]


def build_one(mid, fn, opt):
    reset()
    t0 = time.time()
    m = fn()
    normalize(m)
    report = {"id": mid, "parts": []}
    objs = []
    for name, kind, hexc, alpha, bm in m.parts():
        if len(bm.verts) == 0:
            continue
        ob = to_object(name, bm)
        ob["kind"] = kind
        objs.append((ob, kind, hexc, alpha))
    for bm in m.all_bms():
        bm.free()

    outdir = opt["out"]
    for ob, kind, hexc, alpha in objs:
        if kind == "tex":
            n0 = tris(ob)
            n1 = decimate(ob, BODY_TRI_BUDGET)
            img = bake_body(ob, opt["tex"], os.path.join(outdir, f"{mid}_color.png"), getattr(m, "detail", None))
            report["body_tris_raw"] = n0
            report["mean_check_tex_vs_vcol"] = mean_check(ob, img)
            report["parts"].append({"name": ob.name, "tris": n1})
        else:
            flat_mat(ob, kind, hexc, alpha)
            report["parts"].append({"name": ob.name, "tris": tris(ob)})
    report["total_tris"] = sum(p["tris"] for p in report["parts"])
    lo, hi = bbox_all_objects()
    report["size_studs"] = [round(x, 2) for x in (hi - lo)]

    if opt["render"]:
        cam = setup_scene(opt["res"])
        render_views(cam, m, os.path.join(outdir, mid))

    # export: drop the working colour layer, scale studs -> metres
    for ob, kind, _, _ in objs:
        a = ob.data.color_attributes.get(K.LAYER)
        if a:
            ob.data.color_attributes.remove(a)
        ob.data.transform(Matrix.Scale(STUD_M, 4))
    for o in list(bpy.context.scene.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    # PivotMarker at the design origin (seat 1.5 studs below it), FrontMarker
    # 1 stud toward the face, UpMarker 1 stud up. install_molds.luau reads them
    # to set the pivot and facing, then deletes them.
    for name, pos in (("PivotMarker", (0, 0, 0)), ("FrontMarker", (0, -1, 0)), ("UpMarker", (0, 0, 1))):
        bmk = K.new_bm()
        K.add_box(bmk, Matrix.Translation(pos) @ Matrix.Scale(0.1, 4))
        ob = to_object(name, bmk)
        bmk.free()
        a = ob.data.color_attributes.get(K.LAYER)
        if a:
            ob.data.color_attributes.remove(a)
        ob.data.transform(Matrix.Scale(STUD_M, 4))
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(outdir, f"{mid}.glb"),
        export_format="GLB",
        use_selection=False,
        export_apply=True,
        export_yup=True,
    )
    report["seconds"] = round(time.time() - t0, 1)
    print("REPORT", json.dumps(report))
    return report


def main():
    opt = args()
    os.makedirs(opt["out"], exist_ok=True)
    reports = []
    for mid, fn in designs.MOLDS:
        if opt["only"] and mid not in opt["only"]:
            continue
        reports.append(build_one(mid, fn, opt))
    with open(os.path.join(opt["out"], "_build_report.json"), "w") as f:
        json.dump(reports, f, indent=1)


main()
