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
    pts=[V(*p) for p in pts]; m=len(pts); R=[]; up=V(0,1,0)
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
