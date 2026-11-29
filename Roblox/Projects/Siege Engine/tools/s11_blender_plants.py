"""S11 plant bodies, authored in Blender, plus a gallery of all 49 plants.

Run:  blender -b -P tools/s11_blender_plants.py
Every plant used to share one green stem body. Five body types now follow the plant's
kind (flower stem, clay pot, bark trunk, leafy bush, mushroom stalk). The heads, crowns
and faces stay as they were (Config.PlantArt). Writes assets/s11/plant_bodies.json and
assets/s11/S11 plant gallery.png; tools/s11_export_world.py writes the Luau data.

Roblox coordinates (Y up, the plant faces -Z, feet at y = 0), size 1 plant.
Tags: L-1 / L1 = left/right leaf arm (it waves), F-1 / F1 = left/right foot (it steps).
Colour roles: Stem, Leaf, Root, Body, Accent (the plant's own colours), or fixed RGB.
"""
import bpy, math, json, re
from pathlib import Path
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets' / 's11'
OUT.mkdir(parents=True, exist_ok=True)
CONFIG = (ROOT / 'src/ReplicatedStorage/Config.lua').read_text(encoding='utf-8')

bodies = {}
cur = None


def begin(name):
    global cur
    cur = name
    bodies[name] = []


def box(name, size, at, color, rz=0.0, tag=''):
    bodies[cur].append({'n': name, 's': list(size), 'p': list(at), 'r': [0, 0, rz], 'c': color, 't': tag})


TERRACOTTA, TERRA_DARK, TERRA_LIGHT, SOIL = (214, 112, 66), (178, 88, 52), (236, 140, 88), (112, 76, 50)
BARK, BARK_DARK = (156, 104, 60), (120, 78, 44)
CREAM, CREAM_DARK = (248, 238, 214), (228, 212, 182)
LEAF_DARK = (70, 175, 60)

# 1. Sprout: the original stem body, with a leaf collar under the head.
begin('Sprout')
for s in (-1, 1):
    box('Foot', (0.7, 0.5, 0.95), (s * 0.5, 0.25, -0.12), 'Root', tag='F%d' % s)
box('Stem', (1.4, 1.9, 1.3), (0, 1.4, 0), 'Stem')
box('Belly', (0.9, 1.0, 0.12), (0, 1.35, -0.68), 'Leaf')
for k in range(4):
    a = k * math.pi / 2 + math.pi / 4
    box('Collar', (0.9, 0.22, 0.55), (math.cos(a) * 0.75, 2.38, math.sin(a) * 0.6), 'Leaf', 0)
for s in (-1, 1):
    box('LeafArm', (1.3, 0.32, 0.75), (s * 1.2, 1.8, 0), 'Leaf', s * 0.5, 'L%d' % s)

# 2. Pot: succulents walk around in a clay pot.
begin('Pot')
for s in (-1, 1):
    box('Foot', (0.6, 0.4, 0.8), (s * 0.55, 0.2, -0.1), 'Root', tag='F%d' % s)
box('PotBase', (1.5, 0.4, 1.4), (0, 0.6, 0), TERRA_DARK)
box('Pot', (1.85, 1.15, 1.7), (0, 1.35, 0), TERRACOTTA)
box('PotBand', (1.9, 0.22, 1.75), (0, 1.25, 0), 'Accent')
box('PotRim', (2.15, 0.4, 2.0), (0, 2.1, 0), TERRA_LIGHT)
box('Soil', (1.75, 0.14, 1.6), (0, 2.33, 0), SOIL)
for s in (-1, 1):
    box('LeafArm', (1.1, 0.3, 0.6), (s * 1.3, 2.25, 0), 'Leaf', s * 0.6, 'L%d' % s)

# 3. Trunk: trees and fruit trees stand on a bark trunk with root feet.
begin('Trunk')
for s in (-1, 1):
    box('Foot', (0.85, 0.5, 1.05), (s * 0.55, 0.25, -0.1), BARK_DARK, tag='F%d' % s)
box('Trunk', (1.3, 2.1, 1.2), (0, 1.45, 0), BARK)
for x in (-0.35, 0.3):
    box('BarkLine', (0.12, 1.6, 0.06), (x, 1.4, -0.62), BARK_DARK)
box('Knot', (0.38, 0.38, 0.1), (0.05, 0.95, -0.64), BARK_DARK)
for k in range(3):
    box('Moss', (0.7, 0.2, 0.5), (-0.4 + k * 0.4, 2.45, -0.3 + (k % 2) * 0.5), 'Leaf')
for s in (-1, 1):
    box('LeafArm', (1.4, 0.45, 0.85), (s * 1.2, 1.95, 0), LEAF_DARK, s * 0.55, 'L%d' % s)

# 4. Bush: berries and fruit grow on a round leafy body.
begin('Bush')
for s in (-1, 1):
    box('Foot', (0.7, 0.45, 0.9), (s * 0.5, 0.22, -0.12), 'Root', tag='F%d' % s)
box('Bush', (1.7, 1.7, 1.5), (0, 1.35, 0), 'Stem')
for x, y, z, w in ((-0.75, 1.05, -0.15, 1.0), (0.75, 1.15, -0.1, 1.0), (0, 0.95, -0.55, 1.1), (0, 2.05, 0, 1.3)):
    box('BushLobe', (w, w * 0.9, w), (x, y, z), 'Leaf')
for x, y in ((-0.55, 1.55), (0.6, 0.85), (0.15, 1.95)):
    box('Fruit', (0.38, 0.38, 0.38), (x, y, -0.95), 'Body')
for s in (-1, 1):
    box('LeafArm', (1.15, 0.4, 0.9), (s * 1.25, 1.75, 0), 'Leaf', s * 0.4, 'L%d' % s)

# 5. Stalk: mushrooms and fluffy plants stand on a pale stalk with a frill.
begin('Stalk')
for s in (-1, 1):
    box('Foot', (0.7, 0.45, 0.9), (s * 0.48, 0.22, -0.12), CREAM_DARK, tag='F%d' % s)
box('Stalk', (1.25, 2.0, 1.2), (0, 1.35, 0), CREAM)
box('Frill', (1.75, 0.3, 1.65), (0, 2.05, 0), CREAM_DARK)
box('StalkSpot', (0.3, 0.3, 0.08), (-0.3, 1.2, -0.63), 'Accent')
box('StalkSpot', (0.22, 0.22, 0.08), (0.32, 0.75, -0.63), 'Accent')
for s in (-1, 1):
    box('LeafArm', (0.9, 0.45, 0.6), (s * 0.95, 1.6, 0), CREAM, s * 0.35, 'L%d' % s)

KINDS = {
    'Pot': ['Cactus', 'Paddle', 'Aloe', 'Barrel', 'Agave', 'Flytrap', 'Pitcher', 'Bromeliad'],
    'Trunk': ['Tree', 'Palm', 'Pine', 'Coconut', 'Acorn', 'Olive', 'Mango', 'Papaya', 'Monstera'],
    'Bush': ['Berry', 'Cluster', 'Melon', 'Pepper', 'Okra', 'Dragonfruit', 'Carrot', 'Fern'],
    'Stalk': ['Mushroom', 'Cotton', 'Cone'],
}
(OUT / 'plant_bodies.json').write_text(json.dumps({'Bodies': bodies, 'Kinds': KINDS}, indent=1))

# ------------------------------------------------------------------ gallery from Config
num = r'(-?[\d.e+-]+)'
v3 = r'Vector3\.new\(\s*' + num + r'\s*,\s*' + num + r'\s*,\s*' + num + r'\s*\)'
piece_re = re.compile(r'Size = ' + v3 + r', At = ' + v3 + r', Color = "(\w+)", Tilt = ' + num)
art_start = CONFIG.index('Config.PlantArt = {')
art = CONFIG[art_start:CONFIG.index('\n}\n', art_start)]
section, current_key, groups = None, None, {'Shapes': {}, 'Crowns': {}}
for line in art.split('\n'):
    st = line.strip()
    if st.startswith('Shapes = {'):
        section = 'Shapes'; continue
    if st.startswith('Crowns = {'):
        section = 'Crowns'; continue
    m = re.match(r'^\t\t(\w+) = \{', line)
    if section and m:
        current_key = m.group(1); groups[section][current_key] = []; continue
    pm = piece_re.search(line)
    if section and current_key and pm:
        g = [float(x) for x in pm.groups()[:6]]
        groups[section][current_key].append({'s': g[:3], 'p': g[3:6], 'c': pm.group(7), 'r': float(pm.group(8))})
rgb = r'Color3\.fromRGB\((\d+),\s*(\d+),\s*(\d+)\)'
roster = []
for m in re.finditer(r'\{ Id = "(\w+)".*?Size = ([\d.]+), Shape = "Plant", PlantKind = "(\w+)", Crown = "(\w+)", Body = ' + rgb + r', Accent = ' + rgb, CONFIG):
    roster.append({'id': m.group(1), 'size': float(m.group(2)), 'kind': m.group(3), 'crown': m.group(4),
                   'Body': tuple(int(x) for x in m.group(5, 6, 7)), 'Accent': tuple(int(x) for x in m.group(8, 9, 10))})
print('roster', len(roster), 'shapes', len(groups['Shapes']), 'crowns', len(groups['Crowns']))
body_of = {k: b for b, ks in KINDS.items() for k in ks}
STEM, LEAF, ROOTC, CHEEK, EYE = (95, 205, 70), (130, 225, 85), (190, 150, 100), (255, 150, 160), (35, 30, 45)

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
mats = {}
P = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))


def material(c):
    c = tuple(c)
    if c not in mats:
        m = bpy.data.materials.new('C%d_%d_%d' % c)
        lin = [(v / 255) ** 2.2 for v in c]
        m.use_nodes = True
        m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*lin, 1)
        m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 0.6
        mats[c] = m
    return mats[c]


def cube(size, at, rz, color, origin, k):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o = bpy.context.object
    R = P @ Matrix.Rotation(rz, 3, 'Z') @ P.transposed()
    loc = Vector((origin[0] + at[0] * k, origin[1] - at[2] * k, origin[2] + at[1] * k))
    o.matrix_world = Matrix.Translation(loc) @ R.to_4x4() @ Matrix.Diagonal((size[0] * k, size[2] * k, size[1] * k, 1))
    o.data.materials.append(material(color))


cols = 7
for i, d in enumerate(roster):
    origin = ((i % cols) * 7.5, 0, -(i // cols) * 8.5)
    k = d['size']
    pal = {'Stem': STEM, 'Leaf': LEAF, 'Root': ROOTC, 'Body': d['Body'], 'Accent': d['Accent']}
    for p in bodies[body_of.get(d['kind'], 'Sprout')]:
        cube(p['s'], p['p'], p['r'][2], pal[p['c']] if isinstance(p['c'], str) else p['c'], origin, k)
    shape = groups['Shapes'].get(d['kind'], [])
    for idx, p in enumerate(shape + groups['Crowns'].get(d['crown'], [])):
        cube(p['s'], [p['p'][0] + 0.001 * idx, p['p'][1] + 0.002 * idx, p['p'][2] - 0.003 * idx], p['r'], pal[p['c']], origin, k)
    cube((2.1, 1.8, 1.6), (0, 3.3, 0), 0, d['Body'], origin, k)
    for x in (-0.48, 0.48):
        cube((0.34, 0.46, 0.1), (x, 3.5, -0.83), 0, EYE, origin, k)
        cube((0.13, 0.15, 0.06), (x - 0.07, 3.62, -0.88), 0, (255, 255, 255), origin, k)
        cube((0.34, 0.2, 0.08), (x * 1.7, 3.02, -0.82), 0, CHEEK, origin, k)
        cube((0.47, 0.11, 0.13), (x, 3.91, -0.84), x * -0.29, (44, 49, 58), origin, k)
    cube((0.46, 0.13, 0.1), (0, 2.95, -0.83), 0, EYE, origin, k)

rows = (len(roster) + cols - 1) // cols
center = Vector(((cols - 1) * 7.5 / 2, 0, -(rows - 1) * 8.5 / 2 + 3))
bpy.ops.object.light_add(type='SUN', location=(0, 0, 50))
sun = bpy.context.object
sun.data.energy = 3.0
sun.rotation_euler = (math.radians(42), 0, math.radians(-150))
bpy.ops.object.camera_add(location=tuple(center + Vector((-25, 80, 22))))
cam = bpy.context.object
cam.rotation_euler = (center - cam.location).to_track_quat('-Z', 'Y').to_euler()
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 64
scene = bpy.context.scene
scene.camera = cam
scene.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE'
scene.render.resolution_x, scene.render.resolution_y = 1700, 1500
scene.world.use_nodes = True
scene.world.node_tree.nodes['Background'].inputs[0].default_value = (0.86, 0.94, 0.8, 1)
scene.world.node_tree.nodes['Background'].inputs[1].default_value = 0.8
scene.view_settings.view_transform = 'Standard'
scene.render.filepath = str(OUT / 'S11 plant gallery.png')
bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'S11 plant bodies.blend'))
print('S11_PLANTS_OK', {k: len(v) for k, v in bodies.items()})
