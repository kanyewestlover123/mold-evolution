"""S24: the small voxel props the new mutations put on plants, authored in Blender.

Run:  blender --background --python tools/s24_blender_props.py
Writes:
  src/ReplicatedStorage/MutationArtData.lua   pieces per prop (size, position, yaw, colour slot)
  References/Images/S24/mutation_props.png    one render per prop, to look at before wiring in

Every prop is a handful of blocks (they count against Config.PlantArt.MaxParts) and is
measured from the Blender objects, never typed by hand. Sizes are in studs at plant scale 1;
y = 0 is the prop's centre. Colour slots index the prop's colour list in Config.MutationLooks.
"""
import json
import math
import os
from pathlib import Path

import bpy

R = Path(__file__).resolve().parents[1]
OUT_LUA = R / 'src' / 'ReplicatedStorage' / 'MutationArtData.lua'
IMG = R.parents[1] / 'References' / 'Images' / 'S24'
IMG.mkdir(parents=True, exist_ok=True)
TMP = R / 'build' / 's24_props'
TMP.mkdir(parents=True, exist_ok=True)

# preview colours only (the game colours come from Config.MutationLooks by slot)
PREVIEW = {
    'Gem': [(0.82, 0.96, 1.0), (0.55, 0.86, 1.0), (0.37, 0.74, 0.96)],
    'Flower': [(1.0, 0.59, 0.76), (1.0, 0.80, 0.24)],
    'Star': [(1.0, 0.96, 0.67)],
    'Sprinkle': [(1.0, 0.35, 0.59)],
}

# (name, size xyz, position xyz, yaw degrees, colour slot). Blender is Z-up; the
# export swaps to Roblox Y-up: (x, y, z)_blender -> (x, z, -y)_roblox.
PROPS = {
    # a brilliant-cut diamond out of five stacked blocks, turned 45 degrees so it reads as a gem
    'Gem': [
        ('Table', (0.55, 0.55, 0.14), (0, 0, 0.56), 45, 0),
        ('Crown', (0.95, 0.95, 0.28), (0, 0, 0.35), 45, 0),
        ('Girdle', (1.15, 1.15, 0.2), (0, 0, 0.11), 45, 1),
        ('Pavilion', (0.78, 0.78, 0.36), (0, 0, -0.17), 45, 2),
        ('Tip', (0.34, 0.34, 0.34), (0, 0, -0.5), 45, 2),
    ],
    # a blocky flower: one square petal plate turned 45 degrees and a raised centre
    'Flower': [
        ('Petals', (1.0, 1.0, 0.22), (0, 0, 0), 45, 0),
        ('Centre', (0.46, 0.46, 0.3), (0, 0, 0.12), 0, 1),
    ],
    # a star block turned on a corner
    'Star': [
        ('Star', (1.0, 1.0, 1.0), (0, 0, 0), 45, 0),
    ],
    # one candy sprinkle (a little rounded rod)
    'Sprinkle': [
        ('Rod', (0.33, 1.0, 0.33), (0, 0, 0), 0, 0),
    ],
}


def clear():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for block in (bpy.data.meshes, bpy.data.materials):
        for d in list(block):
            block.remove(d)


def material(rgb):
    m = bpy.data.materials.new('m')
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*rgb, 1)
    bsdf.inputs['Roughness'].default_value = 0.45
    return m


def build(name):
    objs = []
    for (piece, size, pos, yaw, slot) in PROPS[name]:
        bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
        o = bpy.context.active_object
        o.name = piece
        o.scale = size
        o.rotation_euler = (0, 0, math.radians(yaw))
        o.data.materials.append(material(PREVIEW[name][min(slot, len(PREVIEW[name]) - 1)]))
        o['slot'] = slot
        objs.append(o)
    return objs


def measure(objs):
    """Read every piece back from Blender (applied scale and rotation), in Roblox axes."""
    bpy.context.view_layer.update()
    out = []
    for o in objs:
        sx, sy, sz = o.scale
        x, y, z = o.location
        out.append({
            'name': o.name,
            'size': [round(sx, 4), round(sz, 4), round(sy, 4)],
            'pos': [round(x, 4), round(z, 4), round(-y, 4)],
            'yaw': round(math.degrees(o.rotation_euler.z), 3),
            'slot': int(o['slot']),
        })
    return out


def render(name, path):
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'
    scene.render.resolution_x = scene.render.resolution_y = 360
    scene.render.film_transparent = False
    scene.view_settings.view_transform = 'Standard'
    world = bpy.data.worlds.new('w') if not scene.world else scene.world
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes['Background'].inputs[0].default_value = (0.86, 0.93, 1.0, 1)
    world.node_tree.nodes['Background'].inputs[1].default_value = 0.55
    bpy.ops.object.light_add(type='SUN', location=(3, -3, 6))
    bpy.context.active_object.data.energy = 4
    bpy.ops.object.camera_add(location=(2.3, -2.3, 1.7))
    cam = bpy.context.active_object
    cam.location = (2.7, -1.2, 1.5)
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = 2.0
    direction = -cam.location
    cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    scene.camera = cam
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


data = {}
for name in PROPS:
    clear()
    objs = build(name)
    data[name] = measure(objs)
    render(name, TMP / (name + '.png'))

lines = [
    '--!strict',
    '-- GENERATED by tools/s24_blender_props.py (Blender). Do not edit by hand: change the',
    '-- script and run it again. S24 mutation props: pieces per prop, studs at plant scale 1,',
    '-- y = 0 at the prop centre, yaw in degrees, slot = colour index in Config.MutationLooks.',
    'return {',
]
for name, pieces in data.items():
    lines.append('\t%s = {' % name)
    for p in pieces:
        lines.append('\t\t{ name = "%s", size = { %s }, pos = { %s }, yaw = %s, slot = %d },' % (
            p['name'], ', '.join(str(v) for v in p['size']), ', '.join(str(v) for v in p['pos']), p['yaw'], p['slot'] + 1))
    lines.append('\t},')
lines.append('}')
OUT_LUA.write_text('\n'.join(lines) + '\n', encoding='utf-8')
(TMP / 'props.json').write_text(json.dumps(data, indent=1))
print('S24_PROPS_OK', {k: len(v) for k, v in data.items()})
