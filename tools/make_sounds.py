"""Makes every sound in the game from scratch (no samples, no licences). Needs numpy; Blender's Python has it:
blender -b --python tools/make_sounds.py"""
import numpy as np, wave, os
SR=32000; rng=np.random.default_rng(5); OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","sounds")
def T(d): return np.arange(int(SR*d))/SR
def save(n,s,peak=.9):
    s=np.asarray(s); s=s/max(1e-9,np.abs(s).max())*peak; ch=1 if s.ndim==1 else 2
    with wave.open(os.path.join(OUT,n+".wav"),"wb") as w: w.setnchannels(ch); w.setsampwidth(2); w.setframerate(SR); w.writeframes((s*32767).astype("<i2").tobytes())
def band(n,lo,hi,loop=True):   # noise between two pitches; made in frequency space, so it loops without a seam
    f=np.fft.rfftfreq(n,1/SR); a=np.exp(-((np.log(np.maximum(f,1))-np.log((lo*hi)**.5))/np.log(hi/lo)*1.8)**2); x=np.fft.irfft(a*np.exp(2j*np.pi*rng.random(len(f)))*np.sqrt(len(f)),n); return x/np.abs(x).max()
def gl(f): return np.sin(2*np.pi*np.cumsum(f)/SR)
def roar(d,base,rough,air):
    t=T(d); u=t/d; f=base*(1+.55*np.sin(np.pi*np.minimum(1,u*1.5))-.35*u)*(1+.06*np.sin(2*np.pi*rough*t)+.05*band(len(t),3,20)); ph=2*np.pi*np.cumsum(f)/SR; v=sum(np.sin(ph*k+k)/k**.8 for k in range(1,14)); v=v*(1+.6*np.sin(2*np.pi*rough*t)); n=band(len(t),base*4,base*24)*air*3; e=np.minimum(1,u*10)*(1-u)**1.2; x=np.tanh((v*.45+n)*1.5)*e; tail=np.zeros(len(t)+int(SR*.5)); tail[:len(t)]=x
    for dl,g in ((.09,.28),(.17,.18),(.31,.1)): k=int(SR*dl); tail[k:k+len(t)]+=x*g
    return tail
save("roar",roar(1.3,88,27,.8)); save("roar_raptor",roar(.7,330,38,.7)); save("roar_ptera",roar(.8,720,55,.5)); save("roar_rex",roar(1.9,52,21,1.))
t=T(.4); save("tag",gl(300+3200*t)*np.exp(-t*7)+.5*band(len(t),900,6000)*np.exp(-t*16)); t=T(.75); save("shift",gl(180+1500*t)*(1+.5*np.sin(150*t))*np.sin(np.pi*t/.75)+.4*band(len(t),2000,8000)*np.sin(np.pi*t/.75)**3)
t=T(.16); save("beep",(gl(t*0+620)+.4*gl(t*0+1240))*np.exp(-t*16)); t=T(.9); save("go",np.tanh(2*sum(gl(t*0+f*(1+.004*np.sin(35*t))) for f in (196,294,392)))*np.minimum(1,t*20)*np.exp(-t*2.6))
w=np.zeros(int(SR*1.9))
for i,f in enumerate((392,494,587,784)): t=T(1.2 if i==3 else .5); a=int(SR*.16*i); w[a:a+len(t)]+=(gl(t*0+f)+.4*gl(t*0+2*f)+.2*gl(t*0+3*f))*np.exp(-t*3.5)
save("win",w); w=np.zeros(int(SR*1.5))
for i,f in enumerate((330,294,247)): t=T(.7); a=int(SR*.24*i); w[a:a+len(t)]+=(gl(t*0+f)+.4*gl(t*0+2*f))*np.exp(-t*4)
save("lose",w)
t=T(.5); save("whoosh",band(len(t),300,2500)*np.sin(np.pi*t/.5)**2); t=T(.3); save("flap",band(len(t),90,700)*np.sin(np.pi*t/.3)**1.5); t=T(.8); save("stomp",gl(80*np.exp(-t*3)+26)*np.exp(-t*5)+.5*band(len(t),60,500)*np.exp(-t*9))
t=T(.16); save("step",band(len(t),70,600)*np.exp(-t*32)+.35*band(len(t),1500,6000)*np.exp(-t*38)); t=T(.42); save("rustle",band(len(t),2200,9000)*(np.abs(band(len(t),8,40))**.7)*np.sin(np.pi*t/.42)); t=T(.05); save("click",gl(1200-6000*t)*np.exp(-t*70))
t=T(.8); hb=lambda a:np.where(t>a,np.exp(-np.maximum(t-a,0)*22)*np.sin(2*np.pi*(62*np.maximum(t-a,0))),0); save("heart",hb(0)+.75*hb(.2))
n=SR*6; save("water",band(n,250,2600)*.7+band(n,1800,8500)*.45*(1+.3*band(n,.5,3)),.8)
# ---- the jungle: a 36 second stereo loop
D=36; n=SR*D; L=np.zeros(n); Rr=np.zeros(n); tt=np.arange(n)/SR
wind=band(n,120,700)*.10*(1+.5*np.sin(2*np.pi*tt*2/D)); L+=wind; Rr+=np.roll(wind,900)
for f,g,am,p in ((4300,.012,11,.2),(5200,.010,17,.8),(3650,.009,7,.55)):   # insects
    a=np.clip(np.sin(2*np.pi*am*tt),0,1)**2*(.35+.65*np.clip(np.sin(2*np.pi*tt*3/D+p*6),0,1)); x=band(n,f*.96,f*1.04)*g*3*a; L+=x*(1-p); Rr+=x*p
def put(x,at,pan,g):
    i=(int(at*SR)+np.arange(len(x)))%n; e=np.zeros(len(x)+int(.5*SR)); e[:len(x)]=x
    for dl,q in ((0,1),(.11,.22),(.23,.13)): k=(int((at+dl)*SR)+np.arange(len(x)))%n; L[k]+=x*g*q*(1-pan); Rr[k]+=x*g*q*pan
for _ in range(15):   # song birds
    a=rng.uniform(0,D); pan=rng.uniform(.05,.95); f0=rng.uniform(1700,3900); st=rng.integers(0,3); g=rng.uniform(.03,.09)
    for k in range(rng.integers(2,7)): d=rng.uniform(.07,.16); t=T(d); f=f0*(1+(.35*np.sin(np.pi*t/d) if st==0 else .5*t/d if st==1 else -.3*t/d)); put(gl(f)*np.sin(np.pi*t/d),a+k*(d+.06),pan,g)
for _ in range(4):    # whooping bird
    a=rng.uniform(0,D); pan=rng.uniform(.1,.9)
    for k in range(5): t=T(.26); put(gl(520+k*45+420*np.sin(np.pi*t/.26))*np.sin(np.pi*t/.26),a+k*.36,pan,.07)
for _ in range(7):    # frogs
    a=rng.uniform(0,D); pan=rng.uniform(.1,.9); f0=rng.uniform(190,420)
    for k in range(rng.integers(2,5)): t=T(.2); put(gl(t*0+f0)*np.clip(np.sin(2*np.pi*42*t),0,1)*np.sin(np.pi*t/.2),a+k*.33,pan,.06)
for a,b,p in ((6,48,.2),(21,62,.85),(30,300,.6)): x=roar(1.8,b,19,.6); x=np.convolve(x,np.hanning(60)/30,"same"); put(x/np.abs(x).max(),a,p,.055)   # something big, far away
save("jungle",np.stack([L,Rr],1),.8)
