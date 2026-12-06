"""Voxel stud pass for World 2 build modules, without editing voxel_stud.py.

    blender -b -t 2 --python-exit-code 1 --python assets/_kit/voxel_stud_w2.py -- \
        --category <cat> --library <w2 module> --out assets/voxel-stud/<cat>-w2 [--only id ...] [--preview]

`--category` picks voxel_stud's per-category rules (pitch, spacing, normalising) exactly as
World 1 uses them; `--library` names the World 2 design module that supplies ASSETS. Unlike
voxel_stud.main, this never prepends World 1's hub_ground. A World 2 hub floor (an ID ending in
"_ground") is built under --category zone_arena, gets its voxel stud surface (stud=True) and the
BakedWalkwaysMarker, the same as World 1's hub_ground.
"""
import argparse
import importlib
import inspect
import json
import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).parent))
import voxel_stud as V  # noqa: E402

build = V.build


class _CoarseShopId(str):
    """A World 2 mold shop ID that voxel_stud's pitch rule reads as hub_mold_shop.

    voxel_stud.mesh_parts gives the coarser 0.68 grid only to the ID "hub_mold_shop". The World 2
    shop has the same 206-stud frame and would come out twice as heavy on the hub's 0.5 grid. This
    string still prints as its own ID, so texture names stay hub2_mold_shop_*.
    """

    def __eq__(self, other):
        return other == "hub_mold_shop" or str.__eq__(self, other)

    __hash__ = str.__hash__


COARSE_SHOPS = {"hub2_mold_shop"}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--category", choices=V.LIBRARIES, required=True)
    parser.add_argument("--library", required=True)
    parser.add_argument("--only", nargs="+")
    parser.add_argument("--preview", action="store_true")
    opt = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    out = opt.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    for library in V.LIBRARIES:
        sys.path.append(str(V.ROOT / library / "_build"))
    module = importlib.import_module(opt.library)
    assets = list(module.MOLDS if opt.category == "mold" else module.ASSETS)
    if opt.only:
        assets = [(aid, fn) for aid, fn in assets if aid in opt.only]
        if set(opt.only) != {aid for aid, _ in assets}:
            parser.error("unknown asset ID")
    build.reset()
    gallery = bpy.context.scene
    gallery.name = "Asset gallery"
    report = {}
    for index, (aid, fn) in enumerate(assets):
        scene = bpy.data.scenes.new(aid)
        bpy.context.window.scene = scene
        ground = aid.endswith("_ground")
        model = fn(stud=True) if ground and "stud" in inspect.signature(fn).parameters else fn()
        model.id = _CoarseShopId(aid) if aid in COARSE_SHOPS else aid
        if opt.category == "mold":
            V.normalize_mold(model)
        else:
            build.normalize(model)
        objects = list(V.mesh_parts(model, opt.category, out))
        if ground:
            objects.append(V.marker("BakedWalkwaysMarker", (0, 0, -4)))
        if not any(obj.name == "Body" for obj in objects):
            raise ValueError(f"{aid} has no Body")
        report[aid] = {obj.name: build.tris(obj) for obj in objects}
        anchors = [V.marker(name, p) for name, p in (
            ("PivotMarker", (0, 0, 0)), ("FrontMarker", (0, -1, 0)), ("UpMarker", (0, 0, 1)),
        )]
        bpy.ops.export_scene.gltf(filepath=str(out / f"{aid}.glb"), export_format="GLB", use_active_scene=True)
        for obj in anchors:
            bpy.data.objects.remove(obj, do_unlink=True)
        if opt.preview:
            cam = build.setup_scene(560, (0.20, 0.32, 0.49))
            scene.view_settings.view_transform = "AgX"
            scene.view_settings.look = "AgX - Medium High Contrast"
            next(o for o in scene.objects if o.name.startswith("sun")).data.energy = 2.2
            next(o for o in scene.objects if o.name.startswith("rim")).data.energy = 0.65
            scene.render.threads_mode = "FIXED"
            scene.render.threads = 2
            build.render_views(cam, str(out / aid), getattr(model, "cam_dist", 2.15), getattr(model, "views", None))
        collection = bpy.data.collections.new(aid)
        scene.collection.children.link(collection)
        for obj in objects:
            scene.collection.objects.unlink(obj)
            collection.objects.link(obj)
            obj.name = f"{aid}__{obj.name}"
            obj.data.name = obj.name
        preview = bpy.data.objects.new(aid, None)
        preview.instance_type = "COLLECTION"
        preview.instance_collection = collection
        spacing = 380 if opt.category == "hub" else 270 if opt.category == "zone_arena" else 12
        preview.location = (index % 5 * spacing, index // 5 * spacing, 0)
        gallery.collection.objects.link(preview)
        print(f"BUILT {aid} {sum(report[aid].values())} triangles", flush=True)
    if not report:
        raise ValueError("no assets")
    bpy.context.window.scene = bpy.data.scenes[assets[0][0]]
    V.configure_view()
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(out / f"{opt.category}_{opt.library}.blend"))
    (out / f"build-report-{opt.library}.json").write_text(json.dumps(report, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
