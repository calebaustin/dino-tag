"""Things for dinos to wear, about one unit wide, sitting on the origin and facing -Z. The game sizes and places them (scripts/gear.gd).
blender -b --factory-startup -P art/gear.py     -> art/out/gear_<name>.bin/.json"""
import bpy, os, math, json, numpy as np
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'out'); V=lambda *a:np.array(a,float); P=[];N=[];C=[];F=[]
def lin(h): v=[int(h.lstrip('#')[i:i+2],16)/255 for i in (0,2,4)]; return [c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4 for c in v]
def grid(pts,col,wrap=True):
    """a skin over rings of points, with smooth shading"""
    pts=np.array(pts,float); m,k=pts.shape[:2]; du=np.gradient(pts,axis=0); dv=(np.roll(pts,-1,1)-np.roll(pts,1,1)) if wrap else np.gradient(pts,axis=1); n=np.cross(dv,du); l=np.linalg.norm(n,axis=2,keepdims=True); n=np.where(l>1e-9,n/np.maximum(l,1e-9),0); b=len(P); cc=lin(col) if isinstance(col,str) else None
    for i in range(m):
        for j in range(k): P.append(pts[i,j]); N.append(n[i,j]); C.append(cc if cc else lin(col(i/(m-1),j/k)))
    for i in range(m-1):
        for j in range(k if wrap else k-1): a=b+i*k+j; c=b+i*k+(j+1)%k; F.extend([(a,c,c+k),(a,c+k,a+k)])
def lathe(prof,col,at=(0,0,0),k=28,ax=None):
    M=np.eye(3) if ax is None else ax; grid([[M@V(math.cos(-a)*r,y,math.sin(-a)*r)+V(*at) for a in np.linspace(0,2*math.pi,k,endpoint=False)] for r,y in prof],col)
def ball(p,r,col,sq=(1,1,1)): lathe([(math.sin(t)*r*sq[0]+1e-4,-math.cos(t)*r*sq[1]) for t in np.linspace(0,math.pi,12)],col,p,18)
def tube(pts,r,col,k=10,flat=1.,closed=False):
    pts=[V(*p) for p in pts]; m=len(pts); R=[]; T=[q/np.linalg.norm(q) for q in np.diff(pts,axis=0)]; up=V(0,1,0) if max(abs(t[1]) for t in T)<.97 else V(0,0,1)      # never along the tube itself
    for i,p in enumerate(pts):
        t=(pts[(i+1)%m]-pts[i-1]) if closed else pts[min(i+1,m-1)]-pts[max(i-1,0)]; t/=np.linalg.norm(t); s=np.cross(t,up); s/=max(1e-6,np.linalg.norm(s)); u=np.cross(s,t); q=r[i] if hasattr(r,'__len__') else r; R.append([p+(s*math.cos(a)*flat+u*math.sin(a))*q for a in np.linspace(0,2*math.pi,k,endpoint=False)])
    grid(R+[R[0]] if closed else R,col)
rx=lambda a:np.array([[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]); rz=lambda a:np.array([[math.cos(a),-math.sin(a),0],[math.sin(a),math.cos(a),0],[0,0,1]])
def save(n):
    p,q,c,f=np.array(P),np.array(N),np.array(C),np.array(F)
    # turn any inside-out triangles, so every face agrees with its shading
    g=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]]); bad=(g*q[f].sum(1)).sum(1)<0; f[bad]=f[bad][:,::-1]
    with open(os.path.join(OUT,'gear_%s.bin'%n),'wb') as h: [h.write(a.tobytes()) for a in (p.astype('<f4'),q.astype('<f4'),np.concatenate([c,np.ones((len(c),1))],1).astype('<f4'),f[:,::-1].astype('<i4'))]
    json.dump(dict(v=len(p),t=len(f)),open(os.path.join(OUT,'gear_%s.json'%n),'w')); print('MADE',n,len(p),len(f)); [x.clear() for x in (P,N,C,F)]
RAIN=['#e0483c','#f0a32e','#f2d04a','#4fae54','#3f8fd8','#8a5cc8']
lathe([(.47-.46*t,1.25*t) for t in np.linspace(0,1,16)],lambda u,v:RAIN[int((u*5+v*2)%2)*3+1] if True else '',k=36); tube([(math.cos(a)*.47,.02,math.sin(a)*.47) for a in np.linspace(0,2*math.pi,30,endpoint=False)],.06,'#fff4d8',8,1,True); ball((0,1.27,0),.13,'#ff6fa8'); save('party')
pts=lambda a:.34+.36*abs(((a/(2*math.pi)*7)%1)*2-1)**1.4
A=np.linspace(0,2*math.pi,84,endpoint=False); grid([[(math.cos(-a)*r,y*pts(a) if y>.1 else y,math.sin(-a)*r) for a in A] for r,y in ((.44,.0),(.47,.0),(.48,.12),(.5,.5),(.53,1.),(.51,1.02),(.48,.98),(.46,.5),(.44,.12),(.44,0))],'#f2b92e'); tube([(math.cos(a)*.48,.06,math.sin(a)*.48) for a in np.linspace(0,2*math.pi,30,endpoint=False)],.055,'#ffd75a',8,1,True)
for i in range(7): a=-(i+0)*2*math.pi/7; ball((math.cos(a)*.535,.735,math.sin(a)*.535),.07,'#fff0c0'); a+=math.pi/7; ball((math.cos(a)*.51,.2,math.sin(a)*.51),.07,['#e0304a','#3f8fd8','#3fb86a'][i%3])
save('crown')
for s in (-1,1): lathe([(.20,-.16),(.31,-.14),(.33,.0),(.33,.08),(.27,.12),(.255,.07)],'#7a4a26',(s*.42,0,-.02),24,rz(-s*math.pi/2)@np.eye(3)); lathe([(.265,.06),(.2,.10),(.1,.125),(.001,.13)],lambda u,v:'#8fe4ff' if v<.5 else '#3aa0e0',(s*.42,0,-.02),24,rz(-s*math.pi/2)); lathe([(.275,.06),(.30,.1),(.29,.14),(.255,.12)],'#e8b84a',(s*.42,0,-.02),24,rz(-s*math.pi/2))
save('goggles')     # the strap comes from the game, which knows how wide each head is
R_=lambda a,r=.5:(math.cos(a)*r,.05*math.sin(a*3),math.sin(a)*r); st=lambda u,v:'#e0483c' if int(u*14)%2 else '#fff0d8'
tube([R_(a) for a in np.linspace(0,2*math.pi,40,endpoint=False)],.15,st,12,1.,True); tube([R_(a,.51) for a in np.linspace(.4,2*math.pi+.4,40,endpoint=False)],.12,'#c83a30',10,1.,True); tube([(.18,-.05,-.55),(.24,-.3,-.66),(.22,-.62,-.66),(.28,-.95,-.62)],[.13,.15,.16,.17],st,12,.9); tube([(.06,-.05,-.56),(.0,-.3,-.68),(.04,-.55,-.70),(-.04,-.78,-.68)],[.12,.14,.15,.16],'#e0483c',12,.9); ball((.12,-.04,-.6),.17,'#c83a30'); save('scarf')
lathe([(.80,.05),(.84,.02),(.80,-.02),(.45,-.03)],'#22242e',k=36); lathe([(.82,.04),(.6,.03),(.47,.05),(.45,.3),(.46,.8),(.50,1.02),(.47,1.05),(.001,1.06)],'#2b2e3a',k=36); lathe([(.465,.06),(.475,.08),(.47,.27),(.455,.29)],'#e0304a',k=36); save('tophat')
for s in (-1,1):
    rows=[]
    for t in np.linspace(0,1,10):
        h=.13+.27*t**.8; d=.10+.07*math.sin(t*math.pi); x=s*(.08+.56*t); rows.append([(x,math.sin(q)*h*(1-.12*math.cos(q*6)*t),math.cos(q)*d) for q in np.linspace(0,2*math.pi,20,endpoint=False)])
    grid(rows,lambda u,v:'#3f8fd8' if int(u*5+v*10)%2 else '#2a63a8'); grid([[(np.array(p)-np.array([rows[-1][0][0],0,0]))*k+np.array([rows[-1][0][0],0,0]) for p in rows[-1]] for k in (1.,.5,.01)],'#2a63a8')
ball((0,0,0),.15,'#f2d04a',(1,1.05,1)); save('bowtie')
for s in (-1,1): lathe([(.001,-.1),(.30,-.1),(.36,-.04),(.36,.1),(.30,.17),(.001,.18)],lambda u,v:'#e8453c' if u>.72 else '#2b2e3a',(s*.5,0,0),26,rz(-s*math.pi/2)); lathe([(.12,.185),(.17,.195),(.2,.183)],'#ffd75a',(s*.5,0,0),26,rz(-s*math.pi/2))
save('phones')
lathe([(.52*math.cos(t),.5*math.sin(t)) for t in np.linspace(0,math.pi/2-.01,12)],lambda u,v:RAIN[int(v*36/6)%6],k=36); lathe([(.50,.0),(.56,.0),(.56,.07),(.51,.08)],'#e0483c',k=36); grid([[(math.sin(a)*(.52+.38*t*math.cos(a)**.6 if math.cos(a)>0 else .52),.05-.07*t,-math.cos(a)*(.5+.42*t)) for a in np.linspace(-1.25,1.25,16)] for t in (0,.5,1.)],'#e0483c',False); lathe([(.035,.48),(.035,.72),(.001,.73)],'#d8d8e0',k=10); save('cap')
for s in (-1,1): grid([[(s*x,math.sin(a)*.10*w*.5*s+math.cos(a)*.015,math.sin(a)*.11*w) for a in np.linspace(0,2*math.pi,12,endpoint=False)] for x,w in ((.02,.4),(.15,.9),(.35,1.1),(.5,.8),(.54,.05))],'#f2d04a')
ball((0,.01,0),.06,'#e0483c'); save('propeller')

# ---------------------------------------------------------------- hats for the dino passes
pin=lambda at,r,col:ball(at,r,col)
def ring_(r,y,w,col,z=0,sx=1.,sz=1.,k=30,closed=True): tube([(math.cos(a)*r*sx,y,math.sin(a)*r*sz+z) for a in np.linspace(0,2*math.pi,k,endpoint=False)],w,col,8,1,True)
def box(c,s,col,rnd=.16,M=None):
    """a soft-cornered block: centre, size, colour"""
    s=V(*s)/2; rnd=min(rnd,min(s)*.9); rows=[]
    for y,i in ((-s[1],rnd),(-s[1]+rnd*.3,rnd*.3),(-s[1]+rnd,0),(s[1]-rnd,0),(s[1]-rnd*.3,rnd*.3),(s[1],rnd)):
        ring=[]
        for cx,cz,a0 in ((1,1,0),(-1,1,90),(-1,-1,180),(1,-1,270)):
            for a in (0,45,90):
                t=math.radians(a0+a); r=max(rnd-i,.001); ring.append(V(cx*(s[0]-rnd)+math.cos(t)*r,y,cz*(s[2]-rnd)+math.sin(t)*r))
        rows.append(ring)
    rows=[[q*.001+V(0,rows[0][0][1],0) for q in rows[0]]]+rows+[[q*.001+V(0,rows[-1][0][1],0) for q in rows[-1]]]
    M=np.eye(3) if M is None else M; grid([[M@q+V(*c) for q in r] for r in rows],col)
ry=lambda a:np.array([[math.cos(a),0,math.sin(a)],[0,1,0],[-math.sin(a),0,math.cos(a)]])
def leaf(at,length,width,M,col,rib,bend=.25):
    rows=[]
    for t in np.linspace(0,1,9):
        w=width*math.sin(math.pi*min(1,t*.96+.02))**.8*(1-.35*t); y=length*t; z=bend*length*t*t; rows.append([M@V(x*w,y,z+abs(x)*w*.25)+V(*at) for x in (-1,-.5,-.12,0,.12,.5,1)])
    grid(rows,lambda u,v:rib if .35<v<.5 else col,False); grid([[q-M@V(0,0,.012) for q in r[::-1]] for r in rows],col,False)
# explorer hat
lathe([(.98,.10),(1.0,.06),(.97,.02),(.7,-.05),(.46,-.02)],'#a9793f',k=32); lathe([(.97,.10),(.7,.02),(.49,.04),(.48,.2),(.46,.52),(.40,.62),(.25,.60),(.10,.54),(.001,.53)],'#b98849',k=32); ring_(.49,.12,.055,'#5a3418')
for i in range(3): lathe([(.05,0),(.045,.1),(.001,.24)],'#fff3d8',(-.14+.14*i,.16,-.50),8,rx(.5))
save('explorer')
# miner's helmet
lathe([(.53*math.cos(t),.50*math.sin(t)) for t in np.linspace(0,math.pi/2-.01,12)],'#ffc51f',k=32); lathe([(.50,-.02),(.68,-.03),(.69,.02),(.52,.06)],'#f0a80f',k=32)
tube([(0,.50*math.sin(t)+.015,-.53*math.cos(t)) for t in np.linspace(.1,math.pi-.1,18)],.06,'#f0a80f',8,1.3); lathe([(.001,0),(.17,0),(.18,.06),(.18,.16),(.13,.18)],'#4a4f5c',(0,.24,-.44),20,rx(-math.pi/2)); lathe([(.14,.17),(.1,.2),(.001,.21)],'#fffbd0',(0,.24,-.44),20,rx(-math.pi/2)); save('miner')
# flying cap, goggles pushed up
lathe([(.54*math.cos(t),.50*math.sin(t)) for t in np.linspace(0,math.pi/2-.01,12)],'#7a4a26',k=32); ring_(.53,.03,.075,'#f3e3c2')
for s in (-1,1):
    box((s*.53,-.20,.04),(.10,.44,.34),'#7a4a26',.05); ball((s*.55,-.40,.04),.10,'#f3e3c2')
    lathe([(.13,-.05),(.19,-.04),(.19,.06),(.15,.08)],'#d99a2b',(s*.21,.27,-.45),20,rx(-math.pi/2+.35)); lathe([(.15,.06),(.08,.09),(.001,.1)],'#8fe4ff',(s*.21,.27,-.45),20,rx(-math.pi/2+.35))
ring_(.515,.20,.04,'#3b2413'); save('aviator')
# leaf crown
ring_(.48,.05,.085,'#f2b92e')
for i in range(11):
    a=i*2*math.pi/11; big=i%2==0; leaf((math.sin(a)*.47,.07,-math.cos(a)*.47),.78 if big else .55,.17,ry(-a)@rx(.22),'#4fb534' if big else '#86d94a','#d0f58a',-.30)
for i in range(6): a=i*math.pi/3; ball((math.cos(a)*.13,.16+math.sin(a)*.13,-.56),.085,'#ff4f6d')
ball((0,.16,-.60),.08,'#ffe04a'); save('leafcrown')

# ---------------------------------------------------------------- shoes: toe at -Z, heel at +Z, one unit long, wide and tall
def sole(a,n=2.7): c,s=math.cos(a),math.sin(a); return V(.5*math.copysign(abs(c)**(2/n),c)*(1.-.10*s),0,.5*math.copysign(abs(s)**(2/n),s))
ank=lambda a:V(.30*math.cos(a),0,.19+.29*math.sin(a))
ANG=-np.linspace(0,2*math.pi,26,endpoint=False)
def loft(rows,col): grid([[(sole(a)*(1-t)+ank(a)*t)*V(g,0,g)+V(0,y,0) for a in ANG] for t,y,g in rows],col)
def shoe(main,bot,top,tall=.72,toe=None,cuff=None):
    loft([(0,.0,.001),(0,.0,1.0),(0,.02,1.05),(0,.13,1.05),(0,.15,1.0)],bot)
    loft([(0,.14,1.0),(0,.26,1.01),(.12,.36,1.0),(.35,.45,1.0),(.65,.53,1.0),(.92,.60,1.0),(1,tall-.04,1.02)],lambda u,v:toe if toe and u<.5 and .10<v<.40 else main)
    loft([(1,tall-.06,1.06),(1,tall,1.12),(1,tall+.03,1.06),(1,tall,.92),(1,tall-.18,.88)],cuff or top)
def laces(col,n=3):
    for i in range(n): z=-.17+i*.085; y=.545+i*.05; tube([(-.24,y-.03,z),(-.10,y+.05,z-.02),(.10,y+.05,z-.02),(.24,y-.03,z)],.038,col,6)
shoe('#e8453c','#ffffff','#ffffff',.70,'#fff4e6'); laces('#ffffff')
for s in (-1,1): tube([(s*.44,.24,-.05),(s*.42,.34,.10),(s*.37,.42,.26)],.04,'#ffffff',6)
save('sneakers')
shoe('#ffd02e','#e59a12','#fff0a0',1.0); save('rainboots')
shoe('#ffb3cf','#ff8db8','#ffffff',.62); ball((0,.34,-.47),.07,'#ff5f8f')
for s in (-1,1):
    ball((s*.17,.42,-.37),.055,'#2b1a22'); leaf((s*.14,.44,-.18),.62,.13,rz(-s*.25)@rx(.45),'#ffb3cf','#ff6f9f',.15)
ball((0,.34,.55),.15,'#ffffff'); save('bunnies')
shoe('#8a5cf0','#3a2a6a','#ffe650',.86); laces('#ffe650',3)
for s in (-1,1):
    for z in (-.30,.28): lathe([(.001,-.07),(.10,-.07),(.13,-.04),(.13,.04),(.10,.07),(.001,.07)],lambda u,v:'#ff6fa8' if u<.8 else '#ffffff',(s*.30,-.06,z),16,rz(math.pi/2))
save('skates')
shoe('#8a5a2c','#3b2413','#d8b070',.84,'#6b421d','#d8b070'); laces('#e8453c',4); save('trailboots')
shoe('#e0a040','#4a3a2c','#ffe0a0',.88,'#b8c0cc'); laces('#3a2a1c',3); tube([(-.3,.62,.47),(0,.64,.50),(.3,.62,.47)],.035,'#3a2a1c',6); save('digboots')
shoe('#f6fbff','#4aa8ff','#ffd040',.70,'#bfe2ff')
for s in (-1,1):
    for i in range(3): leaf((s*.36,.34+i*.10,.16),.66-.12*i,.19,ry(s*.35)@rx(1.05-.26*i),'#ffd040','#fff0a8',.1)
save('wingshoes')
shoe('#3f9a2c','#5a3a1a','#f2b92e',.74)
for i in range(5): x=-.32+.16*i; lathe([(.06,0),(.05,.08),(.001,.20)],'#ffd75a',(x,.17,-.46+.06*abs(i-2)),8,rx(-math.pi/2+.1))
for s in (-1,1): leaf((s*.28,.50,.12),.5,.13,rz(-s*1.0)@rx(.3),'#7fd04a','#d0f58a',.2)
save('junglekicks')

# ---------------------------------------------------------------- backpacks: standing on the origin, one unit tall, the pocket facing back (+Z)
def pack(main,dark,pocket): box((0,.47,0),(.92,.92,.56),main,.2); box((0,.80,.03),(.97,.34,.62),dark,.16); box((0,.28,.33),(.64,.38,.2),pocket,.1); box((0,.68,.35),(.10,.16,.06),'#ffd75a',.02); tube([(-.12,.94,0),(-.10,1.06,0),(.10,1.06,0),(.12,.94,0)],.04,dark,8)
pack('#3f8fd8','#2a63a8','#ffd040'); save('schoolbag')
for s in (-1,1):
    lathe([(.001,.12),(.16,.12),(.24,.20),(.25,.5),(.25,.78),(.20,.94),(.09,1.04),(.001,1.06)],lambda u,v:'#e8453c' if u>.72 else '#dfe5ee',(s*.27,0,0),22); lathe([(.13,.14),(.2,.0),(.17,.0),(.1,.12)],'#4a4f5c',(s*.27,0,0),18); lathe([(.14,.02),(.10,-.10),(.001,-.28)],lambda u,v:'#ff8a1f' if u<.5 else '#ffe650',(s*.27,0,0),12); ring_(.255,.42,.03,'#4a4f5c',0)
    b=len(P)
box((0,.52,-.05),(.3,.5,.26),'#4a4f5c',.08); ball((0,.62,.10),.08,'#ffe650'); save('jetpack')
def shell(u,v): a=(v*12)%1; return '#2f7d32' if u<.12 or abs(a-.5)>.40 or abs(u-.55)<.05 else '#5fb548'
lathe([(.56*math.cos(t)+.001,.55*math.sin(t)**.9) for t in np.linspace(0,math.pi/2,16)],shell,(0,.10,0),48); ring_(.56,.10,.09,'#f0d898'); lathe([(.001,.0),(.45,.02),(.55,.08)],'#f0d898',k=30); save('shell')
pack('#a8643c','#7a4526','#ffe0a8'); ball((0,1.06,-.02),.29,'#c98a4f')
for s in (-1,1): ball((s*.22,1.29,-.02),.11,'#c98a4f'); ball((s*.22,1.29,.05),.065,'#ffd9b0'); ball((s*.10,1.13,.24),.04,'#20140c'); ball((s*.36,.86,.20),.10,'#c98a4f')
ball((0,1.02,.22),.12,'#ffe0bd'); ball((0,1.06,.33),.042,'#20140c'); save('teddy')
pack('#6f8240','#4f5f2a','#8fa35a'); lathe([(.001,-.58),(.15,-.58),(.19,-.54),(.19,.54),(.15,.58),(.001,.58)],lambda u,v:'#e8c88a' if .12<u<.88 else '#c8492e',(0,1.10,0),20,rz(math.pi/2))
for s in (-1,1): ring2=[(s*.3,1.10+math.sin(a)*.20,math.cos(a)*.20) for a in np.linspace(0,2*math.pi,16,endpoint=False)]; tube(ring2,.035,'#5a3418',6,1,True)
save('explorerpack')
box((0,.42,0),(.95,.80,.62),'#c08a4a',.06)
for y in (.14,.42,.70): box((0,y,.32),(.97,.17,.04),'#d9a765',.02); box((0,y,-.32),(.97,.17,.04),'#d9a765',.02)
for s in (-1,1): box((s*.46,.42,0),(.1,.86,.68),'#7a5228',.03)
M=rz(.62); tube([M@V(0,-.55,0)+V(0,.72,.42) for _ in (0,)]+[M@V(0,.62,0)+V(0,.72,.42)],.045,'#8a5a2c',8); tube([M@V(x,.60-.9*x*x,0)+V(0,.72,.42) for x in np.linspace(-.42,.42,11)],[.02,.04,.055,.065,.07,.075,.07,.065,.055,.04,.02],'#b8c0cc',8)
M=rz(-.62); tube([M@V(0,-.30,0)+V(0,.72,.46),M@V(0,.66,0)+V(0,.72,.46)],.045,'#a8703a',8); box(tuple(M@V(0,-.46,0)+V(0,.72,.46)),(.32,.40,.06),'#9aa4b2',.05,M); save('digpack')
box((0,.45,0),(.78,.80,.46),'#f0f4fa',.16); box((0,.45,.05),(.82,.22,.5),'#e8453c',.08); lathe([(.16,0),(.16,.10),(.08,.20),(.001,.22)],'#ffd040',(0,.48,.24),18,rx(math.pi/2)); ring3=[(math.cos(a)*.62,.48+math.sin(a)*.62,.40) for a in np.linspace(0,2*math.pi,36,endpoint=False)]; tube(ring3,.04,'#4a4f5c',8,1,True)
for i in range(4): a=i*math.pi/2+.785; tube([(math.cos(a)*.36,.48+math.sin(a)*.36,.20),(math.cos(a)*.62,.48+math.sin(a)*.62,.40)],.025,'#4a4f5c',6)
save('fanpack')
for s in (-1,1): grid([[(s*.10*w,(.05+.52*t)*1.0,.05*(1-w)+.0) for w in ()] or [(math.cos(q)*.10*math.sin(math.pi*min(1,t+.1)),.56*t,math.sin(q)*.03) for q in np.linspace(0,2*math.pi,10,endpoint=False)] for t in np.linspace(0,1,8)] if s>0 else [[(math.cos(q)*.10*math.sin(math.pi*min(1,t+.1)),-.56*t,-math.sin(q)*.03) for q in np.linspace(0,2*math.pi,10,endpoint=False)] for t in np.linspace(0,1,8)],'#2f6fd0')
P[:]=[V(q[0],q[2],q[1]) for q in P]; N[:]=[V(q[0],q[2],q[1]) for q in N]; save('fan')      # the game spins it round its own up
box((0,.34,0),(1.0,.60,.66),'#9a5a28',.05)
for x in (-.40,0,.40): box((x,.34,0),(.10,.64,.70),'#f2b92e',.03)
M=rx(-.75); lid=[[M@V(x,.33*math.sin(a),.33*math.cos(a)-.33)+V(0,.66,-.33+.02)+M@V(0,0,.66) for a in np.linspace(0,math.pi,12)] for x in (-.5,-.499,.499,.5)]; grid(lid,lambda u,v:'#9a5a28',False); grid([[q-M@V(0,.03,0) for q in r[::-1]] for r in lid],'#6b3a16',False)
R4=np.random.default_rng(5)
for i in range(26): a,r=R4.random()*6.28,R4.random()**.5; lathe([(.001,-.018),(.075,-.018),(.085,0),(.075,.018),(.001,.018)],'#ffd75a' if i%3 else '#ffb020',(math.cos(a)*r*.40,.66+.13*(1-r)+R4.random()*.03,math.sin(a)*r*.24),12,rx(R4.uniform(-.7,.7))@rz(R4.uniform(-.7,.7)))
for c,x in (('#e0304a',-.2),('#3fb86a',.16),('#3f8fd8',.02)): ball((x,.82,.08+x*.3),.065,c)
box((0,.50,.35),(.17,.2,.06),'#ffd75a',.04); save('treasure')

# ---------------------------------------------------------------- tail charms: hanging down from the origin, one unit long
def cord(to=-.34,col='#fff0d8'): tube([(0,.02,0),(0,to,0)],.028,col,7); tube([(math.cos(a)*.07,to-.05+math.sin(a)*.07,0) for a in np.linspace(0,2*math.pi,14,endpoint=False)],.025,'#ffd75a',6,1,True)
cord(); lathe([(.001,-.40),(.10,-.41),(.19,-.50),(.23,-.68),(.30,-.84),(.34,-.90),(.30,-.91),(.001,-.86)],'#ffc62e',k=26); ring_(.31,-.85,.03,'#e59a12'); ball((0,-.94,0),.085,'#8a5a1c'); save('bell')
cord(); M=ry(.6)@rx(.45); box((0,-.70,0),(.46,.46,.46),'#ffffff',.09,M)
for n,pts_ in (((0,0,-1),[(0,0)]),((0,0,1),[(-.11,-.11),(.11,.11),(-.11,.11),(.11,-.11)]),((1,0,0),[(-.11,-.11),(.11,.11),(0,0)]),((-1,0,0),[(-.11,-.11),(.11,.11)]),((0,1,0),[(-.11,-.11),(.11,.11),(-.11,.11),(.11,-.11),(0,0)])):
    n=V(*n); u=V(0,1,0) if n[1]==0 else V(1,0,0); w=np.cross(n,u)
    for a,b_ in pts_: ball(tuple(M@(n*.215+u*a+w*b_)+V(0,-.70,0)),.05,'#e8304a' if len(pts_)==1 else '#22242e')
save('dice')
cord(); tube([(math.cos(a)*.21,-.68+math.sin(a)*.21,0) for a in np.linspace(0,2*math.pi,28,endpoint=False)],.125,'#e0a050',12,1,True); tube([(math.cos(a)*.21,-.68+math.sin(a)*.21,-.022) for a in np.linspace(0,2*math.pi,28,endpoint=False)],.120,'#ff7fb0',12,1,True)
for i in range(16): a=i*.7; r=.15+.06*(i%3); ball((math.cos(a)*r,-.68+math.sin(a)*r,-.145),.022,['#ffffff','#ffe650','#58c8ff','#7edb4a'][i%4],(1.6,1,1))
save('donut')
def prism(pts2,d,col,at=(0,0,0),edge=None):
    pts2=[V(x,y,0) for x,y in pts2]; c=sum(pts2)/len(pts2); O=V(*at); grid([[O+c+V(0,0,-d) for q in pts2],[O+c+(q-c)*.86+V(0,0,-d*.62) for q in pts2],[O+q+V(0,0,-d*.25) for q in pts2],[O+q+V(0,0,d*.25) for q in pts2],[O+c+(q-c)*.86+V(0,0,d*.62) for q in pts2],[O+c+V(0,0,d) for q in pts2]],lambda u,v:edge if edge and .3<u<.7 else col)
STAR=[(math.sin(i*math.pi/5)*(.33 if i%2==0 else .16),-.70+math.cos(i*math.pi/5)*(.33 if i%2==0 else .16)) for i in range(10)]
cord(); prism(STAR,.15,'#ffe04a',edge='#ff9d1c'); save('starcharm')
cord(); lathe([(.001,-.07),(.27,-.07),(.31,-.03),(.31,.05),(.27,.08),(.25,.04),(.001,.04)],lambda u,v:'#fff8e6' if u>.8 else '#d99a2b',(0,-.70,0),28,rx(-math.pi/2)); prism([(0,-.50),(.05,-.70),(-.05,-.70)],.03,'#e8304a',(0,0,-.07)); prism([(0,-.90),(-.05,-.70),(.05,-.70)],.03,'#3a6fd0',(0,0,-.07)); ball((0,-.70,-.10),.035,'#d99a2b'); save('compass')
cord(-.26); lathe([(.001,-.36),(.08,-.37),(.20,-.46),(.21,-.50),(.16,-.50)],'#4a4f5c',k=20); lathe([(.15,-.49),(.19,-.58),(.19,-.76),(.15,-.84)],lambda u,v:'#fff2a0' if .2<u<.8 else '#ffb030',k=20); lathe([(.16,-.83),(.22,-.84),(.23,-.92),(.18,-.95),(.001,-.95)],'#4a4f5c',k=20)
for i in range(4): a=i*math.pi/2+.4; tube([(math.cos(a)*.19,-.49,math.sin(a)*.19),(math.cos(a)*.21,-.66,math.sin(a)*.21),(math.cos(a)*.19,-.85,math.sin(a)*.19)],.022,'#4a4f5c',6)
save('lantern')
cord(); A4=V(0,-.66,-.42); B4=V(0,-.56,.30)
for s in (-1,1):
    w=V(s*.36,-.52,.34); k=V(0,-.80,.28); f=lambda a,b,c,col:[grid([[a,a],[b,c]],col,False),grid([[a,a],[c,b]],col,False)]; f(A4,B4+V(s*.03,0,0),w,'#ffffff' if s>0 else '#dcefff'); f(A4,B4+V(s*.03,0,0),k,'#9fd4ff')
save('paperplane')
cord(); tube([(0,-.44,0),(.03,-.55,0),(.05,-.68,0),(.02,-.82,0),(-.06,-.95,0),(-.12,-1.02,0)],[.15,.17,.155,.115,.06,.008],'#fff3d8',16,1.); lathe([(.001,-.38),(.12,-.39),(.18,-.44),(.185,-.55),(.165,-.56)],'#f2b92e',k=20); ring_(.18,-.54,.028,'#ffd75a'); save('tooth')

# ================================================================ Dino Box things, January 2027
# ---------------------------------------------------------------- hats
lathe([(.44,.0),(.47,.02),(.47,.30),(.45,.33)],'#f4f4f8',k=32)
for i in range(7): a=i*2*math.pi/7; ball((math.cos(a)*.30,.52,math.sin(a)*.30),.25,'#ffffff')
ball((0,.64,0),.34,'#ffffff'); ring_(.475,.05,.035,'#d8dce8'); save('chef')
lathe([(.44,-.02),(.46,.02),(.45,.30),(.36,.42),(.001,.46)],'#2b2a3a',k=32)
def brim(a): return .30+.34*abs(math.cos(a*1.5+math.pi/4*0))
rows=[[(math.cos(-a)*r*1.05,.02+h*(.30+.42*max(0,math.sin(a*1.0-math.pi*1.0))**2+.30*max(0,math.sin(a))**2),math.sin(-a)*r*.82) for a in np.linspace(0,2*math.pi,40,endpoint=False)] for r,h in ((.44,0),(.62,.35),(.74,1.),(.72,1.05),(.58,.45),(.43,.10))]
grid(rows,lambda u,v:'#f2c94c' if .35<u<.65 else '#2b2a3a'); ball((0,.32,-.60),.13,'#ffffff',(1,1,.5)); box((0,.20,-.60),(.14,.10,.08),'#ffffff',.03)
for s in (-1,1): ball((s*.05,.32,-.665),.034,'#20140c'); tube([(-.20*s,.12,-.59),(.20*s,.24,-.59)],.03,'#ffffff',6)
save('pirate')
lathe([(.86,.02),(.88,-.02),(.60,-.03),(.44,.0)],'#4b2f9a',k=34); tube([(0,0,0),(0,.35,0),(.02,.70,.03),(.06,1.0,.10),(.12,1.24,.22),(.16,1.36,.36)],[.50,.42,.29,.18,.09,.015],lambda u,v:'#6a45d0',26); ring_(.47,.10,.06,'#ffd040'); lathe([(.86,.03),(.60,.03),(.46,.05)],'#5d3bb8',k=34)
def star3(c,r,n,col,d=.03):
    n=V(*n)/np.linalg.norm(V(*n)); u=np.cross(V(0,1,0),n); u/=np.linalg.norm(u); w=np.cross(n,u); pp=[V(*c)+(u*math.sin(i*math.pi/5)+w*math.cos(i*math.pi/5))*(r if i%2==0 else r*.45) for i in range(10)]; grid([[V(*c)+n*d for _ in pp],pp,[V(*c)-n*d for _ in pp]],col)
for a,y,rr in ((-1.57,.42,.41),(-.6,.62,.33),(-2.5,.70,.30),(-1.5,.86,.25),(.6,.35,.43),(2.4,.45,.40)): star3((math.cos(a)*rr,y,math.sin(a)*rr),.10,(math.cos(a),.35,math.sin(a)),'#ffe650')
save('wizard')
lathe([(.53*math.cos(t),.52*math.sin(t)) for t in np.linspace(0,math.pi/2-.01,12)],'#aab4c4',k=32); ring_(.53,.03,.075,'#c98a3a'); tube([(0,.52*math.sin(t)+.01,-.53*math.cos(t)) for t in np.linspace(.05,math.pi-.05,18)],.055,'#c98a3a',8,1.4)
for s in (-1,1): lathe([(.17,0),(.17,.08),(.12,.11)],'#c98a3a',(s*.47,.20,0),16,rz(-s*math.pi/2)); tube([(s*.52,.20,0),(s*.72,.24,0),(s*.86,.40,-.02),(s*.90,.62,-.05),(s*.84,.82,-.10)],[.135,.125,.10,.065,.01],'#fff3d8',14)
for i in range(8): a=i*math.pi/4+.39; ball((math.cos(a)*.60,.03,math.sin(a)*.60),.035,'#ffe6a0')
save('viking')
ring_(.48,.05,.07,'#4f9a34')
for i in range(9):
    a=i*2*math.pi/9; c=['#ff6fa8','#ffd040','#58b8ff','#ffffff','#b07cff'][i%5]; M=ry(-a+math.pi/2)
    at=V(math.cos(a)*.50,.13,math.sin(a)*.50)
    for j in range(5): b_=j*2*math.pi/5; ball(tuple(at+M@V(math.cos(b_)*.085,math.sin(b_)*.085,-.03)),.065,c)
    ball(tuple(at+M@V(0,0,-.07)),.05,'#ffb020' if c!='#ffd040' else '#a85a1c')
    leaf(tuple(V(math.cos(a+.35)*.48,.08,math.sin(a+.35)*.48)),.22,.09,M@rx(.9),'#7fd04a','#d0f58a',.1)
save('flowers')
lathe([(.53*math.cos(t),.62*math.sin(t)) for t in np.linspace(0,math.pi/2-.01,14)],lambda u,v:'#e8453c' if int(u*6)%2 else '#fff4e6',k=32)
tube([(math.cos(a)*.52,.08,math.sin(a)*.52) for a in np.linspace(0,2*math.pi,40,endpoint=False)],.11,lambda u,v:'#c8322c' if int(u*40)%2 else '#e8453c',10,1.,True); ball((0,.74,0),.20,'#ffffff'); save('beanie')
rows=[]
for t in np.linspace(0,1,40): r=.17*(1-t)+.004; rows.append([(math.cos(-a)*r*(1+.10*math.cos(a-t*26)),1.15*t,math.sin(-a)*r*(1+.10*math.cos(a-t*26))-.34) for a in np.linspace(0,2*math.pi,18,endpoint=False)])
grid(rows,lambda u,v:'#fff0b0' if ((v*1-u*4.1)%1)<.5 else '#ffc8e8')
for i,c in enumerate(('#ff8fc4','#b07cff','#58c8ff')):
    for j in range(3): ball((math.sin(i*2.1+j)*.12,.08+.03*j,-.10+.16*i+.05*j),.15-.02*j,c)
ring_(.19,.03,.045,'#ffd75a',-.34); save('unicorn')
lathe([(.001,-.02),(.26,-.02),(.30,.06),(.27,.22)],'#fff0d8',k=24); lathe([(.26,.16),(.60,.12),(.72,.20),(.70,.36),(.52,.60),(.26,.74),(.001,.78)],lambda u,v:'#fff0d8' if u<.18 else '#e8453c',k=36)
for a,y,r,q in ((-1.57,.44,.62,.13),(-.3,.40,.64,.11),(.9,.46,.60,.13),(2.1,.38,.65,.12),(3.3,.46,.60,.11),(-2.5,.64,.40,.10),(.2,.68,.32,.10),(1.7,.70,.28,.08)): ball((math.cos(a)*r,y,math.sin(a)*r),q,'#ffffff',(1,.8,1))
save('mushroom')
ball((0,.26,.05),.42,'#ffd51f',(1,.72,1.08)); ball((0,.72,-.22),.27,'#ffd51f'); tube([(0,.66,-.44),(0,.645,-.56),(0,.64,-.64)],[.12,.10,.03],'#ff8a1f',12,1.5)
for s in (-1,1): ball((s*.13,.80,-.42),.05,'#20140c'); ball((s*.14,.815,-.455),.017,'#ffffff'); tube([(s*.40,.34,-.12),(s*.47,.32,.10),(s*.38,.42,.38)],[.07,.13,.02],'#f2b916',10)
tube([(0,.40,.38),(0,.52,.52),(0,.62,.56)],[.15,.10,.01],'#ffd51f',10); save('duck')
ring_(.50,.02,.045,'#2b2e3a',0,1.,.9)
for s in (-1,1):
    M=rz(-s*.30); prism_=[V(-.20,0,0),V(.20,0,0),V(0,.44,0)]
    for w,d,c in ((1.,.10,'#f0a050'),(.62,.125,'#ffc0d4')):
        rows=[[M@V((.22*w)*math.cos(q)*(1-t)**.75,.04+.46*t*(.9 if w<1 else 1),d*.9*math.sin(q)*(1-t)**.75-(.045 if w<1 else 0))+V(s*.32,.06,-.05) for q in np.linspace(0,2*math.pi,18,endpoint=False)] for t in np.linspace(0,.995,10)]; grid(rows,c)
save('kitty')
# ---------------------------------------------------------------- shoes
loft([(0,.0,.001),(0,.0,.9),(0,.02,.95),(0,.16,.92),(.30,.28,.95),(.70,.42,1.0),(1,.58,1.0)],'#2fb5e8'); loft([(1,.56,1.05),(1,.60,1.12),(1,.63,1.02),(1,.45,.9)],'#ffe650')
fan_=[[(x*(.34+.42*t)*(1+.0*x),.05+.10*(1-t)+.05*math.cos(x*9)*t,-.30-.62*t-.06*math.cos(x*9)*t) for x in np.linspace(-1,1,25)] for t in np.linspace(0,1,8)]; grid(fan_,lambda u,v:'#1d86c0' if int(v*25)%6==0 else '#2fb5e8',False); grid([[np.array(q)-V(0,.05,0) for q in r[::-1]] for r in fan_],'#1d86c0',False); save('flippers')
shoe('#9a5a2c','#3b2413','#d99a4a',1.10,'#7a4420','#d99a4a'); box((0,.06,.34),(.50,.16,.28),'#3b2413',.05)
for s in (-1,1): star3((s*.355,.80,.18),.12,(s,0,0),'#ffd75a',.04); tube([(s*.10,1.08,-.10),(s*.16,1.16,-.06),(s*.22,1.08,0)],.03,'#3b2413',6)
save('cowboy')
shoe('#e8edf4','#8a94a6','#ff8a1f',.96,'#ffffff')
for y,g in ((.58,1.05),(.72,1.0),(.84,1.02)): tube([ank(a)*V(g*1.05,0,g*1.05)+V(0,y,0) for a in np.linspace(0,2*math.pi,28,endpoint=False)],.055,'#c8d0dc',8,1.,True)
box((0,.50,-.20),(.40,.07,.12),'#ff8a1f',.03); save('moonboots')
shoe('#58d06a','#2b2e3a','#ffe650',.78,'#a8f0a0'); laces('#ffe650',3)
tube([(math.cos(t*2*math.pi*3.5)*.27,-.02-.30*t+.0,math.sin(t*2*math.pi*3.5)*.27+.02) for t in np.linspace(0,1,70)],.045,'#c8d0dc',8); lathe([(.001,-.37),(.34,-.37),(.36,-.33),(.30,-.30),(.001,-.30)],'#ff6fa8',(0,0,.02),24); P[:]=[V(q[0],(q[1]+.38)*.80,q[2]) for q in P]; save('springs')
shoe('#7f94ad','#e8eef6','#5d7088',.60,'#8fa4bd')
loft([(0,.19,1.055),(0,.27,1.055)],lambda u,v:'#b02a3a' if u<.5 else '#7f94ad')
for i in range(9): a=-math.pi/2+(i-4)*.26; q=sole(a)*1.05; lathe([(.045,0),(.001,-.10)],'#ffffff',(q[0],.28,q[2]),6)
for s in (-1,1): ball((s*.26,.46,-.28),.075,'#ffffff'); ball((s*.29,.47,-.33),.042,'#20140c')
leaf((0,.44,.02),.52,.20,rx(.55),'#5d7088','#5d7088',.3); save('sharks')
shoe('#3fae6a','#2a7a48','#ffd040',.66,'#3fae6a'); tube([(0,.28,-.42),(0,.32,-.60),(0,.46,-.72),(0,.62,-.68),(0,.66,-.56)],[.20,.15,.10,.06,.03],'#3fae6a',12); ball((0,.66,-.54),.09,'#ffd040')
for i in range(8): a=i*math.pi/4; q=ank(a)*V(1.15,0,1.15); lathe([(.10,0),(.06,-.10),(.001,-.20)],'#ffd040',(q[0],.68,q[2]),8)
save('elf')
# ---------------------------------------------------------------- backpacks
def flat(ps,d,col,edge=None): prism(ps,d,col,(0,0,.06),edge)
M=rz(.5)
body_=[M@V(math.cos(a)*(.30 if math.sin(a)<0 else .23)*(1-.12*math.cos(2*a)),.34+math.sin(a)*(.30 if math.sin(a)<0 else .34),0)+V(.10,-.02,0) for a in np.linspace(0,2*math.pi,34,endpoint=False)]
prism([(q[0],q[1]) for q in body_],.14,'#e07a2a',(0,0,.10),'#8a3f14'); c_=M@V(0,.42,0)+V(.10,-.02,0); lathe([(.001,0),(.095,0),(.10,.01)],'#2b1a10',(c_[0],c_[1],.24),18,rx(math.pi/2)); ring5=[(c_[0]+math.cos(a)*.115,c_[1]+math.sin(a)*.115,.235) for a in np.linspace(0,2*math.pi,20,endpoint=False)]; tube(ring5,.018,'#ffe0a0',6,1,True)
n0=M@V(0,.60,0)+V(.10,-.02,0); n1=M@V(0,1.20,0)+V(.10,-.02,0); tube([n0+V(0,0,.20),n1+V(0,0,.20)],[.055,.05],'#5a3418',8,1.3); box(tuple(M@V(0,1.27,0)+V(.10,-.02,.20)),(.16,.22,.08),'#3b2413',.03,M)
for i in (-1,0,1): tube([M@V(i*.03,.20,0)+V(.10,-.02,.27),M@V(i*.03,1.22,0)+V(.10,-.02,.27)],.008,'#f4f4f8',5)
for s in (-1,1):
    for i in range(3): ball(tuple(M@V(s*.11,1.20+.07*i,0)+V(.10,-.02,.20)),.03,'#ffd75a')
save('guitar')
def wing(rows_,cols,th=.02):
    for s in (-1,1):
        g=[[(s*x,y,z) for x,y,z in r] for r in rows_]; grid(g,cols,False); grid([[(q[0],q[1],q[2]+th) for q in r[::-1]] for r in g],lambda u,v:cols(u,1-v),False)
def petal(cx,cy,ang,L,W):
    out=[]
    for t in np.linspace(0,1,12):
        w=W*math.sin(math.pi*min(1,t*.93+.05))**.7*(.5+.6*t); d=V(math.cos(ang),math.sin(ang)); n=V(-d[1],d[0]); out.append([(cx+d[0]*L*t+n[0]*w*x,cy+d[1]*L*t+n[1]*w*x,.10+.28*t) for x in np.linspace(-1,1,13)])
    return out
def bf(u,v): e=abs(v-.46)*2; return '#2b1a3a' if u>.90 or e>.86 else '#ffe650' if (u-.72)**2*9+(e)**2*1.2<.10 else '#ff8a1f' if u>.45 else '#ff5fa8'
wing(petal(.04,.62,.62,.98,.34),bf); wing(petal(.04,.48,-.45,.66,.28),bf); ball((0,.56,.05),.11,'#2b1a3a',(1,3.2,1)); ball((0,.98,.05),.13,'#2b1a3a')
for s in (-1,1): tube([(s*.04,1.06,.05),(s*.12,1.22,.02),(s*.20,1.30,.02)],.018,'#2b1a3a',6); ball((s*.20,1.30,.02),.04,'#ffe650')
save('butterfly')
def bee(u,v): e=abs(v-.46)*2; return '#9fd4ec' if u>.93 or e>.9 or abs((v*5+u*2)%1-.5)>.45 else '#e4f8ff'
wing(petal(.05,.66,.50,.92,.24),bee); wing(petal(.05,.52,-.20,.66,.18),bee); lathe([(.001,.10),(.12,.14),(.21,.34),(.23,.56),(.17,.80),(.001,.90)],lambda u,v:'#2b1f14' if int(u*7)%2 else '#ffc81f',(0,0,.04),22); lathe([(.05,0),(.001,-.16)],'#2b1f14',(0,.12,.04),8); save('beewings')
tt=np.linspace(0,1,110)      # a round shell, its swirl facing out on both sides
for s in (-1,1):
    pp=[]; rr=[]
    for t in tt: a=-1.2+t*2*math.pi*2.4; r=.36*(1-t)**.85; pp.append((s*(.06+.20*t),.50+math.sin(a)*r,.02+math.cos(a)*r)); rr.append(.155*(1-t)**.7+.035)
    tube(pp,rr,lambda u,v:'#a85a24' if (u*30)%3<.8 else '#f2b868',14)
ball((0,.50,.02),.40,'#c87a3a',(.55,1,1)); tube([(0,.20,-.16),(0,.10,-.34),(0,.12,-.44)],[.17,.19,.20],'#fff0d8',16)
save('snail')
lathe([(.001,.02),(.30,.02),(.46,.16),(.53,.40),(.47,.66),(.38,.78)],lambda u,v:'#3aa8e8' if u<.72 else '#bfe8ff',k=32); lathe([(.37,.80),(.43,.80),(.43,.85),(.37,.85),(.37,.80)],'#e4f8ff',k=32); lathe([(.001,.70),(.44,.70)],'#58c8ff',k=32)
for s,z,q in ((1,.50,1.),(-1,.42,.8)): ball((.10*s,.44+.06*s,z),.15*q,'#ff8a1f',(1.25,.85,.5)); prism([(s*.26*q,.44+.06*s),(s*.40*q,.56+.06*s),(s*.40*q,.33+.06*s)],.03,'#ff6a1f',(0,0,z)); ball((.02*s,.48+.06*s,z+.065*q),.026,'#20140c')
ball((0,.78,0),.16,'#ff8a1f',(1.3,.8,.6)); prism([(.14,.86),(.34,1.04),(.32,.80)],.03,'#ff6a1f'); ball((-.12,.82,.09),.03,'#20140c'); save('fishbowl')
lathe([(.001,-.30),(.44,-.30),(.47,-.27),(.47,.27),(.44,.30),(.001,.30)],lambda u,v:'#fff4e0' if u<.25 or u>.75 else '#e8304a',(0,.50,0),32,rx(math.pi/2))
for z in (-.27,.27): tube([(math.cos(a)*.475,.50+math.sin(a)*.475,z) for a in np.linspace(0,2*math.pi,36,endpoint=False)],.045,'#ffd040',8,1.,True)
for i in range(12): a=i*math.pi/6; b_=a+math.pi/12; tube([(math.cos(a)*.48,.50+math.sin(a)*.48,-.25),(math.cos(b_)*.48,.50+math.sin(b_)*.48,.25)],.016,'#ffffff',5)
for s in (-1,1): tube([(s*.34,.18,.36),(-s*.30,.88,.36)],.03,'#d99a4a',7); ball((-s*.30,.88,.36),.065,'#d99a4a')
save('drum')
box((0,.38,0),(.86,.72,.66),'#8a5cf0',.05); box((0,.78,0),(.94,.18,.74),'#a07cff',.05)
for c,s_ in (((0,.42,0),(.16,.84,.68)),((0,.79,0),(.18,.20,.76)),((0,.42,0),(.88,.74,.0))):
    if s_[2]: box(c,s_,'#ffe650',.02)
for s in (-1,1): tube([(s*.02,.90,0),(s*.16,1.10,0),(s*.34,1.10,0),(s*.30,.94,0),(s*.04,.90,0)],[.04,.07,.075,.06,.04],'#ffe650',10,1.5)
ball((0,.93,0),.085,'#ffd040'); save('present')
lathe([(.001,.10),(.20,.10),(.28,.24),(.31,.48),(.27,.76),(.16,.98),(.001,1.14)],lambda u,v:'#e8304a' if u>.70 or u<.12 else '#f0f4fa',k=28); ring_(.29,.30,.03,'#4a4f5c'); lathe([(.001,0),(.10,0),(.12,.03)],'#58c8ff',(0,.62,.27),18,rx(math.pi/2)); tube([(math.cos(a)*.12,.62+math.sin(a)*.12,.285) for a in np.linspace(0,2*math.pi,20,endpoint=False)],.03,'#4a4f5c',6,1,True)
for i in range(3):
    a=i*2*math.pi/3+math.pi/2+math.pi; d=V(math.cos(a),0,math.sin(a)); n=V(-d[2],0,d[0])*.035
    for s in (-1,1): grid([[d*.24+V(0,.46,0)+n*s,d*.24+V(0,.14,0)+n*s],[d*.56+V(0,.10,0)+n*s,d*.56+V(0,-.10,0)+n*s]],'#e8304a',False)
    tube([d*.24+V(0,.46,0),d*.56+V(0,.10,0),d*.56+V(0,-.10,0),d*.24+V(0,.14,0)],.035,'#e8304a',6)
lathe([(.16,.10),(.20,-.02),(.14,-.02),(.10,.10)],'#4a4f5c',k=18); lathe([(.13,.0),(.10,-.14),(.001,-.34)],lambda u,v:'#ff8a1f' if u<.5 else '#ffe650',k=14); save('rocket')
# ---------------------------------------------------------------- tail charms
cord(-.24); tube([(math.cos(a)*.15,-.46+math.sin(a)*.15,0) for a in np.linspace(0,2*math.pi,24,endpoint=False)],.05,'#ffc62e',9,1,True); tube([(0,-.60,0),(0,-1.0,0)],.05,'#ffc62e',9); box((.09,-.94,0),(.16,.07,.07),'#ffc62e',.02); box((.08,-.82,0),(.13,.07,.07),'#ffc62e',.02); ball((0,-.46,0),.06,'#e8304a'); save('key')
cord(-.20)
for s,y in ((-1,-.80),(1,-.72)): tube([(0,-.30,0),(s*.08,-.45,0),(s*.16,y+.14,0)],.022,'#4f9a34',6); ball((s*.17,y,0),.17,'#e0243c'); ball((s*.17-.06,y+.07,-.12),.035,'#ffc0c8')
leaf((0,-.30,0),.26,.10,rz(-1.1),'#58b83a','#d0f58a',.1); save('cherries')
cord(-.18); lathe([(.001,-1.02),(.05,-.92),(.19,-.62),(.20,-.58),(.001,-.58)],lambda u,v:'#d99a4a' if ((u*9+v*9)%1)<.2 or ((u*9-v*9)%1)<.2 else '#f0c070',k=36); ball((0,-.48,0),.215,'#ff9ecb'); ball((0,-.36,0),.16,'#fff0d8'); ball((0,-.235,0),.055,'#e0243c'); ring_(.17,-.57,.05,'#ff9ecb')
for i in range(9): a=i*.9; ball((math.cos(a)*.19,-.42-.03*(i%3),math.sin(a)*.19),.022,['#58c8ff','#ffe650','#7edb4a'][i%3])
save('icecream')
cord(); prism([(-.29,-.46),(.29,-.46),(0,-1.02)],.07,'#ffc84a',edge='#e0a040'); tube([(-.30,-.45,0),(0,-.41,0),(.30,-.45,0)],.075,'#c87a3a',10)
for x,y in ((-.12,-.58),(.12,-.60),(0,-.77)):
    for z in (-1,1): lathe([(.001,.02),(.06,.02),(.07,.0)],'#d8382c',(x,y,z*.065),14,rx(z*math.pi/2))
save('pizza')
HEART=[(.021*16*math.sin(t)**3,-.70+.021*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))) for t in np.linspace(0,2*math.pi,34,endpoint=False)]
cord(); prism(HEART,.14,'#ff3f6e',edge='#e0244e'); save('heart')
cord(); MOON=[(math.cos(a)*.30,-.70+math.sin(a)*.30) for a in np.linspace(.75,2*math.pi-.75,26)]+[(.12+math.cos(a)*.205,-.70+math.sin(a)*.205) for a in np.linspace(2*math.pi-1.25,1.25,20)]
m_=len(MOON)//2; rows=[]
for t in np.linspace(.62,2*math.pi-.62,30): w=.5*(1-math.cos((t-.62)/(2*math.pi-1.24)*2*math.pi)); rows.append((V(math.cos(t)*.22,-.70+math.sin(t)*.24,0),.012+.105*w))
tube([r[0] for r in rows],[r[1] for r in rows],'#ffe98a',14); ball((.10,-.66,0),.05,'#ffffff'); save('moon')
cord()
def gem(at,h,r,M,col,col2): lathe([(.001,0),(r,h*.14),(r*1.05,h*.70),(.001,h)],lambda u,v:col if int(v*6)%2 else col2,at,6,M)
gem((0,-1.02,0),.62,.13,np.eye(3),'#b07cff','#d8b8ff'); gem((-.06,-.98,0),.42,.09,rz(.45),'#8a5cf0','#c0a0ff'); gem((.06,-.98,0),.46,.09,rz(-.42),'#9a6cff','#c8a8ff'); lathe([(.001,-.40),(.10,-.41),(.14,-.48),(.10,-.52)],'#ffd75a',k=14); save('crystal')
cord(-.44,'#ffffff')
for s in (-1,1): lathe([(.001,.03),(.10,.035),(.27,.05),(.30,.09),(.27,.15),(.12,.17),(.001,.17)],lambda u,v:'#ffe650' if u>.80 else '#e8304a',(0,-.72,0),26,rx(s*math.pi/2))
lathe([(.09,-.05),(.09,.05)],'#ffffff',(0,-.72,0),14,rx(math.pi/2)); save('yoyo')
