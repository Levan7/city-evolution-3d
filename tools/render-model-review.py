import bpy,math,json
from mathutils import Vector
from pathlib import Path
import sys
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
root=Path(__file__).resolve().parents[1]
src=json.load(open('/tmp/ce_meshes.json'))
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene
scene.render.engine='CYCLES';scene.cycles.samples=42;scene.cycles.use_denoising=False
scene.world.color=(.36,.39,.42);scene.view_settings.view_transform='Standard'
scene.render.resolution_x=1400;scene.render.resolution_y=950;scene.render.resolution_percentage=100
d=root/'game/assets/materials'
mats={};meshes={}
def srgb(x):return ((x+.055)/1.055)**2.4 if x>.04045 else x/12.92
def mat(c):
 c=tuple(round(x,3) for x in c)
 if c in mats:return mats[c]
 m=bpy.data.materials.new('Color '+str(c));m.use_nodes=True
 n=m.node_tree.nodes;p=n.get('Principled BSDF');q=tuple(srgb(x) for x in c[:3])+(1,)
 p.inputs['Base Color'].default_value=q;p.inputs['Roughness'].default_value=.89
 a=c[3]; t='grass' if .9<a<.96 else 'slate' if .8<a<.88 else 'brick' if .69<a<.78 else 'terracotta' if .59<a<.69 else 'cobbles' if .4<a<.49 else 'wood' if .29<a<.39 else None
 if t:
  tex=n.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(d/(t+'.png')),check_existing=True);tex.projection='BOX';tex.projection_blend=.1
  coord=n.new('ShaderNodeTexCoord');m.node_tree.links.new(coord.outputs['Object'],tex.inputs['Vector'])
  mix=n.new('ShaderNodeMixRGB');mix.blend_type='MIX' if t=='grass' else 'MULTIPLY';mix.inputs[0].default_value=.60 if t=='grass' else .25;mix.inputs[1].default_value=q;m.node_tree.links.new(tex.outputs['Color'],mix.inputs[2]);m.node_tree.links.new(mix.outputs[0],p.inputs['Base Color'])
 mats[c]=m;return m
def obj(id,x,z,span=1,ang=0,y=0):
 if id not in meshes:
  a=src[str(id)];verts=[(v[0],-v[2],v[1]) for v in a['vertices']];ix=a['indices'];faces=[(ix[i],ix[i+2],ix[i+1]) for i in range(0,len(ix),3)]
  mesh=bpy.data.meshes.new(str(id));mesh.from_pydata(verts,[],faces);mesh.update()
  sl={}
  for p in mesh.polygons:
   c=tuple(round(v,3) for v in a['colors'][p.vertices[0]])
   if c not in sl:sl[c]=len(sl);mesh.materials.append(mat(c))
   p.material_index=sl[c]
  meshes[id]=mesh
 ob=bpy.data.objects.new('Model '+str(id),meshes[id]);bpy.context.collection.objects.link(ob);ob.location=(x,-z,y);ob.scale=(span,span,span);ob.rotation_euler.z=ang
 return ob
for x in range(-15,16):
 for z in range(-15,16):obj(0,x,z)
for x in range(-15,16):obj(7,x,0)
for z in range(-15,16):
 if z: obj(7,0,z,ang=math.pi/2)
obj(1111,0,0,y=.001)
for id,x,z in [(14,-2.5,2.5),(1140,2.5,2.5),(1141,-2.5,-2.5),(1150,2.5,-2.5),(5,-2.5,-6.5)]:
 obj(id,x,z,4)
 if id in [14,1140,1141]:
  obj(406,x+1.044,z+.536,4,y=.044)
  obj(400,x+1.252,z-.18,.708,y=.404)
obj(41,1.5,-5.5,2)
obj(6,3.5,-5.5,2)
for x in range(-11,12):
 for z in range(-11,12):
  if x and z and (abs(x)>4 or abs(z)>4 and (z>0 or z<-8)) and ((x*z+x-2*z)%7)<5: obj(43 if (x*z)%3 else 44,x,z)
for id,x,z,ang in [(305,-2.5,.12,0),(304,2.3,-.18,math.pi),(301,0.3,2.1,0),(301,.36,-1.5,0)]:
 obj(id,x,z,1,ang,.055)
bpy.ops.object.light_add(type='SUN',location=(7,-9,12));l=bpy.context.object;l.data.energy=2.2;l.data.angle=.15;l.rotation_euler=(Vector((0,0,0))-l.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(18,-18,14.7));c=bpy.context.object;c.rotation_euler=(Vector((0,0,0))-c.location).to_track_quat('-Z','Y').to_euler();c.data.type='ORTHO';c.data.ortho_scale=13.8;scene.camera=c
scene.render.filepath=args[0] if args else str(root/'Model-Review.png');bpy.ops.render.render(write_still=True)
