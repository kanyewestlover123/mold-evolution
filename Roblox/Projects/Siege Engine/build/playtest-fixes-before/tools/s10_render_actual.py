"""Render actual exported Roblox part geometry in Blender for offline visual QA."""
import bpy,json,math
from pathlib import Path
from mathutils import Matrix,Vector
R=Path(__file__).resolve().parents[1]
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
mesh=bpy.data.meshes.new('Shared Roblox cube');mesh.from_pydata([(-.5,-.5,-.5),(-.5,-.5,.5),(-.5,.5,-.5),(-.5,.5,.5),(.5,-.5,-.5),(.5,-.5,.5),(.5,.5,-.5),(.5,.5,.5)],[],[(0,4,6,2),(1,3,7,5),(0,1,5,4),(2,6,7,3),(0,2,3,1),(4,5,7,6)]);mesh.update()
mats={};C=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
def load(kind):
 collection=bpy.data.collections.new(kind);bpy.context.scene.collection.children.link(collection)
 for i,p in enumerate(json.loads((R/f'build/s10-{kind}-geometry.json').read_text())):
  key=tuple(round(c,3) for c in p['color'])
  if key not in mats:
   m=bpy.data.materials.new(str(key));m.diffuse_color=(*key,1);m.use_nodes=True;m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(*key,1);mats[key]=m
  o=bpy.data.objects.new(p['name'],mesh);collection.objects.link(o)
  cf=p['cf'];o.location=(cf[0],-cf[2],cf[1]);rot=Matrix((cf[3:6],cf[6:9],cf[9:12]));o.rotation_euler=(C@rot@C.inverted()).to_euler()
  x,y,z=p['size'];o.scale=(x,z,y)
  o.data=mesh.copy();o.data.materials.append(mats[key])
 return collection
hub=load('hub');seeds=load('seed');seeds.hide_render=True
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=16
scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.65,.81,1,1);scene.world.node_tree.nodes['Background'].inputs[1].default_value=.75
bpy.ops.object.light_add(type='SUN',location=(40,-40,100));bpy.context.object.rotation_euler=(.4,-.3,-.5);bpy.context.object.data.energy=2.2
bpy.ops.object.camera_add();cam=bpy.context.object;scene.camera=cam;cam.data.type='PERSP';cam.data.lens=25
def render(name,position,target,ortho=None):
 cam.location=position;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
 if ortho:cam.data.type='ORTHO';cam.data.ortho_scale=ortho
 scene.render.resolution_x=1440;scene.render.resolution_y=900;scene.render.resolution_percentage=100
 scene.render.image_settings.file_format='PNG';scene.render.filepath=str(R/'build'/name);scene.view_settings.view_transform='Standard'
 bpy.ops.render.render(write_still=True)
render('s10-actual-hub.png',(100,160,97),(0,60,20))
hub.hide_render=True;seeds.hide_render=False
render('s10-actual-seeds.png',(18,-26,19),(16,0,3),43)
bpy.ops.wm.save_as_mainfile(filepath=str(R/'assets/s10/S10 actual game geometry.blend'))
print('ACTUAL_GEOMETRY_RENDER_OK')
