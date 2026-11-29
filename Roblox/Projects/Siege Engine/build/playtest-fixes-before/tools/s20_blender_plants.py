"""S20: render every zone 7-20 plant in Blender and save the .blend.

Run:  blender -b -P tools/s20_blender_plants.py [-- PlantId ...]
Builds assets/s20/plants.json (via tools/s20_plant_models.py), places every plant as
cubes in the game's colours (with the face PlantModels adds), renders one image per
plant into assets/s20/renders/ and saves assets/s20/S20 plants.blend.
tools/s20_sheets.py then makes one gallery per zone in References/Images/S20/.
"""
import bpy, math, sys
from pathlib import Path
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import s20_plant_models as S  # noqa: E402

data = S.build()
OUT = S.OUT
only = None
if '--' in sys.argv:
    args = sys.argv[sys.argv.index('--') + 1:]
    if args:
        only = set(args)

STEM, LEAF, ROOT, CHEEK = (95, 205, 70), (130, 225, 85), (190, 150, 100), (255, 150, 160)
EYE, WHITE, OUTLINE = (35, 30, 45), (255, 255, 255), (44, 49, 58)

for _o in list(bpy.data.objects):
    bpy.data.objects.remove(_o, do_unlink=True)
mats = {}
P = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def material(rgb, slot):
    key = (tuple(rgb), slot)
    if key not in mats:
        m = bpy.data.materials.new('C%d_%d_%d_%s' % (*rgb, slot))
        lin = [(v / 255) ** 2.2 for v in rgb]
        m.use_nodes = True
        bsdf = m.node_tree.nodes['Principled BSDF']
        bsdf.inputs['Base Color'].default_value = (*lin, 1)
        bsdf.inputs['Roughness'].default_value = {'Glass': 0.1, 'Metal': 0.3, 'Soft': 0.95, 'Main': 0.45}.get(slot, 0.6)
        if slot == 'Metal':
            bsdf.inputs['Metallic'].default_value = 0.55
        if slot == 'Glass':
            bsdf.inputs['Alpha'].default_value = 0.72
            try:
                m.surface_render_method = 'BLENDED'
            except Exception:
                m.blend_method = 'BLEND'
        m.diffuse_color = (*lin, 1)
        mats[key] = m
    return mats[key]


def roblox_rot(r):
    rx, ry, rz = r
    R = Matrix.Rotation(rx, 3, 'X') @ Matrix.Rotation(ry, 3, 'Y') @ Matrix.Rotation(rz, 3, 'Z')
    return P @ R @ P.transposed()


def shade(c, d):
    if d > 0:
        return [round(v + (255 - v) * d) for v in c]
    return [round(v * (1 + d)) for v in c]


UNIT = None


def unit_cube():
    """One shared 1x1x1 cube mesh; every piece is an object using it (fast, unlike bpy.ops)."""
    global UNIT
    if UNIT is None:
        import bmesh
        UNIT = bpy.data.meshes.new('UnitCube')
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bm.to_mesh(UNIT)
        bm.free()
        UNIT.materials.append(None)
    return UNIT


def cube(name, s, p, r, rgb, slot, coll):
    sx, sy, sz = s
    px, py, pz = p
    o = bpy.data.objects.new(name, unit_cube())
    o.matrix_world = Matrix.Translation(Vector((px, -pz, py))) @ roblox_rot(r).to_4x4() @ Matrix.Diagonal((sx, sz, sy, 1))
    coll.objects.link(o)
    o.material_slots[0].link = 'OBJECT'
    o.material_slots[0].material = material(rgb, slot)


def place(pid, coll):
    plant = data['plants'][pid]
    d = data['defs'][pid]
    roles = {'Body': d['body'], 'Accent': d['accent'], 'Leaf': LEAF, 'Stem': STEM, 'Root': ROOT}
    for piece in plant['pieces']:
        c = roles[piece['c']] if isinstance(piece['c'], str) else piece['c']
        cube(pid + '_' + piece['n'], piece['s'], piece['p'], piece['r'], shade(c, piece.get('d', 0)), piece.get('m', 'Main'), coll)
    dy, dz = plant['face']
    sleepy = plant['flags'].get('sleepy')
    for x in (-0.48, 0.48):
        if sleepy:
            cube('EyeShut', (0.42, 0.1, 0.1), (x, 3.42 + dy, -0.83 + dz), (0, 0, 0), EYE, 'Main', coll)
        else:
            cube('Eye', (0.34, 0.46, 0.1), (x, 3.5 + dy, -0.83 + dz), (0, 0, 0), EYE, 'Main', coll)
            cube('Glint', (0.13, 0.15, 0.06), (x - 0.07, 3.62 + dy, -0.88 + dz), (0, 0, 0), WHITE, 'Main', coll)
        cube('Cheek', (0.34, 0.2, 0.08), (x * 1.7, 3.02 + dy, -0.82 + dz), (0, 0, 0), CHEEK, 'Main', coll)
        cube('Brow', (0.47, 0.11, 0.13), (x, 3.91 + dy, -0.84 + dz), (0, 0, 0.14 if x < 0 else -0.14), OUTLINE, 'Main', coll)
    cube('Mouth', (0.46, 0.13, 0.1), (0, 2.95 + dy, -0.83 + dz), (0, 0, 0), EYE, 'Main', coll)
    for x, t in ((-0.25, -0.3), (0.25, 0.3)):
        cube('Smile', (0.11, 0.18, 0.1), (x, 3.01 + dy, -0.84 + dz), (0, 0, t), OUTLINE, 'Main', coll)


def render(path, cam_loc, target, ortho, res):
    scene = bpy.context.scene
    for o in [o for o in bpy.data.objects if o.type in ('CAMERA', 'LIGHT')]:
        bpy.data.objects.remove(o)
    bpy.ops.object.light_add(type='SUN', location=(0, 0, 50))
    sun = bpy.context.object
    sun.data.energy = 5.0
    sun.rotation_euler = (math.radians(40), math.radians(0), math.radians(-150))
    bpy.ops.object.camera_add(location=cam_loc)
    cam = bpy.context.object
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = ortho
    scene.camera = cam
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items]
    scene.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in engines else 'BLENDER_EEVEE'
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes['Background']
    bg.inputs[0].default_value = (0.62, 0.8, 0.95, 1)
    bg.inputs[1].default_value = 0.9
    scene.view_settings.view_transform = 'Standard'
    scene.render.image_settings.file_format = 'PNG'
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


folder = OUT / 'renders'
folder.mkdir(parents=True, exist_ok=True)
for pid in data['plants']:
    if only and pid not in only:
        continue
    coll = bpy.data.collections.new('P_' + pid)
    bpy.context.scene.collection.children.link(coll)
    place(pid, coll)
    for c in bpy.data.collections:
        c.hide_render = c is not coll
    # every plant at the same scale so sizes compare: feet at the bottom, 8 studs of room
    mid = Vector((0, 0, 3.6))
    d = Vector((-0.45, 1.0, 0.35)).normalized() * 30
    render(folder / (pid + '.png'), tuple(mid + d), tuple(mid), 8.6, (360, 360))
    # drop it again so the scene stays small and every render stays fast
    for o in list(coll.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.collections.remove(coll)

# the saved .blend holds every plant, one zone per row, commonest on the left
for c in bpy.data.collections:
    c.hide_render = False
rows = {}
for pid, d in data['defs'].items():
    rows.setdefault(d['band'], []).append(pid)
for band, ids in sorted(rows.items()):
    ids.sort(key=lambda p: -data['defs'][p]['odds'])
    coll = bpy.data.collections.new('Zone%02d' % band)
    bpy.context.scene.collection.children.link(coll)
    for i, pid in enumerate(ids):
        before = set(coll.objects)
        place(pid, coll)
        for o in coll.objects:
            if o not in before:
                o.location.x += i * 7
                o.location.y += (band - 7) * 9
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'S20 plants.blend'))
print('S20_RENDER_OK', len(data['plants']))
