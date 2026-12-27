"""The dinos' own voices, made from scratch: three roars each, breathing, footsteps, a sound for every signature move, and the eight roars you can unlock.
blender -b --python tools/make_voices.py [-- report]      Each voice is a buzzing throat (pulses) shaped by mouth-like resonances, the way real animals do it."""
import numpy as np, wave, os, sys
SR=32000; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","sounds"); rng=np.random.default_rng(9)
T=lambda d:np.arange(int(SR*d))/SR
def curve(pts,n): x=np.linspace(0,1,n); a=np.array(pts,float); return np.interp(x,a[:,0],a[:,1])
def smooth(x,k): k=max(3,int(k)); w=np.hanning(k); return np.convolve(np.pad(x,k,mode='edge'),w/w.sum(),'same')[k:-k]
def noise(n): return rng.standard_normal(n)
def shape(x,bands):
    """boost the pitches a mouth of this shape lets through: (hz, width, gain)"""
    f=np.fft.rfftfreq(len(x),1/SR); g=np.zeros(len(f))
    for c,w,a in bands: g+=a/(1+((f-c)/w)**2)
    return np.fft.irfft(np.fft.rfft(x)*g,len(x))
def cut(x,lo=0,hi=1e9): f=np.fft.rfftfreq(len(x),1/SR); g=1/(1+(lo/np.maximum(f,1))**4)*1/(1+(f/hi)**4); return np.fft.irfft(np.fft.rfft(x)*g,len(x))
def throat(d,pitch,jitter=.03,rasp=0.,rrate=30.,sub=0.,breath=.2):
    """pitch: [(0..1, hz)]. rasp: how torn it is; sub: an extra note an octave down"""
    n=int(SR*d); f=smooth(curve(pitch,n),900)*(1+jitter*smooth(noise(n),700)*18); ph=np.cumsum(f)/SR; p=ph%1; g=np.where(p<.62,np.sin(np.pi*p/.62)**2,0)-.31; g=np.diff(g,prepend=0)*SR/900
    if sub: q=(ph/2)%1; g=g*(1-sub*(q>.5))
    if rasp: r=smooth(noise(n),SR/rrate/2); r/=np.abs(r).max(); g=g*(1-rasp*np.clip(r*2.2,0,1))+rasp*.5*noise(n)*np.clip(r*2,0,1)
    return g+breath*noise(n)*(.35+.65*(p<.5))
def env(n,a,r,pw=1.3): u=np.linspace(0,1,n); return np.minimum(1,u/a)**.7*np.clip((1-u)/r,0,1)**pw
def room(x,wet=.22,d=.7):
    n=int(SR*d); ir=noise(n)*np.exp(-np.arange(n)/SR*7/d); ir=cut(ir,150,3800); ir/=np.sqrt((ir**2).sum()); m=len(x)+n; y=np.fft.irfft(np.fft.rfft(x,m)*np.fft.rfft(ir,m),m); z=np.zeros(m); z[:len(x)]=x; return z+wet*y*np.abs(x).max()/max(1e-9,np.abs(y).max())*1.6
def warm(x,k=1.6): x=x/np.abs(x).max(); return np.tanh(x*k)/np.tanh(k)
def save(n,x,peak=.9,fade=.03):
    x=x-x.mean(); x=x/np.abs(x).max()*peak; k=int(SR*fade); x[-k:]*=np.linspace(1,0,k)**2; x[:64]*=np.linspace(0,1,64)
    e=np.abs(x); last=len(e)-np.argmax(e[::-1]>.004); x=x[:min(len(x),last+400)]
    with wave.open(os.path.join(OUT,n+".wav"),"wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype("<i2").tobytes())
    f=np.fft.rfftfreq(len(x),1/SR); s=np.abs(np.fft.rfft(x))**2; print("%-15s %.2fs  middle pitch %5.0f Hz  loudness %.2f"%(n,len(x)/SR,(f*s).sum()/s.sum(),np.sqrt((x**2).mean())))
def add(*xs):
    n=max(int(a*SR)+len(x) for a,x in xs); y=np.zeros(n)
    for a,x in xs: i=int(a*SR); y[i:i+len(x)]+=x
    return y
# ---- T-Rex: a deep chest, a long torn roar, and a rumble you feel
def rex(d,p,open_=1.):
    n=int(SR*d); v=throat(d,p,.05,.55,26,.6,.35); a=shape(v,[(130,60,.55),(330*open_,120,1.),(760*open_,240,.95),(1700,600,.5)]); low=np.sin(2*np.pi*np.cumsum(curve(p,n)*.5)/SR); g=cut(noise(n),250,1500)*np.clip(smooth(noise(n),900)*30,0,1); return warm(a/np.abs(a).max()+.35*low+.25*g/np.abs(g).max(),2.2)*env(n,.09,.45)
save("rex_roar1",room(rex(2.1,[(0,62),(.18,118),(.55,104),(1,48)]),.3,1.1)); save("rex_roar2",room(add((0,rex(.7,[(0,70),(.4,96),(1,66)],.8)*.7),(.55,rex(1.7,[(0,74),(.2,142),(.6,112),(1,52)],1.15))),.3,1.1)); save("rex_roar3",room(rex(1.5,[(0,92),(.12,156),(.5,120),(1,60)],1.3),.3,1.1))
save("rex_move",room(rex(.95,[(0,84),(.25,168),(1,78)],1.4),.2)); n=int(SR*1.5); gr=throat(1.5,[(0,38),(1,44)],.06,.3,18,.5,.3); save("rex_growl",warm(shape(gr,[(110,50,1),(260,80,.7),(600,160,.25)]),1.6)*env(n,.25,.35))
# ---- Raptor: a rising bark, a chatter, a rasping shriek
def rap(d,p,r=.35,b=(900,2300,3900)): n=int(SR*d); v=throat(d,p,.035,r,52,.2,.28); return warm(shape(v,[(b[0],240,1),(b[1],420,.8),(b[2],700,.35)]),1.8)*env(n,.06,.4)
save("raptor_roar1",room(add((0,rap(.2,[(0,330),(.5,520),(1,380)])*.7),(.23,rap(.75,[(0,420),(.22,860),(.6,740),(1,330)]))))); save("raptor_roar2",room(add(*[(i*.115,rap(.1,[(0,520+i*30),(.4,760+i*40),(1,480)],.2)*(.6+.08*i)) for i in range(5)],(.62,rap(.42,[(0,620),(.3,980),(1,430)]))))); save("raptor_roar3",room(rap(.95,[(0,380),(.15,940),(.4,820),(.7,900),(1,360)],.55)))
save("raptor_move",room(rap(.34,[(0,420),(.4,900),(1,620)],.25),.12)); n=int(SR*1.3); cl=np.zeros(n)
for i in range(22): k=int(SR*(.05+i*.052)); t=T(.03); c=np.exp(-t*160)*np.sin(2*np.pi*(640-9*i)*t)+.5*np.exp(-t*260)*noise(len(t)); cl[k:k+len(t)]+=c*(.5+.5*np.sin(i*.55)**2)
save("raptor_growl",shape(cl,[(600,250,1),(1700,400,.6)]))
# ---- Triceratops: a bellow like a bull and a horn at once
def tri(d,p,b=(210,520,1050)): n=int(SR*d); v=throat(d,p,.022,.25,22,.35,.18); h=sum(np.sin(2*np.pi*k*np.cumsum(smooth(curve(p,n),900))/SR)/k**1.15 for k in range(1,9)); a=shape(v,[(b[0],70,1),(b[1],130,.8),(b[2],280,.3)]); return warm(a/np.abs(a).max()+.45*h/np.abs(h).max(),1.7)*env(n,.13,.4)
save("trike_roar1",room(tri(1.5,[(0,78),(.25,128),(.7,118),(1,70)]),.26,.9)); save("trike_roar2",room(add((0,tri(.5,[(0,88),(.5,112),(1,84)])*.75),(.52,tri(1.1,[(0,96),(.3,158),(.7,140),(1,82)],(260,640,1200)))),.26,.9)); save("trike_roar3",room(tri(1.25,[(0,120),(.15,104),(.5,150),(1,92)],(230,700,1300)),.26,.9))
save("trike_move",room(tri(.9,[(0,92),(.4,176),(1,150)],(280,700,1400)),.2)); t=T(.7); save("trike_growl",warm(cut(noise(len(t)),180,1700)*(np.exp(-((t-.12)/.07)**2)+.8*np.exp(-((t-.42)/.1)**2))+.4*shape(throat(.7,[(0,60),(1,52)],.04,.3,20,.3,.2),[(150,60,1)])*np.exp(-((t-.42)/.12)**2),1.3))
# ---- Pteranodon: a sea eagle's scream and a creak
def pte(d,p,vib=.03,b=(1500,2900,4600)): n=int(SR*d); u=T(d); f=smooth(curve(p,n),500)*(1+vib*np.sin(2*np.pi*23*u)); ph=2*np.pi*np.cumsum(f)/SR; h=sum(np.sin(ph*k)/k**.9 for k in range(1,7)); v=throat(d,p,.02,.3,60,0,.3); a=shape(v,[(b[0],350,1),(b[1],500,.9),(b[2],900,.4)]); return warm(.7*h/np.abs(h).max()+.6*a/np.abs(a).max(),1.4)*env(n,.05,.45)
save("ptera_roar1",room(pte(.95,[(0,900),(.14,1720),(.5,1520),(1,760)]))); save("ptera_roar2",room(add(*[(i*.2,pte(.24,[(0,1050),(.3,1800-60*i),(1,980)])*(1-.12*i)) for i in range(4)]))); save("ptera_roar3",room(pte(1.15,[(0,1250),(.1,1650),(.45,1250),(.6,1700),(1,820)],.05)))
save("ptera_move",room(pte(.3,[(0,1000),(.4,1600),(1,1250)]),.12)); t=T(.9); ck=np.zeros(len(t))
for i in range(26): k=int(SR*(.03+.8*(i/26)**.8)); q=T(.02); ck[k:k+len(q)]+=np.exp(-q*240)*np.sin(2*np.pi*(1500-22*i)*q)
save("ptera_growl",ck)
# ---- breathing: in, then out
for nm,d,lo,hi in (("raptor",.75,900,4200),("trike",1.5,220,1500),("ptera",.8,1300,5200),("rex",1.9,130,1100)):
    n=int(SR*d); u=np.linspace(0,1,n); x=cut(noise(n),lo*1.3,hi*1.3)*np.exp(-((u-.22)/.11)**2)*.6+cut(noise(n),lo,hi)*np.exp(-((u-.66)/.14)**2); save(nm+"_breath",smooth(x,3),.5)
# ---- feet: two of each, so walking never sounds like a machine
for i in (1,2):
    t=T(.13); save("raptor_step%d"%i,cut(noise(len(t)),350,2600)*np.exp(-t*46)+.5*np.where(t>.022,np.exp(-(t-.022)*150),0)*np.sin(2*np.pi*(2300+300*i)*t)+.5*np.sin(2*np.pi*140*t)*np.exp(-t*50),.7)
    t=T(.34); save("trike_step%d"%i,np.sin(2*np.pi*(74+6*i)*t*np.exp(-t*1.2))*np.exp(-t*17)+.9*cut(noise(len(t)),150,1100)*np.exp(-t*24),.85)
    t=T(.12); save("ptera_step%d"%i,cut(noise(len(t)),700,4200)*np.exp(-t*60)+.3*np.sin(2*np.pi*230*t)*np.exp(-t*60),.6)
    t=T(.75); save("rex_step%d"%i,np.sin(2*np.pi*np.cumsum(30+(46+5*i)*np.exp(-t*11))/SR)*np.exp(-t*7.5)+.9*cut(noise(len(t)),90,700)*np.exp(-t*13)+.35*cut(noise(len(t)),900,4000)*np.exp(-t*30),.95)
# ---- signature moves
n=int(SR*1.); u=np.linspace(0,1,n); x=np.zeros(n)
for i in range(9): k=int(SR*(.02+i*.075)); q=T(.07); x[k:k+len(q)]+=cut(noise(len(q)),400,3600)*np.exp(-q*70)*(1-.06*i)
save("sprint",x+.6*cut(noise(n),700,5200)*np.exp(-((u-.3)/.22)**2),.8)
n=int(SR*1.6); u=np.linspace(0,1,n); x=cut(noise(n),40,420)*(.4+.6*u)
for i in range(13): k=int(SR*(.03+i*.115)); q=T(.13); x[k:k+len(q)]+=3.2*np.sin(2*np.pi*(72-1.5*(i%2)*8)*q)*np.exp(-q*24)
save("charge",x*env(n,.05,.25),.9)
n=int(SR*.7); u=np.linspace(0,1,n); save("lunge",cut(noise(n),160,2600)*np.exp(-((u-.32)/.17)**2)+.7*np.sin(2*np.pi*np.cumsum(120-70*u)/SR)*np.exp(-((u-.25)/.2)**2),.9)
n=int(SR*.42); u=np.linspace(0,1,n); save("flap",cut(noise(n),70,900)*np.exp(-((u-.3)/.15)**2)+.35*cut(noise(n),900,4200)*np.exp(-((u-.46)/.1)**2),.85)
t=T(1.1); x=np.sin(2*np.pi*np.cumsum(34+80*np.exp(-t*14))/SR)*np.exp(-t*6)+.6*cut(noise(len(t)),70,1100)*np.exp(-t*11)
for i in range(16): k=int(SR*U) if (U:=rng.uniform(.08,.7)) else 0; q=T(.05); x[k:k+len(q)]+=rng.uniform(.05,.22)*cut(noise(len(q)),500,4000)*np.exp(-q*90)
save("crash",x,.95)
# ---- eight roars to unlock; the game shifts them to suit each dino
t=T(1.3); save("call_deep",room(rex(2.4,[(0,44),(.2,72),(.6,62),(1,34)],.7),.4,1.6))
f=curve([(0,900),(.15,1500),(.3,1050),(.5,1600),(.75,1150),(1,1900)],len(t)); s_=np.sin(2*np.pi*np.cumsum(smooth(f,1200))/SR); save("call_squeaky",(s_+.35*np.sin(4*np.pi*np.cumsum(smooth(f,1200))/SR))*env(len(t),.04,.12)*(.75+.25*np.sin(2*np.pi*9*t)),.8)
f=np.array([110,165,110,220,147,110])[np.minimum(5,(t*4.7).astype(int))]; ph=np.cumsum(f)/SR; x=np.sign(np.sin(2*np.pi*ph))*.5+np.sin(2*np.pi*ph*1.5)*np.sin(2*np.pi*62*t); save("call_robot",room(np.round(shape(x,[(500,200,1),(1500,350,.8),(2700,500,.4)])*2.2)/2.2*env(len(t),.02,.1),.12),.75)
f=smooth(np.array([262,330,392,330,523,523])[np.minimum(5,(t*4.7).astype(int))].astype(float),500)*(1+.014*np.sin(2*np.pi*6*t)); ph=np.cumsum(f)/SR; x=np.tanh(4*np.sin(2*np.pi*ph))+.8*((ph*1.)%1-.5); save("call_kazoo",shape(x+.1*noise(len(t)),[(900,250,1),(2400,500,.9),(3800,600,.5)])*env(len(t),.03,.12),.75)
f=smooth(curve([(0,300),(.12,470),(.3,440),(.42,620),(.8,600),(1,380)],len(t)),700)*(1+.02*np.sin(2*np.pi*27*t)); ph=np.cumsum(f)/SR; x=sum(np.sin(2*np.pi*k*ph)*k**-.55 for k in range(1,12)); save("call_elephant",room(warm(x*(1+.5*np.sin(2*np.pi*54*t))+.35*cut(noise(len(t)),300,3500),1.6)*env(len(t),.05,.25),.3))
def cluck(d,p): n=int(SR*d); return shape(throat(d,p,.03,.1,40,0,.12),[(1000,200,1),(2100,300,.8),(3300,500,.3)])*env(n,.08,.5)
save("call_chicken",room(add((0,cluck(.09,[(0,420),(1,380)])),(.17,cluck(.09,[(0,430),(1,380)])),(.34,cluck(.09,[(0,440),(1,390)])),(.5,1.6*cluck(.5,[(0,480),(.25,900),(.6,760),(1,420)]))),.12))
t=T(1.8); x=np.zeros(len(t))
for a,m in ((1.,1),(1.26,.8),(1.498,.8)): f=smooth(curve([(0,196),(.2,262),(1,262)],len(t)),1500)*a*(1+.018*np.sin(2*np.pi*5.6*t)*np.minimum(1,t*2)); ph=np.cumsum(f)/SR; x+=m*sum(np.sin(2*np.pi*k*ph)/k for k in range(1,16))
save("call_opera",room(shape(x,[(650,90,1),(1080,120,.8),(2700,250,.5)])*env(len(t),.12,.25),.45,1.6),.85)
t=T(1.1); x=sum(np.where(t>a,np.sin(2*np.pi*np.cumsum(np.where(t>a,2600*np.exp(-(t-a)*9)+160,0))/SR)*np.exp(-np.maximum(t-a,0)*5),0) for a in (0,.2,.4)); save("call_laser",room(x+.4*np.sin(2*np.pi*np.cumsum(90+40*np.sin(2*np.pi*13*t))/SR)*env(len(t),.05,.3),.2),.8)
# ---- a ring flown through, a medal, a bounce
t=T(.55); save("ring",(np.sin(2*np.pi*880*t)+.7*np.sin(2*np.pi*1318*t)+.4*np.sin(2*np.pi*1760*t))*np.exp(-t*8),.7)
x=np.zeros(int(SR*2.2))
for i,(a,f) in enumerate(((0,523),(.13,659),(.26,784),(.39,1047),(.39,784),(.39,1319))): t=T(1.6 if a>.3 else .4); k=int(SR*a); x[k:k+len(t)]+=(np.sin(2*np.pi*f*t)+.3*np.sin(4*np.pi*f*t)+.12*np.sin(6*np.pi*f*t))*np.exp(-t*2.8)
save("medal",x,.8); t=T(.6); save("bounce",np.sin(2*np.pi*np.cumsum(120+260*np.minimum(1,t*3.2)+30*np.sin(2*np.pi*14*t)*np.exp(-t*5))/SR)*np.exp(-t*6)+.2*cut(noise(len(t)),200,1500)*np.exp(-t*20),.85)
t=T(.5); save("smash",cut(noise(len(t)),150,2600)*np.exp(-t*14)+sum(.4*np.sin(2*np.pi*f*t)*np.exp(-np.maximum(t-a,0)*40)*(t>a) for f,a in ((420,.03),(610,.07),(350,.12),(720,.16),(500,.21))),.9)
# ---- the bedroom at night: a clock, crickets outside the window, and a music box winding down now and then
D=24; t=T(D); x=.012*cut(noise(len(t)),40,300); cr=np.sin(2*np.pi*4300*t)*(np.sin(2*np.pi*31*t)>.2)*np.clip(np.sin(2*np.pi*t/1.5)*3-1.2,0,1); x+=.016*smooth(cr,20)
for i in range(D): q=T(.05); k=int(SR*(i+.02)); x[k:k+len(q)]+=.10*np.exp(-q*210)*np.sin(2*np.pi*(2100 if i%2 else 1650)*q)
for i,f in enumerate((659,784,988,880,784,659,587,659,494,587,659,523)): q=T(2.); k=int(SR*(3+i*.62+(i//4)*.5)); x[k:k+len(q)]+=.045*np.exp(-q*3.2)*(np.sin(2*np.pi*f*2*q)+.35*np.sin(2*np.pi*f*5.4*q)*np.exp(-q*6))
save("bedroom",x,.6,.002)
