"""Gives the sounds of battle weight and room (PG-REQ-216). Reads the dry recordings kept beside the repository, writes the game's.
<python with numpy> tools/pipeline/weight.py <dry dir> <out dir> [name...]
Three things made them sound cheap: steel had nothing below 4 kHz, blasts had no body, and nothing stood in a place. Loudness to the ear (A-weighted) stays as it was, so the mix holds."""
import sys,os,wave,glob,re,numpy as np
D,O=sys.argv[1:3]; ONLY=sys.argv[3:]; SR=44100; tau=2*np.pi
def read(p): w=wave.open(p); x=np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768; return x.reshape(-1,w.getnchannels()).mean(1)
def write(p,x):
    x=np.atleast_2d(x.T).T; w=wave.open(p,'wb'); w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x,-1,1)*32767).astype('<i2').tobytes()); w.close()
def eq(x,f_): S=np.fft.rfft(x,len(x)*2); q=np.fft.rfftfreq(len(x)*2,1/SR); return np.fft.irfft(S*f_(q),len(x)*2)[:len(x)]
low=lambda c,o=2: lambda f: 1/np.sqrt(1+(f/c)**(2*o))
shelf=lambda c,db: lambda f: 1+(10**(db/20)-1)/(1+(c/np.maximum(f,1))**4)
def awe(f): f=np.maximum(f,1.)**2; return 1.26*(12194**2*f*f)/((f+20.6**2)*np.sqrt((f+107.7**2)*(f+737.9**2))*(f+12194**2))
def loud(x): # the loudest tenth of a second, as the ear hears it
    y=eq(x if x.ndim==1 else x.mean(1),awe)**2; k=int(SR*.1); c=np.cumsum(np.r_[0,y]); return np.sqrt((c[k:]-c[:-k]).max()/k) if len(y)>k else np.sqrt(y.mean())
def slow(x,r): n=int(len(x)/r); return np.interp(np.arange(n)*r,np.arange(len(x)),x)
def add(a,b,k,at=0): n=max(len(a),len(b)+at); y=np.zeros(n); y[:len(a)]+=a; y[at:at+len(b)]+=b*k; return y
def thump(f0,f1,dec,g,drive=2.6): # a skin or a beam struck: the pitch falls; driven, so that small loudspeakers still tell of it
    t=np.arange(int(dec*5*SR))/SR; f=f1+(f0-f1)*np.exp(-t/(dec*.35)); x=np.sin(tau*np.cumsum(f)/SR)*np.exp(-t/dec); x[:40]*=np.linspace(0,1,40); n=eq(g.normal(size=len(t)),low(700))*np.exp(-t/.018); return np.tanh((x+n*1.2)*drive)/np.tanh(drive)
def room(x,g,wet,rt,big): # a valley with walls: a few early returns, then a dark tail, not the same in both ears
    n=int(rt*1.15*SR); t=np.arange(n)/SR; out=[]
    for ear in(range(2) if big else range(1)):
        h=np.zeros(n)
        for d_,a_ in zip((.013,.023,.037,.052,.071,.098),(.55,.48,.40,.31,.25,.18)): h[int((d_+g.uniform(-.003,.003))*SR)]+=a_*(1 if g.random()<.6 else -1)
        a=g.normal(size=n)*np.exp(-t*6.9/rt)*np.clip(t/.03,0,1); dark=np.exp(-t/(rt*.35)); h+=(eq(a,low(4200))*dark+eq(a,low(1300))*(1-dark))*.055; m=len(x)+n; k=1<<int(np.ceil(np.log2(m))); w=np.fft.irfft(np.fft.rfft(x,k)*np.fft.rfft(eq(h,low(5200,1)),k),k)[:m]; y=np.zeros(m); y[:len(x)]=x; out.append(y+w*wet)
    y=np.stack(out,1); m=len(y); y[-int(.08*SR):]*=np.linspace(1,0,int(.08*SR))[:,None]; return y if big else y[:,0]
# what each needs: shelf (Hz, dB), slowed copy (rate, share), thump (from, to, seconds, share), room (wet, seconds, both ears)
R={'clang':dict(sh=(4200,-15),sl=(.36,1.5),th=(420,230,.022,.20),rm=(.42,.55,0)),'hit':dict(sh=(5000,-6),th=(300,150,.030,.24),rm=(.30,.40,0)),'bow':dict(sh=(5000,-7),th=(260,150,.020,.22),rm=(.26,.40,0)),'fall':dict(sh=(5000,-6),th=(210,110,.045,.22),rm=(.30,.45,0)),
'ice':dict(sh=(6000,-14),sl=(.30,1.6),th=(300,140,.05,.28),rm=(.50,1.0,1)),'zap':dict(sh=(8000,-4),sl=(.55,.35),th=(260,95,.05,.13),rm=(.55,1.3,1)),'fire':dict(sh=(6000,-6),th=(210,95,.09,.30),rm=(.40,.9,1)),'arcane':dict(th=(220,110,.08,.30),rm=(.50,1.1,1)),
'boom':dict(sh=(6000,-4),th=(230,85,.15,.42),rm=(.60,1.4,1)),'slam':dict(th=(210,90,.10,.42),rm=(.50,1.1,1)),'ram':dict(th=(230,105,.08,.36),rm=(.50,1.1,1)),'gate':dict(sh=(6000,-4),th=(220,90,.12,.40),rm=(.55,1.5,1)),'breach':dict(sh=(6000,-6),sl=(.6,.5),th=(220,80,.16,.42),rm=(.55,1.4,1)),
'sweep':dict(sh=(6000,-5),rm=(.35,.7,1)),'throw':dict(th=(230,110,.07,.28),rm=(.40,.9,1)),'volley':dict(sh=(5000,-7),th=(170,80,.06,.35),rm=(.45,.9,1)),'hoof':dict(sh=(5000,-5),rm=(.35,.8,1)),'thunder':dict(th=(150,70,.30,.30),rm=(.45,1.2,1)),'place':dict(th=(240,130,.045,.24),rm=(.25,.4,0)),'horn':dict(rm=(.50,1.3,1)),'cheer':dict(rm=(.45,.7,1)),'dread':dict(rm=(.45,.7,1)),'drum':dict(rm=(.45,1.2,1)),'roar':dict(rm=(.45,1.2,1)),
'chop':dict(rm=(.30,.45,0)),'mine':dict(sh=(4500,-5),rm=(.34,.5,0))}
def stat(x): x=x if x.ndim==1 else x.mean(1); S=abs(np.fft.rfft(x))**2; q=np.fft.rfftfreq(len(x),1/SR); return (S*q).sum()/S.sum(),S[(q>60)&(q<400)].sum()/S.sum(),S[q>4000].sum()/S.sum()
for p in sorted(glob.glob(D+'/*.wav')):
    n=os.path.basename(p)[:-4]; k=re.sub(r'\d$','',n)
    if k not in R or ONLY and k not in ONLY: continue
    P=R[k]; g=np.random.default_rng(sum(map(ord,n))); x=read(p); want=loud(x); at=int(np.argmax(abs(x)>.35*abs(x).max())); y=x.copy()
    if 'sh' in P: y=eq(y,shelf(*P['sh']))
    if 'sl' in P: r,m=P['sl']; s=eq(slow(x[at:],r),low(5000))[:int((.6 if k=='clang' else 1.5)*SR)]; s=s*np.minimum(1,np.linspace(4,0,len(s))); y=add(y,s*(abs(y).max()/abs(s).max()),m,at)
    if 'th' in P: a,b,c,m=P['th']; q=g.uniform(.92,1.09); y=add(y,thump(a*q,b*q,c,g),m*abs(y).max(),at)
    y=np.tanh(y/abs(y).max()*1.35); y=room(y,g,*P['rm']); y*=want/loud(y); top=abs(y).max(); y=y if top<.94 else np.tanh(y/top*1.8)/np.tanh(1.8)*.94; y*=min(1,want*1.05/loud(y))
    a,b=stat(x),stat(y); print(f'{n:9s} centre {a[0]:6.0f} > {b[0]:5.0f}   body {a[1]:.2f} > {b[1]:.2f}   shrill {a[2]:.2f} > {b[2]:.2f}   loud {want:.3f} > {loud(y):.3f}  {len(y)/SR:.2f}s peak {abs(y).max():.2f}'); write(f'{O}/{n}.wav',y)
