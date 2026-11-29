"""Author block assets in Blender; export exact cuboids for Roblox, no upload dependency."""
import bpy, math, json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets'/'s10'; OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
assets={}; mats={}
palette={'Wood':(139,91,48),'Leaf':(91,191,54),'Lime':(157,229,68),'Pink':(245,132,186),'Cream':(255,231,146),'Gold':(255,188,52),'Ink':(44,49,58),'Blue':(57,170,229),'White':(250,249,241)}
def box(asset,name,size,at,color,tilt=0):
    # Roblox Y-up, front -Z -> Blender Z-up, front +Y.
    bpy.ops.mesh.primitive_cube_add(size=1,location=(at[0],-at[2],at[1]))
    o=bpy.context.object; o.name=asset+'_'+name; o.dimensions=(size[0],size[2],size[1]); o.rotation_euler[1]=-tilt
    if color not in mats:
        m=bpy.data.materials.new(color); m.diffuse_color=(*[v/255 for v in palette[color]],1)
        m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=m.diffuse_color
        m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.65; mats[color]=m
    o.data.materials.append(mats[color]); o['asset']=asset
    assets.setdefault(asset,[]).append({'name':name,'size':size,'at':at,'rgb':palette[color],'tilt':tilt})
def tree():
    a='BlossomTree'; box(a,'Trunk',(1.8,8,1.8),(0,4,0),'Wood')
    for side in [-1,1]: box(a,'Branch',(3.4,.9,.9),(side*1.6,6.7,0),'Wood',side*.5)
    for x,y,z,s in [(-3,8,0,4.8),(3,8.5,.2,4.6),(0,10,0,5.5),(0,8.3,-2.2,4.7),(0,8.5,2.2,4.5)]:
        box(a,'Crown',(s,2.7,s),(x,y,z),'Pink')
        box(a,'SunlitCrown',(s*.75,.65,s*.75),(x,y+1.65,z),'Cream')
    for x in [-.7,.7]: box(a,'Root',(1.9,.5,2.5),(x,.25,0),'Wood',x*.1)
def planter():
    a='FlowerBox'; box(a,'Box',(5,.8,2.4),(0,.4,0),'Wood'); box(a,'Soil',(4.5,.15,1.9),(0,.87,0),'Ink')
    for x in [-1.5,0,1.5]:
        box(a,'Stem',(.25,1.7,.25),(x,1.65,0),'Leaf')
        box(a,'Flower',(.8,.8,.35),(x,2.5,-.1),'Gold')
        for dx,dy in [(0,.65),(.65,0),(0,-.65),(-.65,0)]: box(a,'Petal',(.6,.6,.32),(x+dx,2.5+dy,0),'Cream')
        box(a,'Leaf',(.85,.16,.5),(x+.35,1.65,0),'Lime',.4)
def monument():
    a='SeedMonument'
    for size,y,c in [((5,.6,5),.3,'Ink'),((4.4,.5,4.4),.85,'Cream'),((3.5,1.2,3.5),1.7,'Gold')]: box(a,'Plinth',size,(0,y,0),c)
    for size,y in [((1.8,1.1,1.8),2.8),((2.8,2.2,2.8),4.4),((2,1.1,2),6.05)]:box(a,'Seed',size,(0,y,0),'Gold')
    box(a,'SproutStem',(.4,1.7,.4),(0,7.2,0),'Leaf')
    for side in [-1,1]:box(a,'SproutLeaf',(2,.4,1.1),(side*.85,7.7,0),'Lime',side*.4)
    for side in [-1,1]:box(a,'SeedSeam',(.12,2.5,.18),(side*.8,4.3,-1.43),'Cream')
tree();planter();monument()
palette.update({'Brown':(150,91,47),'Tan':(245,205,132),'Purple':(99,59,173),'Magenta':(242,137,235),'Cyan':(128,231,245)})
for tier,col,trim in [('Plain','Brown','Tan'),('Sprout','Leaf','Lime'),('Golden','Gold','Cream'),('Crystal','Blue','Cyan'),('Cosmic','Purple','Magenta')]:
    a='Seed'+tier
    box(a,'Core',(.66,.62,.82),(0,0,0),col)
    for name,sz,at in [('Back',(.5,.48,.28),(0,0,-.51)),('Tip',(.48,.45,.32),(0,-.02,.54)),('TipPoint',(.24,.24,.18),(0,-.02,.78))]: box(a,name,sz,at,col)
    for side in [-1,1]:
        box(a,'ShellSeam',(.07,.06,1.18),(side*.19,.34,.08),trim)
        box(a,'SideFacet',(.1,.36,.7),(side*.36,0,.02),trim,side*.18)
    if tier=='Sprout':
        box(a,'Stem',(.12,.4,.12),(0,.51,-.1),'Leaf')
        for side in [-1,1]: box(a,'Leaf',(.42,.12,.28),(side*.2,.72,-.1),'Lime',side*.4)
    if tier=='Golden':
        for side in [-1,1]:
            box(a,'Laurel',(.14,.62,.2),(side*.43,.25,-.2),'Cream',side*-.4)
            box(a,'LaurelTip',(.26,.14,.22),(side*.47,.5,-.2),'Gold',side*-.4)
        box(a,'Crest',(.32,.32,.08),(0,.05,-.7),'Cream',math.pi/4)
    if tier=='Crystal':
        for k in range(5):
            x=(k-2)*.17
            box(a,'Facet',(.18,.45+(.25 if k==2 else 0),.19),(x,.42,-.1+(k%2)*.22),'Cyan',(k-2)*-.18)
    if tier=='Cosmic':
        for k in range(12):
            ang=k*math.tau/12
            box(a,'Orbit',(.18,.32,.12),(math.cos(ang)*.69,math.sin(ang)*.69,-.03),'Magenta',ang-math.pi/2)
        for side in [-1,1]:
            box(a,'StarPoint',(.17,.55,.15),(side*.53,.43,.32),'Cream',side*.65)
        box(a,'StarCrest',(.27,.27,.12),(0,.02,-.71),'Gold',math.pi/4)
# Plant accessories use semantic palette values when transferred to Config.
for side in [-1,1]:
    box('PlantFinish','RootToe',(.44,.22,.46),(side*.5,.12,-.53),'Wood')
    box('PlantFinish','LeafVein',(.85,.07,.08),(side*1.13,1.69,-.35),'Lime',side*.45)
    box('PlantFinish','Brow',(.47,.11,.13),(side*.48,3.91,-.84),'Ink',side*-.14)
box('PlantFinish','SmileTip',(.11,.18,.1),(-.25,3.01,-.84),'Ink',-.3)
box('PlantFinish','SmileTip',(.11,.18,.1),(.25,3.01,-.84),'Ink',.3)
(OUT/'blocks.json').write_text(json.dumps(assets,indent=2))
# Asset contact sheet scene: four models spaced apart, matching exported geometry.
for o in bpy.data.objects:
    index=list(assets).index(o['asset'])
    if o['asset'].startswith('Seed') and o['asset']!='SeedMonument':
        o.location*=4; o.scale*=4; o.location.x+=(index-3)*8; o.location.y-=12; o.location.z+=3
    else:o.location.x+=index*15
world=bpy.context.scene.world;world.color=(.7,.8,.9)
bpy.ops.object.light_add(type='AREA',location=(12,-10,22));bpy.context.object.data.energy=2600;bpy.context.object.data.shape='DISK';bpy.context.object.data.size=14
bpy.ops.object.camera_add(location=(31,-35,25));cam=bpy.context.object
from mathutils import Vector
cam.rotation_euler=(Vector((22,-4,4))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=62
scene=bpy.context.scene;scene.camera=cam;scene.render.engine='CYCLES';scene.cycles.samples=24
scene.render.resolution_x=1400;scene.render.resolution_y=650;scene.render.resolution_percentage=100
scene.world.use_nodes=True;scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.72,.82,.92,1);scene.world.node_tree.nodes['Background'].inputs[1].default_value=.8
scene.render.image_settings.file_format='PNG';scene.render.filepath=str(OUT/'Blender asset sheet.png')
scene.view_settings.view_transform='Standard'
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'S10 block garden.blend'));bpy.ops.render.render(write_still=True)
print('S10_EXPORT_OK', {k:len(v) for k,v in assets.items()})
