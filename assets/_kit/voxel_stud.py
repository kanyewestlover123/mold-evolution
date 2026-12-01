"""Rebuild the original Mold Evolution designs as Blender voxel meshes.

Run inside Blender. Exports are staged in a separate folder for art review.
"""
import argparse
import importlib
import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(Path(__file__).parent))
import assetbuild as build
import moldkit as kit

LIBRARIES = {
    "mold": "molds_all", "spore": "spores", "unit": "units", "egg": "eggs",
    "training_object": "training", "zone_portal": "portals",
    "zone_arena": "arenas", "hub": "hub",
}
LIMIT = 19000
AXES = ((0, 1, 2), (1, 2, 0), (2, 0, 1))


def srgb(value):
    return min(1, max(0, 12.92 * value if value <= 0.0031308 else 1.055 * value ** (1 / 2.4) - 0.055))


def paint(color, factor=1):
    return tuple(round(srgb(channel * factor) * 23) for channel in color[:3])


def components(bm):
    remaining = set(bm.faces)
    for first in bm.faces:
        if first not in remaining:
            continue
        stack = [first]
        remaining.remove(first)
        group = []
        while stack:
            face = stack.pop()
            group.append(face)
            for edge in face.edges:
                for neighbor in edge.link_faces:
                    if neighbor in remaining:
                        remaining.remove(neighbor)
                        stack.append(neighbor)
        yield group


def source(faces, layer):
    vertices = list(dict.fromkeys(v for face in faces for v in face.verts))
    indices = {vert: i for i, vert in enumerate(vertices)}
    points = [v.co.copy() for v in vertices]
    polygons = [tuple(indices[v] for v in face.verts) for face in faces]
    colors = [Vector(v[layer][:3]) for v in vertices]
    return points, polygons, colors


def sampled_color(point, polygon, points, colors):
    ids = polygon[:3]
    a, b, c = (points[i] for i in ids)
    if (b - a).cross(c - a).length_squared < 1e-16:
        return colors[ids[0]]
    return barycentric_transform(point, a, b, c, *(colors[i] for i in ids))


def surface_cells(tree, lo, hi, pitch, closed):
    votes = {}
    boundary = set()
    epsilon = pitch * 0.0001
    for axis, u, v in AXES:
        step = Vector((0, 0, 0))
        step[axis] = 1
        ray = Vector((0, 0, 0))
        for i in range(lo[u], hi[u] + 1):
            for j in range(lo[v], hi[v] + 1):
                ray[u], ray[v] = (i + 0.5) * pitch, (j + 0.5) * pitch
                ray[axis] = (lo[axis] - 1) * pitch
                hits = []
                end = (hi[axis] + 2) * pitch
                while ray[axis] < end:
                    point, normal, _, _ = tree.ray_cast(ray, step, end - ray[axis])
                    if point is None:
                        break
                    ray[axis] = point[axis] + epsilon
                    hits.append(point[axis])
                    inside = point[axis] - math.copysign(epsilon * 2, normal[axis]) if closed else point[axis]
                    cell = [0, 0, 0]
                    cell[axis], cell[u], cell[v] = math.floor(inside / pitch), i, j
                    boundary.add(tuple(cell))
                if closed and len(hits) % 2 == 0:
                    for start, stop in zip(hits[::2], hits[1::2]):
                        for k in range(math.ceil(start / pitch - 0.5), math.ceil(stop / pitch - 0.5)):
                            cell = [0, 0, 0]
                            cell[axis], cell[u], cell[v] = k, i, j
                            key = tuple(cell)
                            votes[key] = votes.get(key, 0) + 1
    return boundary | {cell for cell, count in votes.items() if count >= 2}


class Geometry:
    def __init__(self):
        self.vertices = []
        self.faces = []
        self.colors = []
        self.indices = {}
        self.face_keys = set()

    def face(self, vertices, color):
        indices = []
        for point in vertices:
            key = tuple(round(float(c), 6) for c in point)
            if key not in self.indices:
                self.indices[key] = len(self.vertices)
                self.vertices.append(key)
            indices.append(self.indices[key])
        indices = list(dict.fromkeys(indices))
        face_key = tuple(sorted(indices))
        if len(indices) >= 3 and face_key not in self.face_keys:
            self.face_keys.add(face_key)
            self.faces.append(indices)
            self.colors.append(color)

    def stud(self, point, axis, u, v, sign, width, height, color):
        lower = []
        for du, dv in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            corner = list(point)
            corner[u] += du * width / 2
            corner[v] += dv * width / 2
            lower.append(corner)
        if sign < 0:
            lower.reverse()
        upper = [corner.copy() for corner in lower]
        for corner in upper:
            corner[axis] += sign * height
        self.face(upper, color)
        for i in range(4):
            j = (i + 1) % 4
            self.face((lower[i], lower[j], upper[j], upper[i]), color)

    def planar(self, points, polygons, colors, studs):
        for poly in polygons:
            avg = sum((colors[i] for i in poly), Vector((0, 0, 0))) / len(poly)
            self.face([points[i] for i in poly], paint(avg))
        if studs is None:
            return
        pitch, half = studs
        tree = BVHTree.FromPolygons(points, polygons)
        top = max(p.z for p in points)
        count = int(2 * half / pitch)
        for i in range(count):
            for j in range(count):
                x, y = (i + 0.5) * pitch - half, (j + 0.5) * pitch - half
                point, normal, index, _ = tree.ray_cast(Vector((x, y, top + 1)), Vector((0, 0, -1)), 2)
                path_top = half > 60 and point is not None and 0.645 < point.z < 0.735
                if point is None or (abs(point.z - 0.5) > 0.009 and not path_top) or normal.z < 0.8:
                    continue
                color = sampled_color(point, polygons[index], points, colors)
                self.stud(point, 2, 0, 1, 1, pitch * 0.45, 0.055, paint(color, 1.09))

    def voxel(self, points, polygons, colors, pitch, closed, studs):
        tree = BVHTree.FromPolygons(points, polygons)
        lower = [min(p[a] for p in points) for a in range(3)]
        upper = [max(p[a] for p in points) for a in range(3)]
        lo = [math.floor(value / pitch) for value in lower]
        hi = [math.ceil(value / pitch) - 1 for value in upper]
        cells = surface_cells(tree, lo, hi, pitch, closed)
        cells = {cell for cell in cells if all(lo[a] <= cell[a] <= hi[a] for a in range(3))}
        width = [high - low + 1 for low, high in zip(lo, hi)]
        sparse = min(width) >= 3 and len(cells) < 0.12 * math.prod(width)
        if not cells or sparse:
            self.planar(points, polygons, colors, None)
            return

        def clamped(value, axis):
            return max(lower[axis], min(upper[axis], value))

        for axis, u, v in AXES:
            for sign in (-1, 1):
                exposed = set()
                for cell in cells:
                    neighbor = list(cell)
                    neighbor[axis] += sign
                    if tuple(neighbor) not in cells:
                        exposed.add(cell)
                planes = {}
                for cell in exposed:
                    center = [(c + 0.5) * pitch for c in cell]
                    center[axis] += sign * pitch / 2
                    center = [clamped(value, a) for a, value in enumerate(center)]
                    nearest, _, index, _ = tree.find_nearest(Vector(center))
                    color = sampled_color(nearest, polygons[index], points, colors)
                    plane = cell[axis] + (sign > 0)
                    planes.setdefault(plane, {})[(cell[u], cell[v])] = paint(color)
                    if not studs or cell[u] % 4 or cell[v] % 4 or (axis == 2 and sign < 0):
                        continue
                    neighborhood = [
                        tuple(cell[k] + (du if k == u else dv if k == v else 0) for k in range(3))
                        for du in (-1, 0, 1) for dv in (-1, 0, 1)
                    ]
                    if all(neighbor in exposed for neighbor in neighborhood):
                        self.stud(center, axis, u, v, sign, pitch * 1.35, pitch * 0.19, paint(color, 1.12))
                for plane, grid in sorted(planes.items()):
                    for i, j in sorted(grid):
                        color = grid.pop((i, j), None)
                        if color is None:
                            continue
                        width = 1
                        while grid.get((i + width, j)) == color:
                            width += 1
                        height = 1
                        while all(grid.get((x, j + height)) == color for x in range(i, i + width)):
                            height += 1
                        for x in range(i, i + width):
                            for y in range(j, j + height):
                                if (x, y) != (i, j):
                                    del grid[x, y]
                        corners = []
                        for x, y in ((i, j), (i + width, j), (i + width, j + height), (i, j + height)):
                            corner = [0.0, 0.0, 0.0]
                            corner[axis] = clamped(plane * pitch, axis)
                            corner[u], corner[v] = clamped(x * pitch, u), clamped(y * pitch, v)
                            corners.append(corner)
                        self.face(corners if sign > 0 else corners[::-1], color)


def palette_material(obj, colors, path):
    palette = sorted(set(colors))
    tiles = math.ceil(math.sqrt(len(palette)))
    width = tiles * 4
    pixels = [0.0] * (width * width * 4)
    uv_by_color = {}
    for i, color in enumerate(palette):
        x, y = (i % tiles) * 4, (i // tiles) * 4
        uv_by_color[color] = ((x + 2) / width, (y + 2) / width)
        rgba = [channel / 23 for channel in color] + [1]
        for row in range(y, y + 4):
            start = (row * width + x) * 4
            pixels[start:start + 16] = rgba * 4
    image = bpy.data.images.new(path.stem, width, width, alpha=False)
    image.pixels.foreach_set(pixels)
    image.filepath_raw = str(path)
    image.file_format = "PNG"
    image.save()
    image.pack()
    uv = obj.data.uv_layers.new()
    for poly, color in zip(obj.data.polygons, colors, strict=True):
        for loop in poly.loop_indices:
            uv.data[loop].uv = uv_by_color[color]
    material = build.new_mat(obj.name)
    nodes = material.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = image
    tex.interpolation = "Closest"
    material.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = 0.53
    obj.data.materials.append(material)


def normalize_mold(model):
    lo, hi = build.bbox_bms([bm for bm in model.all_bms() if bm.verts])
    scale = model.size / max(hi - lo)
    transform = Matrix.Translation((-(lo.x + hi.x) / 2 * scale, 0, -1.5 - model.seat * scale))
    transform @= Matrix.Scale(scale, 4)
    for bm in model.all_bms():
        bm.transform(transform)


def mesh_parts(model, category, out):
    for name, kind, hexc, alpha, bm in model.parts():
        if not bm.faces:
            continue
        bm.normal_update()
        layer = kit.col_layer(bm)
        world = category == "zone_arena" or model.id == "hub_ground"
        pitch = 1.70 if world else 0.50 if category == "hub" else 0.15
        if category == "zone_portal":
            pitch = 0.24
        if model.id == "hub_mold_shop":
            pitch = 0.68
        geom = Geometry()
        if world and name == "Body":
            points, polygons, colors = source(list(bm.faces), layer)
            floor_pitch = 1.8 if model.id == "hub_ground" and model.half < 100 else 2.5
            geom.planar(points, polygons, colors, (floor_pitch, model.half))
        else:
            for group in components(bm):
                points, polygons, colors = source(group, layer)
                ext = [max(p[a] for p in points) - min(p[a] for p in points) for a in range(3)]
                closed = all(edge.is_manifold for face in group for edge in face.edges)
                # Small face features, lettering, floor graphics and slim glass need their original thickness.
                if min(ext) < pitch * 0.63 or max(ext) < pitch * 2 or (world and max(ext) > 95):
                    geom.planar(points, polygons, colors, None)
                else:
                    detail_pitch = min(pitch, max(ext) / 8) if not world and max(ext) < pitch * 7 else pitch
                    geom.voxel(points, polygons, colors, detail_pitch, closed, kind == "tex")
        start = 0
        for idx in range(1, 100):
            if start >= len(geom.faces):
                break
            end = start
            triangles = 0
            while end < len(geom.faces) and triangles + len(geom.faces[end]) - 2 <= LIMIT:
                triangles += len(geom.faces[end]) - 2
                end += 1
            part = name if idx == 1 else f"{name}_{idx}"
            used = sorted({v for face in geom.faces[start:end] for v in face})
            remap = {old: new for new, old in enumerate(used)}
            mesh = bpy.data.meshes.new(part)
            mesh.from_pydata([geom.vertices[v] for v in used], [], [[remap[v] for v in face] for face in geom.faces[start:end]])
            mesh.update()
            obj = bpy.data.objects.new(part, mesh)
            bpy.context.scene.collection.objects.link(obj)
            if kind == "tex":
                palette_material(obj, geom.colors[start:end], out / f"{model.id}_{part}.png")
            else:
                build.flat_mat(obj, kind, hexc, alpha)
                if kind == "glow":
                    shader = obj.data.materials[0].node_tree.nodes["Principled BSDF"]
                    shader.inputs["Emission Strength"].default_value = 0.30
            yield obj
            start = end
    for bm in model.all_bms():
        bm.free()


def marker(name, position):
    bm = kit.new_bm()
    kit.add_box(bm, Matrix.Translation(position) @ Matrix.Scale(0.1, 4))
    obj = build.to_object(name, bm)
    bm.free()
    return obj


def configure_view():
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.shading.type = "MATERIAL"
                space.overlay.show_overlays = False
                space.clip_end = 3000
                view = space.region_3d
                view.view_rotation = Vector((-0.75, 1.8, -0.95)).to_track_quat("-Z", "Y")
                view.view_distance = 8


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--category", choices=LIBRARIES, required=True)
    parser.add_argument("--only", nargs="+")
    parser.add_argument("--preview", action="store_true")
    parser.add_argument("--compact-hub", action="store_true")
    opt = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    out = opt.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    for library in LIBRARIES:
        sys.path.append(str(ROOT / library / "_build"))
    module = importlib.import_module(LIBRARIES[opt.category])
    assets = module.MOLDS if opt.category == "mold" else module.ASSETS
    if opt.category == "zone_arena":
        assets = [(aid, fn) for aid, fn in assets if aid != "hub_ground"]
    if opt.category == "hub":
        hub_ground = importlib.import_module("hub_ground").hub_ground
        assets = [("hub_ground", lambda: hub_ground(stud=True, compact=opt.compact_hub))] + assets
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
        model = fn()
        model.id = aid
        if opt.category == "mold":
            normalize_mold(model)
        else:
            build.normalize(model)
        objects = list(mesh_parts(model, opt.category, out))
        if aid == "hub_ground":
            # Signals that the main walk, crossings and spawn court are baked
            # into the new floor. Earlier installed hubs still use Luau visuals.
            walkways = marker("BakedWalkwaysMarker", (0, 0, -4))
            objects.append(walkways)
        if not any(obj.name == "Body" for obj in objects):
            raise ValueError(f"{aid} has no Body")
        report[aid] = {obj.name: build.tris(obj) for obj in objects}
        anchors = [marker(name, p) for name, p in (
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
            scene.render.threads = 4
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
        if opt.category == "hub":
            spacing = 380
        elif opt.category == "zone_arena":
            spacing = 270
        else:
            spacing = 12
        preview.location = (index % 5 * spacing, index // 5 * spacing, 0)
        gallery.collection.objects.link(preview)
        print(f"BUILT {aid} {sum(report[aid].values())} triangles", flush=True)
    if not report:
        raise ValueError("no assets")
    bpy.context.window.scene = bpy.data.scenes[assets[0][0]]
    configure_view()
    if opt.category in ("hub", "zone_arena", "zone_portal"):
        for screen in bpy.data.screens:
            for area in screen.areas:
                if area.type == "VIEW_3D":
                    area.spaces.active.region_3d.view_distance = 250 if opt.category in ("hub", "zone_arena") else 20
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(out / f"{opt.category}.blend"))
    (out / "build-report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
