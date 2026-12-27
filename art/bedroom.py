"""The parkour map: toy-sized dinos on the rug of a giant bedroom at night. Built with the jungle's own tools (pieces of world.py) and lit the same way.
blender -b --factory-startup -P art/bedroom.py -- bedroom [sky] [quick] [look]   (look: pictures only, no baking)
The book stack in the middle has the same shape to bump into as the other maps' hill. A bunk bed, a block tower and two bridges hang off it."""
import sys, os, math, json, random
ARGS=sys.argv[sys.argv.index('--')+1:]; SKY='sky' in ARGS
HERE=os.path.dirname(os.path.abspath(__file__)); SRC=open(os.path.join(HERE,'world.py')).read()
def part(a,b): i=SRC.index(a); return SRC[i:SRC.index(b,i)] if b else SRC[i:]
def use(t): exec(compile(t,'world.py','exec'),globals())
use(part('import bpy','def tex_sky')); OUT=os.path.join(HERE,'out','bedroom'); os.makedirs(OUT,exist_ok=True); random.seed(12)
use('S.view_settings.view_transform'+part("S.view_settings.view_transform",'# =====')[len('S.view_settings.view_transform'):])
SUN=(-.34,.66,-.67)        # moonlight, in through the window
WOOD=['#c98f56','#b87a45','#d9a566']; TOY=['#e0483c','#f0a32e','#f2d04a','#4fae54','#3f8fd8','#8a5cc8','#e8709c']
def plain(name,c,rough=.7,em=0.):
    g=G(name); g.color(g.mix(g.noise(3.,4),lin(c),tuple(x*.82 for x in lin(c)[:3])+(1,))); g.b.inputs['Roughness'].default_value=rough
    if em: g.b.inputs['Emission Color'].default_value=lin(c); g.b.inputs['Emission Strength'].default_value=em
    return g.m
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=lin('#5f74b8'); w.node_tree.nodes['Background'].inputs[1].default_value=.25 if SKY else .85
def lamp(kind,p,energy,color,size=1.):
    l=bpy.data.lights.new('l',kind); l.energy=energy; l.color=color; o=bpy.data.objects.new('l',l); COL.objects.link(o); o.location=(p[0],-p[2],p[1])
    if kind=='SUN': l.angle=.03; o.rotation_euler=Vector((-SUN[0],SUN[2],-SUN[1])).to_track_quat('-Z','Y').to_euler()
    else: l.shadow_soft_size=size
    return o
LAMP=(31,20,29)

# ================================================= the room around the rug
if SKY:
    def bx(c,s,m,yaw=0.,bev=.0):
        c=V(*c); s=V(*s)/2; M=rot_(yaw); v=[c+M@(V(x,y,z)*s) for x in(-1,1) for y in(-1,1) for z in(-1,1)]; o=mk('b',v,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],[m])
        if bev: q=o.modifiers.new('b','BEVEL'); q.width=bev; q.segments=3
        return o
    def rot_(y): c,s=math.cos(y),math.sin(y); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
    X=47; Z=43; HT=50
    g=G('floor'); sx=g.n.new('ShaderNodeSeparateXYZ'); g.l.new(g.pos,sx.inputs[0]); pl=g.math('FLOOR',g.math('DIVIDE',sx.outputs[0],4.)); wn=g.n.new('ShaderNodeTexWhiteNoise'); wn.noise_dimensions='1D'; g.l.new(pl,wn.inputs[1]); mp=g.n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1.,.08,1.); g.l.new(g.pos,mp.inputs[0]); c=g.mix(g.math('ADD',g.math('MULTIPLY',wn.outputs[0],.6),g.math('MULTIPLY',g.noise(1.2,6,.4,mp.outputs[0]),.5)),lin('#7a4a28'),lin('#c08a52')); ed=g.math('ABSOLUTE',g.math('SUBTRACT',g.math('FRACT',g.math('DIVIDE',sx.outputs[0],4.)),.5)); g.color(g.mix(g.step(ed,.485,.498),c,lin('#2a170c'))); g.b.inputs['Roughness'].default_value=.35; bx((0,-1.5,0),(2*X,1,2*Z),g.m)
    g=G('wall'); st=g.n.new('ShaderNodeSeparateXYZ'); g.l.new(g.pos,st.inputs[0]); k=g.math('SINE',g.math('MULTIPLY',g.math('ADD',st.outputs[0],st.outputs[1]),1.3)); g.color(g.mix(g.step(k,-.1,.1),lin('#3d5c9c'),lin('#4a6cae'))); wall_=g.m; trim=plain('trim','#e6e2d6'); ceil=plain('ceil','#9fa8c8')
    WX,WY,W2,H2=-14,25,11,12      # the window
    for c,s in (((-X,HT/2,0),(1,HT,2*Z)),((X,HT/2,0),(1,HT,2*Z)),((0,HT/2,Z),(2*X,HT,1)),(((WX-W2-X)/2,HT/2,-Z),(X+WX-W2,HT,1)),(((WX+W2+X)/2,HT/2,-Z),(X-WX-W2,HT,1)),((WX,(WY-H2)/2,-Z),(2*W2,WY-H2,1)),((WX,(HT+WY+H2)/2,-Z),(2*W2,HT-WY-H2,1))): bx(c,s,wall_)
    bx((0,HT,0),(2*X,1,2*Z),ceil)
    for c,s in (((0,1.2,-Z+.7),(2*X,4.8,.6)),((0,1.2,Z-.7),(2*X,4.8,.6)),((-X+.7,1.2,0),(.6,4.8,2*Z)),((X-.7,1.2,0),(.6,4.8,2*Z))): bx(c,s,trim)
    for c,s in (((WX,WY,-Z),(.8,2*H2,.9)),((WX,WY,-Z),(2*W2,.8,.9)),((WX-W2,WY,-Z+.6),(1.4,2*H2+2,1)),((WX+W2,WY,-Z+.6),(1.4,2*H2+2,1)),((WX,WY+H2,-Z+.6),(2*W2+2.6,1.4,1)),((WX,WY-H2,-Z+1.4),(2*W2+4,1.2,3))): bx(c,s,trim)
    g=G('night'); s_=g.vor(.55).outputs['Distance']; g.l.new(g.mix(g.step(s_,.07,.03),g.mix(g.step(g.h(),10,45),lin('#3a5aa8'),lin('#0d1a48')),lin('#ffffff')),g.b.inputs['Emission Color']); g.b.inputs['Emission Strength'].default_value=1.; bx((WX,WY,-Z-9),(90,70,.2),g.m)
    def ball(p,r,m,sq=(1,1,1),n=4):
        import bmesh; b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=n,radius=r); v=[V(*p)+V(x.co.x,x.co.z,x.co.y)*V(*sq) for x in b.verts]; f=[tuple(x.index for x in q.verts) for q in b.faces]; b.free(); return mk('ball',v,f,[m],smooth=True)
    ball((WX+6,WY+6,-Z-7),3.1,plain('moon','#fff6d8',.7,5.))
    cur=plain('curtain','#c8553f')
    for sd in (-1,1):
        v=[];f=[]
        for i in range(41):
            for j in range(9): t=i/40; y=WY+H2+3-j/8*(2*H2+7); pin=1-.35*math.exp(-((y-WY+4)/5)**2); v.append((WX+sd*(W2+3.5+(t-.5)*8*pin),y,-Z+2+.8*math.sin(t*38)))
        f=[(i*9+j,i*9+j+1,(i+1)*9+j+1,(i+1)*9+j) for i in range(40) for j in range(8)]; mk('cur',v,f,[cur],smooth=True)
    wood=G('wood'); wood.color(wood.mix(wood.noise(.9,7,1.5),lin('#8a5530'),lin('#c48a52'))); wood=wood.m
    # the child's own bed, far too big to climb
    bx((36,9,-16),(20,3,46),wood,0,.5); bx((36,14,-39),(20,18,2),wood,0,.8); bx((36,9,8),(20,12,2),wood,0,.8); bx((36,12.5,-16),(19,5,43),plain('sheet','#e8e6f0'),0,1.6); bx((35.4,13.6,-7),(21.5,5.4,28),plain('quilt','#7f4fb0'),0,1.8); ball((36,18,-31),6,plain('pillow','#f2f0f8'),(1.35,.45,.85))
    for i in range(5): bx((24.55,13.4,-18+i*5.2),(.3,3.4,3.4),plain('patch%d'%i,TOY[i]),0,.1)
    # shelves full of books
    for y in range(6): bx((-X+5,2+y*8,6),(9,1,40),wood)
    for z in (-14,26): bx((-X+5,21,z),(9,42,1),wood)
    for y in range(5):
        z=-12.5
        while z<24:
            t=U(1.,2.6); h=U(4.4,6.8); random.random()<.12 and ball((-X+7,2.5+y*8+1.8,z+2),1.8,plain('toy%d%d'%(y,int(z*9)),random.choice(TOY))); z+=(4.5 if random.random()<.12 else 0)
            if z+t<25: bx((-X+5.5+U(-.5,.5),2.5+y*8+h/2,z+t/2),(6.4,h,t*.94),plain('bk%d%d'%(y,int(z*9)),random.choice(TOY+['#2f4a6a','#7a2f3a','#e6ddc4'])),0,.12); z+=t
    # dresser, with the lamp that lights the room
    bx((LAMP[0]+3,7,LAMP[2]+4),(22,14,14),wood,0,.4)
    for y in (3.6,10.2):
        for x in (-5.2,5.2): bx((LAMP[0]+3+x,y,LAMP[2]-3.2),(9.4,5.6,.6),plain('dr','#d9a566'),0,.3); ball((LAMP[0]+3+x,y,LAMP[2]-3.8),.6,trim)
    ball((LAMP[0],16.4,LAMP[2]),2.4,plain('base','#3f8fd8')); v=[];f=[]
    for i in range(33): a=i/32*6.2832; v+=[(LAMP[0]+math.cos(a)*5,18.5,LAMP[2]+math.sin(a)*5),(LAMP[0]+math.cos(a)*3,25.5,LAMP[2]+math.sin(a)*3)]
    mk('shade',v,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(32)],[plain('shade','#ffce82',.7,4.)],smooth=True)
    # a door left open a crack
    bx((-18,20,Z-.8),(18,40,.8),trim); bx((-18,19.6,Z-1.4),(15.6,38,.8),plain('door','#d8d2c2'),0,.2); bx((-9.9,19.6,Z-1.9),(.5,38,.3),plain('gap','#ffdb9c',.7,7.)); ball((-11.6,18,Z-2.6),.9,plain('knob','#e0b040',.3))
    # pictures, a kite, planets on strings, stars that glow in the dark
    for x,y,c1,c2 in ((8,27,'#f0e6c8','#4fae54'),(20,31,'#d7e8f4','#e0483c')):
        bx((x,y,-Z+.8),(9.4,12.4,.4),trim); bx((x,y,-Z+1.1),(8.4,11.4,.3),plain('pic',c1)); ball((x-.4,y-1.6,-Z+1.2),2.4,plain('pd',c2),(1.1,.75,.12)); ball((x+1.9,y+1.2,-Z+1.2),1.2,plain('pd2',c2),(1.2,.8,.2)); bx((x+1.3,y-.2,-Z+1.3),(.9,2.4,.2),plain('pd3',c2)); [bx((x+q,y-4,-Z+1.3),(.7,2.,.2),plain('pd4',c2)) for q in (-1.4,.7)]
    for i,(x,y,z,r,c) in enumerate(((-10,36,12,3.,'#f0a32e'),(4,40,18,1.7,'#3f8fd8'),(14,35,6,2.3,'#e0483c'),(-2,38,-8,1.5,'#4fae54'),(-20,40,-2,1.9,'#8a5cc8'))):
        ball((x,y,z),r,plain('pl%d'%i,c)); bx((x,(y+HT)/2,z),(.08,HT-y,.08),trim)
        if i==0: ball((x,y,z),5.2,plain('ringp','#e8d6a0'),(1,.03,1))
    gs=plain('star','#c8ff9a',.7,1.5)
    for i in range(70):
        x,z=U(-X+4,X-4),U(-Z+4,Z-4); r=U(.35,.8); a=U(0,1); v=[(x+math.cos(a+k*.6283)*r*(1 if k%2 else .42),HT-.6,z+math.sin(a+k*.6283)*r*(1 if k%2 else .42)) for k in range(10)]; mk('st',v,[tuple(range(10)),tuple(range(9,-1,-1))],[gs])
    for i in range(9): a=2.5+i*.21; ball((math.cos(a)*U(29,37),1.1,math.sin(a)*U(27,36)),U(1.6,2.6),plain('fb%d'%i,TOY[i%7]))
    bx((19,3,38),(13,8,7),plain('chest','#e0483c'),.12,.5); bx((19,7.4,38),(13.6,1.2,7.6),plain('lid','#f2d04a'),.12,.4)
    lamp('SUN',(0,0,0),2.2,(.62,.74,1.)); lamp('POINT',LAMP,42000,(1,.72,.42),3.); lamp('POINT',(0,40,0),9000,(.55,.66,1.),8.); lamp('POINT',(-9.9,20,Z-5),1800,(1,.8,.5),2.)
    use(part("    c=bpy.data.cameras.new('c'); c.type='PANO'",'# =====').replace('\n    ','\n').strip())
    sys.exit()

# ================================================= the ground plan
use(part('def sm(x,a,b)','def H(x,z)'))
HX,HZ,HA=-1.6,.4,.55; WF=V(0,-40,0); wy=0.; POOL=V(0,0,-40); PR=1.
def local(x,z): x-=HX; z-=HZ; c,s=math.cos(HA),math.sin(HA); return x*c-z*s,x*s+z*c
def world(x,z): c,s=math.cos(HA),math.sin(HA); return x*c+z*s+HX,-x*s+z*c+HZ
def bxd(a,b,w,l): return math.hypot(max(abs(a)-w,0),max(abs(b)-l,0))
BED=(13.1,-1.2); BDW,BDL=2.6,3.9; BT=3.5            # bunk bed: centre in the hill's own directions, half sizes, height
TW=(-11.6,-1.4); TT=4.8                           # block tower
def off(x,z):
    a,b=local(x,z); return min(bxd(a,b,4.9,4.9),bxd(a,b,2.2,11.6),bxd(a-BED[0],b-BED[1],2.8,4.1),bxd(a-BED[0],b-(BED[1]+7.2),1.5,3.8),bxd(a-TW[0],b-TW[1],1.9,1.9))
def H(x,z): f=sm(off(x,z),.5,4.); return (nz(x,z,81.,.13)*.75+nz(x,z,5.,.34)*.16)*f
def curve(p,n=10):
    o=[]; p=[p[0]]+p+[p[-1]]
    for i in range(1,len(p)-2):
        for k in range(n): t=k/n; o.append(tuple(.5*(2*p[i][a]+(p[i+1][a]-p[i-1][a])*t+(2*p[i-1][a]-5*p[i][a]+4*p[i+1][a]-p[i+2][a])*t*t+(-p[i-1][a]+3*p[i][a]-3*p[i+1][a]+p[i+2][a])*t**3) for a in (0,1)))
    return o+[p[-1]]
pol=lambda r,a:(math.cos(a)*r,math.sin(a)*r); ring=[pol(16.6+math.sin(k*2.2)*1.6,k*math.pi/6) for k in range(13)]; ring[-1]=ring[0]; near=lambda p:min(ring,key=lambda q:math.hypot(q[0]-p[0],q[1]-p[1]))
PATHS=[curve(ring)]+[curve([p,((p[0]+near(p)[0])/2+.6,(p[1]+near(p)[1])/2-.5),near(p)],6) for p in [world(0,12.4),world(0,-12.4),world(6.4,0),world(-6.4,0),world(BED[0],BED[1]+11.4),world(BED[0],BED[1]-5.5)]]+[curve([world(6.4,0),world(8.5,6),world(6,11),world(0,12.4)]),curve([world(-6.4,0),world(-7,6),world(0,12.4)]),curve([world(6.4,0),world(8,-6),world(0,-12.4)])]
SEG=np.array([(a[0],a[1],b[0],b[1]) for p in PATHS for a,b in zip(p,p[1:])],float)
def trail(x,z):
    x+=nz(x,z,9.,.2)*.8; z+=nz(x,z,19.,.2)*.8; a=SEG[:,:2]; d=SEG[:,2:]-a; q=np.array([x,z])-a; t=np.clip((q*d).sum(1)/np.maximum((d*d).sum(1),1e-9),0,1); m=np.hypot(*(q-d*t[:,None]).T).min(); return sm(m,.7,1.5)*sm(off(x,z),.2,1.4)
use(part('COLL=[]; KEEP=[]','# temple:'))
use(part('BV=[];BF=[]','GREENS=[')); unit_=lambda v:v/max(1e-9,np.linalg.norm(v)); HM=rot(HA); SC=[]; BC=[]
def at(c): return HM@V(*c)+V(HX,0,HZ)
def rock(c,r,sq=(1,1,1),rough=0.,n=2,col=True):
    """a properly round ball"""
    import bmesh; bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=n+1,radius=r); b=len(SV); SV.extend(V(*c)+V(*v.co)*V(*sq) for v in bm.verts); fs=[tuple(b+x.index for x in f.verts) for f in bm.faces]; SF.extend(fs); SM.extend([0]*len(fs)); bm.free()
    if col: COLL.append(dict(t='ball',c=[float(x) for x in c],r=float(r*.97)))
def dye(c): SC.extend([lin(c)[:3]]*(len(SF)-len(SC)))
def slab(c,s,col,M=None,r=.05):
    """a clean box with rounded edges, in the hill's directions"""
    c=at(c); s=V(*s)/2; M=HM@(np.eye(3) if M is None else M); b=len(SV); r=min(r,min(s)*.6); idx={}
    def vt(p):
        if p not in idx: idx[p]=len(SV); SV.append(c+M@V(*p))
        return idx[p]
    q=s-r; F=[]
    for ax in range(3):
        o=[(ax+1)%3,(ax+2)%3]
        def P(sg,i,j): p=[0,0,0]; p[ax]=sg*s[ax]; p[o[0]]=i*q[o[0]]; p[o[1]]=j*q[o[1]]; return tuple(round(float(x),5) for x in p)
        for sg in (-1,1): f=[vt(P(sg,*k)) for k in ((-1,-1),(1,-1),(1,1),(-1,1))]; F.append(f if sg>0 else f[::-1])
    for ax in range(3):         # bevels along each edge, then the corners
        o1,o2=(ax+1)%3,(ax+2)%3
        for u in (-1,1):
            for v in (-1,1):
                def E(t,first): p=[0,0,0]; p[ax]=t*q[ax]; p[o1]=u*(s[o1] if first else q[o1]); p[o2]=v*(q[o2] if first else s[o2]); return tuple(round(float(x),5) for x in p)
                f=[vt(E(-1,True)),vt(E(1,True)),vt(E(1,False)),vt(E(-1,False))]; F.append(f if u*v<0 else f[::-1])
    for x in (-1,1):
        for y in (-1,1):
            for z in (-1,1): f=[vt(tuple(round(float(a),5) for a in p)) for p in ((x*s[0],y*q[1],z*q[2]),(x*q[0],y*s[1],z*q[2]),(x*q[0],y*q[1],z*s[2]))]; F.append(f if x*y*z>0 else f[::-1])
    SF.extend(tuple(f) for f in F); SM.extend([0]*len(F)); dye(col)
def text(ch,c,size,col,M,deep=.05):
    """a raised letter: c is its middle, M turns it (it faces +z before turning)"""
    cu=bpy.data.curves.new('t','FONT'); cu.body=ch; cu.size=size; cu.extrude=deep; cu.align_x='CENTER'; cu.align_y='CENTER'; cu.resolution_u=2; o=bpy.data.objects.new('t',cu); COL.objects.link(o); bpy.context.view_layer.update(); me=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); b=len(SV); pt=[V(*v.co) for v in me.vertices]; mid=(np.max(pt,0)+np.min(pt,0))/2
    for p in pt: SV.append(V(*c)+M@(p-mid))
    for f in me.polygons: SF.append(tuple(b+i for i in f.vertices)); SM.append(0)
    bpy.data.objects.remove(o); dye(col)
def abc(c,s,yaw,ch=None,col=None,tilt=0.):
    """an alphabet block, c in map directions"""
    M=rot(yaw,0,tilt); col=col or random.choice(TOY); li=HM.T@(V(*c)-V(HX,0,HZ)); slab(li,(s,s,s),'#e2b878',HM.T@M,.06*s); k=random.sample(TOY,4)
    for i,a in enumerate((0,1.5708,3.1416,4.7124)): N=M@rot(a); f=V(*c)+N@V(0,0,s/2+.005); text(ch or random.choice('ABCDEFGHKLMNPRSTUVXYZ2358'),f,s*.95,k[i],N,.03*s)
def hc(c,s,pitch=0.): box_c(at(c),s,HA,pitch)
def stick(a,b,r,col,tip=True,k=6,world_=False):
    """a pencil lying or standing from a to b"""
    a,b=(V(*a),V(*b)) if world_ else (at(a),at(b)); d=unit_(b-a); L=np.linalg.norm(b-a); n0=len(BF); cut=[(0,.10,'#e8909c',1.),(.10,.14,'#b9c0c8',1.04),(.14,1-.9*r*2.4/L if tip else 1.,col,1.)]
    for t0,t1,c,w_ in cut: tube([a+d*L*t0,a+d*L*t1],[r*w_,r*w_],k); BC.extend([lin(c)[:3]]*(len(BF)-len(BC)))
    if tip: t=1-.9*r*2.4/L; tube([a+d*L*t,b-d*r*.5],[r,r*.22],k); BC.extend([lin('#e6c08a')[:3]]*(len(BF)-len(BC))); tube([b-d*r*.5,b],[r*.22,.01],k); BC.extend([lin(col)[:3]]*(len(BF)-len(BC)))
    BF.append(tuple(range(BF[n0][0]+k-1,BF[n0][0]-1,-1))); BC.append(lin('#e8909c')[:3])
T=4.5; TH=3.0
# ---- the middle: two stacks of books with a gap to run through, and rulers propped up as ramps
for s in (-1,1): hc((0,TH/2,s*(T+1.5)/2),(2*T,TH,T-1.5)); p0=V(0,-.12,s*(T+6.25)); p1=V(0,TH+.5,s*(T-.1)); hc((p0+p1)/2,(3.5,.3,np.linalg.norm(p1-p0)),math.atan2(p1[1]-p0[1],abs(p1[2]-p0[2]))*s)
hc((0,TH+.3,0),(2*T,.6,2*T)); hc((0,TH+.95,0),(1.5,.7,1.5))
for x in (-1,1):
    for z in (-1,1): hc((x*3.5,TH+1.3,z*3.4),(.8,1.4,.8))
def book(c,s,col,yaw=0.,spine=1):
    """lying flat; the spine faces +z or -z"""
    M=rot(yaw); x,y,z=s; slab(c,(x,y*.13,z),col,M,.03) if False else None
    for t in (-1,1): slab(V(*c)+V(0,t*y*.44,0),(x,y*.12,z),col,M,.03)
    slab(V(*c)+M@V(0,0,spine*(z/2-.07)),(x,y,.14),col,M,.05); slab(V(*c)-M@V(0,0,spine*.06),(x*.96,y*.8,z*.95),'#efe6cf',M,.02)
    for q in (-.36,.36): slab(V(*c)+M@V(x*q,0,spine*(z/2+.005)),(.12,y*.98,.03),'#f2d04a',M,.01)
for s in (-1,1):
    y=0.
    for i,h in enumerate((.62,.5,.72,.52,.64)): book((U(-.12,.12),y+h/2,s*3.02),(9-U(0,.35),h,3.0+U(-.1,.06)),['#b8433a','#2f6f9c','#d99a2c','#4a8a4e','#7a4f9c','#2f9c94'][(i*2+(s>0)*3)%6],U(-.015,.015),s); y+=h
    text('DINOSAURS' if s>0 else 'BEDTIME TALES',at((0,1.48,s*4.56)),.62,'#fff2c8',HM@rot(0 if s>0 else math.pi),.03)
book((0,TH+.3,0),(9,.6,9),'#3f5fa8',0,1)
slab((0,TH+.615,0),(8.4,.02,8.4),'#4d72c4',None,.005)
abc(at((0,TH+.98,0)),.0001+.76,HA+.3)            # what the seekers count beside
for x in (-1,1):
    for z in (-1,1): p=(x*3.5,TH+.55,z*3.4); stick((p[0],TH+.3,p[2]),(p[0],TH+2.5,p[2]),.34,TOY[(x+1)+(z+1)//2],True,10)
def ruler(a,b,w_,col,marks=True):
    """a flat ruler from a to b (top surface), in the hill's directions"""
    a,b=V(*a),V(*b); d=b-a; L=np.linalg.norm(d); yaw=math.atan2(d[0],d[2]); M=rot(yaw)@rot(0,-math.asin(d[1]/L)); slab((a+b)/2-M@V(0,.07,0),(w_,.14,L),col,M,.03)
    if marks:
        for i in range(1,int(L/.3)): slab(a+d*(i*.3/L)+M@V(-w_/2+(.28 if i%5 else .5)/1.,.008,0),((.4 if i%5 else .85),.016,.035),'#3a2a18',M,.004)
for s in (-1,1): ruler((0,.02,s*(T+6.15)),(0,TH+.64,s*(T-.05)),3.2,'#e8c25a'); slab((0,1.0,s*(T+1.5)),(2.6,2.0,1.4),TOY[1+s],None,.12)
# ---- the bunk bed: hide underneath, bounce up from the end, walk up the blanket
bx_,bz_=BED
for x in (-1,1):
    for z in (-1,1): p=(bx_+x*(BDW-.16),0,bz_+z*(BDL-.16)); slab((p[0],2.15,p[2]),(.32,4.3,.32),'#c98f56',None,.05); hc((p[0],2.15,p[2]),(.36,4.3,.36)); n=len(SF); q=at((p[0],4.45,p[2])); rock(tuple(q),.26,(1,1,1),0.,1,False); dye('#e0483c')
slab((bx_,BT-.42,bz_),(2*BDW,.22,2*BDL),'#b87a45'); slab((bx_,BT-.17,bz_),(2*BDW-.1,.34,2*BDL-.1),'#eef0f8',None,.14); slab((bx_,BT-.10,bz_+.9),(2*BDW+.06,.34,2*BDL-2.4),'#3f8fd8',None,.14); hc((bx_,BT-.28,bz_),(2*BDW,.56,2*BDL))
for i in range(5):
    for j in range(3): slab((bx_-2.05+i*1.02,BT+.075,bz_-.9+j*1.55),(.62,.012,.62),TOY[(i+j*2)%7],rot(.785),.004)
slab((bx_,BT+.12,bz_-BDL+.75),(3.2,.42,1.1),'#fff8ec',None,.2)
slab((bx_,BT+.25,bz_-BDL+.1),(2*BDW-.4,.16,.14),'#c98f56'); hc((bx_,BT+.3,bz_-BDL+.1),(2*BDW,.6,.16))
bf=V(bx_,-.05,bz_+BDL+6.5); bt=V(bx_,BT+.02,bz_+BDL-.1); ruler(bf,bt,2.5,'#3f8fd8',False); hc((bf+bt)/2-V(0,.13,0),(2.6,.3,np.linalg.norm(bt-bf)),math.atan2(bt[1]-bf[1],abs(bt[2]-bf[2])))
d_=(bt-bf)
for i in range(11): t=(i+.5)/11; p=bf+d_*t; slab(p+V(0,.03,0),(2.52,.05,.24),TOY[i%7],rot(0,math.asin(d_[1]/np.linalg.norm(d_))),.02)
KEEP.append((*world(bx_,bz_),1.))
# ---- the tower of blocks
tx,tz=TW; yb=0.
for lv in range(4):
    h=TT/4
    for i in (-1,1):
        for j in (-1,1):
            if lv<4: abc(at((tx+i*h/2,h*(lv+.5),tz+j*h/2)),h*.985,HA+U(-.03,.03))
hc((tx,TT/2,tz),(2.4,TT,2.4)); slab((tx,TT+.06,tz),(3.1,.14,3.1),'#e0483c',None,.05); hc((tx,TT+.03,tz),(3.1,.2,3.1))
for i,j in ((-1,-1),(-1,1)): stick((tx+i*1.35,TT,tz+j*1.35),(tx+i*1.35,TT+2.3,tz+j*1.35),.07,'#f2d04a',False,8)
fl=[at((tx-1.35,TT+2.25,tz-1.35)),at((tx-1.35,TT+2.25,tz+1.35)),at((tx-1.35,TT+1.45,tz+1.35)),at((tx-1.35,TT+1.45,tz-1.35))]; b=len(SV); SV+=fl; SF+=[(b,b+1,b+2,b+3)]; SV+=[p+HM@V(.03,0,0) for p in fl]; SF+=[(b+7,b+6,b+5,b+4)]; SM+=[0,0]; dye('#4fae54')
KEEP.append((*world(tx,tz),1.6))
# ---- bridges: a ruler across to the bed, another climbing to the tower
def bridge(a,b,w_,col):
    ruler(a,b,w_,col); a,b=V(*a),V(*b); d=b-a; L=np.linalg.norm(d); yaw=math.atan2(d[0],d[2]); COLL.append(dict(t='box',c=[float(x) for x in at((a+b)/2-V(0,.09,0))],s=[w_,.18,float(L)],yaw=HA+yaw,pitch=float(-math.asin(d[1]/L))))
bridge((T-.15,TH+.64,-1.1),(bx_-BDW+.25,BT+.06,-1.1),1.5,'#f0a32e'); bridge((-T+.15,TH+.64,-1.4),(tx+1.45,TT+.16,-1.4),1.5,'#e8709c')
# ---- a bouncy cushion at the foot of the bed, thread spools to hop on, and a train to hide behind
BNC=[]
def cushion(l,r,col):
    p=at((l[0],0,l[1])); y=H(p[0],p[2]); rock((p[0],y+.22,p[2]),r,(1,.36/r,1),0.,3,False); dye(col); q=(p[0],y+.52,p[2]); rock(q,.16,(1,.5,1),0.,1,False); dye('#f2d04a'); COLL.append(dict(t='post',c=[float(p[0]),float(y+.24),float(p[2])],r=float(r*.86),h=.56)); BNC.append([round(float(p[0]),2),round(float(p[2]),2),round(r*.95,2),round(float(y+.5),2)]); KEEP.append((p[0],p[2],r+.2))
def spool(l,h,r,col):
    p=at((l[0],0,l[1])); y=H(p[0],p[2]); n=len(BF); a=V(p[0],y-.2,p[2]); q=lambda t:a+V(0,.2+h*t,0)
    for t0,t1,c,w_ in ((-.1,.14,'#d9a566',1.),(.14,.86,col,.8),(.86,1.,'#d9a566',1.)): tube([q(t0),q(t0+.001),q(t1-.001),q(t1)],[.01,r*w_,r*w_,.01],18); BC.extend([lin(c)[:3]]*(len(BF)-len(BC)))
    COLL.append(dict(t='post',c=[float(p[0]),float(y+h/2),float(p[2])],r=float(r*.97),h=float(h))); KEEP.append((p[0],p[2],r+.1))
cushion((bx_-.4,bz_-BDL-1.7),1.25,'#8a5cc8'); cushion((-7.4,7.6),1.2,'#e0483c'); cushion((5.9,-7.6),1.2,'#4fae54')
for l,h,r,c in (((bx_-3.2,bz_-BDL-3.),1.15,.85,'#e0483c'),((bx_-5.6,bz_-BDL-3.7),.62,.8,'#3f8fd8'),((-9.4,4.6),1.1,.85,'#f0a32e'),((-11.2,6.6),.6,.8,'#8a5cc8'),((-9.9,-8.2),1.15,.95,'#4fae54')): spool(l,h,r,c)
def wheel(p,ax,r): a=V(*p); tube([a-ax*.08,a-ax*.079,a+ax*.079,a+ax*.08],[.01,r,r,.01],14); BC.extend([lin('#3a3a44')[:3]]*(len(BF)-len(BC)))
for i,ang in enumerate((3.62,3.80,3.98,4.16)):        # the train, curving along the edge of the rug
    r=18.9; x,z=math.cos(ang)*r,math.sin(ang)*r; y=H(x,z); yaw=-ang; M=rot(yaw); li=lambda q:HM.T@(V(x,y,z)+M@V(*q)-V(HX,0,HZ)); D=HM.T@M; f=M@V(1,0,0); col=TOY[(i*2)%7]
    slab(li((0,.45,0)),(1.5,.24,2.9),'#3a3a44',D)
    if i==3: slab(li((0,1.05,-.9)),(1.4,1.,1.0),col,D,.1); slab(li((0,1.6,-.9)),(1.6,.14,1.3),'#f2d04a',D); tube([V(x,y,z)+M@V(0,1.05,-.4),V(x,y,z)+M@V(0,1.05,1.3)],[.55,.55],16); BC.extend([lin(col)[:3]]*(len(BF)-len(BC))); tube([V(x,y,z)+M@V(0,1.05,1.3),V(x,y,z)+M@V(0,1.05,1.38)],[.55,.02],16); BC.extend([lin('#f2d04a')[:3]]*(len(BF)-len(BC))); tube([V(x,y,z)+M@V(0,1.5,.8),V(x,y,z)+M@V(0,2.1,.8)],[.16,.26],12); BC.extend([lin('#f2d04a')[:3]]*(len(BF)-len(BC)))
    else: slab(li((0,1.1,0)),(1.45,1.1,2.7),col,D,.08); slab(li((0,1.67,0)),(1.6,.12,2.85),'#f4ead0',D)
    for q in (-.95,.95):
        for w_ in (-.78,.78): wheel(V(x,y,z)+M@V(w_,.36,q),f,.36)
    box_c((x,y+.86,z),(1.5,1.72,2.9),yaw); KEEP.append((x,z,1.7))
for q in (-1,1):       # its track
    pts=[V(math.cos(a)*(18.9+q*.62),H(math.cos(a)*18.9,math.sin(a)*18.9)+.06,math.sin(a)*(18.9+q*.62)) for a in np.linspace(3.2,4.9,26)]; tube(pts,[.05]*26,4); BC.extend([lin('#b9c0c8')[:3]]*(len(BF)-len(BC)))
# ---- ten pieces of cover, the same mix as the other maps: corners, arches and walls made of blocks and dominoes
SPOT=[(8.6,13.6,.5,'L'),(-13.2,9.8,1.9,'arch'),(1.0,-17.0,.3,'arch'),(-18.2,2.2,2.4,'L'),(-4.4,17.4,1.45,'wall'),(18.4,8.2,2.2,'L'),(8.2,-15.6,.6,'wall'),(-15.6,-7.6,.9,'wall'),(16.0,-11.8,1.2,'wall'),(3.6,18.0,.1,'arch')]
KEEP[:]=KEEP
for i,(x,z,yaw,kind) in enumerate(SPOT):
    y=H(x,z)-.06; d=V(math.sin(yaw),0,math.cos(yaw)); e=V(d[2],0,-d[0]); c=V(x,0,z)
    if kind=='arch':
        for s in (-1,1):
            p=c+d*s*1.8
            for k in range(3): abc(p+V(0,y+.5+k*1.0,0),1.0,yaw+U(-.14,.14))
            box_c(p+V(0,y+1.5,0),(1.,3.,1.),yaw)
        li=HM.T@(c+V(0,y+3.3,0)-V(HX,0,HZ)); slab(li,(1.1,.6,4.8),random.choice(TOY),HM.T@rot(yaw),.08)
    else:
        def run(c,d,L,h,yaw,dom):
            n=round(L/(.62 if dom else 1.2))
            for k in range(n):
                q=c+d*((k+.5)/n-.5)*L
                if dom:        # dominoes, some leaning
                    li=HM.T@(q+V(0,y+h*.5,0)-V(HX,0,HZ)); M=rot(yaw+U(-.05,.05),U(-.1,.1)); slab(li,(1.25,h*U(.94,1.),.34),'#f6f1e4',HM.T@M,.06); [slab(li+HM.T@M@V(a,b_*h*.5,.17),(.2,.2,.03),'#22242c',HM.T@M,.01) for a,b_ in random.sample([(-.32,.6),(.32,.6),(0,.3),(-.32,-.6),(.32,-.6),(0,-.3),(-.32,-.1),(.32,.05)],random.randint(3,6))]; slab(li+HM.T@M@V(0,0,.17),(1.05,.04,.03),'#22242c',HM.T@M,.01)
                else:
                    for lv in range(2 if k!=1 else 2): abc(q+V(0,y+1.2*(lv+.5),0),1.19,yaw+U(-.05,.05))
            box_c(c+V(0,y+h*.48,0),(1.1 if not dom else .95,h*.96,L),yaw)
        dom=i%2==1; h=2.4; L=3.6; run(c,d,L,h,yaw,dom)
        if kind=='L': q=c+d*(L/2-.5); run(q+e*1.8,e,2.4,h,yaw+math.pi/2,dom)
    KEEP.append((x,z,1.1))
# ---- balls and marbles where the other maps have rocks; standing pencils where they have trees
def free(x,z,pad): return all(math.hypot(x-k[0],z-k[1])>k[2]+pad for k in KEEP) and off(x,z)>pad*.6+.1
n=0
while n<18:
    a=U(0,6.283); r=U(8.2,20.4); x,z=math.cos(a)*r,math.sin(a)*r
    if trail(x,z)<.95 or off(x,z)<1.3 or any(math.hypot(x-k[0],z-k[1])<k[2]+1. for k in KEEP): continue
    s=U(.45,1.25); y=H(x,z)+s*.93; rock((x,y,z),s,(1,1,1),0.,3 if s>.9 else 2); k0=len(SC); n+=1; c1,c2=random.sample(TOY+['#f6f1e4'],2); ax=unit_(V(U(-1,1),U(-1,1),U(-1,1)))
    for f in SF[k0:]: q=np.mean([SV[i_] for i_ in f],0)-V(x,y,z); SC.append(lin(c2 if abs(unit_(q)@ax)<.24 else c1)[:3])
    KEEP.append((x,z,s*.9))
use(part('BV=[];BF=[]','grow(17,').replace('BV=[];BF=[]; ','').replace("['#3c6238','#4d7440','#65833f','#36573c','#7a8c46','#2f5038']","['#4fae6a','#3f9c8c','#7cc65a','#e8a24a','#9a6cd0','#5a9ae0']").replace(part('def free(x,z,pad)','\n'),'pass'))
def yarn(p,s,cs,n,spread,w_,droop=(.12,.42)):
    """a thick tuft of soft rug pile"""
    c=random.choice(cs)
    for i in range(n):
        a=U(0,6.283); d=V(math.cos(a),0,math.sin(a)); q=p+d*U(0,.22)*spread*s; h=s*U(.6,1.05); b=U(*droop)*spread; wd=unit(np.cross(d,V(0,1,0)))*w_*s; k=np.array(tint(c)); P=[q,q+d*h*b*.25+V(0,h*.45,0),q+d*h*b*.75+V(0,h*.82,0),q+d*h*b*1.35+V(0,h*.92,0)]; pts=[]
        for j,x_ in enumerate(P): g_=(1.,1.05,.95,.45)[j]; pts+=[x_-wd*g_,x_+wd*g_]
        lf(pts[:4],[(0,1,3,2)],tuple(k*.62)); lf(pts[2:6],[(0,1,3,2)],tuple(k*.9)); lf(pts[4:8],[(0,1,3,2)],tuple(np.clip(k*1.12,0,1)))
SH=['#3f9c5a','#57b06a','#2f8f86','#78b84e','#4a9a78']; ODD=['#e8a24a','#9a6cd0','#e8709c','#5a9ae0']
def big(p,s): yarn(p,s,SH if random.random()<.8 else ODD,34,1.25,.042)
def mid(p,s):          # a wool pompom
    c=random.choice(SH+SH+ODD); q=p+V(0,s*.8,0)
    for i in range(130):
        z=U(-1,1); a=U(0,6.283); r=math.sqrt(1-z*z); d=V(r*math.cos(a),z,r*math.sin(a)); u=unit(np.cross(d,V(.3,1,.2)))*s*.11; e=q+d*s*U(.86,1.04); m=q+d*s*.4; k=np.array(tint(c)); lf([m-u*.4,m+u*.4,e+u,e-u],[(0,1,2,3)],tuple(k*(.62+.42*(d[1]*.5+.5))))
def low(p,s): yarn(p,s,SH,15,1.2,.04)
def nap(p,s): yarn(p,s,SH+ODD[:1],8,1.,.055)
def pencil(p,h): a=U(0,6.283); ln=V(math.cos(a),0,math.sin(a))*U(0,.35); r=U(.24,.36); stick(p-V(0,.3,0),p+V(0,h,0)+ln,r,random.choice(TOY),True,6 if random.random()<.6 else 12,True); COLL.append(dict(t='post',c=[float(p[0]),float(p[1]+2.4),float(p[2])],r=float(r*1.1),h=5.4))
grow(26,8,20.4,1.1,.97,pencil,.9,(4.4,7.4))
hide_=grow(62,5.8,21,.35,.96,big,.45,(2.0,2.9)); hide_+=grow(84,5.8,21.2,.1,.93,mid,.35,(.7,1.2)); KEEP[:]=[k if i<56 else (k[0],k[1],k[2]*.4) for i,k in enumerate(KEEP)]
hide_+=grow(250,5.6,21.4,-.15,.9,low,0,(1.0,1.8)); grow(900,5.6,21.5,-.2,.35,nap,0,(.35,.85))
hide_=[h for h in hide_ if off(*h)>.5]
# under the bed is a fine hiding place too
hide_+=[world(bx_+a,bz_+b) for a in (-1.2,0,1.2) for b in (-2.4,-.8,.8,2.4)]
# ---- strings of fairy lights where the other maps have a dome, and a picture-book fence around the rug
DV=[];DF=[];DC=[]
def beam(a,b,w,c):
    d=unit(b-a); u=unit(np.cross(d,V(0,1,0) if abs(d[1])<.95 else V(1,0,0))); v=np.cross(d,u); k=len(DV)
    for p in (a,b):
        for s,t in ((-1,-1),(1,-1),(1,1),(-1,1)): DV.append(p+(u*s+v*t)*w); DC.append(c)
    for i in range(4): j=(i+1)%4; DF.append((k+i,k+j,k+4+j,k+4+i))
def bulb(p,c,r=.17):
    k=len(DV); c=tuple(np.array(lin(c)[:3])); pts=[(0,1,0),(1,0,0),(0,0,1),(-1,0,0),(0,0,-1),(0,-1.5,0)]; DV.extend(p+V(*q)*r for q in pts); DC.extend([c+(9.,)]*6); DF.extend(tuple(k+i for i in f) for f in ((0,2,1),(0,3,2),(0,4,3),(0,1,4),(5,1,2),(5,2,3),(5,3,4),(5,4,1)))
wire=(.02,.03,.03,0.); arc=lambda a,t:V(math.cos(a)*math.cos(t)*(R+1),math.sin(t)*DH-.35*abs(math.sin(t*9)),math.sin(a)*math.cos(t)*(R+1))
for i in range(12):
    a=i*math.pi/6; ts=np.linspace(.03,1.5,24)
    for t0,t1 in zip(ts,ts[1:]): beam(arc(a,t0),arc(a,t1),.022,wire)
    for j,t in enumerate(ts[1::2]): bulb(arc(a,t)-V(0,.2,0),['#ffd27a','#ff8a5a','#8ad0ff','#b6f08a','#ff9ad0'][(i+j)%5])
for i in range(72):
    a,b=[6.28319*(i+k)/72 for k in (.02,.98)]; h=1.5+.35*((i*7)%5)/4; c=tuple(np.array(lin(TOY[(i*3)%7])[:3])*.8)+(0.,); p=[V(math.cos(t)*(R+.9),y,math.sin(t)*(R+.9)) for t,y in ((a,-1),(b,-1),(b,h),(a,h))]; k=len(DV); q=[V(math.cos(t)*(R+1.9),h,math.sin(t)*(R+1.9)) for t in (b,a)]+[V(math.cos(t)*(R+1.9),-1,math.sin(t)*(R+1.9)) for t in (b,a)]; DV+=p+q; DC+=[c]*8; DF+=[(k,k+1,k+2,k+3),(k+3,k+2,k+4,k+5),(k+5,k+4,k+6,k+7)]
print('leaf tris',sum(len(f)-2 for f in LF),'stone',sum(len(f)-2 for f in SF),'bark',sum(len(f)-2 for f in BF),'colliders',len(COLL)); assert len(SC)==len(SF) and len(BC)==len(BF),(len(SC),len(SF),len(BC),len(BF))
# ---- paints
g=G('ground'); tr=g.attr('trail'); b=g.noise(26,4); pile=g.vor(34).outputs['Distance']; sx=g.n.new('ShaderNodeSeparateXYZ'); g.l.new(g.pos,sx.inputs[0]); r_=g.math('SQRT',g.math('ADD',g.math('MULTIPLY',sx.outputs[0],sx.outputs[0]),g.math('MULTIPLY',sx.outputs[1],sx.outputs[1]))); band=g.math('FLOOR',g.math('DIVIDE',g.math('ADD',r_,g.math('MULTIPLY',g.noise(.3,3),1.)),2.9)); k=g.math('MODULO',band,3.)
c=g.mix(g.math('COMPARE',k,1.),lin('#38507e'),lin('#38507e')); one=g.math('LESS_THAN',g.math('ABSOLUTE',g.math('SUBTRACT',k,1.)),.5); two=g.math('GREATER_THAN',k,1.5); c=g.mix(one,lin('#35699a'),lin('#2f7f7a')); c=g.mix(two,c,lin('#4a5aa0')); way=g.mix(b,lin('#d8b98a'),lin('#f0dcb4')); c=g.mix(g.step(g.math('ADD',tr,g.math('MULTIPLY',g.math('SUBTRACT',b,.5),.5)),.3,.6),way,c); c=g.mix(g.math('MULTIPLY',g.step(pile,.2,.6),.22),c,lin('#16202e')); g.color(c); g.bump(g.math('SUBTRACT',b,pile),.015); MG=g.m
def toy(name):
    g=G(name); c=g.n.new('ShaderNodeAttribute'); c.attribute_name='tint'; mp=g.n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1,1,.2); g.l.new(g.pos,mp.inputs[0]); n_=g.noise(5,6,.6,mp.outputs[0]); g.color(g.mix(g.step(n_,.45,.75),c.outputs['Color'],g.mix(1.,c.outputs['Color'],(.78,.74,.72,1),'MULTIPLY'))); g.b.inputs['Roughness'].default_value=.45; g.b.inputs['Specular IOR Level'].default_value=.0; return g.m
MS=toy('stone'); MB=toy('bark')
g=G('leaf'); c=g.n.new('ShaderNodeAttribute'); c.attribute_name='tint'; g.color(c.outputs['Color']); tl=g.n.new('ShaderNodeBsdfTranslucent'); g.l.new(c.outputs['Color'],tl.inputs[0]); mx=g.n.new('ShaderNodeMixShader'); mx.inputs[0].default_value=.35; g.l.new(g.b.outputs[0],mx.inputs[1]); g.l.new(tl.outputs[0],mx.inputs[2]); g.l.new(mx.outputs[0],g.n['Material Output'].inputs[0]); ML=g.m
g=G('frame'); c=g.n.new('ShaderNodeAttribute'); c.attribute_name='tint'; g.color(c.outputs['Color']); g.l.new(c.outputs['Color'],g.b.inputs['Emission Color']); g.l.new(c.outputs['Alpha'],g.b.inputs['Emission Strength']); MF=g.m
lamp('SUN',(0,0,0),3.2,(.66,.78,1.)); lamp('POINT',(LAMP[0],LAMP[1]+3,LAMP[2]),52000,(1,.70,.40),2.5)
DECKS=[[*world(0,0),HA,T,T,TH+.6],[*world(bx_,bz_),HA,BDW,BDL,BT],[*world(tx,tz),HA,1.55,1.55,TT+.13],[*world((T+bx_-BDW)/2,-1.1),HA,(bx_-BDW-T)/2,.8,BT],[*world((-T+tx+1.45)/2,-1.4),HA,(-T-tx-1.45)/2,.8,4.2]]
W2=lambda *p:[[round(float(a),2) for a in world(*q)] for q in p]; up=[W2((0,s*11.2),(0,s*3.6)) for s in (-1,1)]
ROUTES=[up,[W2((bx_,bz_+BDL+7.2),(bx_,bz_+BDL-.6))],[u+W2((-3.4,-1.4),(tx+1.,-1.4)) for u in up],[u+W2((3.4,-1.1)) for u in up]+[W2((bx_,bz_+BDL+7.2),(bx_,bz_+BDL-.6),(bx_-1.6,-1.1))],[u+W2((-3.4,-1.4)) for u in up]]
t=part('# ---- objects','# ---- a few honest looks'); a="pool=[-16.2,-5.4])"
def sw(a,b):
    global t
    assert a in t,a; t=t.replace(a,b)
sw("SF=[f for f,b in zip(SF,bad) if not b]; used","SC=[c for c,b in zip(SC,bad) if not b]; SF=[f for f,b in zip(SF,bad) if not b]; used")
sw("od=mk('dome',DV,DF,[MF])","od=mk('dome',DV,DF,[MF]); os_.data.attributes.new('tint','FLOAT_COLOR','FACE').data.foreach_set('color',np.concatenate([np.array(SC+BC,'f'),np.ones((len(SC)+len(BC),1),'f')],1).ravel()); od.data.attributes.new('tint','FLOAT_COLOR','POINT').data.foreach_set('color',np.array([tuple(c) for c in DC],'f').ravel())")
sw("vc(od,'dome',dc,None,1)","dc=np.where(np.array(DC)[:,3:]>1,np.clip(np.array(DC)[:,:3]*.5+.5,0,1)**.45,dc); vc(od,'dome',dc,None,1)")
sw(a,"pool=[float(POOL[0]),float(POOL[2])],hill=[HX,HZ,HA],decks=DECKS,routes=ROUTES,bounce=BNC)"); sw("fall=[list(WF),wy]","fall=[[float(x) for x in WF],wy]")
if 'look' in ARGS: t=t[:t.index("only(os_); bpy.ops.object.mode_set")]+"cam=bpy.data.cameras.new('c'); cam.lens=24; co=bpy.data.objects.new('c',cam); COL.objects.link(co); S.camera=co"
use(t)
t=part("S.view_settings.exposure=.35; C.use_denoising=True",None); i=t.index('enumerate((')+len('enumerate('); j=t.index(')): co.location')+1; W=lambda a,y,b:(lambda p:(p[0],y,p[1]))(world(a,b))
looks=((W(2,2.,16),W(1,2.,0)),(W(16,9.,14),W(2,1.5,0)),(W(-7,2.2,8),W(-9.5,3.2,-2)),(W(7.5,1.8,-9),W(13,2.4,-1)))
use(t[:i]+'looks'+t[j:])
