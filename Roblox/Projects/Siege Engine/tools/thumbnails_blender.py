"""Launch a Seed: game thumbnails (1920x1080) and icon (1024x1024), rendered in Blender.

Run from Projects/Siege Engine:
    blender -b -P tools/thumbnails_blender.py              (every scene)
    blender -b -P tools/thumbnails_blender.py -- giant icon (just these)
    add "fast" for quick 25%-size test renders.

Uses the game's real plants (tools/s20_plant_models.py, the same data the game uses),
a blocky player, a real seed shape (S10 seed tiers) and the Sunflower Fields colours.
No text is drawn: the title and words are added afterwards.
Pictures go to References/Images/Thumbnails/ in the vault.
"""
import bpy, bmesh, math, sys
from pathlib import Path
from mathutils import Matrix, Vector, Euler

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import s20_plant_models as S  # noqa: E402

VAULT = HERE.parents[2]
OUTDIR = VAULT / 'References' / 'Images' / 'Thumbnails'
OUTDIR.mkdir(parents=True, exist_ok=True)

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
FAST = 'fast' in args
ONLY = [a for a in args if a != 'fast']

DATA = S.build()
STEM, LEAF, ROOTC, CHEEK = (95, 205, 70), (130, 225, 85), (190, 150, 100), (255, 150, 160)
EYE, WHITE, OUTLINE = (35, 30, 45), (255, 255, 255), (44, 49, 58)
P = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))  # Roblox (x, y, z) -> Blender (x, -z, y)

# ---------------------------------------------------------------- basics
mats = {}


def lin(rgb):
    return [(v / 255) ** 2.2 for v in rgb]


def new_mat(name):
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    return m, nt


def material(rgb, slot='Main', key=None):
    k = key or (tuple(rgb), slot)
    if k in mats:
        return mats[k]
    m, nt = new_mat('M_%d_%d_%d_%s' % (*rgb, slot))
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    b = nt.nodes.new('ShaderNodeBsdfPrincipled')
    nt.links.new(b.outputs[0], out.inputs[0])
    b.inputs['Base Color'].default_value = (*lin(rgb), 1)
    b.inputs['Roughness'].default_value = {'Glass': 0.15, 'Metal': 0.3, 'Soft': 0.95}.get(slot, 0.55)
    if slot == 'Metal':
        b.inputs['Metallic'].default_value = 0.5
    if slot == 'Glass':
        b.inputs['Alpha'].default_value = 0.75
        try:
            m.surface_render_method = 'BLENDED'
        except Exception:
            pass
    if slot == 'Glow':
        b.inputs['Emission Color'].default_value = (*lin(rgb), 1)
        b.inputs['Emission Strength'].default_value = 2.0
    m.diffuse_color = (*lin(rgb), 1)
    mats[k] = m
    return m


def silhouette_mat():
    if 'SIL' not in mats:
        m, nt = new_mat('Silhouette')
        out = nt.nodes.new('ShaderNodeOutputMaterial')
        b = nt.nodes.new('ShaderNodeEmission')
        b.inputs[0].default_value = (0.004, 0.004, 0.006, 1)
        b.inputs[1].default_value = 1.0
        nt.links.new(b.outputs[0], out.inputs[0])
        mats['SIL'] = m
    return mats['SIL']


UNIT = None


def unit_cube():
    global UNIT
    if UNIT is None:
        UNIT = bpy.data.meshes.new('UnitCube')
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bm.to_mesh(UNIT)
        bm.free()
        UNIT.materials.append(None)
    return UNIT


def box(name, size, loc, rgb, slot='Main', parent=None, rot=(0, 0, 0)):
    o = bpy.data.objects.new(name, unit_cube())
    bpy.context.scene.collection.objects.link(o)
    o.material_slots[0].link = 'OBJECT'
    o.material_slots[0].material = material(rgb, slot)
    o.scale = size
    o.location = loc
    o.rotation_euler = rot
    if parent:
        o.parent = parent
    return o


def empty(name, loc=(0, 0, 0), parent=None):
    e = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(e)
    e.location = loc
    if parent:
        e.parent = parent
    return e


def shade(c, d):
    if d > 0:
        return [round(v + (255 - v) * d) for v in c]
    return [round(v * (1 + d)) for v in c]


def roblox_rot(r):
    rx, ry, rz = r
    R = Matrix.Rotation(rx, 3, 'X') @ Matrix.Rotation(ry, 3, 'Y') @ Matrix.Rotation(rz, 3, 'Z')
    return P @ R @ P.transposed()


# ---------------------------------------------------------------- the game's plants
def plant(pid, root, face='excited', arms_up=False):
    """Builds plant pid (studs, feet at z=0, facing -Y) under empty root."""
    p = DATA['plants'][pid]
    d = DATA['defs'][pid]
    roles = {'Body': d['body'], 'Accent': d['accent'], 'Leaf': LEAF, 'Stem': STEM, 'Root': ROOTC}
    flip = Matrix.Rotation(math.pi, 4, 'Z')  # game plants face +Y in Blender; turn them to face -Y

    def piece(name, s, pos, r, rgb, slot):
        sx, sy, sz = s
        px, py, pz = pos
        o = bpy.data.objects.new(pid + '_' + name, unit_cube())
        bpy.context.scene.collection.objects.link(o)
        o.material_slots[0].link = 'OBJECT'
        o.material_slots[0].material = material(rgb, slot)
        o.matrix_world = flip @ Matrix.Translation(Vector((px, -pz, py))) @ roblox_rot(r).to_4x4() @ Matrix.Diagonal((sx, sz, sy, 1))
        o.parent = root
        return o

    for pc in p['pieces']:
        c = roles[pc['c']] if isinstance(pc['c'], str) else pc['c']
        r = list(pc['r'])
        if arms_up and str(pc.get('t', '')).startswith('L'):
            side = -1 if pc['t'] == 'L-1' else 1
            r[2] += side * 0.9
        piece(pc['n'], pc['s'], pc['p'], r, shade(c, pc.get('d', 0)), pc.get('m', 'Main'))
    dy, dz = p['face']
    if face == 'excited':
        for x in (-0.48, 0.48):
            piece('Eye', (0.4, 0.58, 0.1), (x, 3.55 + dy, -0.83 + dz), (0, 0, 0), EYE, 'Main')
            piece('Glint', (0.15, 0.17, 0.06), (x - 0.08, 3.7 + dy, -0.88 + dz), (0, 0, 0), WHITE, 'Main')
            piece('Cheek', (0.36, 0.2, 0.08), (x * 1.7, 3.0 + dy, -0.82 + dz), (0, 0, 0), CHEEK, 'Main')
            piece('Brow', (0.5, 0.12, 0.13), (x, 4.1 + dy, -0.84 + dz), (0, 0, 0.2 if x < 0 else -0.2), OUTLINE, 'Main')
        piece('Mouth', (0.7, 0.46, 0.1), (0, 2.86 + dy, -0.83 + dz), (0, 0, 0), (120, 30, 45), 'Main')
        piece('Tongue', (0.44, 0.16, 0.06), (0, 2.71 + dy, -0.87 + dz), (0, 0, 0), (255, 120, 140), 'Main')
        piece('Tooth', (0.5, 0.1, 0.06), (0, 3.04 + dy, -0.87 + dz), (0, 0, 0), WHITE, 'Main')
    return root


def make_plant(pid, loc, yaw, scale, silhouette=False, arms_up=True):
    root = empty('Plant_' + pid)
    plant(pid, root, arms_up=arms_up)
    root.location = loc
    root.rotation_euler = (0, 0, yaw)
    root.scale = (scale,) * 3
    if silhouette:
        for o in root.children:
            o.material_slots[0].material = silhouette_mat()
    return root


def lift_plant(root, amount, tilt=0.0):
    root.location.z += amount
    root.rotation_euler.y = tilt


# ---------------------------------------------------------------- the player (blocky avatar)
# the classic Roblox look from the reference thumbnails: orange swept hair, wide grin,
# black suit jacket with a white collar and blue tie, dark trousers
SKIN, HAIR, HAIR_HI, HAIR_LO = (248, 210, 168), (214, 110, 46), (240, 150, 72), (176, 82, 34)
SHIRT, PANTS, SHOE = (30, 31, 36), (42, 46, 56), (18, 18, 22)
TIE = (45, 115, 235)


def limb(name, pivot, size, offset, rgb, root, extra=None):
    piv = empty(name + 'Pivot', pivot, root)
    box(name, size, offset, rgb, parent=piv)
    if extra:
        for (n, s, o, c) in extra:
            box(n, s, o, c, parent=piv)
    return piv


def player(loc, yaw, scale=1.0, throw=1.0, pose='throw'):
    """Blocky avatar facing -Y before yaw. throw=1 is the follow-through pose."""
    root = empty('Player', loc)
    body = empty('Body', (0, 0, 0), root)
    box('Torso', (2, 1, 2), (0, 0, 3), SHIRT, parent=body)
    box('Collar', (0.6, 0.05, 0.5), (0, -0.51, 3.74), WHITE, parent=body)
    box('TieKnot', (0.26, 0.07, 0.2), (0, -0.54, 3.86), TIE, parent=body)
    box('Tie', (0.22, 0.07, 1.05), (0, -0.54, 3.22), TIE, parent=body)
    box('TieTip', (0.13, 0.07, 0.14), (0, -0.54, 2.64), TIE, parent=body)
    for sd in (-1, 1):
        box('Lapel', (0.2, 0.08, 1.0), (sd * 0.33, -0.52, 3.52), SHIRT, parent=body, rot=(0, sd * 0.36, 0))
    neck = empty('Neck', (0, 0, 4), body)
    head = box('Head', (1.3, 1.25, 1.25), (0, 0, 0.64), SKIN, parent=neck)
    head.data = head.data.copy()
    bv = head.modifiers.new('Round', 'BEVEL')
    bv.width, bv.segments = 0.2, 4
    # hair ("bacon" swept quiff)
    box('HairCap', (1.44, 1.44, 0.5), (0, 0.03, 1.3), HAIR, parent=neck)
    box('HairBack', (1.44, 0.5, 1.05), (0, 0.5, 0.85), HAIR_LO, parent=neck)
    for sd in (-1, 1):
        box('HairSide', (0.16, 0.95, 0.6), (sd * 0.71, 0.15, 1.0), HAIR, parent=neck)
        box('Sideburn', (0.12, 0.24, 0.36), (sd * 0.68, -0.38, 0.82), HAIR_LO, parent=neck)
    box('Quiff', (1.34, 0.62, 0.46), (0.06, -0.42, 1.56), HAIR, parent=neck, rot=(-0.38, 0.12, 0))
    for k, (x, c) in enumerate(((-0.4, HAIR_LO), (-0.08, HAIR_HI), (0.24, HAIR), (0.52, HAIR_HI))):
        box('Strip%d' % k, (0.24, 0.7, 0.16), (x, -0.4, 1.82 + 0.04 * k), c, parent=neck, rot=(-0.42, 0.12 + 0.05 * k, 0))
    box('Fringe', (0.6, 0.18, 0.34), (0.3, -0.68, 1.1), HAIR, parent=neck, rot=(0, 0.32, 0))
    box('Fringe2', (0.34, 0.18, 0.24), (-0.18, -0.68, 1.16), HAIR_HI, parent=neck, rot=(0, -0.25, 0))
    # face: thick brows, oval eyes, wide toothy grin
    for sd in (-1, 1):
        box('Brow', (0.3, 0.05, 0.08), (sd * 0.25, -0.64, 0.99), EYE, parent=neck, rot=(0, -sd * 0.16, 0))
        box('Eye', (0.13, 0.05, 0.25), (sd * 0.23, -0.64, 0.76), EYE, parent=neck)
        box('Glint', (0.05, 0.03, 0.07), (sd * 0.23 - 0.03, -0.67, 0.83), WHITE, parent=neck)
        box('MouthEnd', (0.16, 0.05, 0.1), (sd * 0.33, -0.64, 0.5), EYE, parent=neck, rot=(0, -sd * 0.55, 0))
    if pose == 'shock':  # open "O" mouth
        box('Mouth', (0.3, 0.05, 0.32), (0, -0.64, 0.42), EYE, parent=neck)
        box('MouthIn', (0.18, 0.06, 0.12), (0, -0.65, 0.36), (200, 70, 80), parent=neck)
    else:
        box('Mouth', (0.56, 0.05, 0.2), (0, -0.64, 0.43), EYE, parent=neck)
        box('Teeth', (0.46, 0.06, 0.08), (0, -0.65, 0.48), WHITE, parent=neck)
    arm_extra = lambda: [('Hand', (1.02, 1.02, 0.5), (0, 0, -1.6 + 0.24), SKIN)]
    # char's right is -X while facing -Y
    rarm = limb('RArm', (-1.5, 0, 3.6), (1, 1, 1.55), (0, 0, -0.42), SHIRT, body, arm_extra())
    larm = limb('LArm', (1.5, 0, 3.6), (1, 1, 1.55), (0, 0, -0.42), SHIRT, body, arm_extra())
    leg_extra = lambda: [('Shoe', (1.04, 1.12, 0.4), (0, -0.05, -1.8), SHOE)]
    rleg = limb('RLeg', (-0.5, 0, 2), (1, 1, 2), (0, 0, -1), PANTS, root, leg_extra())
    lleg = limb('LLeg', (0.5, 0, 2), (1, 1, 2), (0, 0, -1), PANTS, root, leg_extra())
    # pose
    # the far (left) arm throws so the face stays clear; the near arm swings back
    larm.rotation_euler = (math.radians(-100 * throw), math.radians(8), 0)
    rarm.rotation_euler = (math.radians(50 * throw), math.radians(22), 0)
    rleg.rotation_euler = (math.radians(28), 0, 0)
    lleg.rotation_euler = (math.radians(-32), 0, 0)
    body.rotation_euler = (math.radians(-10), 0, math.radians(14))
    neck.rotation_euler = (math.radians(6), 0, math.radians(-14))
    if pose == 'cheer':  # both arms up, feet apart
        larm.rotation_euler = (math.radians(175), math.radians(-42), 0)
        rarm.rotation_euler = (math.radians(175), math.radians(42), 0)
        rleg.rotation_euler = (math.radians(6), math.radians(-12), 0)
        lleg.rotation_euler = (math.radians(-6), math.radians(12), 0)
        body.rotation_euler = (math.radians(4), 0, 0)
        neck.rotation_euler = (math.radians(-10), 0, 0)
    elif pose == 'shock':  # hands up by the head, leaning back
        larm.rotation_euler = (math.radians(-150), math.radians(-40), 0)
        rarm.rotation_euler = (math.radians(-150), math.radians(40), 0)
        rleg.rotation_euler = (math.radians(-14), math.radians(-8), 0)
        lleg.rotation_euler = (math.radians(18), math.radians(8), 0)
        body.rotation_euler = (math.radians(10), 0, 0)
        neck.rotation_euler = (math.radians(-14), 0, 0)
    elif pose == 'look':  # looking up, one arm pointing up
        larm.rotation_euler = (math.radians(-160), math.radians(10), 0)
        rarm.rotation_euler = (math.radians(20), math.radians(18), 0)
        rleg.rotation_euler = (math.radians(10), 0, 0)
        lleg.rotation_euler = (math.radians(-10), 0, 0)
        body.rotation_euler = (math.radians(8), 0, 0)
        neck.rotation_euler = (math.radians(-28), 0, 0)
    root.location.z += 0.25
    root.rotation_euler = (0, 0, yaw)
    root.scale = (scale,) * 3
    bpy.context.view_layer.update()
    hand = larm.matrix_world @ Vector((0, 0, -1.6))
    return root, hand


# ---------------------------------------------------------------- the seed (S10 seed tiers)
SEEDS = {
    'Golden': ((255, 200, 50), (255, 240, 185)),
    'Crystal': ((120, 200, 255), (205, 245, 255)),
    'Sprout': ((125, 205, 75), (200, 255, 160)),
    'Plain': ((175, 115, 68), (245, 205, 132)),
    'Ember': ((255, 110, 50), (255, 190, 100)),
    'Candy': ((255, 130, 200), (255, 225, 242)),
}


def seed(tier, loc, scale, rot):
    col, trim = SEEDS[tier]
    root = empty('Seed', loc)
    # travel axis +X, up +Z: a stepped teardrop (blunt back, pointed tip) so it reads as a seed
    soft = [
        box('Core', (0.82, 0.88, 0.84), (0, 0, 0), col, parent=root),
        box('BackCap', (0.26, 0.66, 0.62), (-0.5, 0, 0), col, parent=root),
        box('Front', (0.3, 0.64, 0.6), (0.52, 0, -0.01), col, parent=root),
        box('Tip', (0.2, 0.36, 0.34), (0.74, 0, -0.02), col, parent=root),
    ]
    box('TipPoint', (0.12, 0.14, 0.14), (0.88, 0, -0.03), col, parent=root)
    for o in soft:  # rounded edges so it reads as a plump toy seed, not a bar
        o.data = o.data.copy()
        bv = o.modifiers.new('Soft', 'BEVEL')
        bv.width = 0.14
        bv.segments = 3
        o.modifiers.new('Smooth', 'WEIGHTED_NORMAL') if False else None
    box('Seam', (1.0, 0.12, 0.06), (0.02, 0, 0.41), trim, parent=root)
    box('Gleam', (0.3, 0.06, 0.18), (-0.1, -0.44, 0.16), trim, parent=root)
    box('Gleam2', (0.12, 0.06, 0.1), (0.16, -0.44, 0.2), trim, parent=root)
    box('SproutStem', (0.1, 0.1, 0.36), (-0.36, 0, 0.46), (95, 205, 70), parent=root, rot=(0, -0.35, 0))
    for sd in (-1, 1):
        box('SproutLeaf', (0.34, 0.2, 0.1), (-0.44, sd * 0.17, 0.66), (150, 235, 95), parent=root, rot=(sd * 0.5, -0.2, 0))
    if tier == 'Golden' and False:  # laurels read as a duck at thumbnail size
        for s in (-1, 1):
            box('Laurel', (0.2, 0.14, 0.62), (-0.2, s * 0.43, 0.25), trim, parent=root, rot=(s * 0.4, 0, 0))
            box('LaurelTip', (0.22, 0.26, 0.14), (-0.2, s * 0.47, 0.5), col, parent=root, rot=(s * 0.4, 0, 0))
    if tier == 'Golden' and False:
        box('Shine', (0.3, 0.05, 0.18), (0.15, -0.34, 0.12), WHITE, parent=root)
    if tier == 'Crystal':
        for k in range(5):
            box('Facet%d' % k, (0.19, 0.18, 0.45 + (0.25 if k == 2 else 0)),
                (-0.1 + (k % 2) * 0.22, (k - 2) * 0.17, 0.42), trim, 'Glass', parent=root, rot=((k - 2) * -0.18, 0, 0))
    if tier == 'Sprout':
        box('Stem', (0.12, 0.12, 0.4), (-0.1, 0, 0.51), (95, 205, 70), parent=root)
        for s in (-1, 1):
            box('Leaf', (0.28, 0.42, 0.12), (-0.1, s * 0.2, 0.72), (150, 235, 95), parent=root, rot=(s * 0.4, 0, 0))
    root.scale = (scale,) * 3
    root.rotation_euler = rot
    return root


# ---------------------------------------------------------------- trails
def trail(name, pts_fn, radius_fn, alpha_fn, rgb, emit=1.2, n=80, ring=14):
    """A tube along pts_fn(t), t in 0..1. UV.x = t so the material can fade along it."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new('UVMap')
    rings = []
    for i in range(n + 1):
        t = i / n
        p = pts_fn(t)
        tan = (pts_fn(min(1, t + 1e-3)) - pts_fn(max(0, t - 1e-3))).normalized()
        a = tan.cross(Vector((0, 0, 1)))
        if a.length < 1e-4:
            a = Vector((1, 0, 0))
        a.normalize()
        b = a.cross(tan).normalized()
        r = radius_fn(t)
        rings.append([bm.verts.new(p + (a * math.cos(k / ring * math.tau) + b * math.sin(k / ring * math.tau)) * r) for k in range(ring)])
    for i in range(n):
        for k in range(ring):
            k2 = (k + 1) % ring
            f = bm.faces.new((rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]))
            ts = (i / n, i / n, (i + 1) / n, (i + 1) / n)
            for loop, tt in zip(f.loops, ts):
                loop[uv].uv = (tt, 0.5)
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:
        poly.use_smooth = True
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    m, nt = new_mat(name + 'Mat')
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    tex = nt.nodes.new('ShaderNodeTexCoord')
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    curve = nt.nodes.new('ShaderNodeFloatCurve')
    cm = curve.mapping
    pts = cm.curves[0].points
    pts[0].location = (0, alpha_fn(0))
    pts[1].location = (1, alpha_fn(1))
    for t in (0.25, 0.5, 0.75):
        pts.new(t, alpha_fn(t))
    cm.update()
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs[0].default_value = (*lin(rgb), 1)
    em.inputs[1].default_value = emit
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    mix = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(tex.outputs['UV'], sep.inputs[0])
    nt.links.new(sep.outputs[0], curve.inputs['Value'])
    nt.links.new(curve.outputs[0], mix.inputs[0])
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])
    try:
        m.surface_render_method = 'BLENDED'
    except Exception:
        pass
    try:
        m.use_backface_culling = True
    except Exception:
        pass
    o.data.materials.append(m)
    try:
        o.visible_shadow = False
    except Exception:
        pass
    return o


def bezier(p0, p1, p2):
    p0, p1, p2 = Vector(p0), Vector(p1), Vector(p2)
    return lambda t: (1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t ** 2 * p2


def throw_trail(start, end, lift, width, rgb=(255, 255, 255)):
    mid = (Vector(start) + Vector(end)) / 2 + Vector((0, 0, lift))
    f = bezier(start, mid, end)
    def close(t):  # round the end off behind the seed instead of a flat cut
        k = max(0.0, (t - 0.9) / 0.1)
        return 1 - 0.75 * k * k
    trail('TrailGlow', f, lambda t: width * 1.55 * (0.08 + 0.92 * t ** 1.3) * close(t), lambda t: 0.28 * t ** 1.4, rgb, 1.0)
    trail('TrailCore', f, lambda t: width * (0.05 + 0.95 * t ** 1.3) * close(t), lambda t: min(1, 0.95 * t ** 1.1 + 0.05), rgb, 1.6)
    return f


# ---------------------------------------------------------------- world: sky, grass, clouds, sun
GRASS_A, GRASS_B = (96, 222, 52), (70, 194, 38)  # Sunflower Fields, a touch brighter


def checker_mat(name, a, b, tile, far_fade=True):
    m, nt = new_mat(name)
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
    bsdf.inputs['Roughness'].default_value = 0.85
    tc = nt.nodes.new('ShaderNodeTexCoord')
    mp = nt.nodes.new('ShaderNodeMapping')
    mp.inputs['Scale'].default_value = (1 / tile, 1 / tile, 1 / tile)
    chk = nt.nodes.new('ShaderNodeTexChecker')
    chk.inputs['Scale'].default_value = 0.5
    chk.inputs['Color1'].default_value = (*lin(a), 1)
    chk.inputs['Color2'].default_value = (*lin(b), 1)
    nt.links.new(tc.outputs['Object'], mp.inputs['Vector'])
    nt.links.new(mp.outputs[0], chk.inputs['Vector'])
    col = chk.outputs['Color']
    if far_fade:
        cam = nt.nodes.new('ShaderNodeCameraData')
        mr = nt.nodes.new('ShaderNodeMapRange')
        mr.inputs['From Min'].default_value = 120
        mr.inputs['From Max'].default_value = 420
        mix = nt.nodes.new('ShaderNodeMix')
        mix.data_type = 'RGBA'
        mix.inputs['B'].default_value = (*lin([(x + y) / 2 for x, y in zip(a, b)]), 1)
        nt.links.new(cam.outputs['View Distance'], mr.inputs['Value'])
        nt.links.new(mr.outputs[0], mix.inputs['Factor'])
        nt.links.new(col, mix.inputs['A'])
        col = mix.outputs['Result']
    nt.links.new(col, bsdf.inputs['Base Color'])
    nt.links.new(bsdf.outputs[0], out.inputs[0])
    return m


def ground(tile=8.0, size=4000, a=None, b=None):
    me = bpy.data.meshes.new('Ground')
    h = size / 2
    me.from_pydata([(-h, -h, 0), (h, -h, 0), (h, h, 0), (-h, h, 0)], [], [(0, 1, 2, 3)])
    o = bpy.data.objects.new('Ground', me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(checker_mat('Grass', a or GRASS_A, b or GRASS_B, tile))
    return o


def sky(top=(52, 150, 245), horizon=(178, 225, 255)):
    w = bpy.data.worlds.new('Sky')
    bpy.context.scene.world = w
    try:
        w.use_nodes = True
    except Exception:
        pass
    nt = w.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new('ShaderNodeOutputWorld')
    tc = nt.nodes.new('ShaderNodeTexCoord')
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (*lin(horizon), 1)
    ramp.color_ramp.elements[1].position = 0.45
    ramp.color_ramp.elements[1].color = (*lin(top), 1)
    bg_cam = nt.nodes.new('ShaderNodeBackground')
    bg_cam.inputs[1].default_value = 1.0
    bg_light = nt.nodes.new('ShaderNodeBackground')
    bg_light.inputs[0].default_value = (0.78, 0.86, 1.0, 1)
    bg_light.inputs[1].default_value = 0.9
    lp = nt.nodes.new('ShaderNodeLightPath')
    mix = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(tc.outputs['Generated'], sep.inputs[0])
    nt.links.new(sep.outputs[2], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], bg_cam.inputs[0])
    nt.links.new(lp.outputs['Is Camera Ray'], mix.inputs[0])
    nt.links.new(bg_light.outputs[0], mix.inputs[1])
    nt.links.new(bg_cam.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])


def cloud(loc, s=1.0):
    root = empty('Cloud', loc)
    for (dx, dz, w, h) in ((0, 0, 9, 3.2), (-3.2, 1.4, 4.2, 3.2), (1.4, 2.2, 5, 3.6), (4.6, 0.6, 3.6, 2.4), (-5.4, -0.2, 3, 2)):
        b = box('Puff', (w, 3.6, h), (dx, 0, dz), (255, 255, 255), parent=root)
        try:
            b.visible_shadow = False
        except Exception:
            pass
    root.scale = (s,) * 3
    return root


def sun(direction=(0.45, 0.75, -0.75), energy=4.2):
    ld = bpy.data.lights.new('Sun', 'SUN')
    ld.energy = energy
    ld.angle = math.radians(4)
    o = bpy.data.objects.new('Sun', ld)
    bpy.context.scene.collection.objects.link(o)
    o.rotation_euler = Vector(direction).to_track_quat('-Z', 'Y').to_euler()
    # soft fill from the camera side so nothing goes dark
    fd = bpy.data.lights.new('Fill', 'SUN')
    fd.energy = 1.1
    fd.use_shadow = False if hasattr(fd, 'use_shadow') else None
    f = bpy.data.objects.new('Fill', fd)
    bpy.context.scene.collection.objects.link(f)
    f.rotation_euler = Vector((-0.5, 0.8, -0.35)).to_track_quat('-Z', 'Y').to_euler()


def blob_shadow(loc, radius, alpha=0.35):
    me = bpy.data.meshes.new('Blob')
    bm = bmesh.new()
    bmesh.ops.create_circle(bm, cap_ends=True, radius=radius, segments=40)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new('Blob', me)
    bpy.context.scene.collection.objects.link(o)
    o.location = (loc[0], loc[1], loc[2] + 0.03)
    o.scale = (1, 0.7, 1)
    m, nt = new_mat('BlobMat')
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    tc = nt.nodes.new('ShaderNodeTexCoord')
    grad = nt.nodes.new('ShaderNodeTexGradient')
    grad.gradient_type = 'SPHERICAL'
    mp = nt.nodes.new('ShaderNodeMapping')
    mp.inputs['Scale'].default_value = (1 / radius, 1 / radius, 1)
    mul = nt.nodes.new('ShaderNodeMath')
    mul.operation = 'MULTIPLY'
    mul.inputs[1].default_value = alpha
    dark = nt.nodes.new('ShaderNodeBsdfDiffuse')
    dark.inputs[0].default_value = (0.02, 0.06, 0.01, 1)
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    mix = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(tc.outputs['Object'], mp.inputs['Vector'])
    nt.links.new(mp.outputs[0], grad.inputs['Vector'])
    nt.links.new(grad.outputs['Fac'], mul.inputs[0])
    nt.links.new(mul.outputs[0], mix.inputs[0])
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(dark.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])
    try:
        m.surface_render_method = 'BLENDED'
    except Exception:
        pass
    me.materials.append(m)
    try:
        o.visible_shadow = False
    except Exception:
        pass
    return o


def jump_lines(center, spread, length, count=3, rgb=(255, 255, 255)):
    for i in range(count):
        x = center[0] + (i - (count - 1) / 2) * spread
        z0 = center[2] - abs(i - (count - 1) / 2) * length * 0.25
        trail('JumpLine', bezier((x, center[1], z0 - length), (x, center[1], z0 - length / 2), (x, center[1], z0)),
              lambda t: 0.04 + 0.16 * t, lambda t: 0.75 * t ** 1.5, rgb, 1.4, n=16, ring=8)


# ---------------------------------------------------------------- camera + render
def camera(loc, target, lens=28, shift=(0, 0)):
    cd = bpy.data.cameras.new('Cam')
    cd.lens = lens
    cd.shift_x, cd.shift_y = shift
    cd.clip_end = 5000
    c = bpy.data.objects.new('Cam', cd)
    bpy.context.scene.collection.objects.link(c)
    c.location = loc
    c.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.scene.camera = c
    return c


def render(name, res):
    scene = bpy.context.scene
    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items]
    scene.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in engines else 'BLENDER_EEVEE'
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.resolution_percentage = 25 if FAST else 100
    try:
        scene.eevee.taa_render_samples = 16 if FAST else 96
    except Exception:
        pass
    for attr, val in (('use_shadows', True), ('use_gtao', True), ('use_raytracing', False)):
        try:
            setattr(scene.eevee, attr, val)
        except Exception:
            pass
    try:
        scene.eevee.shadow_resolution_scale = 1.0
    except Exception:
        pass
    scene.view_settings.view_transform = 'Standard'
    try:
        scene.view_settings.look = 'None'
    except Exception:
        pass
    scene.view_settings.exposure = 0.0
    scene.render.image_settings.file_format = 'PNG'
    scene.render.filepath = str(OUTDIR / (name + ('_fast' if FAST else '') + '.png'))
    bpy.ops.render.render(write_still=True)
    print('WROTE', scene.render.filepath)


def reset():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.lights, bpy.data.cameras, bpy.data.worlds):
        for d in list(coll):
            if d.users == 0:
                coll.remove(d)
    global UNIT
    UNIT = None
    mats.clear()
    for m in list(bpy.data.materials):
        bpy.data.materials.remove(m)


def base_world(clouds, grass=None):
    reset()
    sky()
    ground(a=grass[0] if grass else None, b=grass[1] if grass else None)
    sun()
    for (loc, s) in clouds:
        cloud(loc, s)


# ---------------------------------------------------------------- scenes
def scene_giant():
    """Player launches a Golden Seed at a giant rare plant that leaps for it (like TFFA's T-rex shot)."""
    base_world([((-30, 150, 40), 1.5), ((36, 190, 58), 1.9), ((80, 140, 30), 1.1)])
    ppos = (-10.4, -6.8, 0)
    pl, hand = player(ppos, math.radians(48), 1.0)
    blob_shadow(ppos, 2.3, 0.3)
    root = make_plant('StormeyeSovereign', (8.5, 3, 0), math.radians(-32), 2.25)
    lift_plant(root, 1.8, math.radians(-7))
    blob_shadow((8.5, 3, 0), 5.2, 0.42)
    seed_at = Vector((-2.0, -6.5, 8.4))
    seed('Golden', seed_at, 2.0, (math.radians(26), math.radians(-18), math.radians(6)))
    throw_trail(hand + Vector((0.4, 0, 0.2)), seed_at - Vector((1.3, -0.3, 0.45)), 1.6, 0.8)
    camera((-0.5, -30, 5.0), (0.2, 0, 7.9), lens=28)
    render('thumb_1_giant_plant', (1920, 1080))


def scene_mystery():
    """The same throw at a black silhouette plant: 'what will I grow?'."""
    base_world([((-40, 160, 46), 1.7), ((42, 200, 56), 1.6), ((90, 150, 34), 1.2)])
    ppos = (-10.6, -7.0, 0)
    pl, hand = player(ppos, math.radians(48), 1.0)
    blob_shadow(ppos, 2.3, 0.3)
    root = make_plant('DreamcatcherDahlia', (8.5, 3, 0), math.radians(-28), 2.45, silhouette=True)
    lift_plant(root, 2.0, math.radians(-6))
    blob_shadow((8.5, 3, 0), 5.6, 0.45)
    seed_at = Vector((-2.6, -6.8, 8.0))
    seed('Crystal', seed_at, 2.0, (math.radians(22), math.radians(-18), math.radians(6)))
    throw_trail(hand + Vector((0.4, 0, 0.2)), seed_at - Vector((1.3, -0.3, 0.45)), 1.5, 0.8, (225, 245, 255))
    camera((-0.5, -30, 5.0), (0.2, 0, 7.9), lens=28)
    render('thumb_2_mystery_plant', (1920, 1080))


ZONES = [  # name, top A, top B, dirt (Config.Zones colours)
    ('Sunflower Fields', (96, 222, 52), (70, 194, 38), (139, 92, 52)),
    ('Cactus Desert', (255, 205, 118), (248, 185, 95), (230, 140, 75)),
    ('Frost Peaks', (248, 252, 255), (218, 236, 252), (165, 200, 235)),
    ('Lava Gardens', (150, 132, 140), (128, 112, 122), (120, 100, 110)),
    ('Candy Canyon', (255, 190, 222), (250, 168, 210), (190, 120, 90)),
]


def zone_block(i, x, top, w, d, zone):
    name, a, b, dirt = zone
    box('Dirt%d' % i, (w, d, top - 1.2), (x, 0, (top - 1.2) / 2), dirt)
    for k in range(3):  # dirt layers, lighter near the top (stud-style bands)
        box('Band%d' % k, (w + 0.04, d + 0.04, 0.5), (x, 0, top - 1.2 - 2.5 - k * 3.2), shade(dirt, -0.12))
    me = bpy.data.meshes.new('Top%d' % i)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new('Top%d' % i, me)
    bpy.context.scene.collection.objects.link(o)
    o.scale = (w + 0.3, d + 0.3, 1.2)
    o.location = (x, 0, top - 0.6)
    me.materials.append(checker_mat('Top%d' % i, a, b, 2.0, far_fade=False))
    # a lip hanging over the dirt, like the TFFA blocks
    for s in (-1, 1):
        box('Lip', (w + 0.3, 0.3, 0.9), (x, s * (d / 2 + 0.15), top - 1.5), a)
    box('LipF', (0.3, d + 0.3, 0.9), (x - w / 2 - 0.15, 0, top - 1.5), a)


def prop(kind, x, y, z):
    if kind == 'tree':
        box('Trunk', (1.2, 1.2, 4), (x, y, z + 2), (125, 80, 45))
        box('Leaves', (4.4, 4.4, 3.4), (x, y, z + 5.4), (80, 200, 60))
        box('Leaves2', (3, 3, 1.6), (x, y, z + 7.6), (100, 220, 75))
    elif kind == 'cactus':
        box('Cactus', (1.5, 1.5, 6), (x, y, z + 3), (70, 175, 70))
        box('ArmL', (1.2, 1.2, 1.1), (x - 1.3, y, z + 3), (70, 175, 70))
        box('ArmLUp', (1.1, 1.1, 2.2), (x - 1.9, y, z + 4.1), (70, 175, 70))
        box('ArmR', (1.2, 1.2, 1.1), (x + 1.3, y, z + 4.2), (70, 175, 70))
        box('ArmRUp', (1.1, 1.1, 1.6), (x + 1.9, y, z + 5.0), (70, 175, 70))
        box('Flower', (0.8, 0.8, 0.5), (x, y, z + 6.2), (255, 120, 150))
    elif kind == 'pine':
        box('PineTrunk', (1, 1, 1.6), (x, y, z + 0.8), (125, 80, 45))
        for k, (s, h) in enumerate(((4.6, 2.2), (3.4, 2), (2.2, 1.8), (1.1, 1.4))):
            zz = z + 1.6 + sum(hh for _, hh in ((4.6, 2.2), (3.4, 2), (2.2, 1.8))[:k]) + h / 2
            box('Pine', (s, s, h), (x, y, zz), (60, 165, 95))
            box('Snow', (s * 0.85, s * 0.85, 0.35), (x, y, zz + h / 2), (250, 252, 255))
    elif kind == 'lava':
        box('Rock', (3.4, 3, 2.2), (x, y, z + 1.1), (110, 96, 104))
        box('Rock2', (2, 2, 1.6), (x + 1.4, y + 0.6, z + 2.4), (124, 108, 116))
        box('Pool', (4.2, 4.6, 0.2), (x - 3.4, y - 2.6, z + 0.1), (255, 130, 40), 'Glow')
        box('Crack', (0.6, 0.35, 3.0), (x - 2.0, y - 7.2, z - 2.6), (255, 150, 50), 'Glow')
        box('Ember', (0.6, 0.6, 0.6), (x - 0.6, y - 1.2, z + 2.6), (255, 170, 60), 'Glow')
    elif kind == 'lolly':
        box('Stick', (0.4, 0.4, 4.6), (x, y, z + 2.3), (255, 255, 255))
        box('Candy', (3.2, 0.8, 3.2), (x, y, z + 5.6), (255, 110, 170))
        box('Swirl', (2.0, 0.85, 2.0), (x, y, z + 5.6), (255, 255, 255))
        box('Swirl2', (1.0, 0.9, 1.0), (x, y, z + 5.6), (255, 110, 170))


def gold_ring(loc, r):
    trail('Ring', lambda t: Vector(loc) + Vector((math.cos(t * math.tau) * r, math.sin(t * math.tau) * r, 0)),
          lambda t: 0.28, lambda t: 1.0, (255, 215, 40), 1.6, n=64, ring=8)
    trail('RingIn', lambda t: Vector(loc) + Vector((math.cos(t * math.tau) * r * 0.62, math.sin(t * math.tau) * r * 0.62, 0)),
          lambda t: 0.16, lambda t: 1.0, (255, 240, 140), 1.6, n=64, ring=8)


def scene_zones():
    """One throw arcing over five zones and landing by a rare plant (like TFFA's zone-arc shot)."""
    reset()
    sky()
    sun((0.35, 0.8, -0.8), 4.0)
    for (loc, s) in (((-30, 160, 60), 1.4), ((40, 180, 70), 1.8), ((-70, 200, 30), 1.2)):
        cloud(loc, s)
    g = ground(8)
    g.location.z = -0.01
    W, D = 12.0, 14.0
    tops = [16, 13, 11, 8.6, 6.6]
    for i, (zone, top) in enumerate(zip(ZONES, tops)):
        zone_block(i, i * W, top, W, D, zone)
    prop('tree', -3.6, 3.5, tops[0])
    prop('cactus', 1 * W - 2, 2.5, tops[1])
    prop('cactus', 1 * W + 3.4, 4.5, tops[1])
    prop('pine', 2 * W + 1, 3.0, tops[2])
    prop('pine', 2 * W - 3.2, 4.5, tops[2])
    prop('lava', 3 * W + 1.5, 2.5, tops[3])
    prop('lolly', 4 * W - 3.8, 4.5, tops[4])
    pl, hand = player((0.2, -2.5, tops[0]), math.radians(52), 1.6)
    blob_shadow((-1.0, -2.5, tops[0]), 3.2, 0.28)
    px = 4 * W + 1.2
    make_plant('ConfectionColossus', (px + 0.5, 1.0, tops[4]), math.radians(-22), 2.1)
    land = Vector((px - 1.6, -4.6, tops[4] + 0.05))
    gold_ring(land, 2.6)
    f = bezier(hand + Vector((0.6, 0, 0.3)), (W * 1.7, -3.5, 50), land + Vector((0, 0, 1.2)))
    trail('Arc', f, lambda t: 0.62, lambda t: min(1, 0.15 + t * 2.0), (255, 222, 40), 1.25, n=120, ring=12)
    seed_at = f(0.66) + Vector((0, -1.4, 0))
    seed('Golden', seed_at, 3.0, (math.radians(20), math.radians(40), math.radians(-8)))
    camera((W * 2 + 2.5, -66, 24), (W * 2 + 2.5, 0, 19.5), lens=35)
    render('thumb_3_zone_arc', (1920, 1080))


def scene_icon():
    """Square icon: a giant Genesis Bloom leaping for a Golden Seed."""
    base_world([((-24, 110, 40), 1.3), ((34, 140, 52), 1.5)])
    root = make_plant('GenesisBloom', (2.6, 2, 0), math.radians(-34), 2.2)
    lift_plant(root, 1.4, math.radians(-9))
    blob_shadow((2.6, 2, 0), 5.0, 0.42)
    seed_at = Vector((-3.3, -6.0, 10.2))
    seed('Golden', seed_at, 1.9, (math.radians(28), math.radians(-20), math.radians(8)))
    throw_trail(seed_at - Vector((10, -2.5, 4.4)), seed_at - Vector((1.3, -0.3, 0.45)), 0.9, 0.62)
    camera((-0.8, -14.2, 5.2), (0.1, 0, 8.6), lens=24)
    render('icon_launch_a_seed', (1024, 1024))


# ---------------------------------------------------------------- set 2: mutations, effects, more scenes
import colorsys
import random

FACE = {'Eye', 'Glint', 'Cheek', 'Brow', 'Mouth', 'Tongue', 'Tooth'}


def lum(rgb):
    return (0.3 * rgb[0] + 0.59 * rgb[1] + 0.11 * rgb[2]) / 255


def recolor(root, fn):
    """Repaints a plant's body (not its face) like the game's mutations. fn(rgb, slot, height01) -> (rgb, slot)."""
    bpy.context.view_layer.update()
    pid = root.name[len('Plant_'):]
    kids = list(root.children)
    zs = [o.matrix_world.translation.z for o in kids]
    lo, hi = min(zs), max(zs)
    for o in kids:
        n = o.name[len(pid) + 1:].split('.')[0]
        if n in FACE:
            continue
        parts = o.material_slots[0].material.name.split('_')
        rgb, slot = (int(parts[1]), int(parts[2]), int(parts[3])), parts[4].split('.')[0]
        h = (o.matrix_world.translation.z - lo) / max(1e-6, hi - lo)
        new_rgb, new_slot = fn(rgb, slot, h)
        o.material_slots[0].material = material([max(0, min(255, round(v))) for v in new_rgb], new_slot)


def gold_fn(rgb, slot, h):
    return shade((240, 170, 20), (lum(rgb) - 0.62) * 1.1), 'Gold'


def diamond_fn(rgb, slot, h):
    return shade((95, 200, 255), (lum(rgb) - 0.62) * 0.9), 'Gem'


def galaxy_fn(rgb, slot, h):
    return shade((60, 110, 240), (lum(rgb) - 0.55) * 0.8), 'Main'


def rainbow_fn(rgb, slot, h):
    r, g, b = colorsys.hsv_to_rgb((h * 0.62) % 1.0, 0.62, 1.0)
    return shade((r * 255, g * 255, b * 255), (lum(rgb) - 0.6) * 0.5), 'Main'


_orig_material = material


def material(rgb, slot='Main', key=None):  # adds the Gold and Gem looks
    k = key or (tuple(rgb), slot)
    if k in mats or slot not in ('Gold', 'Gem'):
        return _orig_material(rgb, slot, key)
    m, nt = new_mat('M_%d_%d_%d_%s' % (*rgb, slot))
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    b = nt.nodes.new('ShaderNodeBsdfPrincipled')
    nt.links.new(b.outputs[0], out.inputs[0])
    b.inputs['Base Color'].default_value = (*lin(rgb), 1)
    b.inputs['Emission Color'].default_value = (*lin(rgb), 1)
    if slot == 'Gold':
        b.inputs['Metallic'].default_value = 0.45
        b.inputs['Roughness'].default_value = 0.28
        b.inputs['Emission Strength'].default_value = 0.08
    else:
        b.inputs['Roughness'].default_value = 0.05
        b.inputs['Alpha'].default_value = 0.86
        b.inputs['Emission Strength'].default_value = 0.18
        try:
            m.surface_render_method = 'BLENDED'
        except Exception:
            pass
    mats[k] = m
    return m


def no_shadow(o):
    try:
        o.visible_shadow = False
    except Exception:
        pass
    return o


def star(loc, size, rgb=(255, 248, 190)):
    root = empty('Star', loc)
    for rot in ((0, 0, 0), (0, math.pi / 2, 0)):
        no_shadow(box('Ray', (size, 0.05, size * 0.14), (0, 0, 0), rgb, 'Glow', parent=root, rot=rot))
    for rot in ((0, math.pi / 4, 0), (0, -math.pi / 4, 0)):
        no_shadow(box('Ray2', (size * 0.5, 0.05, size * 0.1), (0, 0, 0), rgb, 'Glow', parent=root, rot=rot))
    return root


def sparkles(center, spread, n, seed_no, size=(0.8, 1.8), rgb=(255, 248, 190)):
    rng = random.Random(seed_no)
    for _ in range(n):
        star((center[0] + rng.uniform(-spread[0], spread[0]), center[1] + rng.uniform(-1, 1),
              center[2] + rng.uniform(-spread[1], spread[1])), rng.uniform(*size), rgb)


def coin(loc, r, rot):
    me = bpy.data.meshes.new('Coin')
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=r, radius2=r, depth=r * 0.3)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new('Coin', me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(material((255, 196, 40), 'Gold'))
    o.location = loc
    o.rotation_euler = rot
    inner = bpy.data.objects.new('CoinFace', me.copy())
    bpy.context.scene.collection.objects.link(inner)
    inner.data.materials[0] = material((255, 226, 110), 'Gold')
    inner.parent = o
    inner.scale = (0.68, 0.68, 1.12)
    return o


def coins(center, spread, n, seed_no, r=(0.6, 1.0)):
    rng = random.Random(seed_no)
    for _ in range(n):
        coin((center[0] + rng.uniform(-spread[0], spread[0]), center[1] + rng.uniform(-spread[1], spread[1]),
              center[2] + rng.uniform(-spread[2], spread[2])), rng.uniform(*r),
             (rng.uniform(0.6, 2.4), rng.uniform(-0.6, 0.6), rng.uniform(0, 3)))


def radial_mat(name, rgb, alpha, emit=1.6):
    m, nt = new_mat(name)
    out = nt.nodes.new('ShaderNodeOutputMaterial')
    tc = nt.nodes.new('ShaderNodeTexCoord')
    grad = nt.nodes.new('ShaderNodeTexGradient')
    grad.gradient_type = 'SPHERICAL'
    mul = nt.nodes.new('ShaderNodeMath')
    mul.operation = 'MULTIPLY'
    mul.inputs[1].default_value = alpha
    em = nt.nodes.new('ShaderNodeEmission')
    em.inputs[0].default_value = (*lin(rgb), 1)
    em.inputs[1].default_value = emit
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    mix = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(tc.outputs['Object'], grad.inputs['Vector'])
    nt.links.new(grad.outputs['Fac'], mul.inputs[0])
    nt.links.new(mul.outputs[0], mix.inputs[0])
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])
    try:
        m.surface_render_method = 'BLENDED'
    except Exception:
        pass
    return m


def disc_mesh(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def sunburst(loc, R, n=18, rgb=(255, 238, 140), alpha=0.75):
    """Alternating rays in a disc facing the camera (-Y), fading out from the middle."""
    verts, faces = [(0, 0, 0)], []
    for i in range(n):
        a0, a1 = (2 * i) * math.pi / n, (2 * i + 1) * math.pi / n
        verts += [(math.cos(a0), 0, math.sin(a0)), (math.cos(a1), 0, math.sin(a1))]
        faces.append((0, len(verts) - 2, len(verts) - 1))
    o = disc_mesh('Burst', verts, faces)
    o.data.materials.append(radial_mat('BurstMat', rgb, alpha))
    o.location = loc
    o.scale = (R, R, R)
    gv = [(0, 0, 0)] + [(math.cos(i * math.tau / 40), 0, math.sin(i * math.tau / 40)) for i in range(40)]
    gf = [(0, i + 1, (i + 1) % 40 + 1) for i in range(40)]
    g = disc_mesh('BurstGlow', gv, gf)
    g.data.materials.append(radial_mat('GlowMat', (255, 252, 220), 0.9, 1.4))
    g.location = Vector(loc) + Vector((0, -0.05, 0))
    g.scale = (R * 0.45,) * 3
    no_shadow(o)
    no_shadow(g)
    return o


CONFETTI = [(255, 90, 90), (255, 200, 40), (90, 210, 90), (70, 170, 255), (255, 140, 200), (255, 255, 255)]


def confetti(center, spread, n, seed_no):
    rng = random.Random(seed_no)
    for _ in range(n):
        no_shadow(box('Confetti', (rng.uniform(0.3, 0.6), 0.08, rng.uniform(0.18, 0.3)),
                      (center[0] + rng.uniform(-spread[0], spread[0]), center[1] + rng.uniform(-spread[1], spread[1]),
                       center[2] + rng.uniform(-spread[2], spread[2])),
                      rng.choice(CONFETTI), rot=(rng.uniform(0, 3), rng.uniform(0, 3), rng.uniform(0, 3))))


def candy(loc, rgb, rot, s=1.0):
    root = empty('Candy', loc)
    box('Sweet', (0.9, 0.62, 0.62), (0, 0, 0), rgb, parent=root)
    box('Stripe', (0.2, 0.64, 0.64), (0, 0, 0), WHITE, parent=root)
    for sd in (-1, 1):
        box('Wrap', (0.32, 0.7, 0.7), (sd * 0.62, 0, 0), shade(rgb, 0.4), parent=root, rot=(math.pi / 4, 0, 0))
    root.rotation_euler = rot
    root.scale = (s,) * 3
    return root


def pedestal(loc, w, h):
    box('Pedestal', (w, w, h), (loc[0], loc[1], loc[2] + h / 2), (245, 240, 228))
    box('PedTrim', (w + 0.3, w + 0.3, 0.35), (loc[0], loc[1], loc[2] + h - 0.1), (255, 200, 50), 'Gold')
    box('PedBase', (w + 0.4, w + 0.4, 0.4), (loc[0], loc[1], loc[2] + 0.2), (225, 218, 205))
    return (loc[0], loc[1], loc[2] + h + 0.08)


def fence(x0, x1, y0, y1, z=0.0):
    wood, dark = (205, 150, 95), (170, 118, 70)
    for (a, b, horiz) in (((x0, y0), (x1, y0), True), ((x0, y1), (x1, y1), True), ((x0, y0), (x0, y1), False), ((x1, y0), (x1, y1), False)):
        L = abs(b[0] - a[0]) if horiz else abs(b[1] - a[1])
        mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        for hz in (0.9, 1.9):
            box('Rail', (L, 0.3, 0.32) if horiz else (0.3, L, 0.32), (mid[0], mid[1], z + hz), wood)
        k = max(1, int(L / 4))
        for i in range(k + 1):
            t = i / k
            box('Post', (0.55, 0.55, 2.7), (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, z + 1.35), dark)


def balloon(loc, rgb):
    box('Balloon', (1.5, 1.5, 1.8), loc, rgb)
    box('BalloonTop', (1.0, 1.0, 0.3), (loc[0], loc[1], loc[2] + 1.0), rgb)
    box('Knot', (0.3, 0.3, 0.25), (loc[0], loc[1], loc[2] - 1.0), shade(rgb, -0.2))
    box('String', (0.06, 0.06, 3.0), (loc[0], loc[1], loc[2] - 2.6), WHITE)


def island(center, w, top_a, top_b, dirt):
    cx, cy, cz = center
    me = bpy.data.meshes.new('IslandTop')
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new('IslandTop', me)
    bpy.context.scene.collection.objects.link(o)
    o.scale = (w, w * 0.8, 1.4)
    o.location = (cx, cy, cz - 0.7)
    me.materials.append(checker_mat('IslandGrass', top_a, top_b, 2.0, far_fade=False))
    layers = ((0.92, 2.6), (0.7, 2.4), (0.46, 2.2), (0.24, 2.0))
    for k, (f, h) in enumerate(layers):
        zz = cz - 1.4 - sum(hh for _, hh in layers[:k]) - h / 2
        box('IslandDirt', (w * f, w * 0.8 * f, h), (cx, cy, zz), shade(dirt, -0.06 * k))


def throw_scene_base(grass=None, clouds=None):
    base_world(clouds or [((-30, 150, 40), 1.5), ((36, 190, 58), 1.9), ((80, 140, 30), 1.1)], grass)
    ppos = (-10.4, -6.8, 0)
    pl, hand = player(ppos, math.radians(48), 1.0)
    blob_shadow(ppos, 2.3, 0.3)
    return hand


def leaping_plant(pid, fn=None, scale=2.25, loc=(8.5, 3, 0), lift=1.8, silhouette=False):
    root = make_plant(pid, loc, math.radians(-32), scale, silhouette=silhouette)
    if fn:
        recolor(root, fn)
    lift_plant(root, lift, math.radians(-7))
    blob_shadow(loc, 2.3 * scale, 0.42)
    return root


def std_camera():
    camera((-0.5, -30, 5.0), (0.2, 0, 7.9), lens=28)


def thrown_seed(hand, tier, at=(-2.0, -6.5, 8.4), scale=2.0, rgb=(255, 255, 255)):
    at = Vector(at)
    seed(tier, at, scale, (math.radians(26), math.radians(-18), math.radians(6)))
    throw_trail(hand + Vector((0.4, 0, 0.2)), at - Vector((1.3, -0.3, 0.45)), 1.6, 0.8, rgb)


def scene_huge_gold():
    """A HUGE Gold mutant towers over the player, who looks up and points."""
    base_world([((-40, 170, 60), 1.8), ((50, 200, 80), 2.0)])
    ppos = (-7.5, -14, 0)
    player(ppos, math.radians(62), 1.0, pose='look')
    blob_shadow(ppos, 2.3, 0.3)
    root = make_plant('Grovefather', (5.5, 8, 0), math.radians(-24), 4.3)
    recolor(root, gold_fn)
    blob_shadow((5.5, 8, 0), 11, 0.35)
    sunburst((5.5, 16, 19), 34, 20, (255, 250, 210), 0.38)
    sparkles((5.5, 3, 16), (13, 12), 16, 4, (1.0, 2.4))
    coins((5.5, 2, 6), (12, 3, 4), 10, 4)
    camera((-1.5, -34, 1.6), (0.5, 0, 12.5), lens=22)
    render('thumb_4_huge_gold_plant', (1920, 1080))


def scene_diamond():
    hand = throw_scene_base()
    leaping_plant('DiamondDahlia', diamond_fn)
    sparkles((8.5, 0, 9), (8, 8), 14, 5, (0.8, 1.8), (220, 250, 255))
    thrown_seed(hand, 'Crystal', rgb=(220, 245, 255))
    std_camera()
    render('thumb_5_diamond_plant', (1920, 1080))


def rainbow_arc(center, R, width=1.2):
    cols = [(255, 90, 90), (255, 165, 60), (255, 230, 70), (110, 220, 90), (80, 170, 255), (120, 130, 255)]
    for i, c in enumerate(cols):
        r = R - i * width * 1.6
        trail('RainbowBand', lambda t, r=r: Vector(center) + Vector((math.cos(math.pi * t) * r, 0, math.sin(math.pi * t) * r)),
              lambda t: width, lambda t: 0.85, c, 1.0, n=80, ring=8)


def scene_rainbow():
    hand = throw_scene_base(clouds=[((-36, 160, 46), 1.6), ((70, 150, 30), 1.2)])
    rainbow_arc((14, 120, -6), 70, 3.4)
    leaping_plant('CradleOfLife', rainbow_fn)
    sparkles((8.5, 0, 9), (8, 8), 10, 6)
    thrown_seed(hand, 'Golden')
    std_camera()
    render('thumb_6_rainbow_plant', (1920, 1080))


def scene_galaxy():
    hand = throw_scene_base()
    leaping_plant('NebulaNautilus', galaxy_fn)
    sparkles((8.5, 0, 9.5), (7.5, 8.5), 22, 7, (0.6, 1.6), (255, 255, 235))
    sparkles((8.5, -2, 9.5), (6, 7), 10, 8, (0.4, 0.9), (150, 220, 255))
    thrown_seed(hand, 'Crystal', rgb=(210, 235, 255))
    std_camera()
    render('thumb_7_galaxy_plant', (1920, 1080))


def scene_volley():
    """Four seeds at four plants, each rarer and bigger than the last."""
    base_world([((-30, 170, 50), 1.6), ((60, 210, 70), 2.0)])
    ppos = (-12, -9, 0)
    pl, hand = player(ppos, math.radians(55), 1.0)
    blob_shadow(ppos, 2.3, 0.3)
    lineup = [('FirstleafSprout', 'Plain', (-4, -1, 0), 1.6), ('DonutDaisy', 'Sprout', (3, 2, 0), 2.0),
              ('LollipopLaird', 'Golden', (10.5, 5, 0), 2.4), ('GenesisBloom', 'Crystal', (19, 8, 0), 2.9)]
    for i, (pid, tier, loc, sc) in enumerate(lineup):
        root = make_plant(pid, loc, math.radians(-30), sc)
        lift_plant(root, 0.6 + i * 0.4, math.radians(-5))
        blob_shadow(loc, 2.3 * sc, 0.38)
        target = Vector(loc) + Vector((-3.2 - i * 0.5, -2.0, 8 + i * 2.4))
        seed(tier, target, 1.4 + i * 0.25, (math.radians(20), math.radians(-12 - i * 6), math.radians(18)))
        throw_trail(hand + Vector((0.4, 0, 0.2)), target - Vector((0.9 + i * 0.15, -0.2, 0.3)), 2 + i * 1.6, 0.5 + i * 0.08)
    camera((0.0, -32, 6), (1.0, 0, 9.5), lens=26)
    render('thumb_8_seed_volley', (1920, 1080))


def scene_garden():
    """The player cheers in front of a garden of rare plants while coins fly up."""
    base_world([((-40, 170, 50), 1.6), ((50, 190, 64), 1.8)])
    box('Soil', (34, 16, 0.4), (0, 9, 0.2), (150, 105, 62))
    for i in range(6):
        box('SoilRow', (34, 1.0, 0.45), (0, 2.5 + i * 2.6, 0.24), (128, 88, 52))
    fence(-17.5, 17.5, 0.6, 17.5)
    garden = [('StormeyeSovereign', (-12, 11)), ('DreamcatcherDahlia', (-6, 7)), ('GenesisBloom', (0, 12)),
              ('ConfectionColossus', (6, 7)), ('CradleOfLife', (12, 11))]
    for pid, (x, y) in garden:
        root = make_plant(pid, (x, y, 0.4), math.radians(-8 if x > 0 else 8), 1.75)
        if pid == 'GenesisBloom':
            recolor(root, gold_fn)
    ppos = (-10.5, -4.5, 0)
    player(ppos, math.radians(22), 1.25, pose='cheer')
    blob_shadow(ppos, 2.8, 0.3)
    coins((0, 2, 12), (17, 4, 5), 22, 9, (0.6, 1.1))
    sparkles((0, 4, 13), (16, 5), 10, 9)
    camera((0, -29, 6.5), (0, 4, 9.0), lens=24)
    render('thumb_9_garden_flex', (1920, 1080))


def scene_reveal():
    """The seed lands and a rare plant bursts out of the ground."""
    base_world([((-40, 170, 50), 1.6), ((60, 200, 66), 1.8)])
    ppos = (-11, -8, 0)
    player(ppos, math.radians(40), 1.0, pose='shock')
    blob_shadow(ppos, 2.3, 0.3)
    loc = (7, 4, 0)
    for k, (w, h) in enumerate(((9, 0.8), (6.5, 0.8), (4, 0.6))):
        box('Mound', (w, w * 0.8, h), (loc[0], loc[1], 0.4 + k * 0.7), (150, 102, 60) if k % 2 == 0 else (128, 88, 52))
    for sd, (dx, dz) in enumerate(((-4.5, 3.5), (4.8, 4.5), (-2.5, 6), (3.2, 7.5), (-5.5, 7.2))):
        box('Clod', (0.9, 0.9, 0.9), (loc[0] + dx, loc[1] - 2, dz), (150, 102, 60), rot=(sd, sd * 0.7, 0))
    sunburst((loc[0], loc[1] + 6, 10), 26, 18, (255, 236, 130), 0.7)
    root = make_plant('SunseedSovereign', loc, math.radians(-26), 2.3)
    lift_plant(root, 2.8, math.radians(-4))
    confetti((loc[0], loc[1] - 2, 11), (11, 4, 8), 70, 10)
    sparkles((loc[0], loc[1] - 3, 11), (10, 8), 12, 10)
    std_camera()
    render('thumb_10_reveal_burst', (1920, 1080))


def scene_three_mysteries():
    """Three secret plants on pedestals, small to huge, and the throw aims at the biggest."""
    hand = throw_scene_base()
    spots = [('FirstleafSprout', (-0.5, 9, 0), 2.2, 1.0), ('TornadoTulip', (6.5, 9, 0), 3.4, 1.55), ('StormeyeSovereign', (15, 9, 0), 4.6, 2.0)]
    for pid, loc, h, sc in spots:
        top = pedestal(loc, 2.2 * sc, h)
        make_plant(pid, top, math.radians(-20), sc, silhouette=True)
    sparkles((15, 6, 14), (5, 6), 8, 11)
    thrown_seed(hand, 'Golden', at=(-1.0, -6.0, 9.6))
    camera((1.5, -31, 5.5), (2.5, 0, 9.0), lens=28)
    render('thumb_11_three_mysteries', (1920, 1080))


def scene_sky_island():
    """A huge throw up to a floating Sky Garden island."""
    base_world([((-30, 120, 20), 1.6), ((20, 90, 26), 1.3), ((50, 140, 40), 1.8), ((0, 60, 34), 0.9)])
    ppos = (-12, -12, 0)
    pl, hand = player(ppos, math.radians(42), 1.0)
    blob_shadow(ppos, 2.3, 0.3)
    ic = (6, 4, 17)
    island(ic, 22, GRASS_A, GRASS_B, (150, 100, 58))
    make_plant('Cloudcot', (ic[0] + 3, ic[1] + 2, ic[2]), math.radians(-28), 2.7)
    for (dx, c) in ((-6, (255, 110, 120)), (-4.2, (110, 190, 255)), (5.8, (255, 210, 70))):
        balloon((ic[0] + dx * 1.3, ic[1] - 3, ic[2] + 9 + abs(dx) * 0.4), c)
    target = Vector((ic[0] - 6.5, ic[1] - 6.5, ic[2] + 8.5))
    f = bezier(hand + Vector((0.4, 0, 0.2)), (-9, -8, 30), target)
    trail('SkyArc', f, lambda t: 0.1 + 0.55 * t, lambda t: min(1, 0.1 + t * 1.4), (255, 255, 255), 1.5, n=100)
    seed('Golden', target + Vector((0.6, 0, 0.4)), 2.2, (math.radians(20), math.radians(10), math.radians(-30)))
    camera((-4, -36, 1.5), (1, 0, 14.5), lens=24)
    render('thumb_12_sky_island', (1920, 1080))


def scene_candy_rain():
    """Candy Rain weather: sweets fall over pink Candy Canyon as a candy plant leaps for the seed."""
    hand = throw_scene_base(grass=((255, 190, 222), (250, 168, 210)))
    leaping_plant('DonutDaisy', None, 2.5)
    rng = random.Random(12)
    cols = [(255, 110, 170), (110, 200, 255), (255, 210, 70), (130, 225, 120), (255, 150, 90)]
    for _ in range(46):
        loc = Vector((rng.uniform(-22, 26), rng.uniform(-8, 18), rng.uniform(4, 26)))
        candy(loc, rng.choice(cols), (rng.uniform(0, 3), rng.uniform(0, 3), rng.uniform(0, 3)), rng.uniform(1.0, 1.7))
        trail('Fall', bezier(loc + Vector((0, 0, 2.6)), loc + Vector((0, 0, 1.6)), loc + Vector((0, 0, 0.6))),
              lambda t: 0.05 + 0.12 * t, lambda t: 0.6 * t, (255, 255, 255), 1.2, n=8, ring=6)
    for (x, y) in ((-17, 6), (20, 10), (-4, 14)):
        prop('lolly', x, y, 0)
    thrown_seed(hand, 'Candy', rgb=(255, 235, 245))
    std_camera()
    render('thumb_13_candy_rain', (1920, 1080))


SCENES = {'giant': scene_giant, 'mystery': scene_mystery, 'zones': scene_zones, 'icon': scene_icon,
          'gold': scene_huge_gold, 'diamond': scene_diamond, 'rainbow': scene_rainbow, 'galaxy': scene_galaxy,
          'volley': scene_volley, 'garden': scene_garden, 'reveal': scene_reveal, 'mysteries': scene_three_mysteries,
          'sky': scene_sky_island, 'candy': scene_candy_rain}
for key, fn in SCENES.items():
    if ONLY and key not in ONLY:
        continue
    fn()
