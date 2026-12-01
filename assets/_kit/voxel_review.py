"""Open the rebuilt models together at player height and package them for Studio."""
import argparse
import csv
import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).parent))
from voxel_stud import Geometry, LIBRARIES, build, configure_view, kit, marker, paint, palette_material

SPACING = {"hub": 380, "zone_arena": 260, "zone_portal": 20}
BATCH_SIZE = {"spore": 12, "unit": 12, "zone_arena": 3, "hub": 3}


def read_assets():
    with (ROOT / "design" / "asset_manifest.csv").open(encoding="utf-8-sig", newline="") as file:
        return list(csv.DictReader(file))


def link_models(out, category, ids, folder=None):
    path = out / (folder or category) / (category + ".blend")
    with bpy.data.libraries.load(str(path), link=True, relative=True) as (source, dest):
        missing = set(ids) - set(source.collections)
        if missing:
            raise ValueError(f"Missing from {path}: {sorted(missing)}")
        dest.collections = list(ids)
    return dict(zip(ids, dest.collections, strict=True))


def place(collection, x, y, z=0, yaw=0, locate_on_floor=True, scale=1):
    scene = bpy.context.scene
    item = bpy.data.objects.new(collection.name, None)
    item.instance_type = "COLLECTION"
    item.instance_collection = collection
    if locate_on_floor:
        extent = [p[2] for obj in collection.objects for p in obj.bound_box]
        z -= min(extent) * scale
    item.location = (-x, y, z)
    item.rotation_euler.z = yaw
    item.scale = (scale,) * 3
    scene.collection.objects.link(item)
    return item


def preview_surface(name, x, y, w, depth, height, color, results):
    """Represent WorldService walkways and pads in the Blender review scene."""
    x = -x
    geom = Geometry()
    lower = [(x - w / 2, y - depth / 2, height - 0.1), (x + w / 2, y - depth / 2, height - 0.1),
             (x + w / 2, y + depth / 2, height - 0.1), (x - w / 2, y + depth / 2, height - 0.1)]
    upper = [(a, b, height) for a, b, _ in lower]
    rgb = kit.lin(kit.hx(color))
    geom.face(upper, paint(rgb))
    for i in range(4):
        j = (i + 1) % 4
        geom.face((lower[i], lower[j], upper[j], upper[i]), paint(rgb, 0.82))
    pitch = 1.85
    columns, rows = max(1, round(w / pitch)), max(1, round(depth / pitch))
    for col in range(columns):
        for row in range(rows):
            p = (x + ((col + 0.5) / columns - 0.5) * w, y + ((row + 0.5) / rows - 0.5) * depth, height)
            geom.stud(p, 2, 0, 1, 1, 0.73, 0.07, paint(rgb, 1.07))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(geom.vertices, [], geom.faces)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    palette_material(obj, geom.colors, results / (name + ".png"))
    return obj


def add_camera(label, point, target, lens):
    camera = bpy.data.objects.new(label, bpy.data.cameras.new(label))
    camera.location = point
    camera.rotation_euler = (Vector(target) - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = lens
    camera.data.clip_end = 1500
    bpy.context.scene.collection.objects.link(camera)
    return camera


def hub_scene(out, rows, compact=False):
    build.reset()
    scene = bpy.context.scene
    scene.name = "Mold Evolution | Hub"
    models = {}
    for category in ("hub", "mold", "training_object", "egg", "zone_portal"):
        ids = [row["id"] for row in rows if row["type"] == category]
        if category == "zone_portal":
            ids = ids[:1]
        models.update(link_models(out, category, ids))
    gate = next(row["id"] for row in rows if row["type"] == "zone_portal")
    molds = [row["id"] for row in rows if row["type"] == "mold"]
    eggs = [row["id"] for row in rows if row["type"] == "egg"]
    training = [row["id"] for row in rows if row["type"] == "training_object"]
    if compact:
        floor = link_models(out, "hub", ["hub_ground"], folder="compact-hub")["hub_ground"]
        place(floor, 0, 0, -0.5, locate_on_floor=False)
        place(models["hub_mold_shop"], 0, 64.8, 5, yaw=math.pi, scale=0.31)
        place(models["hub_egg_area"], 40, 0, yaw=math.pi / 2, scale=0.82)
        place(models["hub_fuse_station"], 26, -34, yaw=math.pi)
        place(models["hub_rebirth_station"], -26, -36, yaw=math.pi)
        place(models["hub_vip_area"], 47, -40, yaw=math.pi)
        place(models[gate], 0, -46, yaw=math.pi, scale=1.35)
        for i in range(4):
            y, z = 32.35 + 8.7 * i, (i + 1) * 1.6
            color = ("9DB26D", "81BDB2", "C992AB", "CAA258")[i]
            preview_surface(f"Mold tier {i + 1}", 0, y, 48, 8.7, z, color, out)
        for i, aid in enumerate(molds):
            x, y, z = 19 - 9.5 * (i % 5), 32.35 + 8.7 * (i // 5), (i // 5 + 1) * 1.6
            preview_surface(f"Pedestal {i + 1:02d}", x, y, 7.4, 6.2, z + 0.4, "AD926D", out)
            place(models[aid], x, y, z + 0.4, scale=1.55)
        for i, aid in enumerate(eggs):
            place(models[aid], 40, (i - 1) * 10, 0.75, yaw=math.pi / 2, scale=0.84)
        for i, aid in enumerate(training):
            row = 1 if i < 5 else -1
            x, y = (-58, 0) if i == 10 else (-18 - i % 5 * 9, row * 9)
            preview_surface(f"Training pad {i + 1:02d}", x, y, 6.8, 6.8, 0.30, "87B75A" if i == 0 else "688B62", out)
            tx, ty = (x - 6.5, y) if i == 10 else (x, y + row * 6.5)
            place(models[aid], tx, ty, yaw=0 if i < 5 else math.pi if i < 10 else -math.pi / 2)
    else:
        place(models["hub_ground"], 0, 0, -0.5, locate_on_floor=False)
        place(models["hub_mold_shop"], 0, 91, yaw=math.pi)
        place(models["hub_egg_area"], 55, 21)
        place(models["hub_fuse_station"], 28, -39)
        place(models["hub_rebirth_station"], 54, -39)
        place(models["hub_vip_area"], 80, -63)
        place(models[gate], 0, -68)
        for i, aid in enumerate(molds):
            place(models[aid], -95 + 10 * i, 72)
        for i, aid in enumerate(eggs):
            place(models[aid], 36 + 19 * i, 24)
        for i, aid in enumerate(training):
            x, y = ((80, -40) if i == 10 else (-25 - i % 5 * 15, 23 if i < 5 else 2))
            place(models[aid], x, y, 0.22)
            preview_surface(f"Training pad {i + 1:02d}", x, y, 9, 9, 0.30, "87B75A" if i == 0 else "688B62", out)
        preview_surface("Mold display deck", 0, 69, 205, 24, 0.16, "C88447", out)
        preview_surface("Training deck", -55, 12, 74, 36, 0.16, "638853", out)
        preview_surface("Hatch deck", 55, 23, 71, 30, 0.16, "AE8152", out)

    default_cam = build.setup_scene(1200, (0.14, 0.44, 0.74))
    bpy.data.objects.remove(default_cam, do_unlink=True)
    scene.render.resolution_y = 740
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 4
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "Khronos PBR Neutral"
    scene.objects["sun"].rotation_euler = (0.62, -0.40, -0.16)
    scene.objects["sun"].data.energy = 1.7
    scene.objects["rim"].rotation_euler = (-0.94, 0.31, 0.14)
    scene.objects["rim"].data.energy = 1.25
    scene.objects["rim"].data.use_shadow = False
    bg = scene.world.node_tree.nodes["Background"]
    bg.inputs["Strength"].default_value = 0.55
    spawn = add_camera("Spawn toward Bread Box", (0, 19, 8) if compact else (0, 34, 9), (0, -60, 5), 27)
    shop = add_camera("Mold Shop from spawn", (0, 1, 13) if compact else (0, 41, 12), (0, 54 if compact else 88, 8), 22 if compact else 18)
    hatch = add_camera("Hatch garden", (-9, 13, 11) if compact else (-27, 40, 11), (-40, 0, 4) if compact else (-58, 22, 6), 25)
    overview = add_camera("Hub overview", (83, 111, 106) if compact else (119, 162, 145), (0, 4, 0), 25)
    configure_view()
    bpy.context.preferences.filepaths.save_version = 0
    scene.camera = spawn
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.region_3d.view_perspective = "CAMERA"
                space.region_3d.view_camera_zoom = 0
    suffix = " (Compact Hub)" if compact else ""
    bpy.ops.wm.save_as_mainfile(filepath=str(out / f"Mold Evolution - Voxel Stud Review{suffix}.blend"))
    for label, camera in (("spawn", spawn), ("shop", shop), ("hatch", hatch), ("hub-overview", overview)):
        scene.camera = camera
        bpy.context.view_layer.update()
        scene.render.filepath = str(out / f"{'compact-' if compact else ''}{label}.png")
        bpy.ops.render.render(write_still=True)


def pack(out, rows):
    imports = out / "Studio Import"
    imports.mkdir(exist_ok=True)
    names = {}
    for category in LIBRARIES:
        ids = [row["id"] for row in rows if row["type"] == category or
               (category == "spore" and row["type"] == "spore_variant")]
        report = json.loads((out / category / "build-report.json").read_text())
        if set(ids) != set(report):
            raise ValueError(f"{category}: mismatch with asset manifest {set(ids) ^ set(report)}")
        limit = BATCH_SIZE.get(category, 12)
        for batch, start in enumerate(range(0, len(ids), limit), 1):
            build.reset()
            current = ids[start:start + limit]
            collections = link_models(out, category, current)
            spacing = SPACING.get(category, 14)
            scene = bpy.context.scene
            for i, aid in enumerate(current):
                root = bpy.data.objects.new(aid, None)
                scene.collection.objects.link(root)
                root.location = (i % 4 * spacing, i // 4 * spacing, 0)
                for ob in collections[aid].objects:
                    copy = ob.copy()
                    copy.data = ob.data.copy()
                    copy.name = ob.name
                    copy.data.name = copy.name
                    copy.parent = root
                    scene.collection.objects.link(copy)
                for suffix, point in (("PivotMarker", (0, 0, 0)), ("FrontMarker", (0, -1, 0)), ("UpMarker", (0, 0, 1))):
                    obj = marker(f"{aid}__{suffix}", point)
                    obj.parent = root
            filename = f"{category}-{batch:02}.glb"
            bpy.ops.export_scene.gltf(filepath=str(imports / filename), export_format="GLB")
            names[filename] = current
    (imports / "index.json").write_text(json.dumps(names, indent=2), encoding="utf-8")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--pack", action="store_true")
    parser.add_argument("--compact-hub", action="store_true")
    opt = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    out = opt.out.resolve()
    if opt.pack:
        pack(out, read_assets())
    else:
        hub_scene(out, read_assets(), compact=opt.compact_hub)


if __name__ == "__main__":
    main()
