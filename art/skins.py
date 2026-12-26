"""Draws the five dino skin patterns as seamless tiles (white = darker on the dino).
blender -b --factory-startup -P art/skins.py"""
import bpy, os, math, numpy as np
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
save('camo',camo()); save('stars',scatter(star,34,.075,.125,.9,.5)); save('lightning',scatter(bolt,30,.09,.15,.8,.35)); save('poop',scatter(poop,28,.09,.125,1.02,.22)); save('tracks',scatter(track,30,.08,.12,.98,3.1))
