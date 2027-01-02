"""Draws the dino skin patterns as seamless tiles (white = darker on the dino).
blender -b --factory-startup -P art/skins.py"""
import bpy, sys, os, math, numpy as np
OUT=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'assets'); N=1024; R=np.random.default_rng(11)
yy,xx=np.mgrid[0:N,0:N]/N
def poly(P):
    P=np.array(P,float)
    def f(u,v):
        d=np.full(u.shape,9.); ins=np.zeros(u.shape,bool)
        for i in range(len(P)):
            a,b=P[i],P[i-1]; e=b-a; w0,w1=u-a[0],v-a[1]; t=np.clip((w0*e[0]+w1*e[1])/(e@e),0,1); d=np.minimum(d,np.hypot(w0-e[0]*t,w1-e[1]*t))
            if a[1]!=b[1]: ins^=((a[1]>v)!=(b[1]>v))&(u<(b[0]-a[0])*(v-a[1])/(b[1]-a[1])+a[0])
        return np.where(ins,-d,d)
    return f
def ell(u,v,x,y,a,b,r=0):
    c,s=math.cos(r),math.sin(r); p,q=(u-x)*c+(v-y)*s,-(u-x)*s+(v-y)*c; k=np.hypot(p/a,q/b); return (k-1)*min(a,b)
star=poly([(math.sin(i*math.pi/5)*(1 if i%2==0 else .46),math.cos(i*math.pi/5)*(1 if i%2==0 else .46)) for i in range(10)])
bolt=poly([(.18,1.),(-.52,-.12),(-.06,-.12),(-.24,-1.),(.54,.24),(.08,.24),(.48,1.)])
def poop(u,v):
    d=np.minimum.reduce([ell(u,v,0,-.56,.98,.36),ell(u,v,0,-.08,.74,.34),ell(u,v,-.02,.36,.47,.28),ell(u,v,.06,.68,.2,.2),ell(u,v,.16,.86,.09,.15,-.7)])
    for s in(-1,1): d=np.maximum(d,-ell(u,v,.28*s,.06,.17,.21)); d=np.minimum(d,ell(u,v,.26*s,.03,.085,.11))
    return np.maximum(d,-np.maximum(ell(u,v,0,-.36,.42,.26),v+.34))
def seg(u,v,a,b,r0,r1):
    ex,ey=b[0]-a[0],b[1]-a[1]; t=np.clip(((u-a[0])*ex+(v-a[1])*ey)/(ex*ex+ey*ey),0,1); return np.hypot(u-a[0]-ex*t,v-a[1]-ey*t)-(r0+(r1-r0)*t)
def track(u,v): return np.minimum.reduce([ell(u,v,0,-.48,.3,.36)]+[seg(u,v,(x*.32,-.3),(x,y),.2,.05) for x,y in((0,1.),(-.74,.52),(.74,.52))])
def scatter(fn,n,lo,hi,gap,turn):
    m=np.zeros((N,N)); done=[]
    for _ in range(9000):
        if len(done)>=n: break
        x,y=R.random(2); s=R.uniform(lo,hi)*(1-.45*len(done)/n)
        if any(math.hypot((x-a+.5)%1-.5,(y-b+.5)%1-.5)<(s+c)*gap for a,b,c in done): continue
        done.append((x,y,s)); u=(xx-x+.5)%1-.5; v=-((yy-y+.5)%1-.5); r=R.uniform(-turn,turn); c,q=math.cos(r),math.sin(r)
        d=fn((u*c+v*q)/s,(-u*q+v*c)/s)*s*N; m=np.maximum(m,np.clip(.5-d/1.6,0,1))
    print(fn.__name__,len(done)); return m
def noise(k):
    f=np.fft.fftfreq(N)*N; g=np.exp(-(f[:,None]**2+(f[None]*.62)**2)/(2*k*k)); x=np.fft.ifft2(np.fft.fft2(R.normal(size=(N,N)))*g).real; return (x-x.mean())/x.std()
def camo():
    a,b=noise(3.2)+.22*noise(11),noise(3.6)+.22*noise(12); s=lambda x,t:np.clip((x-t)/.05+.5,0,1); return np.maximum(s(a,.45),s(b,.5)*.45)
def save(name,m):
    im=bpy.data.images.new(name,N,N,alpha=False); im.colorspace_settings.name='Non-Color'; px=np.ones((N,N,4),np.float32); px[...,:3]=m[::-1,:,None]; im.pixels.foreach_set(px.ravel()); im.filepath_raw=os.path.join(OUT,'skin_%s.png'%name); im.file_format='PNG'; im.save()
# ---- the dino pass skins
cl=lambda x:np.clip(x,0,1)
def tiger(): n,m=noise(2.2),noise(7); s=np.sin(2*math.pi*6*xx+n*1.5+m*.22); return cl((s-.36-.34*noise(3.1))/.10+.5)
def dig():
    k=6; P=[((i+.5+R.uniform(-.38,.38))/k,(j+.5+R.uniform(-.38,.38))/k) for i in range(k) for j in range(k)]; a,b=noise(9)*.006,noise(9)*.006; D=np.stack([np.hypot((xx+a-x+.5)%1-.5,(yy+b-y+.5)%1-.5) for x,y in P]); D.sort(axis=0); g=D[1]-D[0]; return np.maximum(cl((.020-g)/.005+.5),cl((.085-g)/.05)*.22)
def feathers():
    k=6; m=np.zeros((N,N))
    for row in range(k*2+1,-4,-1):        # from the bottom up, so each feather lies over the one below
        y0=row/(k*2); u=((xx*k+.5*(row%2)+.5)%1)-.5; v=(yy-y0)*k; d=np.hypot(u/.52,np.maximum(v,0)/1.05); ins=(d<1)&(v>=0); edge=cl((d-.86)/.05); quill=cl((.030-abs(u))/.02)*(v<.85); barb=cl((np.sin((v-abs(u)*1.3)*34)-.55)/.3)*.30*(d<.84); m=np.where(ins,np.maximum.reduce([edge,quill*.8,barb]),m)
    return m
def lf(u,v): w=.42*np.sqrt(np.clip(1-v*v,0,1))*(1-.35*v); d=np.maximum(abs(u)-w,abs(v)-1); return np.maximum(d,-np.maximum(abs(u)-.035,abs(v)-.82))
# ---- Dino Box skins, and how the epic ones look once a round gives them a team colour
def worley(k,j=.38,warp=.006):
    P=[((i+.5+R.uniform(-j,j))/k,(q+.5+R.uniform(-j,j))/k) for i in range(k) for q in range(k)]; a,b=noise(9)*warp,noise(9)*warp; D=np.stack([np.hypot((xx+a-x+.5)%1-.5,(yy+b-y+.5)%1-.5) for x,y in P]); D.sort(axis=0); return D[0],D[1]
def zebra(): return cl(np.sin(2*math.pi*7*xx+noise(2.0)*2.1+noise(5)*.5)/.16+.42)
def giraffe(): d=worley(6); return cl((d[1]-d[0]-.030)/.006)*.6
def cow(): return cl((noise(2.6)+.10*noise(12)-.45)/.05+.5)
def blob(u,v): a=np.arctan2(v,u); return np.hypot(u,v)-.62-.13*np.cos(3*a+1)-.07*np.cos(5*a)
def rosette(u,v): a=np.arctan2(v,u); d=np.hypot(u,v)/(1+.07*np.cos(2*a+.6)+.05*np.cos(5*a)); return np.maximum(abs(d-.68)-.21,.17-abs(np.sin(a*2+.4)))
def dot(u,v): return np.hypot(u,v)-.8
def bee(): return cl(np.sin(2*math.pi*4*xx)/.10+.5)
def melon(): return cl((np.sin(2*math.pi*6*xx+noise(6)*.55+.5*np.sin(2*math.pi*9*yy+noise(8)*.5))-.25)/.18+.5)
hrt=poly([(.062*16*math.sin(t)**3,.10+.062*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))) for t in np.linspace(0,2*math.pi,44,endpoint=False)]); hrt.__name__='hearts'
def flake(u,v):
    d=np.full(u.shape,9.)
    for i in range(3):
        t=i*math.pi/3; c,q=math.cos(t),math.sin(t); p,w=u*c+v*q,-u*q+v*c; d=np.minimum(d,np.maximum(abs(w)-.07,abs(p)-.95)); p=abs(p); d=np.minimum(d,np.maximum(abs(abs(w)-(p-.45)*.9)-.07,np.maximum(.45-p,p-.80)))
    return d
def circuit():
    k=10; m=np.zeros((N,N)); cx,cy=(xx*k)%1-.5,(yy*k)%1-.5; w=R.integers(0,4,(k,k))[(yy*k).astype(int)%k,(xx*k).astype(int)%k]; line=lambda d:cl((.07-d)/.02); m=np.where(w==0,line(abs(cy)),m); m=np.where(w==1,line(abs(cx)),m); m=np.where(w==2,np.maximum(line(abs(np.hypot(cx,cy)-.24)),cl((.10-np.hypot(cx,cy))/.02)),m); return np.maximum(m,line(abs(np.hypot(cx+.5,cy+.5)-.5))*(w==3))
def weave(): k=16; i,j=np.floor(xx*k),np.floor(yy*k); o=((i-j)%4)>=2; return np.where(o,.25,.85)*(.7+.3*np.sin(np.where(o,(yy*k)%1,(xx*k)%1)*math.pi))
def swirl(): return cl(np.sin(2*math.pi*(4*xx+4*yy)+.7*np.sin(2*math.pi*2*yy))/.12+.5)
if 'boxes' in sys.argv:
    R=np.random.default_rng(41)
    for n,m in (('zebra',zebra),('giraffe',giraffe),('cow',cow),('bee',bee),('melon',melon),('circuit',circuit),('weave',weave),('swirl',swirl)): save(n,m())
    save('leopard',np.maximum(scatter(rosette,60,.062,.085,1.0,3.1),0)); save('spots',scatter(dot,26,.07,.10,1.25,0)); save('hearts',scatter(hrt,34,.07,.11,1.0,.5)); save('flakes',scatter(flake,30,.08,.13,.95,1.))
elif '--' in sys.argv:       # new ones only:  ... -P art/skins.py -- pass
    R=np.random.default_rng(29)
    save('tiger',tiger()); save('dig',dig()); save('feathers',feathers()); save('leaves',scatter(lf,30,.10,.16,.74,3.1))
else: save('camo',camo()); save('stars',scatter(star,34,.075,.125,.9,.5)); save('lightning',scatter(bolt,30,.09,.15,.8,.35)); save('poop',scatter(poop,28,.09,.125,1.02,.22)); save('tracks',scatter(track,30,.08,.12,.98,3.1))
