"""Seamless patterns for the menu themes you can unlock. The alpha says how strongly each one shows, so words stay easy to read.
blender -b --factory-startup -P art/themes.py   -> assets/theme_<name>.png"""
import bpy, os, math, numpy as np
A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets'); N=512; rng=np.random.default_rng(5); Y,X=np.mgrid[0:N,0:N]/N
col=lambda h:np.array([int(h[i:i+2],16)/255 for i in (0,2,4)]); st=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); W=lambda d:(d+.5)%1-.5
def noise(p,s,sx=1,sy=1):
    r=np.random.default_rng(s); f=np.fft.fft2(r.standard_normal((N,N))); k=np.fft.fftfreq(N)*N; q=np.sqrt((k[None]*sx)**2+(k[:,None]*sy)**2); f*=1/np.maximum(q,1)**p; f[0,0]=0; n=np.fft.ifft2(f).real; n-=n.min(); return n/n.max()
def cells(n,s):
    r=np.random.default_rng(s); P=(np.stack(np.meshgrid(np.arange(n),np.arange(n)),-1).reshape(-1,2)+.5+r.uniform(-.36,.36,(n*n,2)))/n; a=np.full((N,N),9.); b=a.copy(); c=np.zeros((N,N),int)
    for i,(x,y) in enumerate(P): d=np.hypot(W(X-x),W(Y-y))*n; b=np.where(d<a,a,np.minimum(b,d)); c=np.where(d<a,i,c); a=np.minimum(a,d)
    return a,b,c
def save(n,rgb,a):
    im=bpy.data.images.new(n,N,N,alpha=True); im.colorspace_settings.name='Non-Color'; p=np.zeros((N,N,4),'f'); p[...,:3]=np.clip(rgb,0,1); p[...,3]=np.clip(a,0,1); im.pixels=p[::-1].ravel(); im.filepath_raw=os.path.join(A,'theme_%s.png'%n); im.file_format='PNG'; im.save(); print('MADE',n)
mix=lambda a,b,t:a+(b-a)*t[...,None]
# gold: brushed metal with engraved diamonds
br=noise(1.1,1,.05,1); u,v=(X+Y)*8%1,(X-Y)*8%1; line=np.minimum(np.minimum(u,1-u),np.minimum(v,1-v)); dot=np.hypot(np.minimum(u,1-u),np.minimum(v,1-v))
save('gold',mix(mix(np.full((N,N,3),1.)*col('6b4a0c'),col('c8952a'),br),col('ffe9a0'),st(.045,.015,line)),.28+.4*st(.05,.02,line)+.5*st(.14,.1,dot))
a,b,c=cells(11,2); e=b-a; r=np.random.default_rng(3).uniform(0,1,121)[c]; save('hide',mix(mix(np.ones((N,N,3))*col('2c4420'),col('6f8f3e'),st(.05,.6,e)*(.45+.55*r)),col('0c1408'),st(.14,.02,e)),.75*np.ones((N,N)))
a,b,c=cells(6,4); e=b-a+(noise(1.6,5)-.5)*.35; save('lava',mix(mix(np.ones((N,N,3))*col('2a0d08'),col('ff5a10'),st(.16,.03,e)),col('ffd060'),st(.05,.0,e)),.35+.55*st(.18,.02,e))
a,b,c=cells(7,6); r=np.random.default_rng(7).uniform(0,1,49)[c]; save('ice',mix(mix(np.ones((N,N,3))*col('123a5c'),col('4a9ac8'),r),col('e8fbff'),st(.06,.0,b-a)),.30+.25*r+.4*st(.07,.0,b-a))
im=np.zeros((N,N)); r=np.random.default_rng(8)       # ammonites and ferns pressed in stone
for i in range(9):
    x,y=(i%3+.5+r.uniform(-.16,.16))/3,(i//3+.5+r.uniform(-.16,.16))/3; dx,dy=W(X-x),W(Y-y); R=np.hypot(dx,dy); t=np.arctan2(dy,dx)*(1 if i%2 else -1); z=r.uniform(.085,.12)
    if i%3!=1: q=np.log(np.maximum(R,1e-4)/z)/.34+t/6.2832; im=np.maximum(im,(st(.2,.06,np.abs((q%1)-.5)*0+np.minimum(q%1,1-q%1))+.45*st(.4,.8,np.cos(t*22)))*(R<z)*(R>.008))
    else: g=r.uniform(0,3); p=dx*math.cos(g)+dy*math.sin(g); s=-dx*math.sin(g)+dy*math.cos(g); w=np.clip(.055*(1-np.abs(p)/z),0,1); im=np.maximum(im,(st(.006,.003,np.abs(s))+st(.3,.6,np.cos((p-np.abs(s)*.8)*420))*(np.abs(s)<w))*(np.abs(p)<z))
n=noise(1.2,9); save('fossil',mix(mix(np.ones((N,N,3))*col('4a3c28'),col('6e5a3c'),n),col('d8c49a'),im),.45+.4*im)
g=np.minimum(np.abs(W(X*8)),np.abs(W(Y*8))); d=np.hypot(W(X*8),W(Y*8)); save('neon',mix(np.ones((N,N,3))*col('8a2cff'),col('28f0ff'),st(0,1,(np.sin(X*6.2832)+np.cos(Y*6.2832))*.25+.5)),.75*st(.05,.012,g)+.30*np.exp(-g*16)+.6*st(.1,.06,d))
s=.12+.26*(.5+.5*np.sin((X+Y)*6.2832)); d=np.minimum(np.hypot(W(X*20),W(Y*20)),np.hypot(W(X*20+.5),W(Y*20+.5))); save('comic',np.ones((N,N,3))*col('4a86f0'),.62*st(.03,-.03,d-s))
im=np.zeros((N,N))      # cave paintings: dinos, hands and spears in red clay
def seg(p,w):
    global im
    for (x0,y0),(x1,y1) in zip(p,p[1:]): dx,dy=W(X-x0),W(Y-y0); ux,uy=x1-x0,y1-y0; t=np.clip((dx*ux+dy*uy)/max(1e-9,ux*ux+uy*uy),0,1); im=np.maximum(im,st(w,w*.6,np.hypot(dx-t*ux,dy-t*uy)))
def beast(x,y,z,f): P=lambda *q:[(x+a*z*f,y+b*z) for a,b in q]; seg(P((-1.1,-.05),(-.5,.02),(0,0),(.4,-.12)),.017*z*6); seg(P((-.4,.04),(.25,-.03)),.03*z*6); seg(P((.4,-.12),(.62,-.42),(.95,-.4)),.016*z*6); seg(P((-.3,.1),(-.38,.36),(-.28,.55)),.011*z*6); seg(P((.18,.05),(.1,.32),(.22,.55)),.011*z*6); seg(P((.4,-.08),(.56,.06)),.008*z*6)
beast(.27,.24,.17,1); beast(.74,.66,.2,-1); beast(.20,.76,.12,1)
for x,y in ((.70,.22),(.47,.55)):
    im=np.maximum(im,st(.042,.036,np.hypot(W(X-x),W(Y-y)*1.05)))
    for k in range(5): a=-2.75+k*.52; l=.095 if k else .075; seg([(x,y),(x+math.cos(a)*l,y+math.sin(a)*l)],.0125)
seg([(.40,.90),(.62,.86)],.005); seg([(.88,.10),(.95,.34)],.005)
n=noise(1.3,11); im*=st(.2,.45,noise(.9,12)); save('cave',mix(mix(np.ones((N,N,3))*col('4e2c1a'),col('7a4a2c'),n),col('e07a34'),im),.5+.35*im)
