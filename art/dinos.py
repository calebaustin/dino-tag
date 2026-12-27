"""Realistic Dino Tag dinos, built from code. Same idea as the Bible Pixel Games room: model and light in Blender, bake it down.
blender -b --factory-startup -P art/dinos.py -- raptor|trike|ptera|rex [size]
Writes art/out/<name>.json/.bin (mesh, joints) + _col.png/_nrm.png. tools/make_models.gd turns those into game files.
Everything here is in game space: Y up, facing -Z, metres, feet at 0."""
import bpy, sys, os, math, json, random
import numpy as np
import openvdb as vdb
A=sys.argv[sys.argv.index('--')+1:]; NAME=A[0]; SIZE=int(A[1]) if len(A)>1 else 2048
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'out'); os.makedirs(OUT,exist_ok=True)
random.seed(3); np.random.seed(3)
V=lambda *a: np.array(a,float)
bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; COL=S.collection

# ------------------------------------------------ clay: rounded shapes that melt into each other
BONES={}      # name -> (parent, position)
PR=[]         # bone,a,b,ra,rb,k,xs
CUT=[]        # a,b,ra,rb,k,xs
HARD=[]       # verts,faces,bone,kind,extra   (teeth, claws, eyes)
def bone(n,parent,p): BONES[n]=(parent,V(*p))
def P(b,a,c,ra,rb,k=.08,xs=1.): PR.append((b,V(*a),V(*c),ra,rb,k,xs))
def P2(b,a,c,ra,rb,k=.08,xs=1.):
    for s,n in ((-1,'L'),(1,'R')): PR.append((b+n if b+n in BONES else b,V(a[0]*s,*a[1:]),V(c[0]*s,*c[1:]),ra,rb,k,xs))
def cut2(a,c,ra,rb,k=.03):
    for s in (-1,1): CUT.append((V(a[0]*s,*a[1:]),V(c[0]*s,*c[1:]),ra,rb,k,1.))
def dist(p,a,b,ra,rb,xs):
    c=(a+b)/2; q=p.copy(); q[...,0]=(q[...,0]-c[0])/xs+c[0]
    d=b-a; L=max(d@d,1e-9); t=np.clip(((q-a)@d)/L,0,1); return np.linalg.norm(q-a-t[...,None]*d,axis=-1)-(ra+(rb-ra)*t)
def smin(a,b,k): h=np.maximum(k-np.abs(a-b),0)/k; return np.minimum(a,b)-h*h*k*.25
def field(vox):
    lo=np.min([np.minimum(a-ra*1.4,b-rb*1.4) for _,a,b,ra,rb,k,x in PR],0)-.08; hi=np.max([np.maximum(a+ra*1.4,b+rb*1.4) for _,a,b,ra,rb,k,x in PR],0)+.08
    n=np.ceil((hi-lo)/vox).astype(int); F=np.full(n,.3,'f')
    def region(a,b,r):
        i=np.clip(((np.minimum(a,b)-r-lo)/vox).astype(int),0,n-1); j=np.clip(np.ceil((np.maximum(a,b)+r-lo)/vox).astype(int)+1,1,n)
        g=np.stack(np.meshgrid(*[lo[c]+vox*np.arange(i[c],j[c]) for c in range(3)],indexing='ij'),-1); return tuple(slice(i[c],j[c]) for c in range(3)),g
    for _,a,b,ra,rb,k,xs in PR:
        s,g=region(a,b,max(ra,rb)*max(xs,1)+k+.06); F[s]=smin(F[s],dist(g,a,b,ra,rb,xs),k)
    for a,b,ra,rb,k,xs in CUT:
        s,g=region(a,b,max(ra,rb)+k+.03); F[s]=-smin(-F[s],dist(g,a,b,ra,rb,xs),k)
    return F,lo,n
def skin(F,lo,vox):
    g=vdb.FloatGrid(.3); g.copyFromArray(F.astype('f')); p,q=g.convertToQuads(isovalue=0.); return p*vox+lo,q[:,::-1]
def cone(a,b,r,bn,kind,n=6,bend=None):
    a,b=V(*a),V(*b); d=b-a; u=np.cross(d,V(.3,.5,.81)); u/=np.linalg.norm(u); w=np.cross(d,u); w/=np.linalg.norm(w); bend=V(0,0,0) if bend is None else V(*bend); v=[];f=[]
    n={'horn':14,'beak':14,'claw':8,'tooth':6}.get(kind,n); R=[(0,1),(.18,.93),(.38,.8),(.58,.62),(.76,.42),(.9,.21),(.97,.09)] if kind in('horn','beak') else [(0,1),(.35,.82),(.7,.46),(.92,.15)]
    for t,s in R:
        c=a+d*t+bend*4*t*(1-t)
        for i in range(n): q=2*math.pi*i/n; v.append(c+(u*math.cos(q)+w*math.sin(q))*r*s)
    v.append(b)
    for j in range(len(R)-1):
        for i in range(n): k=(i+1)%n; f+=[(j*n+i,j*n+k,(j+1)*n+k),(j*n+i,(j+1)*n+k,(j+1)*n+i)]
    m=(len(R)-1)*n; f+=[(m+i,m+(i+1)%n,len(v)-1) for i in range(n)]
    HARD.append((np.array(v),f,bn,kind,np.linspace(0,1,len(v))))
def eye(c,ax,r,bn):
    c=V(*c); ax=V(*ax); ax/=np.linalg.norm(ax); u=np.cross(ax,V(0,1,0)); u/=np.linalg.norm(u); w=np.cross(u,ax); v=[c+ax*r]; e=[0.]; f=[]; N=18; K=9
    for j in range(1,K+1):
        t=j/K*1.9
        for i in range(N): q=2*math.pi*i/N; v.append(c+r*(ax*math.cos(t)+(u*math.cos(q)+w*math.sin(q))*math.sin(t))); e.append(t+ (0 if j>2 else .0))
    f+=[(0,1+i,1+(i+1)%N) for i in range(N)]
    for j in range(K-1):
        for i in range(N): k=(i+1)%N; a=1+j*N; f+=[(a+i,a+N+i,a+N+k),(a+i,a+N+k,a+k)]
    HARD.append((np.array(v),f,bn,'eye',np.array(e)))
def foot(sd,ank,s,fw,claw=.1):
    """three spread toes with claws, hanging off the ankle bone"""
    n='L' if sd<0 else 'R'; g=V(ank[0],.05*s,ank[2]-.12*s); P('foot'+n,ank,g,.052*s*fw,.055*s*fw,.05*s)
    for i in (-1,0,1):
        y=i*.48; d=V(math.sin(y),0,-math.cos(y)); L=.2*s if i==0 else .165*s; m=g+d*L*.55+V(0,.012*s,0); e=g+d*L; e[1]=.03*s
        P('foot'+n,g,m,.045*s*fw,.036*s*fw,.03*s); P('foot'+n,m,e,.034*s*fw,.03*s*fw,.015*s); cone(e+d*.012*s+V(0,.004*s,0),e+d*(claw*s+.02*s)+V(0,-.022*s,0),.021*s*fw,'foot'+n,'claw',6,(0,.012*s,0))
    P('foot'+n,g,g+V(0,-.01*s,.09*s),.035*s*fw,.022*s*fw,.03*s)
def hand(sd,wr,el,s,b,claw=.075,fingers=(-.45,0,.45)):
    d=V(*wr)-V(*el); d/=np.linalg.norm(d); side=np.cross(d,V(0,1,0)); side/=np.linalg.norm(side); up=np.cross(side,d); wr=V(*wr); pal=wr+d*.055*s; P(b,wr,pal,.03*s,.034*s,.02*s)
    for y in fingers:
        f=d*math.cos(y)+side*math.sin(y); a=pal+side*math.sin(y)*.03*s; m=a+f*.06*s+up*.012*s; e=m+f*.045*s-up*.012*s
        P(b,a,m,.0185*s,.015*s,.012*s); P(b,m,e,.015*s,.013*s,.008*s); cone(e+f*.004*s,e+f*claw*.8*s-up*claw*.45*s,.0125*s,b,'claw',6,up*.012*s)

def head(o,h,Q):
    """o: skull pivot, h: size, Q: how heavy the build is"""
    o=V(*o); H=lambda x,y,z:o+V(x,y,z)*h; jw=o+V(0,-.045,.03)*h; bone('head','neck',o); bone('jaw','head',jw); w=Q['w']; dp=Q['deep']; L=Q['snout']
    P('head',H(0,.04,.1),H(0,.075*dp,-.1),.115*h*dp,.12*h*dp,.06*h,w)
    P('head',H(0,.06*dp,-.1),H(0,.04*dp,-L*.62),.105*h*dp,.085*h*dp,.06*h,w*.92); P('head',H(0,.04*dp,-L*.6),H(0,.028*dp,-L),.082*h*dp,.058*h*dp,.05*h,w*.95)
    P2('head',H(.072*w,.03,.06)-0,H(.078*w,.0,-.09),.07*h*dp,.055*h*dp,.05*h)
    P2('head',H(.075*w,.146*dp,-.02),H(.08*w,.128*dp,-.2),.028*h,.02*h,.05*h)          # brow
    P2('head',H(.05*w,.12*dp,-.2),H(.03*w,.09*dp,-L*.9),.018*h,.012*h,.03*h)          # nasal ridge
    P2('head',H(.066*w,-.012,-.1),H(.036*w,-.018,-L*.97),.03*h,.026*h,.03*h)          # upper lip
    P2('head',H(.034*w,.075*dp,-L*.96),H(.03*w,.07*dp,-L),.02*h,.018*h,.02*h); cut2(H(.05*w,.078*dp,-L*1.0),H(.052*w,.076*dp,-L*.97),.0085*h,.007*h,.008*h)
    ec=H(.092*w,.112*dp,-.125); cut2(ec+V(.03*h,0,0),ec+V(.028*h,0,0),.036*h,.036*h,.02*h); P2('head',ec+V(0,-.04,.02)*h,ec+V(0,-.04,-.045)*h,.016*h,.013*h,.02*h)
    for s in (-1,1): eye((ec[0]*s+0.002*s,ec[1],ec[2]),(s,.12,-.42),.036*h,'head')
    th=Q['gape']; J=lambda x,y,z:jw+V(x*h,(y*math.cos(th)+z*math.sin(th))*h,(-y*math.sin(th)+z*math.cos(th))*h); LJ=L*.93
    P2('jaw',J(.075*w,-.005,.02),J(.062*w,-.02,-.2),.04*h*dp,.034*h*dp,.03*h); P2('jaw',J(.062*w,-.02,-.2),J(.028*w,-.012,-LJ),.034*h*dp,.024*h*dp,.03*h)
    P('jaw',J(0,-.05*dp,.0),J(0,-.04*dp,-LJ*.75),.036*h,.026*h,.05*h,1.6); P('jaw',J(0,-.028,-LJ*.7),J(0,-.02,-LJ),.026*h,.025*h,.03*h,1.4)
    P('mouth',J(0,-.022,-.04),J(0,-.006,-LJ*.55),.026*h,.02*h,.006*h,1.5); P('mouth',J(0,-.006,-LJ*.55),J(0,.004,-LJ*.8),.02*h,.009*h,.01*h,1.6)   # tongue
    P('throat',H(0,-.06,.1),H(0,-.05,.03),.06*h,.045*h,.05*h,1.3)
    n=Q['teeth']
    for s in (-1,1):
        for i in range(n):
            t=(i+.3)/n; z=-.13-(L*.97-.13)*t; x=(.066-.030*t)*w*s; l=(.05+.028*math.sin(t*9+1))*Q['fang']*(1-.25*t); a=H(x*1.02,-.028,z); cone(a,a+V(.0,-l,.012)*h,.0125*h*Q['fang'],'head','tooth',5)
            z=-.15-(LJ*.97-.15)*t; x=(.066-.036*t)*w*s; l=(.04+.02*math.sin(t*8))*Q['fang']; a=J(x*.92,.004,z); b=J(x*.92,.004+l,z+.006); cone(a,b,.0105*h*Q['fang'],'jaw','tooth',5)
    for s in (-1,1):
        a=H(.016*s,-.022,-L*1.02); cone(a,a+V(0,-.045*Q['fang'],0)*h,.011*h,'head','tooth',5)

def tail(pts,rad,xs=.85,b0='body'):
    pts=[V(*p) for p in pts]; k=len(pts)-1; names=['body','tail1','tail2','tail3']
    bone('tail1','body',pts[0]); bone('tail2','tail1',pts[max(1,k//3)]); bone('tail3','tail2',pts[max(2,2*k//3)])
    for i in range(k):
        n='tail1' if i<max(1,k//3) else 'tail2' if i<max(2,2*k//3) else 'tail3'; P(n,pts[i],pts[i+1],rad[i],rad[i+1],.05,xs)
def spines(pts,r,b,l,kind='horn'):
    for p in pts: p=V(*p); cone(p-V(0,l*.4,0),p+V(0,l*.8,l*.7),r,b,kind,5)

FP=None; WING=None; BADGE=None; HARN=None
def biped(k,Q):
    B=Q['bulk']; K=lambda x,y,z:V(x,y,z)*k
    bone('body',None,K(0,1.05,.05)); bone('neck','body',K(0,1.2,-.48))
    P('body',K(0,1.13,-.42),K(0,1.1,-.12),.2*k*B,.275*k*B,.1,.82); P('body',K(0,1.1,-.12),K(0,1.12,.2),.275*k*B,.23*k*B,.12,.8)
    P('body',K(0,1.02,-.4),K(0,.98,-.02),.15*k*B,.17*k*B,.12,.9)                      # chest and belly
    P('body',K(0,1.3+.03*B,-.42),K(0,1.32+.03*B,.02),.06*k*B,.055*k*B,.16*k,.6); P('body',K(0,1.32+.03*B,.02),K(0,1.22+.03*B,.4),.055*k*B,.03*k*B,.2*k,.6)      # spine
    P2('body',K(.13*B,1.12,.02),K(.12*B,1.1,.22),.13*k*B,.12*k*B,.12*k)              # hips
    P2('body',K(.13*B,1.12,-.4),K(.12*B,1.02,-.48),.1*k*B,.075*k*B,.1*k)             # shoulders
    h0=K(0,Q['hy'],Q['hz']); n1=K(0,1.17,-.4); n2=(n1+h0)/2+K(0,-.02,-.05)
    P('neck',n1,n2,.17*k*B*Q['neck'],.125*k*B*Q['neck'],.1*k,.85); P('neck',n2,h0+K(0,.01,.05),.125*k*B*Q['neck'],.105*k*B*Q['neck'],.08*k,.88)
    P2('neck',K(.06*B,1.24,-.42),h0+K(.055,.03,.08),.06*k*B*Q['neck'],.045*k*B*Q['neck'],.05*k)
    head(h0,k*Q['head'],Q)
    T=Q['tail']; N=9; pts=[K(0,1.13+.03*math.sin(t*3.)-.02*t+.1*t*t,.22+T*t) for t in np.linspace(0,1,N)]; tail(pts,[.2*k*B*(1-t)**1.05*(1-.12*t)+.012*k for t in np.linspace(0,1,N)])
    for s,n in ((-1,'L'),(1,'R')):
        w=Q['stance']; hp=K(w*s,1.02,.06); kn=K((w+.015)*s,.60,-.13); an=K(w*s,.27,.14); bone('hip'+n,'body',hp); bone('knee'+n,'hip'+n,kn); bone('foot'+n,'knee'+n,an); g=Q['leg']
        P('hip'+n,hp+K(0,.03,.02),kn+K(0,.1,.03),.165*k*g,.105*k*g,.13*k,.68); P('hip'+n,hp+K(0,-.12,.09),kn+K(0,.05,.05),.1*k*g,.07*k*g,.12*k,.8); P('hip'+n,kn+K(0,.1,.02),kn,.09*k*g,.07*k*g,.1*k,.9)
        P('knee'+n,kn,kn+(an-kn)*.45+K(0,0,.02),.074*k*g,.066*k*g,.09*k); P('knee'+n,kn+(an-kn)*.4,an,.062*k*g,.043*k*g,.08*k); P('foot'+n,an+K(0,.015,.015),an,.044*k*g,.045*k*g,.06*k)
        foot(s,an,k,g*Q['toe'],Q['claw'])
        a=Q['arm']; sh=K(.155*B*s,1.03,-.47); el=sh+K(.05*s,-.17,.06)*a; wr=el+K(-.03*s,-.03,-.22)*a; bone('arm'+n,'body',sh); bone('fore'+n,'arm'+n,el); bone('hand'+n,'fore'+n,wr)
        P('arm'+n,sh,el,.066*k*Q['armr'],.045*k*Q['armr'],.05*k); P('fore'+n,el,wr,.045*k*Q['armr'],.028*k*Q['armr'],.02*k); hand(s,wr,el,k*Q['hand'],'hand'+n,fingers=Q['fing'])
    if Q['ridge']: spines([K(0,1.355+.035*B-.004*(i-2)**2,-.42+i*.1) for i in range(7)],.024*k,'body',.075*k)
    global HARN,BADGE; HARN=(-.27*k,.3,.085*k); BADGE=1.12*k

C={}
if NAME=='raptor':
    biped(1.02,dict(bulk=.86,hy=1.6,hz=-.83,neck=1.0,head=1.06,tail=1.55,stance=.155,leg=1.06,toe=1.0,claw=.1,arm=1.2,armr=.78,hand=1.05,fing=(-.4,0,.4),ridge=True,w=.92,deep=.9,snout=.52,gape=.42,teeth=9,fang=.72)); C=dict(main='#44702f',dark='#17372d',belly='#bfae82',accent='#74893c'); TRI=15000; VOX=.0095
if NAME=='rex':
    biped(1.72,dict(bulk=1.06,hy=1.5,hz=-.8,neck=1.28,head=1.42,tail=1.5,stance=.2,leg=1.12,toe=1.15,claw=.085,arm=.62,armr=.6,hand=.62,fing=(-.25,.25),ridge=False,w=1.12,deep=1.1,snout=.55,gape=.46,teeth=9,fang=1.05)); C=dict(main='#5d3d86',dark='#22153f',belly='#b89cae',accent='#8a55a8'); TRI=17000; VOX=.0145
if NAME=='trike':
    bone('body',None,(0,1.,.1)); bone('neck','body',(0,1.1,-.62))
    P('body',(0,1.02,-.5),(0,1.1,0),.36,.5,.15,.88); P('body',(0,1.1,0),(0,1.08,.5),.5,.46,.15,.88); P('body',(0,1.08,.5),(0,1.02,.85),.44,.26,.15,.85); P('body',(0,.86,-.3),(0,.84,.45),.33,.33,.15,1.05); P('body',(0,1.5,-.35),(0,1.5,.55),.09,.08,.15,.7)
    P2('body',(.27,1.0,-.45),(.3,.85,-.45),.24,.2,.12); P2('body',(.28,1.05,.5),(.31,.9,.55),.27,.22,.12)
    P('neck',(0,1.08,-.5),(0,1.13,-.82),.32,.27,.12,.9)
    o=V(0,1.12,-.86); bone('head','neck',o); H=lambda x,y,z:o+V(x,y,z)
    P('head',H(0,.06,.02),H(0,.07,-.25),.23,.205,.1,.92); P('head',H(0,.05,-.25),H(0,-.02,-.52),.2,.125,.08,.8); P('head',H(0,-.0,-.5),H(0,-.07,-.7),.115,.06,.05,.62)
    P2('head',H(.13,-.02,-.05),H(.12,-.06,-.28),.1,.07,.07); P2('head',H(.135,.2,-.16),H(.14,.17,-.3),.055,.04,.05); P('head',H(0,.13,-.42),H(0,.15,-.5),.06,.05,.05)
    # frill: a fan of overlapping plates
    for i in range(73):
        q=math.radians(-30+240*i/72); r=.68+.022*math.cos(12*q+.6); e=V(math.cos(q),math.sin(q),0); a=H(*(e*.14+V(0,.1,.02))); b=H(*(e*r+V(0,.12,.36))); P('head',a,b,.07,.036,.06)
        if i%6==0: d=(b-a)/np.linalg.norm(b-a); cone(b+d*.005,b+d*.13,.05,'head','horn',7)
    for s in (-1,1):
        cone(H(.13*s,.2,-.2),H(.25*s,.62,-.86),.068,'head','horn',10,(0,-.09,.04)); eye(H(.178*s,.085,-.28),(s,.05,-.35),.042,'head')
    cut2(H(.215,.085,-.285),H(.21,.085,-.28),.043,.043,.02); P2('head',H(.175,.045,-.24),H(.165,.045,-.33),.018,.016,.02)
    cone(H(0,.13,-.45),H(0,.38,-.66),.058,'head','horn',9,(0,-.02,.03)); cone(H(0,-.02,-.62),H(0,-.24,-.82),.078,'head','beak',8,(0,.035,-.03))
    j=H(0,-.12,-.08); bone('jaw','head',j); P2('jaw',j+V(.12,0,0),j+V(.06,-.12,-.34),.06,.042,.04); P('jaw',j+V(0,-.04,-.05),j+V(0,-.15,-.42),.06,.04,.05,1.5); P('mouth',j+V(0,-.02,-.08),j+V(0,-.1,-.36),.035,.02,.006,1.7); cone(j+V(0,-.15,-.4),j+V(0,-.13,-.54),.045,'jaw','beak',7)
    P('throat',H(0,-.12,.08),H(0,-.1,-.02),.13,.09,.07,1.1)
    tail([(0,1.06-.10*t-.12*t*t,.75+1.25*t) for t in np.linspace(0,1,7)],[.27*(1-t)**1.05+.02 for t in np.linspace(0,1,7)],.9)
    for s,n in ((-1,'L'),(1,'R')):
        for nm,z,y,bw in (('f',-.47,.84,.02),('b',.56,.9,-.03)):
            hp=V(.33*s,y,z); kn=V(.35*s,.45,z+bw*2); an=V(.345*s,.14,z); T=nm+'hip'+n; U=nm+'knee'+n; bone(T,'body',hp); bone(U,T,kn)
            P(T,hp,kn,.2 if nm=='b' else .165,.125,.1,.8); P(U,kn,an,.125,.115,.06); P(U,an,V(an[0],.07,z-.02),.125,.135,.05)
            for i in (-1,0,1): d=V(math.sin(i*.6),0,-math.cos(i*.6)); q=V(an[0],.055,z-.02)+d*.12; P(U,q-d*.05,q,.06,.052,.03); cone(q+d*.02+V(0,.0,0),q+d*.085+V(0,-.03,0),.046,U,'claw',7)
    spines([(.10*(-1)**i,1.57-.02*abs(i-3),-.35+i*.15) for i in range(7)],.045,'body',.08)
    HARN=(-.2,.3,.1); BADGE=1.08; C=dict(main='#8a5526',dark='#4a2a14',belly='#c79f66',accent='#b5772f'); TRI=17000; VOX=.0135
if NAME=='ptera':
    bone('body',None,(0,.98,0)); bone('neck','body',(0,1.1,-.34)); P('body',(0,1.03,-.27),(0,.97,.02),.15,.165,.08,.95); P('body',(0,.97,.02),(0,.9,.36),.16,.08,.1,.9); P('body',(0,.95,-.22),(0,.92,-.02),.12,.11,.08,1.)
    P2('body',(.1,1.08,-.27),(.12,1.05,-.2),.09,.07,.07); P('neck',(0,1.08,-.32),(0,1.24,-.5),.095,.07,.07); P('neck',(0,1.24,-.5),(0,1.4,-.57),.07,.066,.05)
    o=V(0,1.43,-.6); H=lambda x,y,z:o+V(x,y,z); bone('head','neck',o); P('head',H(0,.02,.05),H(0,.03,-.1),.075,.082,.05,.85); P('head',H(0,.03,-.1),H(0,.0,-.36),.066,.034,.05,.7); P('head',H(0,.0,-.36),H(0,-.03,-.82),.034,.014,.04,.7); P('head',H(0,.09,.0),H(0,.31,.5),.05,.016,.05,.42); P2('head',H(.045,.085,-.05),H(.04,.07,-.16),.017,.012,.02)
    for s in (-1,1): eye(H(.058*s,.052,-.105),(s,.1,-.3),.027,'head')
    cut2(H(.083,.052,-.11),H(.08,.052,-.105),.026,.026,.012); j=H(0,-.03,-.03); bone('jaw','head',j); P('jaw',j+V(0,-.01,.02),j+V(0,-.1,-.3),.045,.026,.02,.95); P('jaw',j+V(0,-.1,-.3),j+V(0,-.2,-.7),.026,.013,.03,.8); P('throat',H(0,-.05,.05),H(0,-.05,.0),.05,.04,.04)
    tail([(0,.9-.02*t,.32+.36*t) for t in np.linspace(0,1,5)],[.065*(1-t)+.01 for t in np.linspace(0,1,5)])
    for s,n in ((-1,'L'),(1,'R')):
        hp=V(.085*s,.84,.16); kn=V(.12*s,.5,-.02); an=V(.12*s,.2,.12); bone('hip'+n,'body',hp); bone('knee'+n,'hip'+n,kn); bone('foot'+n,'knee'+n,an); P('hip'+n,hp,kn,.07,.038,.06); P('knee'+n,kn,an,.036,.022,.02); foot(s,an,.72,.62,.09)
        sh=V(.14*s,1.07,-.25); el=V(.62*s,1.1,-.42); fi=V(1.18*s,1.1,-.45); ti=V(2.2*s,1.07,.08); bone('wing'+n,'body',sh); bone('wtip'+n,'wing'+n,fi); WG=[sh,el,fi,ti]
        P('wing'+n,sh,el,.062,.038,.05); P('wing'+n,el,fi,.038,.03,.02); P('wtip'+n,fi,(fi+ti)/2+V(0,.02,-.05),.026,.017,.02); P('wtip'+n,(fi+ti)/2+V(0,.02,-.05),ti,.017,.006,.01)
        for i in (-1,0,1): cone(fi+V(.02*i,.0,-.02),fi+V(.04*i+.0*s,-.03,-.11),.012,'wing'+n,'claw',5)
        # membrane: thin sheet from the arm back to the hip, with a scalloped edge
        U=14; W=7; v=[];e=[]; lead=[sh,el,fi,(fi+ti)/2+V(0,.02,-.05),ti]; lt=[0,.24,.5,.76,1.]
        for i in range(U+1):
            u=i/U; a=np.array([np.interp(u,lt,[p[c] for p in lead]) for c in range(3)]); back=np.array([np.interp(u,[0,.3,.65,1],[c0[c] for c0 in (V(.07*s,.93,.36),V(.75*s,.98,.42),V(1.5*s,1.03,.3),ti+V(0,0,.012))]) for c in range(3)]); back[2]-=.05*abs(math.sin(u*math.pi*3))
            for q in range(W+1): t=q/W; p=a+(back-a)*t; p[1]-=.05*math.sin(t*math.pi)*(1-u); v.append(p); e.append(t)
        f=[]
        for i in range(U):
            for q in range(W): a=i*(W+1)+q; f+=[(a,a+1,a+W+2),(a,a+W+2,a+W+1)]
        HARD.append((np.array(v),f,'wing'+n,'web',np.array(e)))
    HARN=(-.15,.0,.05); BADGE=1.0; C=dict(main='#a8622e',dark='#5a2516',belly='#d6b98a',accent='#d08a3c'); TRI=9000; VOX=.0075

def fp_claw(kind):
    """the forearm you see in the headset. Right hand; wrist at 0, pointing -Z"""
    PR.clear(); CUT.clear(); HARD.clear(); BONES.clear(); bone('handR',None,(0,0,0))
    if kind=='trike':
        P('handR',(0,0,.34),(0,0,.0),.095,.082,.04); P('handR',(0,0,0),(0,-.005,-.07),.088,.09,.04)
        for i in (-1,0,1): d=V(math.sin(i*.6),0,-math.cos(i*.6)); q=V(0,-.02,-.06)+d*.075; P('handR',q-d*.04,q,.042,.036,.02); cone(q+d*.012,q+d*.065+V(0,-.02,0),.031,'handR','claw',8)
    else:
        w=1.25 if kind=='rex' else 1.; P('handR',(0,-.01,.34),(0,0,.12),.062*w,.05*w,.04); P('handR',(0,0,.14),(0,0,.0),.047*w,.031*w,.03); P('handR',(.012,.012,.3),(.0,.012,.1),.04*w,.03*w,.04); hand(1,(0,0,0),(0,0,.3),1.25*w,'handR',.085,(-.28,.28) if kind=='rex' else (-.42,0,.42))

# ------------------------------------------------ clay -> game mesh
def big_(): return {'raptor':1.,'rex':1.75,'trike':1.6,'ptera':.85}[NAME]
def soft(F):
    for a in range(3): F=(np.roll(F,1,a)+2*F+np.roll(F,-1,a))*.25
    return F
def slope(F,lo,vox,X):   # the true direction the clay faces, so shading stays smooth however few triangles there are
    G=np.gradient(soft(soft(soft(F)))); q=(X-lo)/vox; i=np.clip(np.floor(q).astype(int),0,np.array(F.shape)-2); t=q-i; o=np.zeros_like(X)
    for c in range(3):
        for k in range(8):
            d=np.array([k&1,k>>1&1,k>>2&1]); j=i+d; o[:,c]+=np.prod(np.where(d,t,1-t),1)*G[c][j[:,0],j[:,1],j[:,2]]
    return o/np.maximum(np.linalg.norm(o,axis=1,keepdims=True),1e-9)
def build(vox,tris,harness=True):
    F,lo,n=field(vox); F=soft(F); parts=[]; p,q=skin(F,lo,vox); parts.append([p,[tuple(x) for x in q],'skin'])
    if harness and HARN:
        z0,sl,hw=HARN; ax=[lo[c]+vox*np.arange(n[c]) for c in range(3)]; Y=ax[1][None,:,None]; Z=ax[2][None,None,:]; X=ax[0][:,None,None]; F2=np.full(n,.3,'f')
        for b,a,c,ra,rb,k,xs in PR:          # wrap the trunk only, not the arms or legs
            if b in('body','neck'): g=np.stack(np.meshgrid(*ax,indexing='ij'),-1).astype('f'); F2=smin(F2,dist(g,a,c,ra,rb,xs),k)
        band=np.abs(Z-z0+(Y-BADGE)*sl)-hw; H=np.maximum(F2-.022*max(1,BADGE/1.2),band); H=np.maximum(H,-(F2+.02)); p2,q2=skin(H.astype('f'),lo,vox); parts.append([p2,[tuple(x) for x in q2],'strap'])
        i=int(round((z0-lo[2])/vox)); j=int(round((BADGE-lo[1])/vox)); r=F2[:,j,i]; global BX; BX=float(ax[0][np.where(r<0)[0].max()])+.02
    obs=[]
    for v,f,kd in parts:
        me=bpy.data.meshes.new(kd); me.from_pydata([(a[0],-a[2],a[1]) for a in v],[],f); me.update(); o=bpy.data.objects.new(kd,me); COL.objects.link(o); bpy.context.view_layer.objects.active=o; o.select_set(True)
        m=o.modifiers.new('s','SMOOTH'); m.factor=.5; m.iterations=6; t=sum(len(x)-2 for x in f); m=o.modifiers.new('d','DECIMATE'); m.ratio=min(1,(tris if kd=='skin' else tris*.07)/t); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
        for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
        obs.append((o,kd))
    vs=[];fs=[];kind=[];ex=[];fixed=[]; KI={'skin':0,'strap':1,'tooth':2,'claw':3,'horn':4,'eye':5,'beak':6,'web':7}
    for o,kd in obs:
        b=len(vs); vs+=[V(v.co.x,v.co.z,-v.co.y) for v in o.data.vertices]; fs+=[tuple(b+i for i in f.vertices) for f in o.data.polygons]; kind+=[KI[kd]]*len(o.data.vertices); ex+=[0.]*len(o.data.vertices); fixed+=[None if kd=='skin' else 'body']*len(o.data.vertices); bpy.data.objects.remove(o)
    for v,f,bn,kd,e in HARD:
        b=len(vs); vs+=list(v); fs+=[tuple(b+i for i in x) for x in f]; kind+=[KI[kd]]*len(v); ex+=list(e); fixed+=[bn if kd!='web' else 'web'+bn[-1]]*len(v)
    X=np.array(vs); kind=np.array(kind); global SL; SL=slope(F,lo,vox,X); names=list(BONES); W=np.zeros((len(X),len(names)))
    al={'mouth':'jaw' if 'jaw' in BONES else names[0],'throat':'head' if 'head' in BONES else names[0]}; D=np.full((len(X),len(names)),9.); dm=np.full(len(X),9.); dt=np.full(len(X),9.)
    for b,a,c,ra,rb,k,xs in PR:
        d=dist(X,a,c,ra,rb,xs); i=names.index(al.get(b,b)); D[:,i]=np.minimum(D[:,i],d)
        if b=='mouth': dm=np.minimum(dm,d)
    sg=.034*(big_()/1.)**.6; W=np.exp(-(D-D.min(1,keepdims=True))/sg)
    for i,b in enumerate(fixed):
        if b is None: continue
        W[i]=0
        if b.startswith('web'):
            s=b[-1]; x=abs(X[i,0]); t=np.clip((x-.95)/.45,0,1); r=np.clip((x-.1)/.22,0,1)
            W[i,names.index('body')]=1-r; W[i,names.index('wing'+s)]=r*(1-t); W[i,names.index('wtip'+s)]=r*t
        else: W[i,names.index(b)]=1
    ix=np.argsort(-W,1)[:,:4]; ww=np.take_along_axis(W,ix,1)
    if ix.shape[1]<4: ix=np.pad(ix,((0,0),(0,4-ix.shape[1]))); ww=np.pad(ww,((0,0),(0,4-ww.shape[1])))
    ww/=ww.sum(1,keepdims=True); return X,fs,kind,np.array(ex),ix,ww,names,dm

def lin(h): v=[int(h.lstrip('#')[i:i+2],16)/255 for i in (0,2,4)]; return tuple(c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4 for c in v)+(1,)
class N:   # tiny helper for wiring materials
    def __init__(s,m): m.use_nodes=True; s.t=m.node_tree; s.n=s.t.nodes; s.l=s.t.links
    def add(s,k,**kw):
        x=s.n.new('ShaderNode'+k)
        for a,b in kw.items(): setattr(x,a,b)
        return x
    def put(s,sock,v):
        if hasattr(v,'node') : s.l.new(v,sock)
        else: sock.default_value=v
    def math(s,op,a,b=0.,c=0.): x=s.add('Math',operation=op); s.put(x.inputs[0],a); s.put(x.inputs[1],b); s.put(x.inputs[2],c); return x.outputs[0]
    def step(s,x,a,b): r=s.add('MapRange',interpolation_type='SMOOTHSTEP'); s.put(r.inputs['Value'],x); r.inputs['From Min'].default_value=a; r.inputs['From Max'].default_value=b; return r.outputs['Result']
    def mix(s,f,a,b,mode='MIX'): x=s.add('Mix',data_type='RGBA',blend_type=mode); s.put(x.inputs[0],f); s.put(x.inputs[6],a); s.put(x.inputs[7],b); return x.outputs[2]
    def noise(s,v,sc,det=4,dis=0.): x=s.add('TexNoise'); s.put(x.inputs['Vector'],v); x.inputs['Scale'].default_value=sc; x.inputs['Detail'].default_value=det; x.inputs['Distortion'].default_value=dis; return x.outputs[0]
    def vor(s,v,sc,feat='F1'): x=s.add('TexVoronoi',feature=feat); s.put(x.inputs['Vector'],v); x.inputs['Scale'].default_value=sc; return x.outputs['Distance']
    def attr(s,n): x=s.add('Attribute',attribute_name=n); return x.outputs['Fac']
def paint(big):
    m=bpy.data.materials.new('hide'); g=N(m); p=g.add('TexCoord').outputs['Object']; belly=g.attr('belly'); mouth=g.attr('mouth'); limb=g.attr('limb'); face=g.attr('face'); K=g.attr('kind'); ex=g.attr('ex'); s=1/big
    is_=lambda i:g.math('COMPARE',K,float(i),.3)
    n1=g.noise(p,3.2*s,5,.4); n2=g.noise(p,17*s,5); sep=g.add('SeparateXYZ'); g.l.new(p,sep.inputs[0]); wave=g.math('SINE',g.math('ADD',g.math('MULTIPLY',sep.outputs[1],15*s),g.math('MULTIPLY',n1,9.)))
    stripe=g.math('MULTIPLY',g.step(wave,.1,.75),g.math('SUBTRACT',1.,g.step(belly,.0,.4))); stripe=g.math('MULTIPLY',stripe,g.math('SUBTRACT',.92,g.math('MULTIPLY',face,.55)))
    c=g.mix(g.step(n1,.35,.7),lin(C['main']),lin(C['accent'])); c=g.mix(stripe,c,lin(C['dark'])); c=g.mix(g.step(belly,.1,.75),c,lin(C['belly'])); c=g.mix(g.math('MULTIPLY',limb,.45),c,lin(C['dark']))
    c=g.mix(g.step(n2,.42,.72),c,g.mix(1.,c,(.8,.78,.74,1),'MULTIPLY'))
    big1=g.vor(p,46*s,'DISTANCE_TO_EDGE'); small=g.vor(p,120*s,'DISTANCE_TO_EDGE'); e1=g.step(big1,.0,.3); e2=g.step(small,.0,.34); cr=g.math('MULTIPLY',g.math('ADD',g.math('MULTIPLY',e1,.13),.87),g.math('ADD',g.math('MULTIPLY',e2,.12),.88))
    cc=g.add('CombineColor'); [g.l.new(cr,cc.inputs[i]) for i in range(3)]; c=g.mix(1.,c,cc.outputs[0],'MULTIPLY'); spk=g.step(g.vor(p,11*s),.17,.05); c=g.mix(g.math('MULTIPLY',spk,g.math('MULTIPLY',.45,g.math('SUBTRACT',1.,belly))),c,lin(C['belly']))
    c=g.mix(mouth,c,g.mix(n2,lin('#7a1f22'),lin('#c25a55')))
    c=g.mix(is_(1),c,g.mix(g.step(n2,.3,.7),lin('#15181b'),lin('#2b3036')))
    c=g.mix(is_(2),c,g.mix(ex,lin('#c9b27a'),lin('#f3ead2'))); c=g.mix(is_(3),c,g.mix(ex,lin('#1a1512'),lin('#4a3c30'))); c=g.mix(is_(4),c,g.mix(ex,g.mix(n2,lin('#7c6646'),lin('#a08a62')),lin('#e9dcbc'))); c=g.mix(is_(6),c,g.mix(n2,lin('#2c2118'),lin('#57432f')))
    ir=g.mix(g.step(ex,.62,.72),g.mix(g.step(ex,.2,.6),lin('#f0a91c'),lin('#b8560c')),lin('#15100c')); ir=g.mix(g.step(ex,.27,.23),ir,lin('#050505')); c=g.mix(is_(5),c,ir)
    vein=g.step(g.vor(p,5.,'DISTANCE_TO_EDGE'),.05,.0); wb=g.mix(g.step(ex,.0,1.),lin('#8d3f22'),lin('#c9763c')); wb=g.mix(g.math('MULTIPLY',vein,.5),wb,lin('#5a2516')); wb=g.mix(g.step(n2,.45,.7),wb,g.mix(1.,wb,(.75,.72,.7,1),'MULTIPLY')); c=g.mix(is_(7),c,wb)
    ao=g.add('AmbientOcclusion',samples=16); ao.inputs['Distance'].default_value=.28*big; k2=g.math('ADD',.32,g.math('MULTIPLY',.68,g.math('POWER',ao.outputs['AO'],1.25))); k2=g.mix(is_(5),k2,(1,1,1,1)) 
    c=g.mix(1.,c,k2,'MULTIPLY')
    flat=g.math('ADD',g.math('ADD',is_(5),g.math('ADD',is_(4),is_(6))),g.math('ADD',is_(2),is_(1))); hgt=g.math('ADD',g.math('MULTIPLY',e1,.0024*big),g.math('ADD',g.math('MULTIPLY',e2,.001*big),g.math('MULTIPLY',g.noise(p,34*s,3),.0012*big))); fold=g.noise(p,9*s,2,1.2); hgt=g.math('ADD',hgt,g.math('MULTIPLY',fold,.007*big)); hgt=g.math('MULTIPLY',hgt,g.math('SUBTRACT',1.,g.math('MINIMUM',flat,1.)))
    bp=g.add('Bump'); bp.inputs['Strength'].default_value=.8; bp.inputs['Distance'].default_value=1.; g.l.new(hgt,bp.inputs['Height'])
    b=g.n['Principled BSDF']; g.l.new(bp.outputs[0],b.inputs['Normal']); g.l.new(c,b.inputs['Base Color']); b.inputs['Roughness'].default_value=.6
    em=g.add('Emission'); g.l.new(c,em.inputs[0]); return m,g,em,b
def smooth(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def make(tag,vox,tris,size,harness=True,big=1.):
    X,fs,kind,ex,ix,ww,names,dm=build(vox,tris,harness); me=bpy.data.meshes.new(tag); me.from_pydata([(a[0],-a[2],a[1]) for a in X],[],fs); me.validate(); me.update(); o=bpy.data.objects.new(tag,me); COL.objects.link(o); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT'); bpy.ops.object.shade_smooth()
    nr=np.zeros(len(X)*3,'f'); me.vertices.foreach_get('normal',nr); nr=nr.reshape(-1,3).copy(); sb=np.stack([SL[:,0],-SL[:,2],SL[:,1]],1); ok=(kind==0)&((nr*sb).sum(1)>.5); nr[ok]=sb[ok]; me.normals_split_custom_set_from_vertices([tuple(map(float,a)) for a in nr]); ny=nr[:,2]; nam=np.array(names); top=nam[ix[:,0]]
    limb=np.array([t.startswith(('knee','foot','fore','hand','fknee','bknee')) for t in top],'f'); core=np.array([t.startswith(('body','neck','tail','jaw','head')) for t in top]); belly=np.where(core,smooth(-ny,.15,.75),smooth(-ny,.6,1.)*.5); face=np.array([t in('head','jaw') for t in top],'f')
    mouth=np.zeros(len(X)); 
    if 'jaw' in names:
        jp=BONES['jaw'][1]; hh=BONES['head'][1]; sc=big*(1.4 if NAME=='rex' else 1.); mouth=smooth(-dm,-.004*sc,.002*sc)
        inn=np.abs(X[:,0])<.075*sc*(1.5 if NAME=='trike' else 1); fr=X[:,2]<hh[2]-.01
        mouth=np.maximum(mouth,((top=='head')&(ny<-.55)&fr&inn&(X[:,1]<hh[1]+.02*sc)).astype(float)); mouth=np.maximum(mouth,((top=='jaw')&(ny>.35)&inn).astype(float))
    if NAME=='ptera': belly=belly*.8
    for n,a in dict(belly=belly,mouth=mouth,limb=limb,face=face,kind=kind.astype('f'),ex=ex).items(): me.attributes.new(n,'FLOAT','POINT').data.foreach_set('value',np.asarray(a,'f'))
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.0015); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True,margin_method='FRACTION',margin=2.5/size); bpy.ops.object.mode_set(mode='OBJECT')
    m,g,em,b=paint(big); me.materials.append(m); S.render.engine='CYCLES'; pr=bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type='METAL'; pr.get_devices(); [setattr(d,'use',True) for d in pr.devices]; S.cycles.device='GPU'; S.cycles.samples=12; mo=g.n['Material Output']
    if S.world is None: S.world=bpy.data.worlds.new('w')
    def shot(kind_,suffix,cs):
        im=bpy.data.images.new(tag+suffix,size,size); im.colorspace_settings.name=cs; t=g.add('TexImage'); t.image=im; g.n.active=t; g.l.new((em if kind_=='EMIT' else b).outputs[0],mo.inputs[0]); bpy.ops.object.bake(type=kind_,margin=6); im.filepath_raw=os.path.join(OUT,tag+suffix+'.png'); im.file_format='PNG'; im.save(); return im
    shot('EMIT','_col','sRGB'); shot('NORMAL','_nrm','Non-Color')
    # write corners (merged where they match)
    me.calc_loop_triangles(); L=len(me.loops); vi=np.zeros(L,'i'); me.loops.foreach_get('vertex_index',vi); uv=np.zeros(L*2,'f'); me.uv_layers.active.data.foreach_get('uv',uv); uv=uv.reshape(-1,2); tri=np.zeros(len(me.loop_triangles)*3,'i'); me.loop_triangles.foreach_get('loops',tri)
    key=np.concatenate([vi[:,None],np.round(uv*16384).astype('i')],1); _,fi,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1); vv=vi[fi]; idx=inv[tri].reshape(-1,3)[:,::-1]
    G=lambda a:np.stack([a[:,0],a[:,2],-a[:,1]],1); co=X[vv].astype('<f4'); no=G(nr[vv]).astype('<f4'); u=uv[fi].astype('<f4'); u[:,1]=1-u[:,1]
    with open(os.path.join(OUT,tag+'.bin'),'wb') as f: [f.write(a.tobytes()) for a in (co,no,u,ix[vv].astype('<i4'),ww[vv].astype('<f4'),idx.astype('<i4'))]
    json.dump(dict(verts=len(co),tris=len(idx),bones=[[n,names.index(BONES[n][0]) if BONES[n][0] else -1,list(BONES[n][1])] for n in names],badge=[BX,BADGE,HARN[0]] if harness and HARN else None),open(os.path.join(OUT,tag+'.json'),'w')); print('MADE',tag,len(co),'verts',len(idx),'tris')
    g.l.new(b.outputs[0],mo.inputs[0]); return o
def studio(o,path,eye_,at,lens=45):
    from mathutils import Vector
    w=S.world; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.55,.7,.8,1); w.node_tree.nodes['Background'].inputs[1].default_value=.7
    if 'sun' not in bpy.data.objects:
        l=bpy.data.lights.new('sun','SUN'); l.energy=4; l.angle=.05; q=bpy.data.objects.new('sun',l); q.rotation_euler=(.75,.2,.5); COL.objects.link(q); bpy.ops.mesh.primitive_plane_add(size=40)
    c=bpy.data.cameras.new('c'); c.lens=lens; q=bpy.data.objects.new('c',c); COL.objects.link(q); q.location=eye_; q.rotation_euler=(Vector(at)-Vector(eye_)).to_track_quat('-Z','Y').to_euler(); S.camera=q; S.render.resolution_x=960; S.render.resolution_y=640; S.cycles.samples=32; S.cycles.use_denoising=True; S.render.filepath=path; bpy.ops.render.render(write_still=True)
big={'raptor':1.,'rex':1.75,'trike':1.6,'ptera':.85}[NAME]
o=make(NAME,VOX,TRI,SIZE,True,big); h=max(v.co.z for v in o.data.vertices); studio(o,os.path.join(OUT,NAME+'_view.png'),(h*1.75,h*1.7+.2,h*.85),(0,.0 if NAME!='rex' else .1,h*.5))
if NAME in('raptor','rex','trike'):
    o.hide_render=True; fp_claw(NAME); o2=make(NAME+'_fp',.0055 if NAME!='trike' else .008,2600,1024,False,.42 if NAME!='trike' else .6); o2.location.z=.3; studio(o2,os.path.join(OUT,NAME+'_fp_view.png'),(.55,-.1,.75),(0,-.02,.3))
