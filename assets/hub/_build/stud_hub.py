"""Build hub props in Blender and export their solid blocks for native Roblox studs."""
import json
import sys
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[3]
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

ink, bark, clay = "333A35", "554B3D", "88694E"
grass, moss, leaf = "627447", "586A40", "879857"
cream, gold, green = "B59F73", "C5984F", "9BBB62"
teal, blue, cream_light = "598A81", "72939C", "E0D6AE"
materials = {}
models = {}


def model(name, build):
    collection = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(collection)
    models[name] = collection

    def box(label, center, size, color, studs=False):
        x, y, z = center
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, -z, y))
        part = bpy.context.object
        part.name = f"{name}__{label}"
        part.dimensions = (size[0], size[2], size[1])
        if color not in materials:
            material = bpy.data.materials.new(color)
            material.diffuse_color = tuple(int(color[i:i+2], 16) / 255 for i in (0, 2, 4)) + (1,)
            materials[color] = material
        part.data.materials.append(materials[color])
        part["label"] = label
        part["studs"] = studs
        for parent in list(part.users_collection):
            parent.objects.unlink(part)
        collection.objects.link(part)

    build(box)


def ground(box):
    box("Foundation", (0, -1.55, 0), (144, 2, 144), bark)
    for row in range(17):
        for col in range(17):
            box(f"Tile_{row}_{col}", ((col - 8) * 8, -0.2, (row - 8) * 8),
                (8, 0.75, 8), grass if (row + col) % 2 else moss, True)
    for side in (-1, 1):
        box("Fence", (side * 67, 0.7, 9), (3, 2.5, 114), clay, True)
        for iz in range(6):
            z = -43 + iz * 19
            box("Cap", (side * 67, 2.15, z), (4, 0.9, 4), cream, True)
        for x, z in ((57, 24), (58, -29), (40, 53)):
            x *= side
            box("Trunk", (x, 2.6, z), (2.4, 6, 2.4), bark)
            box("Canopy", (x, 6, z), (8, 4, 7), moss, True)
            box("CanopyTip", (x + side * 1.2, 8.5, z - 0.8), (5, 2, 4), leaf, True)
    # A stepped soil backdrop closes the view into the arena across the void.
    for off in (-1, 1):
        box("Bank", (off * 37, 3.5, -53), (60, 9, 10), clay)
        box("Sod", (off * 37, 8.6, -53), (60, 1.2, 11), moss, True)
        box("BankStep", (off * 40, 9.9, -56), (46, 4, 8), bark)
        box("SodStep", (off * 40, 12.3, -56), (46, 0.8, 9), grass, True)
        box("BankCap", (off * 49, 13.5, -58), (28, 3.8, 7), clay)
        box("SodCap", (off * 49, 15.6, -58), (28, 0.8, 8), leaf, True)
        for x in (18, 27, 43, 57):
            box("Cut", (off * x, 4.6, -47.95), (1, 4.5, 0.16), bark)
    box("GateBack", (0, 7.5, -56), (25, 15, 5), bark)
    box("GateBackSod", (0, 15.3, -56), (26, 0.6, 5.5), moss, True)


def shop(box):
    for x in (-22, 22):
        box("Post", (x, 5, 0), (2.25, 10, 3.5), bark, True)
        box("Foot", (x, 0.75, 0), (4, 1.5, 5), clay, True)
    box("Beam", (0, 9, 0), (48, 2, 4), bark)
    for i in range(16):
        box("Awning", ((i - 7.5) * 3, 10.5, 0), (3, 1, 6), green if i % 2 else cream, True)
    box("Crest", (0, 11.4, -2.1), (19, 2.2, 1.8), moss, True)


def hatchery(box):
    box("Bed", (0, 0.28, 0), (29, 0.55, 12), bark)
    box("Deck", (0, 0.62, 0), (28, 0.3, 11), clay, True)
    box("BackRail", (0, 1.65, 5.5), (29, 2, 1), moss, True)
    for x in (-10, 0, 10):
        box("Plinth", (x, 0.8, 0), (7.5, 1.5, 7.5), ink)
        box("Cap", (x, 1.55, 0), (7.5, 0.5, 7.5), cream, True)


def station(box, kind):
    accents = {"fuse": teal, "rebirth": moss, "vip": gold}
    c = accents[kind]
    box("Base", (0, 0.5, 0), (9, 1, 6), bark, True)
    box("Body", (0, 1.9, 0.65), (7.5, 2.4, 4), c)
    box("Top", (0, 3.3, 0.4), (8.5, 0.7, 4.5), cream, True)
    if kind == "fuse":
        for x in (-2.6, -1.3, 0, 1.3, 2.6):
            box("Intake", (x, 3.9, -0.85), (1, 0.55, 1), teal, True)
        box("Press", (0, 4.45, 1.4), (3, 1.6, 2), gold, True)
    elif kind == "rebirth":
        for x, y, w, h in ((0, 4.16, 2.6, 0.65), (0, 4.85, 1.8, 0.75), (0, 5.5, 1.0, 0.6)):
            box("UpArrow", (x, y, 0), (w, h, 1.5), green, True)
    else:
        box("CrownBase", (0, 4.1, 0), (4, 1, 2.4), gold)
        for x, h in ((-1.5, 1), (0, 1.5), (1.5, 1)):
            box("CrownProng", (x, 4.45 + h / 2, 0), (1, h, 2.4), gold, True)


def gate(box):
    for x in (-8, 8):
        box("Pier", (x, 5.2, 0), (3, 10.4, 4), bark)
        box("Foot", (x, 0.6, 0), (4.2, 1.2, 5), clay, True)
        box("Capital", (x, 9.9, 0), (4.4, 1.4, 5), moss, True)
    box("Beam", (0, 11, 0), (19.5, 1.5, 4), moss, True)
    box("Cap", (0, 12, 0), (17.5, 0.6, 4.7), cream, True)


def training(box, style):
    box("Bench", (0, 0.55, 0), (7.2, 1.1, 5.6), bark)
    box("BenchTop", (0, 1.25, 0), (7.4, 0.4, 5.8), cream, True)
    if style == 1:
        box("Dish", (0, 1.65, 0), (5.5, 0.5, 4.3), blue)
        box("Culture", (0, 1.97, 0), (4.4, 0.3, 3.25), cream_light)
        for x in (-1.8, 1.8):
            box("GlassRim", (x * 1.39, 2.08, 0), (0.44, 0.45, 4.3), blue, True)
        for x, z, h in ((-1.3, -0.6, 0.6), (0.5, -0.7, 0.7), (1.35, 0.7, 0.5), (-0.7, 0.9, 0.45)):
            box("Colony", (x, 2.1 + h / 2, z), (1.05, h, 0.9), green if x < 0 else moss, True)
        box("Instrument", (2.9, 2.75, 1.3), (0.55, 2.6, 0.55), cream_light, True)
    elif style == 2:
        box("Sponge", (0, 2.5, 0), (5.7, 2.1, 4.2), gold, True)
        box("Scourer", (0, 1.65, 0), (5.8, 0.5, 4.3), teal)
        for x, z in ((-1.5, -1.2), (0.4, -0.8), (1.8, 1.1)):
            box("Pore", (x, 3.6, z), (0.8, 0.17, 0.8), clay)
    elif style == 4:
        box("Log", (0, 2.75, 0), (5.8, 2.5, 3.8), bark, True)
        box("End", (-2.98, 2.75, 0), (0.22, 2.0, 3.3), clay)
        box("GrowthRing", (-3.12, 2.75, 0), (0.14, 1.2, 2), gold)
        box("InnerRing", (-3.22, 2.75, 0), (0.15, 0.65, 1.1), bark)
        box("Bark", (0.4, 4, 0.1), (3.4, 0.35, 2.1), moss, True)
    elif style == 3:
        c = moss
        for x, z, w, h in ((0, 0, 5.9, 1.2), (-1.2, 0.4, 3.2, 1.2), (1.1, -0.6, 2.7, 1.7)):
            box("Stack", (x, 1.45 + h / 2 + abs(x) * 0.55, z), (w, h, 3.3 - abs(x)), c, True)
        box("Cap", (0.75, 3.5, -0.45), (1.6, 0.8, 1.6), leaf, True)
    elif style == 5:
        box("Drain", (0, 1.8, 0), (6.5, 0.7, 5), ink)
        for x in range(-2, 3):
            box("Grate", (x * 1.15, 2.25, 0), (0.56, 0.45, 4.8), blue, True)
        for x in (-1.2, 1.2):
            box("Leak", (x, 2.17, 1.1), (1, 0.24, 1.2), teal)
    elif style == 11:
        box("Altar", (0, 2.7, 0), (4.4, 2.5, 3.8), clay)
        box("CrownBase", (0, 4.1, 0), (5.7, 0.85, 4.4), gold, True)
        for x, h in ((-2, 1.2), (0, 2), (2, 1.2)):
            box("Crown", (x, 4.55 + h / 2, 0), (1.15, h, 2.8), gold, True)
    elif style in (6, 10):
        c = {6: teal, 10: blue}[style]
        box("Tank", (0, 3.3, 0), (4.2, 3.8, 3.5), c)
        for y in (2.05, 4.6):
            box("Band", (0, y, 0), (4.7, 0.55, 3.85), ink, True)
        box("Cap", (0, 5.38, 0), (3, 0.5, 2.75), cream, True)
        box("Indicator", (0, 3.38, -1.9), (1.45, 1, 0.35), green)
        if style == 6:
            box("Spigot", (2.3, 3.9, 0.3), (1.0, 0.74, 0.75), blue)
        else:
            for x in (-2.75, 2.75):
                box("Coil", (x, 2.85, 0.0), (0.9, 2.8, 2.5), ink, True)
            box("Core", (0, 5.77, 0), (1.2, 1.1, 1.2), teal, True)
    else:
        c = {7: green, 8: blue, 9: "BB714A"}[style]
        box("Basin", (0, 1.95, 0), (5.8, 1.0, 4.6), ink, True)
        for x, h, z in ((-1.6, 2.25, 0.65), (0, 3.4, 0), (1.65, 1.65, -0.85)):
            box("Growth", (x, 2.25 + h / 2, z), (1.6, h, 1.55), c, True)
            box("Tip", (x, 2.25 + h, z), (1.05, 0.5, 1.05), cream_light, True)


def egg(box, tier):
    c = (green, teal, gold)[tier - 1]
    for y, width, depth, h in ((0.45, 2.45, 2.3, 0.9), (1.28, 3.5, 3.15, 0.8),
                                (2.35, 4.35, 3.8, 1.35), (3.35, 3.8, 3.3, 0.78),
                                (4.0, 2.95, 2.65, 0.62), (4.5, 1.9, 1.8, 0.42)):
        box("Shell", (0, y, 0), (width, h, depth), c, True)
    for x, y, z in ((-1.05, 2.6, -1.93), (0.7, 1.99, -1.93), (0.4, 3.4, -1.68)):
        box("Fleck", (x, y, z), (0.52, 0.52, 0.16), cream_light)


model("hub_ground", ground)
model("hub_mold_shop", shop)
model("hub_egg_area", hatchery)
for kind, asset_id in (("fuse", "hub_fuse_station"), ("rebirth", "hub_rebirth_station"), ("vip", "hub_vip_area")):
    model(asset_id, lambda box: station(box, kind))
model("hub_bread_box_entry", gate)

manifest = (ROOT / "design/asset_manifest.csv").read_text(encoding="utf-8")
ids = [line.split(",")[0] for line in manifest.splitlines() if line.startswith(("train_", "egg_"))]
for asset_id in ids:
    if asset_id.startswith("train_"):
        tier = 11 if asset_id.startswith("train_vip") else int(asset_id.split("_")[1])
        model(asset_id, lambda box: training(box, tier))
    else:
        tier = int(asset_id.split("_")[1])
        model(asset_id, lambda box: egg(box, tier))

bpy.context.view_layer.update()
out = ["-- Generated by Blender from assets/hub/_build/stud_hub.py.", "return {"]
for name, collection in models.items():
    out.append(f"\t{name} = {{")
    for part in collection.objects:
        x, y, z = part.location
        sx, sy, sz = part.dimensions
        values = ", ".join(format(v, ".5g") for v in (x, z, -y, sx, sz, sy))
        color = part.data.materials[0].name
        args = f'{values}, "{color}"' + (", true" if part["studs"] else "")
        out.append(f'\t\t{{ {json.dumps(part["label"])}, {args} }},')
    out.append("\t},")
out.append("}")
(ROOT / "src/server/Services/HubStudData.luau").write_text("\n".join(out) + "\n", encoding="utf-8")
if "--" in sys.argv:
    destination = Path(sys.argv[sys.argv.index("--") + 1])
    bpy.ops.wm.save_as_mainfile(filepath=str(destination))
print(f"Exported {len(models)} hub meshes as stud blocks.")
