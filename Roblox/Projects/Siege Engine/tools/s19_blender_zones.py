"""S19: render the zone models in Blender and save the .blend.

Run:  blender -b -P tools/s19_blender_zones.py
Builds assets/s19/zones.json (via tools/s19_zone_models.py), places every model as
studded cubes, renders one image per model into assets/s19/renders/, and saves
assets/s19/S19 zone models.blend. tools/s19_sheets.py then makes one sheet per zone.
"""
import bpy, math, sys
from pathlib import Path
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import s19_zone_models as Z  # noqa: E402

data = Z.build()
OUT = Z.OUT
only = None
if '--' in sys.argv:
    args = sys.argv[sys.argv.index('--') + 1:]
    if args:
        only = set(args)

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
mats = {}
P = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def material(rgb, flags):
    key = (tuple(rgb), 'w' in flags or 'b' in flags or 'g' in flags)
    if key not in mats:
        m = bpy.data.materials.new('C%d_%d_%d' % tuple(rgb))
        lin = [(v / 255) ** 2.2 for v in rgb]
        m.use_nodes = True
        bsdf = m.node_tree.nodes['Principled BSDF']
        bsdf.inputs['Base Color'].default_value = (*lin, 1)
        bsdf.inputs['Roughness'].default_value = 0.6
        if key[1]:
            bsdf.inputs['Alpha'].default_value = 0.6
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


def place(name, collection):
    for piece in data[name]['pieces']:
        sx, sy, sz = piece['s']
        px, py, pz = piece['p']
        bpy.ops.mesh.primitive_cube_add(size=1)
        o = bpy.context.object
        o.name = name + '_' + piece['n']
        o.matrix_world = Matrix.Translation(Vector((px, -pz, py))) @ roblox_rot(piece['r']).to_4x4() @ Matrix.Diagonal((sx, sz, sy, 1))
        o.data.materials.append(material(piece['c'], piece['f']))
        for c in o.users_collection:
            c.objects.unlink(o)
        collection.objects.link(o)


def render(path, cam_loc, target, ortho, res):
    scene = bpy.context.scene
    for o in [o for o in bpy.data.objects if o.type in ('CAMERA', 'LIGHT')]:
        bpy.data.objects.remove(o)
    bpy.ops.object.light_add(type='SUN', location=(0, 0, 50))
    sun = bpy.context.object
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(40), math.radians(0), math.radians(-150))
    # pre-S24 fix (S19-11): a soft fill from the camera side so shaded faces aren't muddy
    bpy.ops.object.light_add(type='SUN', location=(0, 0, 50))
    fill = bpy.context.object
    fill.data.energy = 1.2
    fill.rotation_euler = (math.radians(60), math.radians(0), math.radians(30))
    bpy.ops.object.camera_add(location=cam_loc)
    cam = bpy.context.object
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = ortho
    cam.data.clip_end = 5000
    scene.camera = cam
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items]
    scene.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in engines else 'BLENDER_EEVEE'
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes['Background']
    # pre-S24 fix (S19-11): bright white sky light like the game's sunny look (was a dim 0.35),
    # and a see-through background; s19_sheets.py puts each model on a mid sky blue so
    # white clouds and pale models still stand out
    bg.inputs[0].default_value = (1, 1, 1, 1)
    bg.inputs[1].default_value = 1.0
    scene.render.film_transparent = True
    scene.view_settings.view_transform = 'Standard'
    scene.view_settings.look = 'None'
    scene.view_settings.exposure = 0
    scene.render.image_settings.color_mode = 'RGBA'
    scene.render.image_settings.file_format = 'PNG'
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


folder = OUT / 'renders'
folder.mkdir(parents=True, exist_ok=True)
for name in data:
    if only and name not in only:
        continue
    coll = bpy.data.collections.new('R_' + name)
    bpy.context.scene.collection.children.link(coll)
    place(name, coll)
    for c in bpy.data.collections:
        c.hide_render = c is not coll
    pts = [o.matrix_world @ Vector(v) for o in coll.objects for v in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    mid = (lo + hi) / 2
    size = max((hi - lo).length, 2)
    # Roblox front is -Z (Blender +Y): look from the front, a bit left and above, like the chase camera
    d = Vector((-0.55, 1.0, 0.5)).normalized() * size * 3
    render(folder / (name + '.png'), tuple(mid + d), tuple(mid), size * 0.98, (420, 420))
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'S19 zone models.blend'))
print('S19_RENDER_OK', len(data))
