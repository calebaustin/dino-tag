"""The jungle dome, built and lit in Blender, then baked (the Bible Pixel Games room recipe).
blender -b --factory-startup -P art/world.py -- all|sky [quick]
Game space in, game space out: Y up. Leaves carry their light in vertex colours; ground and stone in textures."""
import bpy, sys, os, math, json, random
import numpy as np
from mathutils import Vector, noise as mn
A=sys.argv[sys.argv.index('--')+1:]; MODE=A[0]; Q='quick' in A
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'out'); random.seed(26); R=22.; DH=13.
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; COL=S.collection; C=S.cycles; S.render.engine='CYCLES'
pr=bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type='METAL'; pr.get_devices(); [setattr(d,'use',True) for d in pr.devices]; C.device='GPU'; C.use_denoising=False
V=lambda *a:np.array(a,float); U=random.uniform
def lin(h): v=[int(h.lstrip('#')[i:i+2],16)/255 for i in (0,2,4)]; return tuple(c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4 for c in v)+(1,)
def nz(x,y,z=0.,s=1.): return mn.noise(Vector((x*s,y*s,z)))
class G:
    def __init__(s,name): s.m=bpy.data.materials.new(name); s.m.use_nodes=True; s.t=s.m.node_tree; s.n=s.t.nodes; s.l=s.t.links; s.b=s.n['Principled BSDF']; s.pos=s.n.new('ShaderNodeNewGeometry').outputs['Position']; s.b.inputs['Roughness'].default_value=.9; s.b.inputs['Specular IOR Level'].default_value=.15
    def put(s,k,v):
        if hasattr(v,'node'): s.l.new(v,k)
        else: k.default_value=v
    def noise(s,sc,det=5,dis=0.,v=None): x=s.n.new('ShaderNodeTexNoise'); s.l.new(v or s.pos,x.inputs['Vector']); x.inputs['Scale'].default_value=sc; x.inputs['Detail'].default_value=det; x.inputs['Distortion'].default_value=dis; return x.outputs[0]
    def vor(s,sc,f='F1',v=None): x=s.n.new('ShaderNodeTexVoronoi'); x.feature=f; s.l.new(v or s.pos,x.inputs['Vector']); x.inputs['Scale'].default_value=sc; return x
    def step(s,v,a,b): x=s.n.new('ShaderNodeMapRange'); x.interpolation_type='SMOOTHSTEP'; s.put(x.inputs['Value'],v); x.inputs['From Min'].default_value=a; x.inputs['From Max'].default_value=b; return x.outputs['Result']
    def mix(s,f,a,b,mode='MIX'): x=s.n.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type=mode; s.put(x.inputs[0],f); s.put(x.inputs[6],a); s.put(x.inputs[7],b); return x.outputs[2]
    def math(s,o,a,b=0.): x=s.n.new('ShaderNodeMath'); x.operation=o; s.put(x.inputs[0],a); s.put(x.inputs[1],b); return x.outputs[0]
    def attr(s,n,out='Fac'): x=s.n.new('ShaderNodeAttribute'); x.attribute_name=n; return x.outputs[out]
    def bump(s,h,d): x=s.n.new('ShaderNodeBump'); x.inputs['Distance'].default_value=d; s.l.new(h,x.inputs['Height']); s.l.new(x.outputs[0],s.b.inputs['Normal'])
    def color(s,c): s.l.new(c,s.b.inputs['Base Color'])
    def up(s): x=s.n.new('ShaderNodeSeparateXYZ'); g=s.n.new('ShaderNodeNewGeometry'); s.l.new(g.outputs['Normal'],x.inputs[0]); return x.outputs[2]
    def h(s): x=s.n.new('ShaderNodeSeparateXYZ'); s.l.new(s.pos,x.inputs[0]); return x.outputs[2]

def tex_sky(strength=1.):
    w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; n=w.node_tree.nodes; l=w.node_tree.links; tc=n.new('ShaderNodeTexCoord'); sx=n.new('ShaderNodeSeparateXYZ'); l.new(tc.outputs['Generated'],sx.inputs[0]); r=n.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position=.0; e[0].color=lin('#d9ecec'); e[1].position=1.; e[1].color=lin('#1d63b4'); q=e.new(.12); q.color=lin('#a9d5ea'); q=e.new(.42); q.color=lin('#4e9fdc'); l.new(sx.outputs[2],r.inputs[0])
    # drifting cloud banks
    mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1.6,1.6,4.5); l.new(tc.outputs['Generated'],mp.inputs[0]); t=n.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=2.1; t.inputs['Detail'].default_value=9; t.inputs['Roughness'].default_value=.58; t.inputs['Distortion'].default_value=.25; l.new(mp.outputs[0],t.inputs['Vector']); cr=n.new('ShaderNodeMapRange'); cr.interpolation_type='SMOOTHSTEP'; cr.inputs['From Min'].default_value=.52; cr.inputs['From Max'].default_value=.72; l.new(t.outputs[0],cr.inputs['Value']); sh=n.new('ShaderNodeValToRGB'); sh.color_ramp.elements[0].color=(1.,1.,1.,1); sh.color_ramp.elements[1].color=lin('#b9c9d6'); sh.color_ramp.elements[0].position=.55; sh.color_ramp.elements[1].position=.85; l.new(t.outputs[0],sh.inputs[0])
    m=n.new('ShaderNodeMix'); m.data_type='RGBA'; l.new(cr.outputs[0],m.inputs[0]); l.new(r.outputs[0],m.inputs[6]); l.new(sh.outputs[0],m.inputs[7]); l.new(m.outputs[2],n['Background'].inputs[0]); n['Background'].inputs[1].default_value=strength
    s=bpy.data.lights.new('sun','SUN'); s.energy=4.6; s.angle=.02; s.color=(1,.93,.8); o=bpy.data.objects.new('sun',s); COL.objects.link(o); o.rotation_euler=Vector((-.379,.485,-.788)).to_track_quat('-Z','Y').to_euler()
tex_sky(1.0 if MODE=='sky' else 2.3)
S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Medium High Contrast'; S.view_settings.exposure=.35
def mk(name,v,f,mats,mi=None,smooth=False):
    me=bpy.data.meshes.new(name); v=np.asarray(v,'f'); me.from_pydata(np.stack([v[:,0],-v[:,2],v[:,1]],1).tolist(),[],f); [me.materials.append(m) for m in mats]
    if mi is not None: me.polygons.foreach_set('material_index',np.asarray(mi,'i'))
    if smooth: me.polygons.foreach_set('use_smooth',np.ones(len(f),bool))
    me.update(); o=bpy.data.objects.new(name,me); COL.objects.link(o); return o

# ================================================= the view outside: one round picture
if MODE=='sky':
    n=260; v=[];f=[]
    def hgt(x,z):
        r=math.hypot(x,z); a=max(0,min(1,(r-70)/170)); h=(mn.fractal(Vector((x*.006,z*.006,3)),1.,2.,6)+.35)*95*a+ (mn.fractal(Vector((x*.02,z*.02,7)),.9,2.,5))*14*a-9
        d=math.hypot(x-95,z+235); vo=max(0,1-d/150)**1.75*165-(max(0,1-d/17)*26); return max(h if d>60 else h*d/60,vo-9) if d<150 else h
    for i in range(n+1):
        for j in range(n+1):
            x=(i/n-.5); z=(j/n-.5); x=math.copysign(abs(2*x)**1.35,x)*620; z=math.copysign(abs(2*z)**1.35,z)*620; v.append((x,hgt(x,z),z))
    f=[(i*(n+1)+j,i*(n+1)+j+1,(i+1)*(n+1)+j+1,(i+1)*(n+1)+j) for i in range(n) for j in range(n)]
    g=G('hills'); up=g.up(); jun=g.mix(g.step(g.noise(.25,6),.35,.65),lin('#46703a'),lin('#7fa550')); jun=g.mix(g.step(g.vor(.33).outputs['Distance'],.2,.9),jun,lin('#33582f')); rock=g.mix(g.noise(.08,8),lin('#4a433f'),lin('#857a70')); c=g.mix(g.step(up,.62,.8),rock,jun)
    # the volcano: dark rock, glowing rivers
    p=g.n.new('ShaderNodeVectorMath'); p.operation='DISTANCE'; g.l.new(g.pos,p.inputs[0]); cx=g.n.new('ShaderNodeCombineXYZ'); 
    sep=g.n.new('ShaderNodeSeparateXYZ'); g.l.new(g.pos,sep.inputs[0]); g.l.new(sep.outputs[0],cx.inputs[0]); g.l.new(sep.outputs[1],cx.inputs[1]); g.l.new(cx.outputs[0],p.inputs[0]); p.inputs[1].default_value=(95,235,0); d=p.outputs['Value']
    c=g.mix(g.step(d,112,82),c,g.mix(g.noise(.11,9),lin('#231d1f'),lin('#5d504e')))
    an=g.math('ARCTAN2',g.math('SUBTRACT',sep.outputs[1],235.),g.math('SUBTRACT',sep.outputs[0],95.)); w=g.math('ADD',an,g.math('MULTIPLY',g.math('SUBTRACT',g.noise(.045,3),.5),1.5)); riv=g.math('ABSOLUTE',g.math('SINE',g.math('MULTIPLY',w,4.5))); lava=g.math('MULTIPLY',g.step(riv,.11,.02),g.step(d,88,40)); lava=g.math('MAXIMUM',lava,g.step(d,17,11))
    hz=g.n.new('ShaderNodeCameraData'); fog=g.step(hz.outputs['View Distance'],60.,700.); fog=g.math('MULTIPLY',fog,.62); g.color(c); em=g.n.new('ShaderNodeEmission'); g.l.new(g.mix(g.step(lava,.3,1.),lin('#ff3a08'),lin('#ffc04a')),em.inputs[0]); em.inputs[1].default_value=5.
    m1=g.n.new('ShaderNodeMixShader'); g.l.new(lava,m1.inputs[0]); g.l.new(g.b.outputs[0],m1.inputs[1]); g.l.new(em.outputs[0],m1.inputs[2]); fe=g.n.new('ShaderNodeEmission'); fe.inputs[0].default_value=lin('#b5d5df'); fe.inputs[1].default_value=.75; m2=g.n.new('ShaderNodeMixShader'); g.l.new(g.math('MULTIPLY',fog,g.math('SUBTRACT',1.,g.math('MULTIPLY',lava,.8))),m2.inputs[0]); g.l.new(m1.outputs[0],m2.inputs[1]); g.l.new(fe.outputs[0],m2.inputs[2]); g.l.new(m2.outputs[0],g.n['Material Output'].inputs[0]); mk('hills',v,f,[g.m],smooth=True)
    # treetops on the near hills, so the horizon reads as jungle
    tv=[];tf=[]
    for i in range(13000):
        a=U(0,6.283); r=62+U(0,1)**1.6*210; x=math.cos(a)*r; z=math.sin(a)*r
        if math.hypot(x-95,z+235)<115: continue
        y=hgt(x,z)
        if y>24: continue
        s=U(1.5,3.1); b=len(tv); k=7
        for lv,(rr,yy) in enumerate(((.55,.2),(1.,.75),(.8,1.25),(.3,1.55))):
            for q in range(k): t=q/k*6.283+lv; w_=rr*s*U(.8,1.2); tv.append((x+math.cos(t)*w_,y+yy*s*1.1*U(.92,1.08),z+math.sin(t)*w_))
        for lv in range(3):
            for q in range(k): c1=(q+1)%k; tf.append((b+lv*k+q,b+(lv+1)*k+q,b+(lv+1)*k+c1,b+lv*k+c1))
        tf.append(tuple(b+3*k+q for q in range(k)))
    g2=G('trees'); c=g2.mix(g2.step(g2.noise(.09,3),.35,.65),lin('#4d7a3c'),lin('#93b55a')); c=g2.mix(g2.step(g2.noise(2.2,4),.45,.75),c,lin('#33592f')); g2.color(c); g2.bump(g2.noise(2.4,5),.9); mk('trees',tv,tf,[g2.m])
    # ash plume
    pv=[];pf=[]; 
    for i in range(46):
        t=i/45; cx_=95+t*t*150+U(-1,1)*(5+34*t); cy=132+t*165+U(-1,1)*10; cz=-235-t*20+U(-1,1)*(5+30*t); rr=9+34*t*U(.7,1.2); b=len(pv); N=16
        for j in range(N+1):
            for k in range(N): th=math.pi*j/N; ph=2*math.pi*k/N; d=V(math.sin(th)*math.cos(ph),math.cos(th),math.sin(th)*math.sin(ph)); q=1+.38*mn.fractal(Vector(d*1.9+V(i*3.1,0,0)),1.,2.,4); pv.append((cx_+d[0]*rr*q,cy+d[1]*rr*q,cz+d[2]*rr*q))
        for j in range(N):
            for k in range(N): c1=(k+1)%N; pf.append((b+j*N+k,b+(j+1)*N+k,b+(j+1)*N+c1,b+j*N+c1))
    g3=G('ash'); g3.color(g3.mix(g3.noise(.05,5),lin('#6a6568'),lin('#a9a3a0'))); g3.b.inputs['Emission Color'].default_value=lin('#9fb3bf'); g3.b.inputs['Emission Strength'].default_value=.32; g3.bump(g3.noise(.12,7),5.); mk('ash',pv,pf,[g3.m],smooth=True)
    c=bpy.data.cameras.new('c'); c.type='PANO'
    try: c.panorama_type='EQUIRECTANGULAR'
    except Exception: c.cycles.panorama_type='EQUIRECTANGULAR'
    c.clip_end=5000; o=bpy.data.objects.new('c',c); COL.objects.link(o); o.location=(0,0,2.5); o.rotation_euler=(math.pi/2,0,0); S.camera=o; S.render.resolution_x=2048 if Q else 4096; S.render.resolution_y=S.render.resolution_x//2; C.samples=24 if Q else 56; C.use_denoising=True; S.render.image_settings.file_format='PNG'; S.render.filepath=os.path.join(OUT,'sky.png'); bpy.ops.render.render(write_still=True); print('MADE sky'); sys.exit()

# ================================================= the ground plan
def sm(x,a,b): t=max(0,min(1,(x-a)/(b-a))); return t*t*(3-2*t)
def H(x,z):
    r=math.hypot(x,z); return (nz(x,z,1.,.11)*1.3+nz(x,z,5.,.3)*.28)*sm(r,8.5,13)-.55*sm(3.1-math.hypot(x+16.2,z+5.4),0,1.6)
def trail(x,z):
    """0 on a path, 1 deep in the bush"""
    r=math.hypot(x,z); a=math.atan2(z,x); w=nz(x,z,9.,.16)*1.6; d=abs(r-12.4+w)
    for k in range(5): b=k*2*math.pi/5+.95+w*.05; q=abs(math.sin(a-b))*r if math.cos(a-b)>0 else 99; d=min(d,q if r>8 else 99)
    return sm(d,.75,1.5)*sm(max(abs(x)-5.3,abs(z)-5.3),.2,1.6) if not (abs(x)<1.6 and 4<abs(z)<12.4) else 0.
COLL=[]; KEEP=[]      # colliders for the game; circles where nothing grows
def box_c(c,s,yaw=0,pitch=0): COLL.append(dict(t='box',c=[float(x) for x in c],s=[float(x) for x in s],yaw=yaw,pitch=pitch))
# ---- stone
SV=[];SF=[];SM=[]; BL=[]
def rot(yaw,pitch=0.,roll=0.):
    cy,sy=math.cos(yaw),math.sin(yaw); cp,sp=math.cos(pitch),math.sin(pitch); cr,sr=math.cos(roll),math.sin(roll); return np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]])@np.array([[1,0,0],[0,cp,-sp],[0,sp,cp]])@np.array([[cr,-sr,0],[sr,cr,0],[0,0,1]])
def block(c,s,M=None,wear=.05,seg=2):
    c=V(*c); s=V(*s); M=np.eye(3) if M is None else M; BL.append((c,s,M)); g=np.linspace(-1,1,seg+1); g=np.sign(g)*np.abs(g)**.55; off=V(U(0,99),U(0,99),U(0,99)); idx={}
    def vert(p):
        k=tuple(np.round(p,4))
        if k not in idx:
            e=np.abs(p); q=p*s/2; edge=np.sort(e)[1]; q=q*(1-.0) - np.sign(p)*wear*(e>.98)*max(0,edge-.35)*1.1; w=M@q+c; d=V(*mn.noise_vector(Vector((w+off)*1.7)))*wear*.75+V(*mn.noise_vector(Vector((w+off)*.6)))*wear*.6; idx[k]=len(SV); SV.append(w+d)
        return idx[k]
    for ax in range(3):
        for sg in (-1,1):
            for i in range(seg):
                for j in range(seg):
                    q=[]
                    for a,b in ((i,j),(i+1,j),(i+1,j+1),(i,j+1)): p=np.zeros(3); p[ax]=sg; p[(ax+1)%3]=g[a]; p[(ax+2)%3]=g[b]; q.append(vert(p))
                    SF.append(tuple(q if sg>0 else q[::-1])); SM.append(0)
def rock(c,r,sq=(1,.8,1),rough=.3,n=2,col=True):
    import bmesh; bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=n+1,radius=1.); off=V(U(0,99),U(0,99),0); b=len(SV)
    for v in bm.verts:
        d=V(*v.co); q=1+rough*mn.fractal(Vector(d*1.1+off),1.,2.,4)+.12*mn.noise(Vector(d*3.3+off)); cr=mn.cell(Vector(d*1.6+off))*.13; SV.append(V(*c)+d*V(*sq)*r*(q+cr))
    for f in bm.faces: SF.append(tuple(b+x.index for x in f.verts)); SM.append(0)
    bm.free()
    if col: COLL.append(dict(t='ball',c=[float(x) for x in c],r=float(r*.86*min(sq[0],sq[2]))))
def wall(a,b,h,th,y0=0.,course=.72,ruin=0.,L=1.25):
    """courses of fitted stones from a to b (x,z)"""
    a=V(a[0],0,a[1]); b=V(b[0],0,b[1]); ln=np.linalg.norm(b-a); d=(b-a)/ln; yaw=math.atan2(d[0],d[2]); n=max(1,round(h/course)); hh=h/n
    if not ruin: block((a+b)/2+V(0,y0+h/2,0),(th*.86,h-.06,ln-.08),rot(yaw),0.,1)
    for k in range(n):
        x=0; first=True
        while x<ln-.05:
            l=L*U(.75,1.25)*(.55 if first and k%2 else 1); first=False; l=min(l,ln-x); l=ln-x if ln-x-l<.4 else l
            if not(ruin and k/n>1-ruin and random.random()<.35+(k/n)*.5): block(a+d*(x+l/2)+V(0,y0+hh*(k+.5),0)+V(U(-.025,.025),0,U(-.025,.025)),(th*U(.96,1.05),hh+.03,l+.03),rot(yaw),.04)
            x+=l
# temple: hollow, with a tunnel through it (east-west) and stairs up both ends (north-south)
T=4.5; TH=3.0
for s in (-1,1):
    wall((-T,s*(T-.45)),(T,s*(T-.45)),TH,.95); wall((-T,s*1.95),(T,s*1.95),TH,.95)
    for x in (-1,1): wall((x*(T-.45),s*2.4),(x*(T-.45),s*(T-.9)),TH,.9)
    box_c((0,TH/2,s*(T+1.5)/2),(2*T,TH,T-1.5))
    for i in range(12):
        t=(i+.5)/12; z=s*(T+6.1*(1-t)); y=(i+1)*(TH+.62)/12; block((0,y/2-.05,z),(2.5,y+.1,.56),rot(0.),.035,2)
    for x in (-1,1):
        for i in range(4): z=s*(T+6.1*(1-(i+.5)/4)); y=(i+1)*(TH+.62)/4; block((x*1.5,y/2+.02,z),(.55,y+.25,1.53),rot(0.),.05)
    p0=V(0,-.12,s*(T+6.25)); p1=V(0,TH+.5,s*(T-.1)); l=np.linalg.norm(p1-p0); box_c((p0+p1)/2,(3.5,.3,l),0,math.atan2(p1[1]-p0[1],abs(p1[2]-p0[2]))*s)
for i in range(6):
    for j in range(5): block((-T+.1+(i+.5)*1.47,TH+.3,-T+.05+(j+.5)*1.78),(1.52,.62,1.84),rot(0.),.04)
box_c((0,TH+.3,0),(2*T,.6,2*T))
for x in (-1,1):
    for z in (-1,1):
        n=3 if x*z>0 else 2
        for k in range(n): block((x*3.5,TH+.6+.55*(k+.5),z*3.4),(.85-.05*k,.62,.85-.05*k),rot(U(-.1,.1)))
        box_c((x*3.5,TH+.6+.275*n,z*3.4),(.8,.55*n,.8))
block((0,TH+.95,0),(1.5,.7,1.5),rot(.0),.05); box_c((0,TH+.95,0),(1.5,.7,1.5)); KEEP.append((0,0,5.2))
# ruins scattered in the bush: corners and walls to duck behind
for i,(x,z,yaw,kind) in enumerate([(13.5,5.5,.4,'L'),(-9.5,11.5,2.2,'arch'),(7.5,-13.8,.2,'arch'),(-13.5,3.8,1.2,'L'),(4.5,16.8,1.5,'wall'),(16.6,-6.6,2.5,'L'),(-6.5,-16.6,.5,'wall'),(-15.8,11.0,.8,'wall'),(10.5,12.5,.9,'wall'),(16.5,8.8,0.,'arch')]):
    y=H(x,z)-.25; d=V(math.sin(yaw),0,math.cos(yaw)); e=V(d[2],0,-d[0]); c=V(x,0,z)
    if kind=='arch':
        for s in (-1,1):
            p=c+d*s*1.75
            for k in range(4): block(p+V(0,y+.78*(k+.5),0),(.95,.86,.95),rot(yaw+U(-.05,.05)))
            box_c(p+V(0,y+1.55,0),(.95,3.1,.95),yaw)
        for k in range(3): block(c+d*(k-1)*1.55+V(0,y+3.42,0),(1.1,.66,1.66),rot(yaw))
    else:
        L=3.6; h=2.5; wall(tuple((c-d*L/2)[[0,2]]),tuple((c+d*L/2)[[0,2]]),h,.7,y,.62,.55); box_c(c+V(0,y+h*.42,0),(.7,h*.85,L),yaw)
        if kind=='L': q=c+d*L/2; wall(tuple(q[[0,2]]),tuple((q+e*2.4)[[0,2]]),h,.7,y,.62,.6); box_c(q+e*1.2+V(0,y+h*.4,0),(.7,h*.8,2.4),yaw+math.pi/2)
    KEEP.append((x,z,.9))
# waterfall cliff
WF=V(-19.2,0,-6.4); wy=math.atan2(-WF[0],-WF[2]); f_=V(math.sin(wy),0,math.cos(wy)); s_=V(f_[2],0,-f_[0])
for a,b,y,r in ((-2.9,-.6,1.2,2.),(2.9,-.6,1.2,2.),(-2.2,-1.2,3.6,1.7),(2.2,-1.2,3.6,1.7),(0,-1.9,2.4,2.3),(0,-2.0,5.0,1.8),(-4.6,-.5,.7,1.5),(4.7,-.4,.7,1.5),(-1.6,-1.6,5.9,1.2),(1.7,-1.6,5.9,1.2),(-3.6,-1.0,2.7,1.3),(3.6,-1.0,2.6,1.4)): p=WF+s_*a+f_*b; rock((p[0],y,p[2]),r,(1,1.05,1),.32,3)
for i in range(9): a=i*.72; p=WF+f_*3.3+V(math.cos(a),0,math.sin(a))*U(2.8,3.2); (rock((p[0],H(p[0],p[2])+.1,p[2]),U(.35,.6),(1,.7,1),.3,1) if (p-WF)@f_>1.6 else None)
KEEP.append((WF[0],WF[2],4.2)); KEEP.append((-16.2,-5.4,2.7))
n=0
while n<22:
    a=U(0,6.283); r=U(9.2,20.8); x,z=math.cos(a)*r,math.sin(a)*r
    if trail(x,z)<.95 or any(math.hypot(x-k[0],z-k[1])<k[2]+1. for k in KEEP): continue
    s=U(.6,1.5); rock((x,H(x,z)+s*.22,z),s,(1,U(.65,.95),1),.32,2); KEEP.append((x,z,s*.9)); n+=1
# ---- trunks (bark) and leaves
BV=[];BF=[]; LV=[];LF=[];LC=[]
def tube(pts,rad,k=8,flute=0.,V_=None,F_=None):
    V_=BV if V_ is None else V_; F_=BF if F_ is None else F_; b=len(V_); m=len(pts)
    for i,(p,r) in enumerate(zip(pts,rad)):
        t=pts[min(i+1,m-1)]-pts[max(i-1,0)]; t=t/np.linalg.norm(t); u=np.cross(t,V(0,0,1) if abs(t[2])<.9 else V(1,0,0)); u/=np.linalg.norm(u); w=np.cross(t,u)
        for q in range(k): a=2*math.pi*q/k; fl=1+flute*max(0,1-i/2.2)*(.9*max(0,math.cos(a*4))**2); V_.append(p+(u*math.cos(a)+w*math.sin(a))*r*fl)
    for i in range(m-1):
        for q in range(k): c=(q+1)%k; F_.append((b+i*k+q,b+i*k+c,b+(i+1)*k+c,b+(i+1)*k+q))
def lf(pts,faces,col):
    b=len(LV); LV.extend(pts); LF.extend([tuple(b+i for i in f) for f in faces]); LC.extend([col]*len(pts))
GREENS=['#3c6238','#4d7440','#65833f','#36573c','#7a8c46','#2f5038']
def tint(h,j=.12): c=np.array(lin(h)[:3]); return tuple(np.clip(c*(1+U(-j,j)*2)*V(1+U(-j,j),1,1+U(-j,j)),0,1))
def unit(v): return v/max(1e-9,np.linalg.norm(v))
def frond(b,d,L,droop,n,w,col,lift=.5):
    """a feather leaf: curved spine, narrow leaflets both sides"""
    s=unit(np.cross(d,V(0,1,0))); P=[]
    for i in range(n+1): t=i/n; P.append(b+d*L*t*(1-.18*t)+V(0,1,0)*L*(lift*t-droop*t*t))
    for i in range(1,n+1):
        t=i/n; q=P[i]-P[i-1]; l=w*L*math.sin(math.pi*(.12+.84*t))**.7
        for sd in (-1,1): a=P[i-1]; e=a+s*sd*l+unit(q)*l*.55-V(0,1,0)*l*.22; lf([a,a+q*.92,e],[(0,1,2)],col)
    lf([P[0]-s*.012*L*.3,P[0]+s*.012*L*.3,P[n//2],P[n]],[(0,1,2),(0,2,3)],tuple(c*.8 for c in col))
def blade(b,d,L,W,droop,col,n=4,lift=.6,fold=.12,tear=False):
    """one broad leaf"""
    s=unit(np.cross(d,V(0,1,0))); pts=[]
    for i in range(n+1): t=i/n; m=b+d*L*t*(1-.15*t)+V(0,1,0)*L*(lift*t-droop*t*t); w=W*math.sin(math.pi*min(1,.06+.94*t))**.62 if i<n else 0.; pts+=[m-s*w+V(0,fold*w,0),m-V(0,fold*w,0),m+s*w+V(0,fold*w,0)]
    f=[]
    for i in range(n): a=i*3; f+=[(a,a+1,a+4,a+3),(a+1,a+2,a+5,a+4)]
    lf(pts,f,col)
def kite(b,d,L,W,col,lift):
    s=unit(np.cross(d,V(0,1,0))); m=b+d*L*.45+V(0,L*lift*.5+.02,0); lf([b,m-s*W,b+d*L*.95+V(0,L*(lift*.5-.3),0),m+s*W],[(0,1,2),(0,2,3)],col)
def fern(p,s):
    c=random.choice(GREENS); n=random.randint(8,11)
    for i in range(n): a=6.283*i/n+U(-.2,.2); frond(p+V(0,.03,0),V(math.cos(a),0,math.sin(a)),s*U(.85,1.15),U(.55,.85),10,.23,tint(c),U(.75,1.05))
def ears(p,s):
    c=random.choice(GREENS[:4])
    for i in range(random.randint(5,8)):
        a=U(0,6.283); d=V(math.cos(a),0,math.sin(a)); h=s*U(.55,1.1); q=p+d*s*U(.12,.45)+V(0,h,0); k=tint(c); lf([p+V(.015,0,0),p-V(.015,0,0),q],[(0,1,2)],tuple(x*.8 for x in k)); blade(q-d*s*.12,d,s*U(.5,.75),s*U(.19,.27),.75,k,4,.12,.16)
def banana(p,s):
    tube([p-V(0,.1,0),p+V(0,s*.4,0),p+V(.04,s*.62,0)],[.11*s/2.6,.09*s/2.6,.05*s/2.6],6)
    c=random.choice(['#587f3f','#6c8c45','#48723c'])
    for i in range(8): a=2.4*i+U(-.2,.2); blade(p+V(0,s*(.42+.025*i),0),V(math.cos(a),0,math.sin(a)),s*U(.62,.82),s*U(.1,.135),U(.75,1.15),tint(c),6,U(.8,1.25),.22)
def bush(p,s):
    c=random.choice(GREENS)
    for i in range(95):
        a=U(0,6.283); e=math.acos(U(-.05,1)); d=V(math.sin(e)*math.cos(a),math.cos(e)*.95,math.sin(e)*math.sin(a)); r=U(.6,1.)*s; q=p+d*r+V(0,.1,0); o=unit(V(d[0]+U(-.5,.5),0,d[2]+U(-.5,.5))); blade(q,o,s*U(.24,.34),s*U(.07,.1),.5,tuple(x*(.55+.5*(r/s)) for x in tint(c)),2,U(-.1,.35),.1)
def grass(p,s):
    c=random.choice(['#788a45','#8c9850','#5f763c'])
    for i in range(9): a=U(0,6.283); d=V(math.cos(a),0,math.sin(a)); q=p+d*U(0,.12); w=unit(np.cross(d,V(0,1,0)))*.014; h=s*U(.6,1.1); m=q+d*h*.2+V(0,h*.65,0); lf([q-w,q+w,m+w*.8,m-w*.8,q+d*h*.55+V(0,h*.95,0)],[(0,1,2,3),(3,2,4)],tint(c))
def flower(p,s):
    c=random.choice(['#e2452c','#f08a2a','#d8367a','#f2d24a'])
    for k in range(4):
        a=U(0,6.283); q=p+V(math.cos(a)*.3,s*U(.7,1.2),math.sin(a)*.3); lf([p+V(.01,0,0),p-V(.01,0,0),q],[(0,1,2)],tint('#3f7f2c'))
        for i in range(6): b=i*1.047; blade(q,V(math.cos(b),0,math.sin(b)),.17,.035,.2,tint(c),2,.6,.1)
def palm(p,h):
    a=U(0,6.283); ln=V(math.cos(a),0,math.sin(a))*h*.13; pts=[p+V(0,-.3,0)]+[p+ln*(t*t)+V(0,h*t,0) for t in np.linspace(.08,1,8)]; tube(pts,[.34,.22]+[.17-.06*t for t in np.linspace(0,1,7)],9); top=pts[-1]; c=random.choice(['#58793c','#486b39','#6b8442'])
    for i in range(15): b=2.4*i; frond(top,V(math.cos(b),0,math.sin(b)),U(2.5,3.1),U(.75,1.25) if i<9 else U(.5,.7),17,.23,tint(c),U(.35,.7) if i<9 else U(.8,1.1))
    COLL.append(dict(t='post',c=[float(p[0]),float(p[1]+2.4),float(p[2])],r=.26,h=5.4))
def tree(p,h):
    a=U(0,6.283); ln=V(math.cos(a),0,math.sin(a))*.5; r=U(.3,.42); pts=[p+V(0,-.35,0),p+V(0,.25,0)+ln*.02]+[p+ln*t+V(nz(t*3,p[0])*.3,h*t,nz(t*3,p[2])*.3) for t in (.22,.45,.7,.92)]; tube(pts,[r*1.75,r*1.35,r*1.0,r*.86,r*.75,r*.55],16,1.15); c=random.choice(GREENS); top=pts[-1]
    for i in range(6):
        b=1.05*i+U(-.2,.2); e=top+V(math.cos(b)*U(1.5,2.3),U(.4,1.1),math.sin(b)*U(1.5,2.3)) if i<5 else top+V(0,1.6,0); st=pts[4]+(pts[5]-pts[4])*U(0,1); tube([st,(st+e)/2+V(0,.15,0),e],[r*.42,r*.28,r*.1],5)
        for k in range(150):
            q=V(U(-1,1),U(-1,1),U(-1,1)); 
            if q@q>1: q=unit(q)*U(.7,1)
            g=e+q*V(1.35,.75,1.35); o=unit(V(q[0]+U(-.6,.6),0,q[2]+U(-.6,.6))); kite(g,o,U(.42,.62),U(.11,.17),tuple(x*(.6+.5*(q[1]*.5+.5)) for x in tint(c)),U(-.1,.4))
    COLL.append(dict(t='post',c=[float(p[0]),float(p[1]+2.4),float(p[2])],r=float(r*1.2),h=5.4))
    for i in range(3): b=U(0,6.283); s=p+V(math.cos(b)*r*1.15,h*U(.6,.85),math.sin(b)*r*1.15); vine(s,U(1.2,2.6))
def vine(s,L):
    b=U(0,6.283); w=V(math.cos(b),0,math.sin(b))*.012; e=s-V(0,L,0)+V(U(-.2,.2),0,U(-.2,.2)); k=tint('#3a5c28'); lf([s-w,s+w,e+w,e-w],[(0,1,2,3)],k)
    for i in range(int(L*7)): a=U(0,6.283); blade(s+(e-s)*(i/(L*7)),V(math.cos(a),0,math.sin(a)),U(.12,.2),U(.03,.05),.9,tint('#4a8a30'),2,.1,.1)
def free(x,z,pad): return all(math.hypot(x-k[0],z-k[1])>k[2]+pad for k in KEEP) and max(abs(x)-5.2,abs(z)-5.2)>pad*.6
def grow(n,r0,r1,pad,need,fn,keep=0.,size=(1,1)):
    i=0;t=0;out=[]
    while i<n and t<n*60:
        t+=1; a=U(0,6.283); r=math.sqrt(U(r0*r0,r1*r1)); x,z=math.cos(a)*r,math.sin(a)*r
        if trail(x,z)<need or not free(x,z,pad): continue
        fn(V(x,H(x,z)-.03,z),U(*size)); i+=1; out.append((x,z))
        if keep: KEEP.append((x,z,keep))
    return out
grow(17,9,20.6,1.1,.97,tree,1.1,(5.2,7.0)); grow(13,8.5,20.8,.9,.9,palm,.8,(4.2,6.0))
hide_=grow(58,7.5,21,.35,.96,banana,.45,(2.3,3.5)); hide_+=grow(110,7,21.2,.1,.93,bush,.35,(.75,1.35)); nk=len(KEEP); KEEP[:]=[k if i<40 else (k[0],k[1],k[2]*.4) for i,k in enumerate(KEEP)]
hide_+=grow(230,6.6,21.4,-.15,.9,ears,0,(1.0,1.9)); grow(330,6.4,21.5,-.15,.7,fern,0,(.75,1.45)); grow(760,6.2,21.5,-.2,.25,grass,0,(.3,.75)); grow(38,7,21,-.1,.6,flower,0,(.5,.8))
for i in range(46): a=U(0,6.283); r=U(8,21); x,z=math.cos(a)*r,math.sin(a)*r; vine(V(x,DH*math.sqrt(max(0,1-r*r/((R+1)**2)))-.05,z),U(1.,3.4))
for b,s,M in list(BL):   # ivy and moss tufts spilling over old stone
    if random.random()<.24: q=b+M@V(U(-.5,.5)*s[0],s[1]/2,U(-.5,.5)*s[2]); (vine(q+M@V(s[0]*.5+.03,0,0),U(.5,1.4)) if random.random()<.6 else grass(q,U(.2,.4)))
# ---- the dome itself
DV=[];DF=[]
def beam(a,b,w):
    d=unit(b-a); u=unit(np.cross(d,V(0,1,0) if abs(d[1])<.95 else V(1,0,0))); v=np.cross(d,u); k=len(DV)
    for p in (a,b):
        for s,t in ((-1,-1),(1,-1),(1,1),(-1,1)): DV.append(p+(u*s+v*t)*w)
    for i in range(4): j=(i+1)%4; DF.append((k+i,k+j,k+4+j,k+4+i))
import bmesh; bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=3,radius=1.); D=lambda c:V(c[0]*(R+1),max(c[2],0)*DH,c[1]*(R+1))
for e in bm.edges:
    if e.verts[0].co.z<-.02 and e.verts[1].co.z<-.02: continue
    beam(D(e.verts[0].co),D(e.verts[1].co),.075)
for v_ in bm.verts:
    if v_.co.z>-.02: p=D(v_.co); beam(p-V(0,.1,0),p+V(0,.1,0),.17)
bm.free()
for i in range(64):
    a,b=[6.28319*k/64 for k in (i,i+1)]; p=[V(math.cos(t)*(R+.9),y,math.sin(t)*(R+.9)) for t,y in ((a,-1),(b,-1),(b,1.5),(a,1.5))]; k=len(DV); DV+=p+[V(math.cos(t)*(R+1.5),1.5,math.sin(t)*(R+1.5)) for t in (b,a)]; DF+=[(k,k+1,k+2,k+3),(k+3,k+2,k+4,k+5)]
print('leaf tris',sum(len(f)-2 for f in LF),'stone',2*len(SF),'bark',2*len(BF))
# ---- paints
g=G('ground'); tr=g.attr('trail'); a=g.noise(1.3,7,.5); b=g.noise(9,6); dirt=g.mix(g.step(b,.3,.7),lin('#5e4128'),lin('#8f6a43')); dirt=g.mix(g.step(g.vor(5.5).outputs['Distance'],.16,.08),dirt,lin('#7d7466')); lit=g.mix(g.step(b,.35,.65),lin('#2f3a1a'),lin('#5a5426')); moss=g.mix(g.step(b,.3,.7),lin('#3a5429'),lin('#66793c')); under=g.mix(g.step(a,.42,.58),lit,moss)
c=g.mix(g.step(g.math('ADD',tr,g.math('MULTIPLY',g.math('SUBTRACT',b,.5),.9)),.25,.7),dirt,under); v_=g.vor(13); lv=g.mix(v_.outputs['Color'],lin('#7a4d20'),lin('#a58a3a')); c=g.mix(g.math('MULTIPLY',g.step(v_.outputs['Distance'],.3,.2),g.step(g.noise(2.7,3),.5,.62)),c,lv); g.color(c); g.bump(g.math('ADD',b,g.math('MULTIPLY',g.vor(13).outputs['Distance'],.5)),.09); MG=g.m
g=G('stone'); up=g.up(); a=g.noise(.8,8,.6); b=g.noise(6,8); c=g.mix(g.step(a,.35,.65),lin('#7a7060'),lin('#a59a82')); c=g.mix(g.step(b,.42,.7),c,lin('#5e574c')); cr=g.vor(1.9,'DISTANCE_TO_EDGE'); crk=g.math('MULTIPLY',g.step(cr.outputs[0],.022,.004),g.step(a,.45,.6)); c=g.mix(crk,c,lin('#2b2620')); c=g.mix(g.math('MULTIPLY',g.step(g.noise(3.2,6),.5,.62),g.step(up,-.1,.9)),c,g.mix(b,lin('#35591f'),lin('#6e8f35'))); c=g.mix(g.math('MULTIPLY',g.step(g.h(),1.1,-.1),.6),c,lin('#33401f')); lich=g.step(g.vor(7).outputs['Distance'],.14,.08); c=g.mix(g.math('MULTIPLY',lich,.5),c,lin('#c0bd98')); g.color(c); g.bump(g.math('SUBTRACT',g.math('ADD',b,g.math('MULTIPLY',g.noise(24,5),.35)),g.math('MULTIPLY',crk,1.2)),.07); MS=g.m
g=G('bark'); mp=g.n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1,1,.16); g.l.new(g.pos,mp.inputs[0]); b=g.noise(13,7,.8,mp.outputs[0]); rg=g.vor(9,'DISTANCE_TO_EDGE',mp.outputs[0]).outputs[0]; c=g.mix(g.step(b,.3,.7),lin('#3b2a1c'),lin('#8a6d4c')); c=g.mix(g.step(rg,.12,.02),c,lin('#1f160f')); c=g.mix(g.math('MULTIPLY',g.step(g.noise(2.2,6),.48,.62),g.step(g.h(),4.,.2)),c,lin('#48702a')); g.color(c); g.bump(g.math('ADD',b,g.step(rg,.0,.14)),.05); MB=g.m
g=G('leaf'); c=g.n.new('ShaderNodeAttribute'); c.attribute_name='tint'; g.color(c.outputs['Color']); tl=g.n.new('ShaderNodeBsdfTranslucent'); g.l.new(g.mix(1.,c.outputs['Color'],(1.35,1.4,.75,1),'MULTIPLY'),tl.inputs[0]); mx=g.n.new('ShaderNodeMixShader'); mx.inputs[0].default_value=.42; g.l.new(g.b.outputs[0],mx.inputs[1]); g.l.new(tl.outputs[0],mx.inputs[2]); g.l.new(mx.outputs[0],g.n['Material Output'].inputs[0]); g.b.inputs['Roughness'].default_value=.5; ML=g.m
g=G('frame'); g.color(g.mix(g.step(g.noise(2.5,6),.4,.65),lin('#35494f'),lin('#4b6a4a'))); MF=g.m
# ---- objects
N=112; g_=np.linspace(-R-3,R+3,N+1); GV=[(x,H(x,z),z) for x in g_ for z in g_]; GF=[(i*(N+1)+j,i*(N+1)+j+1,(i+1)*(N+1)+j+1,(i+1)*(N+1)+j) for i in range(N) for j in range(N) if math.hypot(g_[i],g_[j])<R+3.4]
og=mk('ground',GV,GF,[MG],smooth=True); og.data.attributes.new('trail','FLOAT','POINT').data.foreach_set('value',np.array([trail(p[0],p[2]) for p in GV],'f'))
# drop stone faces buried inside a neighbour: nobody sees them and they waste the picture
sv=np.array(SV); keep=[]; Cn=np.array([sv[list(f)].mean(0) for f in SF]); Nn=np.array([np.cross(sv[f[1]]-sv[f[0]],sv[f[2]]-sv[f[1]]) for f in SF]); Nn/=np.linalg.norm(Nn,axis=1,keepdims=True)+1e-9; Pn=Cn+Nn*.11; bad=np.zeros(len(SF),bool)
Vn=[np.stack([sv[f[min(k,len(f)-1)]] for f in SF])*.96+Cn*.04+Nn*.07 for k in range(4)]
for c,s,M in BL:
    q=(np.abs((Pn-c)@M)<s/2+.01).all(1)
    if q.any():
        for w in Vn: q&=(np.abs((w-c)@M)<s/2+.03).all(1)
        bad|=q
bad|=(Pn[:,1]<-.35); SF=[f for f,b in zip(SF,bad) if not b]; used=sorted({i for f in SF for i in f}); mp_={a:i for i,a in enumerate(used)}; SV=[SV[i] for i in used]; SF=[tuple(mp_[i] for i in f) for f in SF]
nb=len(SV); os_=mk('stone',SV+BV,SF+[tuple(nb+i for i in f) for f in BF],[MS,MB],[0]*len(SF)+[1]*len(BF),smooth=True); ol=mk('leaves',LV,LF,[ML]); ca=ol.data.attributes.new('tint','FLOAT_COLOR','POINT'); ca.data.foreach_set('color',np.concatenate([np.array(LC,'f'),np.ones((len(LC),1),'f')],1).ravel()); od=mk('dome',DV,DF,[MF])
def only(o): bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
only(os_); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=0); bpy.ops.uv.average_islands_scale(); SZ=1024 if Q else 4096; bpy.ops.uv.pack_islands(rotate=True,rotate_method='CARDINAL',margin_method='FRACTION',margin=1.5/SZ,shape_method='AABB'); bpy.ops.object.mode_set(mode='OBJECT')
only(os_); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
uv=og.data.uv_layers.new(name='uv'); q=np.zeros(len(og.data.loops),'i'); og.data.loops.foreach_get('vertex_index',q); gp=np.array(GV); w=(R+3.4)*2; uv.data.foreach_set('uv',np.stack([gp[q,0]/w+.5,-gp[q,2]/w+.5],1).astype('f').ravel())
def bake_img(o,name,size,spp):
    im=bpy.data.images.new('b_'+name,size,size,float_buffer=True)
    for m in o.data.materials: t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=im; m.node_tree.nodes.active=t
    only(o); C.samples=spp; S.render.bake.target='IMAGE_TEXTURES'; bpy.ops.object.bake(type='COMBINED',margin=5); t=bpy.data.node_groups.new('dev','CompositorNodeTree'); t.interface.new_socket('Image',in_out='OUTPUT',socket_type='NodeSocketColor'); n=t.nodes; i=n.new('CompositorNodeImage'); i.image=im; d=n.new('CompositorNodeDenoise'); o_=n.new('NodeGroupOutput'); t.links.new(i.outputs[0],d.inputs[0]); t.links.new(d.outputs[0],o_.inputs[0])
    S.compositing_node_group=t; S.render.use_compositing=True; S.render.resolution_x=S.render.resolution_y=size; S.render.resolution_percentage=100; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGB'; S.render.filepath=os.path.join(OUT,name+'.png'); C.samples=1
    hid=[x for x in COL.objects if x.type=='MESH']; [setattr(x,'hide_render',True) for x in hid]; bpy.ops.render.render(write_still=True); [setattr(x,'hide_render',False) for x in hid]; S.compositing_node_group=None; print('BAKED',name)
cam=bpy.data.cameras.new('c'); cam.lens=24; co=bpy.data.objects.new('c',cam); COL.objects.link(co); S.camera=co
bake_img(og,'ground',1024 if Q else 4096,24 if Q else 72); bake_img(os_,'stone',SZ,24 if Q else 72)
def bake_vc(o,spp):
    a=o.data.color_attributes.new('lit','FLOAT_COLOR','CORNER'); o.data.color_attributes.active_color=a; only(o); C.samples=spp; S.render.bake.target='VERTEX_COLORS'; bpy.ops.object.bake(type='COMBINED'); c=np.zeros(len(o.data.loops)*4,'f'); a.data.foreach_get('color',c); c=c.reshape(-1,4)[:,:3]
    vi=np.zeros(len(c),'i'); o.data.loops.foreach_get('vertex_index',vi); m=np.zeros((len(o.data.vertices),3)); k=np.zeros(len(o.data.vertices)); np.add.at(m,vi,c); np.add.at(k,vi,1); return m/np.maximum(k,1)[:,None]
def film(c):   # same look as the textures, close enough: soft shoulder, gentle contrast
    c=np.clip(c*1.27,0,None); l=c.mean(1,keepdims=True); c=l+(c-l)*1.02; x=c/(c+.55)*1.42; x=np.clip(x,0,1); s=np.where(x<=.0031308,x*12.92,1.055*x**(1/2.4)-.055); return np.clip(s,0,1)
lc=film(bake_vc(ol,16 if Q else 96)); dc=film(bake_vc(od,16 if Q else 64))
# ---- write
def tris(o): me=o.data; me.calc_loop_triangles(); t=np.zeros(len(me.loop_triangles)*3,'i'); me.loop_triangles.foreach_get('loops',t); vi=np.zeros(len(me.loops),'i'); me.loops.foreach_get('vertex_index',vi); return t,vi
def co3(o): c=np.zeros(len(o.data.vertices)*3,'f'); o.data.vertices.foreach_get('co',c); c=c.reshape(-1,3); return np.stack([c[:,0],c[:,2],-c[:,1]],1)
META={}
def write(name,p,uv,col,idx): 
    with open(os.path.join(OUT,name+'.bin'),'wb') as f: [f.write(x.tobytes()) for x in (p.astype('<f4'),uv.astype('<f4'),(np.clip(col,0,1)*255+.5).astype('u1'),idx.reshape(-1,3)[:,::-1].astype('<i4'))]
    META[name]=dict(v=len(p),t=len(idx)//3)
def tex(o,name):
    t,vi=tris(o); uv=np.zeros(len(vi)*2,'f'); o.data.uv_layers.active.data.foreach_get('uv',uv); uv=uv.reshape(-1,2); key=np.concatenate([vi[:,None],np.round(uv*32768).astype('i')],1); _,fi,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1); p=co3(o)[vi[fi]]; u=uv[fi]; u[:,1]=1-u[:,1]; write(name,p,u,np.ones((len(p),4)),inv[t])
tex(og,'ground'); tex(os_,'stone')
def vc(o,name,col,sway=None,parts=8):
    t,vi=tris(o); T_=vi[t].reshape(-1,3); p=co3(o); c=p[T_].mean(1); sec=((np.arctan2(c[:,2],c[:,0])/(2*math.pi)%1)*parts).astype(int)
    for k in range(parts):
        q=T_[sec==k]; u,inv=np.unique(q,return_inverse=True); a=np.ones((len(u),4)); a[:,:3]=col[u]; a[:,3]=1. if sway is None else sway[u]; write(f'{name}{k}',p[u],np.zeros((len(u),2)),a,inv.reshape(-1))
hy=np.array([v[1] for v in LV]); gy=np.array([H(v[0],v[2]) for v in LV]); sw=np.clip((hy-gy)/3.,0,1); vc(ol,'leaves',lc,sw); vc(od,'dome',dc,None,1)
gh=[[round(H(x,z),3) for z in np.linspace(-R-1,R+1,93)] for x in np.linspace(-R-1,R+1,93)]
json.dump(dict(meta=META,coll=COLL,heights=gh,hide=[[round(a,2),round(b,2)] for a,b in hide_],fall=[list(WF),wy],pool=[-16.2,-5.4]),open(os.path.join(OUT,'world.json'),'w')); print('MADE world',META)
# ---- a few honest looks
S.view_settings.exposure=.35; C.use_denoising=True; C.samples=24; S.render.resolution_x=960; S.render.resolution_y=600
for i,(e,a) in enumerate((((0,1.7,17),(2,2.2,0)),((13,5.5,11),(-2,1.,-2)),((-9.5,1.8,-1.5),(-19,2.6,-6.6)),((9,1.6,9),(15,1.4,-2)))): co.location=(e[0],-e[2],e[1]); d=V(*a)-V(*e); co.rotation_euler=Vector((d[0],-d[2],d[1])).to_track_quat('-Z','Y').to_euler(); S.render.filepath=os.path.join(OUT,f'world_view{i}.png'); bpy.ops.render.render(write_still=True)
