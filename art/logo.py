"""Renders the Dino Tag logo and app icon from the real T-Rex model.
blender -b --factory-startup -P art/logo.py -- logo|icon [samples]"""
import bpy, sys, os, json, math, numpy as np
from mathutils import Vector, Matrix
A=sys.argv[sys.argv.index('--')+1:]; KIND=A[0]; SMP=int(A[1]) if len(A)>1 else 96
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'out')
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
S=bpy.context.scene; S.render.engine='CYCLES'; S.cycles.samples=SMP; S.cycles.use_denoising=True
try:
    P=bpy.context.preferences.addons['cycles'].preferences; P.compute_device_type='METAL'; P.get_devices(); [setattr(d,'use',True) for d in P.devices]; S.cycles.device='GPU'
except Exception as e: print(e)
S.view_settings.view_transform='Standard'
def lin(h):
    c=[int(h[i:i+2],16)/255 for i in (1,3,5)]; return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c)+(1,)
def mat(name,col,rough=.4,emit=0,col2=None,z0=0,z1=1,metal=0):
    m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']; b.inputs['Base Color'].default_value=lin(col); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    if col2:
        g=n.new('ShaderNodeNewGeometry'); s=n.new('ShaderNodeSeparateXYZ'); r=n.new('ShaderNodeMapRange'); r.inputs[1].default_value=z0; r.inputs[2].default_value=z1; x=n.new('ShaderNodeMix'); x.data_type='RGBA'; x.inputs[6].default_value=lin(col); x.inputs[7].default_value=lin(col2); l.new(g.outputs['Position'],s.inputs[0]); l.new(s.outputs[2],r.inputs[0]); l.new(r.outputs[0],x.inputs[0]); l.new(x.outputs[2],b.inputs['Base Color'])
    if emit: b.inputs['Emission Color'].default_value=lin(col); b.inputs['Emission Strength'].default_value=emit
    return m
def rex():
    j=json.load(open(f'{OUT}/rex.json')); v,t=j['verts'],j['tris']; d=open(f'{OUT}/rex.bin','rb').read(); f=np.frombuffer(d,'<f4',v*8); P=f[:v*3].reshape(-1,3); uv=f[v*6:v*8].reshape(-1,2); ix=np.frombuffer(d,'<i4',t*3,v*(12+12+8+16+16)).reshape(-1,3)[:,::-1]
    me=bpy.data.meshes.new('rex'); me.from_pydata([(p[0],-p[2],p[1]) for p in P.tolist()],[],ix.tolist()); u=me.uv_layers.new(); u.data.foreach_set('uv',np.stack([uv[ix.ravel(),0],1-uv[ix.ravel(),1]],1).ravel()); me.polygons.foreach_set('use_smooth',[True]*t)
    o=bpy.data.objects.new('rex',me); S.collection.objects.link(o); m=bpy.data.materials.new('rex'); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']; c=n.new('ShaderNodeTexImage'); c.image=bpy.data.images.load(f'{OUT}/rex_col.png'); l.new(c.outputs[0],b.inputs['Base Color']); k=n.new('ShaderNodeTexImage'); k.image=bpy.data.images.load(f'{OUT}/rex_nrm.png'); k.image.colorspace_settings.name='Non-Color'; nm=n.new('ShaderNodeNormalMap'); l.new(k.outputs[0],nm.inputs[1]); l.new(nm.outputs[0],b.inputs['Normal']); b.inputs['Roughness'].default_value=.45; me.materials.append(m)
    bones={x[0]:Vector((x[2][0],-x[2][2],x[2][1])) for x in j['bones']}; return o,bones
FONT=bpy.data.fonts.load('/System/Library/Fonts/Supplemental/Arial Black.ttf')
def letter(ch,x,z,size,rot,face,rim,y=0):
    out=[]
    for k,(off,ex,yy,mt) in enumerate(((.012,.10,0,face),(.075,.09,.10,rim))):
        c=bpy.data.curves.new(ch,'FONT'); c.body=ch; c.font=FONT; c.size=size; c.align_x='CENTER'; c.align_y='CENTER'; c.offset=off; c.extrude=ex; c.bevel_depth=.028; c.bevel_resolution=3; o=bpy.data.objects.new(ch,c); S.collection.objects.link(o); o.rotation_euler=(math.pi/2,rot,0); o.location=(x,y+yy,z); c.materials.append(mt); out.append(o)
    return out
def light(loc,to,e,size,col):
    d=bpy.data.lights.new('l','AREA'); d.energy=e; d.size=size; d.color=lin(col)[:3]; o=bpy.data.objects.new('l',d); S.collection.objects.link(o); o.location=loc; o.rotation_euler=(Vector(to)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=lin('#7fa9b8'); w.node_tree.nodes['Background'].inputs[1].default_value=.55
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); S.collection.objects.link(cam); S.camera=cam
o,B=rex(); head=B['head']
# drop everything behind the neck: only the head and shoulders show
cut=(B['neck'].y*.9+B['head'].y*.1) if KIND=='logo' else -99
import bmesh
bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.y<cut or (KIND=='logo' and v.co.z<B['neck'].z-1.2)],context='VERTS'); bm.to_mesh(o.data); bm.free()
def place(yaw,pitch,scale,at):
    o.matrix_world=Matrix.Translation(at)@Matrix.Scale(scale,4)@Matrix.Rotation(yaw,4,'Z')@Matrix.Rotation(pitch,4,'X')@Matrix.Translation(-head)
if KIND=='logo':
    place(math.radians(180-34),math.radians(7),1.3,Vector((.40,1.7,1.52)))
    lime=mat('f','#4f9d1e',.32,0,'#d8f25a',.15,1.15); rim=mat('r','#16240f',.5); org=mat('o','#e0480f',.32,0,'#ffc23a',-1.0,.0)
    for ch,x,z,r in (('D',-1.50,.50,-.07),('I',-.74,.57,.03),('N',.05,.55,-.03),('O',1.14,.50,.06)): letter(ch,x,z,1.38,r,lime,rim)
    T=[]
    for ch,x,z,r in (('T',-1.0,-.50,-.05),('A',.0,-.54,.03),('G',1.06,-.49,.07)): T+=letter(ch,x,z,1.5,r,org,rim,-.12)
    gold=mat('g','#ff9d10',.28,0,'#fff27a',-.35,.55); T+=letter('+',1.98,.06,1.25,.10,gold,rim,-.3)      # Dino Tag +
    cam.data.type='ORTHO'; cam.data.ortho_scale=5.5; cam.location=(.20,-9,.60); cam.rotation_euler=(math.pi/2,0,0)
    light((-4,-5,5),(0,0,.8),620,3,'#fff0d2'); light((4,-4,2),(0,0,.6),190,3,'#bfe6ff'); light((1,4,4),(0,0,1.6),190,2,'#d9ff9a')
    S.render.film_transparent=True; S.render.resolution_x=1600; S.render.resolution_y=1400; f='logo.png'
else:
    place(math.radians(180-36),math.radians(4),1.0,Vector((.10,0,.12)))
    me=bpy.data.meshes.new('bg'); me.from_pydata([(-6,2.6,-6),(6,2.6,-6),(6,2.6,6),(-6,2.6,6)],[],[(0,1,2,3)]); q=bpy.data.objects.new('bg',me); S.collection.objects.link(q); m=mat('bg','#0f4a1c',1,.0,'#8ecf2a',-1.4,1.3); me.materials.append(m)
    cam.data.type='PERSP'; cam.data.lens=60; cam.location=(0,-4.35,-.1); cam.rotation_euler=((Vector((0,0,-.05))-cam.location).to_track_quat('-Z','Y')).to_euler()
    light((-3,-4,4),(0,0,0),420,2,'#fff0d2'); light((3,-3,.5),(0,0,0),110,2,'#bfe6ff'); light((2,2,3),(0,0,0),420,1.5,'#eaff9a'); light((0,-1,3),(0,2.6,0),260,3,'#ffffff')
    S.render.resolution_x=S.render.resolution_y=1024; f='icon.png'
S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGBA'; S.render.filepath=f'{OUT}/{f}'; bpy.ops.render.render(write_still=True); print('MADE',f)
