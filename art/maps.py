"""The other two maps, built with the jungle's own tools (pieces of world.py) and lit the same way.
blender -b --factory-startup -P art/maps.py -- volcano|frost [sky] [quick] [look]   (look: pictures only, no baking)
Both keep the jungle's size and feature counts, but the hill in the middle is moved and turned."""
import sys, os, math, json, random
ARGS=sys.argv[sys.argv.index('--')+1:]; MAP=ARGS[0]; VOL=MAP=='volcano'; SKY='sky' in ARGS
HERE=os.path.dirname(os.path.abspath(__file__)); SRC=open(os.path.join(HERE,'world.py')).read()
def part(a,b): i=SRC.index(a); return SRC[i:SRC.index(b,i)] if b else SRC[i:]
def use(t): exec(compile(t,'world.py','exec'),globals())
use(part('import bpy','def tex_sky')); OUT=os.path.join(HERE,'out',MAP); os.makedirs(OUT,exist_ok=True); random.seed(71 if VOL else 44)
use('S.view_settings.view_transform'+part("S.view_settings.view_transform",'# =====')[len('S.view_settings.view_transform'):])
SUN=(-.60,.56,.57) if VOL else (.58,.50,-.64)       # towards the sun, in game space
def light(ramp,cloud,shade,lo,hi,sun,energy,strength,aurora=False):
    w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; n=w.node_tree.nodes; l=w.node_tree.links; tc=n.new('ShaderNodeTexCoord'); sx=n.new('ShaderNodeSeparateXYZ'); l.new(tc.outputs['Generated'],sx.inputs[0]); r=n.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position,e[0].color=ramp[0][0],lin(ramp[0][1]); e[1].position,e[1].color=ramp[-1][0],lin(ramp[-1][1])
    for p,c in ramp[1:-1]: q=e.new(p); q.color=lin(c)
    l.new(sx.outputs[2],r.inputs[0]); mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1.5,1.5,5.2); l.new(tc.outputs['Generated'],mp.inputs[0]); t=n.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=2.3; t.inputs['Detail'].default_value=9; t.inputs['Roughness'].default_value=.58; t.inputs['Distortion'].default_value=.3; l.new(mp.outputs[0],t.inputs['Vector'])
    cr=n.new('ShaderNodeMapRange'); cr.interpolation_type='SMOOTHSTEP'; cr.inputs['From Min'].default_value=lo; cr.inputs['From Max'].default_value=hi; l.new(t.outputs[0],cr.inputs['Value']); sh=n.new('ShaderNodeValToRGB'); sh.color_ramp.elements[0].color=lin(cloud); sh.color_ramp.elements[1].color=lin(shade); sh.color_ramp.elements[0].position=.5; sh.color_ramp.elements[1].position=.8; l.new(t.outputs[0],sh.inputs[0]); m=n.new('ShaderNodeMix'); m.data_type='RGBA'; l.new(cr.outputs[0],m.inputs[0]); l.new(r.outputs[0],m.inputs[6]); l.new(sh.outputs[0],m.inputs[7]); out=m.outputs[2]
    if aurora:      # soft green curtains high in the north
        def M(op,a,b=0.):
            x=n.new('ShaderNodeMath'); x.operation=op
            for i,v in enumerate((a,b)):
                if hasattr(v,'node'): l.new(v,x.inputs[i])
                else: x.inputs[i].default_value=v
            return x.outputs[0]
        def st(v,a,b): x=n.new('ShaderNodeMapRange'); x.interpolation_type='SMOOTHSTEP'; l.new(v,x.inputs['Value']); x.inputs['From Min'].default_value=a; x.inputs['From Max'].default_value=b; return x.outputs[0]
        wv=n.new('ShaderNodeTexNoise'); wv.inputs['Scale'].default_value=2.2; wv.inputs['Detail'].default_value=3; fl=n.new('ShaderNodeMapping'); fl.inputs['Scale'].default_value=(1,1,.05); l.new(tc.outputs['Generated'],fl.inputs[0]); l.new(fl.outputs[0],wv.inputs['Vector']); ray=n.new('ShaderNodeTexNoise'); ray.inputs['Scale'].default_value=26; ray.inputs['Detail'].default_value=2; l.new(fl.outputs[0],ray.inputs['Vector'])
        for off,g_ in ((0.,1.),(.16,.6)):
            low=M('ADD',M('MULTIPLY',M('SUBTRACT',wv.outputs[0],.5),1.5),.34+off); up=M('SUBTRACT',sx.outputs[2],low); band=M('MULTIPLY',st(up,-.015,.035),st(up,.36,.0)); band=M('MULTIPLY',M('MULTIPLY',band,M('ADD',M('MULTIPLY',ray.outputs[0],.9),.25)),g_*.62); hue=n.new('ShaderNodeMix'); hue.data_type='RGBA'; l.new(st(up,.02,.26),hue.inputs[0]); hue.inputs[6].default_value=lin('#4df2ae'); hue.inputs[7].default_value=lin('#8a7bf0'); ad=n.new('ShaderNodeMix'); ad.data_type='RGBA'; ad.blend_type='ADD'; l.new(band,ad.inputs[0]); l.new(out,ad.inputs[6]); l.new(hue.outputs[2],ad.inputs[7]); out=ad.outputs[2]
    l.new(out,n['Background'].inputs[0]); n['Background'].inputs[1].default_value=strength
    s=bpy.data.lights.new('sun','SUN'); s.energy=energy; s.angle=.025; s.color=sun; o=bpy.data.objects.new('sun',s); COL.objects.link(o); o.rotation_euler=Vector((-SUN[0],SUN[2],-SUN[1])).to_track_quat('-Z','Y').to_euler()
if VOL: light([(0.,'#f7c384'),(.1,'#ee9a5c'),(.32,'#b5695a'),(1.,'#4a3f5c')] if SKY else [(0.,'#e8c8a8'),(.12,'#cfa98f'),(.36,'#a18d92'),(1.,'#737a94')],'#f0b48c' if SKY else '#d8bfae','#6b4e55',.46,.7,(1,.83,.66),5.4,1. if SKY else 2.3)
else: light([(0.,'#f6e3da'),(.1,'#cfdcec'),(.34,'#7fa9d6'),(1.,'#2d5694')],'#ffffff','#b9c6dc',.55,.76,(1,.90,.78),4.0,1. if SKY else 2.1,True)

# ================================================= the view outside
if SKY:
    n=300; v=[]; PK=[(95,-235,165,150)] if not VOL else [(-60,-190,190,165)]; vx,vz=PK[0][:2]
    def hgt(x,z):
        r=math.hypot(x,z); a=max(0,min(1,(r-60)/170))
        if VOL:
            h=(mn.fractal(Vector((x*.007,z*.007,13)),1.,2.,5)+.3)*52*a+mn.fractal(Vector((x*.03,z*.03,7)),.9,2.,4)*7*a-8; k=mn.noise(Vector((x*.012,z*.012,2))); h+=sm_(k,.12,.24)*24*a       # mesas
            d=math.hypot(x-vx,z-vz); return max(h,max(0,1-d/175)**1.65*195-max(0,1-d/20)*30-6) if d<175 else h
        q=1-abs(mn.noise(Vector((x*.0085,z*.0085,3)))*1.7); return max(0,q)**3*165*a**1.4+mn.fractal(Vector((x*.02,z*.02,7)),.9,2.,5)*13*a-8
    def sm_(x,a,b): t=max(0,min(1,(x-a)/(b-a))); return t*t*(3-2*t)
    for i in range(n+1):
        for j in range(n+1): x=(i/n-.5); z=(j/n-.5); x=math.copysign(abs(2*x)**1.35,x)*620; z=math.copysign(abs(2*z)**1.35,z)*620; v.append((x,hgt(x,z),z))
    f=[(i*(n+1)+j,i*(n+1)+j+1,(i+1)*(n+1)+j+1,(i+1)*(n+1)+j) for i in range(n) for j in range(n)]
    g=G('hills'); up=g.up(); lava=None
    if VOL:
        c=g.mix(g.step(up,.55,.85),g.mix(g.noise(.09,8),lin('#5a3428'),lin('#a86a48')),g.mix(g.noise(.2,6),lin('#4a3a30'),lin('#8a6848'))); band=g.math('SINE',g.math('ADD',g.math('MULTIPLY',g.h(),.8),g.math('MULTIPLY',g.noise(.05,5),9.))); c=g.mix(g.math('MULTIPLY',g.math('MULTIPLY',g.step(band,.1,.9),g.step(up,.9,.6)),.3),c,lin('#c08a60'))
        sep=g.n.new('ShaderNodeSeparateXYZ'); g.l.new(g.pos,sep.inputs[0]); dx=g.math('SUBTRACT',sep.outputs[0],float(vx)); dy=g.math('SUBTRACT',sep.outputs[1],float(-vz)); d=g.math('SQRT',g.math('ADD',g.math('MULTIPLY',dx,dx),g.math('MULTIPLY',dy,dy))); c=g.mix(g.step(d,130,95),c,g.mix(g.noise(.11,9),lin('#1d1719'),lin('#54433f')))
        w=g.math('ADD',g.math('ARCTAN2',dy,dx),g.math('MULTIPLY',g.math('SUBTRACT',g.noise(.045,3),.5),1.7)); riv=g.math('ABSOLUTE',g.math('SINE',g.math('MULTIPLY',w,5.5))); lava=g.math('MAXIMUM',g.math('MULTIPLY',g.step(riv,.15,.03),g.step(d,115,55)),g.step(d,20,13))
    else:
        c=g.mix(g.step(g.math('ADD',up,g.math('MULTIPLY',g.math('SUBTRACT',g.noise(.07,8),.5),.5)),.5,.72),g.mix(g.noise(.08,8),lin('#4b5566'),lin('#8290a3')),lin('#eef4fb'))
    g.color(c); hz=g.n.new('ShaderNodeCameraData'); fog=g.math('MULTIPLY',g.step(hz.outputs['View Distance'],60.,720.),.6); sh=g.b.outputs[0]
    if lava is not None: em=g.n.new('ShaderNodeEmission'); g.l.new(g.mix(g.step(lava,.3,1.),lin('#ff3a08'),lin('#ffc04a')),em.inputs[0]); em.inputs[1].default_value=6.; m1=g.n.new('ShaderNodeMixShader'); g.l.new(lava,m1.inputs[0]); g.l.new(sh,m1.inputs[1]); g.l.new(em.outputs[0],m1.inputs[2]); sh=m1.outputs[0]; fog=g.math('MULTIPLY',fog,g.math('SUBTRACT',1.,g.math('MULTIPLY',lava,.85)))
    fe=g.n.new('ShaderNodeEmission'); fe.inputs[0].default_value=lin('#e2a27a' if VOL else '#c9d9ec'); fe.inputs[1].default_value=.7; m2=g.n.new('ShaderNodeMixShader'); g.l.new(fog,m2.inputs[0]); g.l.new(sh,m2.inputs[1]); g.l.new(fe.outputs[0],m2.inputs[2]); g.l.new(m2.outputs[0],g.n['Material Output'].inputs[0]); mk('hills',v,f,[g.m],smooth=True)
    tv=[];tf=[]
    for i in range(2600 if VOL else 11000):       # dead snags, or a fir forest
        a=U(0,6.283); r=58+U(0,1)**1.5*200; x=math.cos(a)*r; z=math.sin(a)*r; y=hgt(x,z)
        if y>(8 if VOL else 30) or (VOL and math.hypot(x-vx,z-vz)<120): continue
        s=U(1.6,3.2)*(.8 if VOL else 1); b=len(tv); k=6; lv_=((.5,.0),(.9,.35),(.55,.75),(.12,.95)) if VOL else ((.95,.2),(.35,1.3),(.7,1.25),(.2,2.3),(.42,2.2),(.01,3.5))
        for lv,(rr,yy) in enumerate(lv_):
            for q in range(k): t=q/k*6.283+lv*.5; tv.append((x+math.cos(t)*rr*s,y+yy*s,z+math.sin(t)*rr*s))
        for lv in range(len(lv_)-1):
            for q in range(k): c1=(q+1)%k; tf.append((b+lv*k+q,b+(lv+1)*k+q,b+(lv+1)*k+c1,b+lv*k+c1))
    g2=G('trees'); up2=g2.up(); g2.color(lin('#2a201c') if False else (g2.mix(g2.noise(1.,4),lin('#4a3a2a'),lin('#94683c')) if VOL else g2.mix(g2.step(g2.math('ADD',up2,g2.math('MULTIPLY',g2.math('SUBTRACT',g2.noise(1.4,4),.5),1.1)),.25,.6),lin('#2f4a4a'),lin('#e6eef6')))); mk('trees',tv,tf,[g2.m])
    if VOL:
        pv=[];pf=[]
        for i in range(60):
            t=i/59; cx_=vx+t*t*190+U(-1,1)*(6+36*t); cy=182+t*170+U(-1,1)*10; cz=vz-t*20+U(-1,1)*(6+32*t); rr=11+40*t*U(.7,1.2); b=len(pv); N=16
            for j in range(N+1):
                for k in range(N): th=math.pi*j/N; ph=2*math.pi*k/N; d=V(math.sin(th)*math.cos(ph),math.cos(th),math.sin(th)*math.sin(ph)); q=1+.38*mn.fractal(Vector(d*1.9+V(i*3.1,0,0)),1.,2.,4); pv.append((cx_+d[0]*rr*q,cy+d[1]*rr*q,cz+d[2]*rr*q))
            for j in range(N):
                for k in range(N): c1=(k+1)%N; pf.append((b+j*N+k,b+(j+1)*N+k,b+(j+1)*N+c1,b+j*N+c1))
        g3=G('ash'); g3.color(g3.mix(g3.noise(.05,5),lin('#4a4043'),lin('#8f7a72'))); near=g3.n.new('ShaderNodeSeparateXYZ'); g3.l.new(g3.pos,near.inputs[0]); hot=g3.step(near.outputs[2],235,178); g3.l.new(g3.mix(hot,lin('#a8786a'),lin('#ff6a20')),g3.b.inputs['Emission Color']); g3.l.new(g3.math('ADD',.16,g3.math('MULTIPLY',hot,1.1)),g3.b.inputs['Emission Strength']); g3.bump(g3.noise(.12,7),5.); mk('ash',pv,pf,[g3.m],smooth=True)
    use(part("    c=bpy.data.cameras.new('c'); c.type='PANO'",'# =====').replace('\n    ','\n').strip())
    sys.exit()

# ================================================= the ground plan
use(part('def sm(x,a,b)','def H(x,z)'))
HX,HZ,HA=(-4.2,2.6,.62) if VOL else (4.4,-3.2,1.95)       # the hill: where, and turned how far
WF=V(16.6,0,-11.4) if VOL else V(-13.2,0,-15.2); wy=math.atan2(-WF[0],-WF[2]); f_=V(math.sin(wy),0,math.cos(wy)); s_=V(f_[2],0,-f_[0]); POOL=WF+f_*3.2 if VOL else WF+f_*4.6; PR=2.3 if VOL else 3.7
BONES=(9.6,10.2)
def local(x,z): x-=HX; z-=HZ; c,s=math.cos(HA),math.sin(HA); return x*c-z*s,x*s+z*c
def world(x,z): c,s=math.cos(HA),math.sin(HA); return x*c+z*s+HX,-x*s+z*c+HZ
def off(x,z):
    """how far outside the hill and its ramps"""
    a,b=map(abs,local(x,z)); q=lambda w,l:math.hypot(max(a-w,0),max(b-l,0)); return min(q(4.9,4.9),q(2.2,11.6))
def H(x,z):
    f=sm(off(x,z),.7,4.5); p=math.hypot(x-POOL[0],z-POOL[2]); h=(nz(x,z,31. if VOL else 57.,.12)*(1.45 if VOL else 1.25)+nz(x,z,5.,.32)*.26)*f; k=sm(p,PR*.95,PR+2.6); return h*k+(-.12 if VOL else -.2)*(1-sm(p,PR*.7,PR+.6))
_e=[world(0,s*12.4) for s in (-1,1)]; _t=[world(s*6.6,0) for s in (-1,1)]
def curve(p,n=10):
    o=[]; p=[p[0]]+p+[p[-1]]
    for i in range(1,len(p)-2):
        for k in range(n): t=k/n; o.append(tuple(.5*(2*p[i][a]+(p[i+1][a]-p[i-1][a])*t+(2*p[i-1][a]-5*p[i][a]+4*p[i+1][a]-p[i+2][a])*t*t+(-p[i-1][a]+3*p[i][a]-3*p[i+1][a]+p[i+2][a])*t**3) for a in (0,1)))
    return o+[p[-1]]
pol=lambda r,a:(math.cos(a)*r,math.sin(a)*r); ring=[pol((15.4 if VOL else 14.6)+math.sin(k*(1.9 if VOL else 2.6))*2.2,k*math.pi/6) for k in range(13)]; ring[-1]=ring[0]
near=lambda p:min(ring,key=lambda q:math.hypot(q[0]-p[0],q[1]-p[1]))
PATHS=[curve(ring)]+[curve([p,((p[0]+near(p)[0])/2+.8,(p[1]+near(p)[1])/2-.6),near(p)],6) for p in _e+_t]+([curve([_t[0],pol(9.5,-2.2),pol(10,-1.4),(POOL[0]-3,POOL[2]+1.5)]),curve([_e[1],(7,8),BONES,pol(20,.6)])] if VOL else [curve([_t[1],(-3,4),(-9,-3),(POOL[0]+1,POOL[2]+3)]),curve([_e[0],(1,12),(-8,13),pol(20,2.6)])])
SEG=np.array([(a[0],a[1],b[0],b[1]) for p in PATHS for a,b in zip(p,p[1:])],float)
def trail(x,z):
    x+=nz(x,z,9.,.2)*1.1; z+=nz(x,z,19.,.2)*1.1; a=SEG[:,:2]; d=SEG[:,2:]-a; q=np.array([x,z])-a; t=np.clip((q*d).sum(1)/np.maximum((d*d).sum(1),1e-9),0,1); m=np.hypot(*(q-d*t[:,None]).T).min(); return sm(m,.7,1.5)*sm(off(x,z),.2,1.5)*sm(math.hypot(x-POOL[0],z-POOL[2]),PR,PR+1.2)
use(part('COLL=[]; KEEP=[]','# temple:'))
HM=rot(HA)
def at(c): return HM@V(*c)+V(HX,0,HZ)
def hb(c,s,M=None,*k): block(at(c),s,HM@(np.eye(3) if M is None else M),*k)
def hc(c,s,pitch=0.): box_c(at(c),s,HA,pitch)
def face(idx,out):
    p=[V(*SV[i]) for i in idx[:3]]; n=np.cross(p[1]-p[0],p[2]-p[1]); SF.append(tuple(idx) if n@V(*out)>0 else tuple(idx[::-1])); SM.append(0)
T=4.5; TH=3.0
# what you bump into on the hill is the same shape as the temple, so every map plays by the same rules
for s in (-1,1): hc((0,TH/2,s*(T+1.5)/2),(2*T,TH,T-1.5)); p0=V(0,-.12,s*(T+6.25)); p1=V(0,TH+.5,s*(T-.1)); hc((p0+p1)/2,(3.5,.3,np.linalg.norm(p1-p0)),math.atan2(p1[1]-p0[1],abs(p1[2]-p0[2]))*s)
hc((0,TH+.3,0),(2*T,.6,2*T)); hc((0,TH+.95,0),(1.5,.7,1.5))
for x in (-1,1):
    for z in (-1,1): hc((x*3.5,TH+1.3,z*3.4),(.8,1.4,.8))
KEEP.append((HX,HZ,5.4))
def prism(p,d,L,r,tip=.35,k=6):
    """a leaning crystal"""
    d=unit_(V(*d)); u=unit_(np.cross(d,V(0,0,1) if abs(d[2])<.9 else V(1,0,0))); w=np.cross(d,u); b=len(SV); a0=U(0,6)
    for h_,q in ((0,1.),(L*(1-tip)*.5,.97),(L*(1-tip),.9)):
        for i in range(k): a=a0+6.2832*i/k; SV.append(V(*p)+d*(h_+U(-.05,.05)*L*(h_>0))+(u*math.cos(a)+w*math.sin(a))*r*q)
    SV.append(V(*p)+d*L+(u*U(-.3,.3)+w*U(-.3,.3))*r)
    for i in range(k):
        j=(i+1)%k; o=u*math.cos(a0+6.2832*(i+.5)/k)+w*math.sin(a0+6.2832*(i+.5)/k)
        for m in (0,1): face([b+m*k+i,b+m*k+j,b+m*k+k+j,b+m*k+k+i],o)
        face([b+2*k+i,b+2*k+j,b+3*k],o+d*.3)
unit_=lambda v:v/max(1e-9,np.linalg.norm(v))
def hexes(cells,s,turn=0.,o=(0,0)):
    """packed basalt columns. cells: (q,r) -> (bottom, top). Only the sides you can see are made"""
    ct,st=math.cos(turn),math.sin(turn); P=lambda x,z:(x*ct+z*st+o[0],-x*st+z*ct+o[1]); NB=((0,1),(-1,1),(-1,0),(0,-1),(1,-1),(1,0))
    for (q,r),(lo,hi) in cells.items():
        x=s*(q+r/2); z=s*.866*r; jy=U(-.035,.035); hi+=jy; cs=[(x+s*.577*.985*math.cos(math.radians(30+60*k)),z+s*.577*.985*math.sin(math.radians(30+60*k))) for k in range(6)]; b=len(SV); tl=[U(-.02,.02) for _ in range(6)]
        for g_,dy in ((1.,-.05),(.88,0.)):
            for k,(cx,cz) in enumerate(cs): X,Z=P(x+(cx-x)*g_,z+(cz-z)*g_); SV.append(V(X,hi+dy+tl[k],Z))
        for k in range(6): j=(k+1)%6; X,Z=P(math.cos(math.radians(60+60*k)),math.sin(math.radians(60+60*k))); face([b+k,b+j,b+6+j,b+6+k],(X-o[0],1,Z-o[1]))
        face([b+6+k for k in range(6)],(0,1,0))
        if lo>.5: c0=len(SV); [SV.append(V(*(lambda t:(t[0],lo,t[1]))(P(*c)))) for c in cs]; face([c0+k for k in range(6)],(0,-1,0))
        for k,(dq,dr) in enumerate(NB):
            nb_=cells.get((q+dq,r+dr)); spans=[(lo,hi-.05)]
            if nb_: spans=[(a,b_) for a,b_ in ((lo,min(hi-.05,nb_[0])),(max(lo,nb_[1]-.06),hi-.05)) if b_-a>.02]
            j=(k+1)%6; ox,oz=P(math.cos(math.radians(60+60*k)),math.sin(math.radians(60+60*k)))
            for a,b_ in spans:
                m=max(1,round((b_-a)/.95)); c0=len(SV); wob=[U(-.03,.03) for _ in range(m+1)]
                for i in range(m+1):
                    for c in (cs[k],cs[j]): y=a+(b_-a)*i/m; X,Z=P(c[0]+(c[0]-x)*wob[i],c[1]+(c[1]-z)*wob[i]); SV.append(V(X,y+(tl[k if c is cs[k] else j] if i==m and b_>hi-.06 else 0),Z))
                for i in range(m): face([c0+2*i,c0+2*i+1,c0+2*i+3,c0+2*i+2],(ox-o[0],0,oz-o[1]))
if VOL:
    s=.66; C_={}
    for q in range(-40,41):
        for r in range(-24,25):
            x=s*(q+r/2); z=s*.866*r; ax,az=abs(x),abs(z)
            if ax<4.62 and az<4.62: top=TH+.6; top=(TH+.6+(1.3 if ax>3.2 and az>3.1 else 0)+(.7 if ax<.75 and az<.75 else 0)); C_[(q,r)]=(TH-.05+.12*math.sin(x*3) if az<1.42 else -.3,top+(U(0,.35) if ax>3.2 and az>3.1 else 0))
            elif ax<1.62 and az<10.9: C_[(q,r)]=(-.3,max(.12,(TH+.62)*(1-(az-4.6)/6.25)))
            elif ax<2.3 and az<10.4: C_[(q,r)]=(-.3,max(.15,(TH+.62)*(1-(az-4.6)/6.25)+U(.1,.42)))
            elif ax<5.5 and az<5.5 and az>1.9 and random.random()<.62: C_[(q,r)]=(-.3,U(.5,2.7))
    hexes(C_,s,HA,(HX,HZ))
else:
    for s in (-1,1):       # a broken glacier, with a blue cave through it
        for x0,x1 in ((-T,-1.6),(-1.6,1.5),(1.5,T)):
            for y0,y1 in ((-.2,1.55),(1.5,TH+.02)): hb(((x0+x1)/2+U(-.08,.08),(y0+y1)/2,s*(1.5+T)/2),(x1-x0+.16,y1-y0+.1,T-1.5+U(.0,.24)),rot(U(-.03,.03),U(-.03,.03),0),.2,5)
        for i in range(9): t=(i+.5)/9; z=s*(T+6.1*(1-t)); y=(i+1)*(TH+.62)/9; hb((U(-.06,.06),y/2-.08,z),(3.1+U(0,.4),y+.1,.8),rot(U(-.05,.05)),.07,3)
        for x in (-1,1):
            for i in range(3): t=(i+.5)/3; hb((x*1.95,(i+1)*.62-.1,s*(T+6.1*(1-t))),(.75,(i+1)*1.24+U(0,.4),2.0),rot(U(-.12,.12),0,U(-.06,.06)),.16,4)
    for i in range(3):
        for j in range(3): hb((-3+i*3,TH+.3,-3+j*3),(3.1,.62,3.1),rot(U(-.02,.02)),.08,4)
    for x in (-1,1):
        for z in (-1,1):
            for k in range(4): a=U(0,6.283); prism(at((x*3.5+U(-.2,.2),TH+.4,z*3.4+U(-.2,.2))),(math.cos(a)*.22,1,math.sin(a)*.22),U(1.1,1.9),U(.18,.32))
    for k in range(5): a=k*1.3; prism(at((math.cos(a)*.35,TH+.4,math.sin(a)*.35)),(math.cos(a)*.25,1,math.sin(a)*.25),U(.7,1.15),U(.2,.34))
    for sx in (-1,1):
        for i in range(15): z=-1.45+i*.205; prism(at((sx*(T+U(-.35,.06)),TH+.03,z)),(0,-1,0),U(.25,.95)*(.6+abs(z)*.5),U(.045,.1),.85,5)
        for i in range(9): z=random.choice((-1,1))*U(2.,4.6); q=at((sx*(T+U(.2,.7)),-.1,z)); o=HM@V(sx,0,0); prism(q,o*.35+V(U(-.2,.2),1,U(-.2,.2)),U(.8,2.2),U(.2,.42))
# ---- ten pieces of cover, the same mix as the jungle's ruins: 3 corners, 3 arches, 4 walls
SPOT=([(13.2,4.6,.5,'L'),(-13.6,-8.2,1.9,'arch'),(3.2,-14.4,.3,'arch'),(-15.6,9.6,2.4,'L'),(6.2,17.2,1.45,'wall'),(10.4,-4.4,2.2,'L'),(-6.8,-15.6,.6,'wall'),(-7.2,16.4,.9,'wall'),(4.4,-7.8,1.2,'wall'),(18.2,1.4,.1,'arch')] if VOL else
      [(-11.6,3.4,.7,'L'),(13.4,9.0,2.3,'arch'),(-4.2,15.4,.2,'arch'),(16.4,-9.2,1.1,'L'),(5.6,16.6,1.7,'wall'),(-17.6,-4.2,2.7,'L'),(4.0,-17.4,.4,'wall'),(-14.4,10.8,2.1,'wall'),(-6.4,-7.0,.9,'wall'),(18.4,2.6,.05,'arch')])
for i,(x,z,yaw,kind) in enumerate(SPOT):
    y=H(x,z)-.25; d=V(math.sin(yaw),0,math.cos(yaw)); e=V(d[2],0,-d[0]); c=V(x,0,z)
    if kind=='arch':
        for s in (-1,1):
            p=c+d*s*1.8
            if VOL: [rock(p+V(0,y+.5+k*.95,0)-d*s*k*.16,.78-.05*k,(1,.95,1),.22,2,False) for k in range(4)]
            else: [block(p+V(0,y+.55+k*1.02,0)-d*s*k*.14,(1.05-.06*k,1.12,1.05-.06*k),rot(yaw+U(-.15,.15),0,U(-.07,.07)),.12,3) for k in range(3)]
            box_c(p+V(0,y+1.55,0),(.95,3.1,.95),yaw)
        for k in range(5): t=(k-2)/2; q=c+d*t*1.45+V(0,y+3.75-.35*t*t,0); (rock(q,.62,(1,.75,1),.2,2,False) if VOL else block(q,(.9,.72,.95),rot(yaw,-t*.35),.1,3))
        if not VOL:
            for k in range(9): prism(c+d*U(-1.1,1.1)+e*U(-.3,.3)+V(0,y+3.45,0),(0,-1,0),U(.25,.7),U(.04,.08),.85,5)
    else:
        def run(c,d,L,h,yaw):
            if VOL:
                s=.6; cells={}
                for q in range(-9,10):
                    for r in range(-3,4):
                        a_=s*(q+r/2); b_=s*.866*r
                        if abs(a_)<L/2 and abs(b_)<.62: cells[(q,r)]=(-.6,h*U(.55,1.12)*(1-.35*abs(a_)/L*2*random.random()))
                hexes({k:(y+v[0],y+v[1]) for k,v in cells.items()},s,yaw-math.pi/2,(c[0],c[2]))
            else:
                for k in range(round(L/.42)):
                    t=(k+.5)/round(L/.42)-.5; a=U(-.35,.35); prism(c+d*t*L+V(U(-.2,.2),y-.1,U(-.2,.2)),d*a+V(d[2],0,-d[0])*U(-.28,.28)+V(0,1,0),h*U(.65,1.2),U(.3,.46),.3)
            box_c(c+V(0,y+h*.42,0),(.7,h*.85,L),yaw)
        L=3.6; h=2.5; run(c,d,L,h,yaw)
        if kind=='L': q=c+d*L/2; run(q+e*1.2,e,2.4,h,yaw+math.pi/2)
    KEEP.append((x,z,.9))
# ---- the cliff at the edge: a lava fall, or a frozen one
for a,b,y,r in ((-2.9,-.6,1.2,2.),(2.9,-.6,1.2,2.),(-2.2,-1.2,3.6,1.7),(2.2,-1.2,3.6,1.7),(0,-1.9,2.4,2.3),(0,-2.0,5.0,1.8),(-4.6,-.5,.7,1.5),(4.7,-.4,.7,1.5),(-1.6,-1.6,5.9,1.2),(1.7,-1.6,5.9,1.2),(-3.6,-1.0,2.7,1.3),(3.6,-1.0,2.6,1.4)): p=WF+s_*a+f_*b; rock((p[0],y,p[2]),r,(1,1.05,1),.32,3)
GLOW=[]
if VOL:
    for i in range(13): a=i*.4833; p=POOL+V(math.cos(a),0,math.sin(a))*U(2.35,2.6); (rock((p[0],H(p[0],p[2])+.12,p[2]),U(.42,.62),(1,.8,1),.3,1) if (p-WF)@f_>1.4 else None)
    COLL.append(dict(t='post',c=[float(POOL[0]),.2,float(POOL[2])],r=2.2,h=1.3)); GLOW=[(POOL+V(0,H(POOL[0],POOL[2])+.33,0),2.2,None),(WF+f_*.75+V(0,2.9,0),1.25,3.)]
else:
    for i in range(34): a=U(-1.7,1.7); h=U(3.2,6.3)*(1-abs(a)*.16); q=WF+s_*a+f_*U(.35,1.15); prism(q+V(0,h,0),(0,-1,0),h+.25,U(.13,.32),.55,6)
    for i in range(10): a=U(-1.9,1.9); q=WF+s_*a+f_*U(1.1,1.7); prism(q+V(0,-.15,0),V(U(-.15,.15),1,U(-.15,.15)),U(.4,1.1),U(.16,.3),.6)
KEEP.append((WF[0],WF[2],4.2)); KEEP.append((POOL[0],POOL[2],PR+.4))
# ---- trunks and leaves, with this map's colours in place of the jungle's
PAL=dict(GREENS=['#7a4a34','#94683c','#66593a','#6d4034','#a08552','#5a5a3c'],banana=['#6f5f30','#8c6a35','#7a4a2a'],grass=['#b08f4e','#8f6d3c','#c7a35c'],flower=['#ff7a24','#ffb03a','#e8432a','#ffd668'],palm=['#6d6a38','#8a6b38','#5b5a34'],vine='#54402c') if VOL else dict(GREENS=['#c4d6da','#9bb8ba','#7fa19f','#dfe9ec','#6e9492','#b4cace'],banana=['#7fa19f'],grass=['#c9c2a4','#e2dfcf','#b3a988'],flower=['#7fb7ee','#e9f3ff','#a593ee','#6fd3e0'],palm=['#5f8583'],vine='#c3d9e8')
t=part('BV=[];BF=[]','grow(17,')
for a,b in (("['#3c6238','#4d7440','#65833f','#36573c','#7a8c46','#2f5038']","PAL['GREENS']"),("['#587f3f','#6c8c45','#48723c']","PAL['banana']"),("['#788a45','#8c9850','#5f763c']","PAL['grass']"),("['#e2452c','#f08a2a','#d8367a','#f2d24a']","PAL['flower']"),("['#58793c','#486b39','#6b8442']","PAL['palm']"),("tint('#3a5c28')","tint(PAL['vine'])"),("tint('#4a8a30')","tint(PAL['vine'])"),("tint('#3f7f2c')","tint(PAL['grass'][0])")): assert a in t,a; t=t.replace(a,b)
use(t)
def free(x,z,pad): return all(math.hypot(x-k[0],z-k[1])>k[2]+pad for k in KEEP) and off(x,z)>pad*.6+.1
mixc=lambda a,b,t:tuple(x*(1-t)+y*t for x,y in zip(a,b)); SNOW=lin('#f4f9ff')[:3]
if VOL:      # something enormous died here
    bx,bz=BONES; ba=.75; bd=V(math.sin(ba),0,math.cos(ba)); be=V(bd[2],0,-bd[0]); bc=V(bx,H(bx,bz),bz); sp=lambda t:bc+bd*(t*3.4)+V(0,2.15-.8*t*t-.25*t,0)
    tube([sp(t) for t in np.linspace(-1.35,1.2,16)],[.10+.14*math.cos(t*1.2) for t in np.linspace(-1.35,1.2,16)],7)
    for t in np.linspace(-1.3,1.15,17): q=sp(t); tube([q,q+V(0,.42,0)-bd*.12],[.09,.03],5)
    for t in np.linspace(-.85,.8,8):
        k=1-.35*t*t
        for sd in (-1,1): q=sp(t); tube([q,q+be*sd*.85*k+V(0,-.1,0),q+be*sd*1.45*k+V(0,-.85,0),q+be*sd*1.4*k+V(0,-1.6*k,0),q+be*sd*.85*k+V(0,-2.15*k,0)],[.11,.12,.10,.08,.05],6)
        for sd in (-1,1): q=sp(t)+be*sd*1.42*k; COLL.append(dict(t='post',c=[float(q[0]),float(bc[1]+.7),float(q[2])],r=.13,h=1.6))
    sk=sp(1.2)+bd*.5; n0=len(BV); tube([sk-bd*.45,sk-bd*.1,sk+bd*.5+V(0,-.1,0),sk+bd*1.15+V(0,-.3,0)],[.25,.5,.36,.16],9); tube([sk+V(0,-.45,0),sk+bd*.6+V(0,-.62,0),sk+bd*1.1+V(0,-.62,0)],[.2,.17,.1],7)
    for sd in (-1,1): tube([sk+be*sd*.35+V(0,.25,0),sk+be*sd*.5-bd*.45+V(0,.75,0),sk+be*sd*.5-bd*.7+V(0,1.2,0)],[.13,.09,.02],6)
    COLL.append(dict(t='ball',c=[float(x) for x in sk+bd*.3],r=.55)); KEEP.append((bx,bz,3.1)); KEEP.append((float(sk[0]),float(sk[2]),1.))
n=0
while n<22:
    a=U(0,6.283); r=U(8.2,20.8); x,z=math.cos(a)*r,math.sin(a)*r
    if trail(x,z)<.95 or off(x,z)<1.2 or any(math.hypot(x-k[0],z-k[1])<k[2]+1. for k in KEEP): continue
    s=U(.6,1.5); rock((x,H(x,z)+s*.22,z),s,(1,U(.65,.95),1),.32,2); KEEP.append((x,z,s*.9)); n+=1
def cycad(p,s):
    """a fat stump with a crown of stiff leaves right down to the ground"""
    tube([p-V(0,.15,0),p+V(0,s*.2,0),p+V(0,s*.34,0)],[.2*s/2.6,.24*s/2.6,.12*s/2.6],8); c=random.choice(PAL['banana'])
    for i in range(17): a=2.4*i; frond(p+V(0,s*U(.2,.36),0),V(math.cos(a),0,math.sin(a)),s*U(.5,.72),U(.6,1.1) if i<10 else U(.3,.5),12,.2,tint(c),U(.3,.8) if i<10 else U(1.1,1.7))
def agave(p,s):
    c=random.choice(PAL['GREENS'][:5])
    for i in range(random.randint(9,13)): a=2.4*i+U(-.2,.2); blade(p,V(math.cos(a),0,math.sin(a)),s*U(.5,.8),s*U(.06,.1),U(.1,.45),tint(c),3,U(.5,1.5),.25)
def snag(p,h):
    """a burnt tree with a few ember-coloured leaves left"""
    a=U(0,6.283); ln=V(math.cos(a),0,math.sin(a))*.6; r=U(.28,.4); pts=[p+V(0,-.35,0),p+V(0,.25,0)]+[p+ln*t+V(nz(t*3,p[0])*.5,h*t,nz(t*3,p[2])*.5) for t in (.25,.48,.7,.88)]; tube(pts,[r*1.8,r*1.3,r,r*.8,r*.6,r*.3],14,1.)
    for i in range(7):
        b=.9*i+U(-.2,.2); k=random.choice((3,4,5)); st=pts[k]; e=st+V(math.cos(b)*U(1.1,2.1),U(.3,1.2),math.sin(b)*U(1.1,2.1)); m=(st+e)/2+V(0,U(-.1,.25),0); tube([st,m,e],[r*.36,r*.22,r*.06],5); c=random.choice(['#b4683a','#c48a48','#84503a','#9a7444'])
        for q_ in range(75):
            q=V(U(-1,1),U(-1,1),U(-1,1)); g=e+q*V(1.05,.6,1.05); o=unit(V(q[0]+U(-.6,.6),0,q[2]+U(-.6,.6))); kite(g,o,U(.36,.55),U(.1,.16),tuple(x*(.6+.5*(q[1]*.5+.5)) for x in tint(c)),U(-.1,.4))
    COLL.append(dict(t='post',c=[float(p[0]),float(p[1]+2.4),float(p[2])],r=float(r*1.2),h=5.4))
def fir(p,h,wide=.34,skirt=.16,col=True,dense=1.):
    r=.05*h; tube([p-V(0,.3,0),p+V(0,h*.3,0),p+V(0,h*.96,0)],[r*1.25,r*.85,.02],8); n=int(h*2.5)+3; c=random.choice(['#2f5650','#3b6358','#274a4c'])
    for i in range(n):
        t=i/(n-1); y=h*(skirt+(1-skirt)*t); w=h*wide*(1-t)**.82+.1; m=max(5,int((8+w*9)*dense))
        for k in range(m):
            a=6.283*k/m+i*.7+U(-.15,.15); d=V(math.cos(a),0,math.sin(a)); l=w*U(.8,1.12); dr=U(.32,.5); b=p+V(0,y,0); s=unit(np.cross(d,V(0,1,0))); e=b+d*l-V(0,l*dr,0); mid=b+d*l*.55-V(0,l*dr*.35,0); wd=l*.17+.04; sn=U(.35,1.) if random.random()<.72 else U(0,.2); base=tint(c); up_=mixc(base,SNOW,sn)
            lf([b,mid-s*wd-V(0,.05*l,0),e,mid+s*wd-V(0,.05*l,0),mid+V(0,.06*l,0)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],up_); lf([mid-s*wd-V(0,.07*l,0),e-V(0,.02,0),mid+s*wd-V(0,.07*l,0),mid-V(0,.24*l+.05,0)],[(0,3,1),(1,3,2)],tuple(x*.75 for x in base))
    if col: COLL.append(dict(t='post',c=[float(p[0]),float(p[1]+2.4),float(p[2])],r=float(r*1.15),h=5.4))
def firlet(p,s): fir(p,s,.42,.05,False,1.25)
def reeds(p,s):
    """a clump of tall frosted grass"""
    c=random.choice(['#b9ad86','#cfc6a4','#9fa58c'])
    for i in range(20):
        a=U(0,6.283); d=V(math.cos(a),0,math.sin(a)); q=p+d*U(0,.16)*s; w=unit(np.cross(d,V(0,1,0)))*.022*s; h=s*U(.55,1.); m=q+d*h*.16+V(0,h*.62,0); e=q+d*h*U(.35,.6)+V(0,h*U(.82,1.),0); k=tint(c); lf([q-w,q+w,m+w,m-w],[(0,1,2,3)],k); lf([m-w*1.3,m+w*1.3,e],[(0,1,2)],mixc(k,SNOW,U(.3,.9)))
def drift(p,s):
    """a bush under snow"""
    c=random.choice(['#3f6660','#54776e','#6a7a5c'])
    for i in range(95):
        a=U(0,6.283); e=math.acos(U(-.05,1)); d=V(math.sin(e)*math.cos(a),math.cos(e)*.95,math.sin(e)*math.sin(a)); r=U(.6,1.)*s; q=p+d*r+V(0,.1,0); o=unit(V(d[0]+U(-.5,.5),0,d[2]+U(-.5,.5))); blade(q,o,s*U(.24,.34),s*U(.08,.11),.5,tuple(x*(.6+.45*(r/s)) for x in mixc(tint(c),SNOW,min(1,max(0,d[1]*1.15+U(-.35,.25))))),2,U(-.1,.35),.1)
if VOL: grow(17,8,20.6,1.1,.97,snag,1.1,(4.6,6.4)); grow(13,8,20.8,.9,.9,palm,.8,(3.8,5.4)); big,mid_,low=cycad,bush,agave
else: grow(17,8,20.6,1.1,.97,lambda p,h:fir(p,h),1.1,(5.6,7.6)); grow(13,8,20.8,.9,.9,lambda p,h:fir(p,h,.3),.8,(4.0,5.6)); big,mid_,low=firlet,drift,reeds
hide_=grow(58,5.5,21,.35,.96,big,.45,(2.3,3.5)); hide_+=grow(110,5.5,21.2,.1,.93,mid_,.35,(.75,1.35)); KEEP[:]=[k if i<48 else (k[0],k[1],k[2]*.4) for i,k in enumerate(KEEP)]
hide_+=grow(230,5,21.4,-.15,.9,low,0,(1.0,1.9)); grow(330,5,21.5,-.15,.7,fern,0,(.75,1.45)); grow(760,5,21.5,-.2,.25,grass,0,(.3,.75)); grow(38,5,21,-.1,.6,flower,0,(.5,.8))
if VOL:
    for i in range(30): a=U(0,6.283); r=U(8,21); x,z=math.cos(a)*r,math.sin(a)*r; vine(V(x,DH*math.sqrt(max(0,1-r*r/((R+1)**2)))-.05,z),U(1.,3.))
else:
    for i in range(210):       # icicles along the frame
        a=U(0,6.283); r=U(6,21.5); x,z=math.cos(a)*r,math.sin(a)*r; q=V(x,DH*math.sqrt(max(0,1-r*r/((R+1)**2)))-.02,z); L=U(.25,.9)
        for b in (0,1.57): w=V(math.cos(b),0,math.sin(b))*L*.07; lf([q-w,q+w,q-V(0,L,0)],[(0,1,2)],tint('#d5ecfb',.04))
use(part('DV=[];DF=[]','# ---- paints'))
# ---- paints
def lump(g,x,z): n=g.n.new('ShaderNodeVectorMath'); n.operation='DISTANCE'; fl=g.n.new('ShaderNodeSeparateXYZ'); g.l.new(g.pos,fl.inputs[0]); cb=g.n.new('ShaderNodeCombineXYZ'); g.l.new(fl.outputs[0],cb.inputs[0]); g.l.new(fl.outputs[1],cb.inputs[1]); g.l.new(cb.outputs[0],n.inputs[0]); n.inputs[1].default_value=(x,-z,0); return n.outputs['Value']
g=G('ground'); tr=g.attr('trail'); a=g.noise(1.3,7,.5); b=g.noise(9,6)
if VOL:
    way=g.mix(g.step(b,.3,.7),lin('#77604c'),lin('#a68868')); way=g.mix(g.step(g.vor(5.5).outputs['Distance'],.16,.08),way,lin('#4c4441')); ash=g.mix(g.step(a,.4,.6),g.mix(b,lin('#3a3230'),lin('#63554d')),g.mix(b,lin('#573a2e'),lin('#86604a'))); c=g.mix(g.step(g.math('ADD',tr,g.math('MULTIPLY',g.math('SUBTRACT',b,.5),.9)),.25,.7),way,ash)
    wp=g.n.new('ShaderNodeVectorMath'); wp.operation='ADD'; nq=g.n.new('ShaderNodeTexNoise'); nq.inputs['Scale'].default_value=1.1; g.l.new(g.pos,nq.inputs['Vector']); g.l.new(g.pos,wp.inputs[0]); g.l.new(nq.outputs[1],wp.inputs[1]); ed=g.vor(.62,'DISTANCE_TO_EDGE',wp.outputs[0]).outputs[0]; wh=g.math('MULTIPLY',g.step(g.noise(.17,2),.5,.6),g.step(tr,.55,1.)); hot=g.math('MULTIPLY',g.step(ed,.045,.008),wh); c=g.mix(g.math('MULTIPLY',g.step(ed,.16,.03),wh),c,lin('#1c1514')); heat=g.math('MAXIMUM',hot,g.math('MULTIPLY',g.step(lump(g,POOL[0],POOL[2]),3.1,2.3),.55)); g.l.new(g.mix(heat,lin('#e02c04'),lin('#ff9a2c')),g.b.inputs['Emission Color']); g.l.new(g.math('MULTIPLY',heat,5.),g.b.inputs['Emission Strength'])
else:
    way=g.mix(g.step(b,.3,.7),lin('#a9b3bd'),lin('#d3dbe2')); way=g.mix(g.math('MULTIPLY',g.step(g.noise(3.4,5),.52,.66),.8),way,lin('#80746a')); snow=g.mix(b,lin('#dfe9f3'),lin('#ffffff')); c=g.mix(g.step(g.math('ADD',tr,g.math('MULTIPLY',g.math('SUBTRACT',b,.5),.7)),.2,.6),way,snow)
    ck=g.vor(.8,'DISTANCE_TO_EDGE').outputs[0]; ice=g.mix(g.noise(.9,5,1.2),lin('#4f93b8'),lin('#a9dbea')); ice=g.mix(g.step(ck,.03,.004),ice,lin('#f2fbff')); ice=g.mix(g.math('MULTIPLY',g.step(g.noise(2.2,6),.52,.7),.8),ice,lin('#eef5fb')); c=g.mix(g.step(g.math('ADD',lump(g,POOL[0],POOL[2]),g.math('MULTIPLY',a,1.2)),PR+1.0,PR+.6),c,ice)
g.color(c); g.bump(g.math('ADD',b,g.math('MULTIPLY',g.vor(13).outputs['Distance'],.5 if VOL else .15)),.09 if VOL else .05); MG=g.m
g=G('stone'); up=g.up(); a=g.noise(.8,8,.6); b=g.noise(6,8)
if VOL:
    c=g.mix(g.step(a,.35,.65),lin('#514844'),lin('#85776d')); c=g.mix(g.step(b,.42,.7),c,lin('#3b3432')); c=g.mix(g.math('MULTIPLY',g.step(g.noise(1.9,6),.48,.64),.75),c,lin('#9a5a3a')); c=g.mix(g.math('MULTIPLY',g.step(up,.5,.95),.55),c,g.mix(b,lin('#8c7663'),lin('#b39a7e'))); c=g.mix(g.math('MULTIPLY',g.step(g.h(),.7,-.1),.5),c,lin('#2a2220')); g.bump(g.math('ADD',b,g.math('MULTIPLY',g.noise(24,5),.35)),.07)
else:
    c=g.mix(g.step(a,.3,.7),lin('#5aa6cc'),lin('#b9e3f1')); st=g.n.new('ShaderNodeMapping'); st.inputs['Scale'].default_value=(.5,.5,3.2); g.l.new(g.pos,st.inputs[0]); c=g.mix(g.math('MULTIPLY',g.step(g.noise(1.6,5,.6,st.outputs[0]),.5,.68),.7),c,lin('#e9f7fd')); c=g.mix(g.math('MULTIPLY',g.math('MULTIPLY',g.step(g.vor(.9,'DISTANCE_TO_EDGE').outputs[0],.02,.002),g.step(g.noise(.9,4),.5,.6)),.6),c,lin('#f2fbff')); c=g.mix(g.math('MULTIPLY',g.step(g.noise(.5,5,.9),.52,.7),.55),c,lin('#3f8fbd')); sn=g.step(g.math('ADD',up,g.math('MULTIPLY',g.math('SUBTRACT',b,.5),.7)),.45,.7); c=g.mix(sn,c,lin('#fbfdff')); g.b.inputs['Emission Color'].default_value=lin('#4fb4e6'); g.l.new(g.math('MULTIPLY',g.math('SUBTRACT',1.,sn),.10),g.b.inputs['Emission Strength']); g.bump(b,.035)
g.color(c); MS=g.m
g=G('bark'); mp=g.n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1,1,.16); g.l.new(g.pos,mp.inputs[0]); b=g.noise(13,7,.8,mp.outputs[0]); rg=g.vor(9,'DISTANCE_TO_EDGE',mp.outputs[0]).outputs[0]; c=g.mix(g.step(b,.3,.7),lin('#2a201c' if VOL else '#43352c'),lin('#6e5545' if VOL else '#86705d')); c=g.mix(g.step(rg,.12,.02),c,lin('#15100e'))
if VOL: bn=g.step(lump(g,*BONES),4.6,4.4); c=g.mix(bn,c,g.mix(g.noise(5,6),lin('#b9a27f'),lin('#efe3c8')))
else: c=g.mix(g.math('MULTIPLY',g.step(g.noise(2.2,6),.5,.64),g.step(g.h(),3.,.0)),c,lin('#eaf2f8'))
g.color(c); g.bump(g.math('ADD',b,g.math('MULTIPLY',g.step(rg,.0,.14),g.math('SUBTRACT',1.,bn) if VOL else 1.)),.05); MB=g.m
g=G('leaf'); c=g.n.new('ShaderNodeAttribute'); c.attribute_name='tint'; g.color(c.outputs['Color']); tl=g.n.new('ShaderNodeBsdfTranslucent'); g.l.new(g.mix(1.,c.outputs['Color'],(1.12,1.,.78,1) if VOL else (.95,1.02,1.08,1),'MULTIPLY'),tl.inputs[0]); mx=g.n.new('ShaderNodeMixShader'); mx.inputs[0].default_value=.4; g.l.new(g.b.outputs[0],mx.inputs[1]); g.l.new(tl.outputs[0],mx.inputs[2]); g.l.new(mx.outputs[0],g.n['Material Output'].inputs[0]); g.b.inputs['Roughness'].default_value=.6; ML=g.m
g=G('frame'); g.color(g.mix(g.step(g.noise(2.5,6),.4,.65),lin('#4a3a36' if VOL else '#6d8496'),lin('#7a4a34' if VOL else '#dbe7f0'))); MF=g.m
if GLOW:       # lights the rocks in the bake; the game draws the lava itself
    g=G('lava'); g.b.inputs['Emission Color'].default_value=lin('#ff6a1c'); g.b.inputs['Emission Strength'].default_value=9.
    for p,w,h in GLOW: q=[p+s_*a*w+(f_*b*w if h is None else V(0,b*h,0)) for a,b in ((-1,-1),(1,-1),(1,1),(-1,1))]; mk('lavaglow',q,[(0,1,2,3),(3,2,1,0)],[g.m])
t=part('# ---- objects','# ---- a few honest looks'); a="pool=[-16.2,-5.4])"; assert a in t; t=t[:t.index("only(os_); bpy.ops.object.mode_set")]+"cam=bpy.data.cameras.new('c'); cam.lens=24; co=bpy.data.objects.new('c',cam); COL.objects.link(co); S.camera=co" if 'look' in ARGS else t; use(t.replace(a,"pool=[float(POOL[0]),float(POOL[2])],hill=[HX,HZ,HA])").replace("fall=[list(WF),wy]","fall=[[float(x) for x in WF],wy]"))
t=part("S.view_settings.exposure=.35; C.use_denoising=True",None); i=t.index('enumerate((')+len('enumerate('); j=t.index(')): co.location')+1; p,q=world(0,16),world(15,3)
looks=(((p[0],2.4,p[1]),(HX,2.,HZ)),((-HX*3,6.5,-HZ*4+3),(HX,1.,HZ)),((POOL[0]+f_[0]*7,2.,POOL[2]+f_[2]*7),(WF[0],2.4,WF[2])),((BONES[0]-6,2.4,BONES[1]+2) if VOL else (q[0],1.8,q[1]),(BONES[0],1.2,BONES[1]) if VOL else (HX,1.6,HZ)))
use(t[:i]+'looks'+t[j:])
