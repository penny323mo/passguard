"""The music of the whole game, second edition (PG-REQ-419): our own tunes, every leading voice a recording - zither (Dan Tranh), solo violin bowed like a two-stringed fiddle, flute, gongs, great drums - over strings and brass.
Recordings: VCSL and VSCO 2 CE, both CC0. tools/blender.sh -b --factory-startup --python score.py -- <source-assets/audio> <outdir> [check|menu,field,war,battle,siege,boss]  (Blender only lends its numpy)"""
import sys,os; D=os.path.dirname(os.path.abspath(__file__)); sys.argv=[__file__]+(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]); WANT=sys.argv[3] if len(sys.argv)>3 else 'menu,field,war,battle,siege,boss'; sys.argv=sys.argv[:3]
s0=open(D+'/orchestra.py').read(); exec(s0[:s0.index('def music():')]); K=SRC+'/vcsl/'
def found(pat): r=sorted(glob.glob(pat)); assert r,pat; return r
def stereo(x): return np.repeat(x[:,None],2,1)
def eq(x,*ps): X=np.fft.rfft(x,axis=0); f=np.maximum(np.fft.rfftfreq(len(x),1/SR),1); d=sum(g*np.exp(-(np.log2(f/c)/w)**2) for c,g,w in ps); return np.fft.irfft(X*10**(d/20)[:,None],len(x),axis=0)
def pitch(x,near): # the pitch of a recording, looked for only about where its name says it is
    a=x[int(.12*SR):int(.12*SR)+32768].mean(1); a=a-a.mean(); r=np.fft.irfft(np.abs(np.fft.rfft(a*np.hanning(len(a)),131072))**2); got=[]
    for o in(24,12,0,-12,-24):
        L0=SR/(440*2**((near+o-69)/12)); lo,hi=max(2,int(L0*.955)),int(L0*1.047)+2; k=lo+int(np.argmax(r[lo:hi])); y0,y1,y2=r[k-1],r[k],r[k+1]; q=k+(y0-y2)/(2*(y0-2*y1+y2)+1e-12); q=q if abs(q-k)<1 else k; got.append((y1/r[0]/(1-min(.9,k/32768)),69+12*np.log2(SR/q/440)))
    top=max(v for v,_ in got); return next(n for v,n in got if v>=.86*top) # twice the period fits as well as the period: the shortest that fits is the note
class Voice: # one player: single recorded notes, sorted by true pitch and by how hard they were struck
    def __init__(s,name,files,shift=0):
        s.z={}
        for p in files:
            m=re.search(r'(?:^|_)([A-Ga-g])(#?)(-?\d)(?:_|\.)',os.path.basename(p)); near=12*(int(m[3])+1)+NOTE[m[1].upper()]+(1 if m[2] else 0); h=re.search(r'_(ff|mf|f|p)_?\d?\.?',os.path.basename(p)); s.z.setdefault(near,[]).append(({'p':.3,'mf':.45,'f':.75,'ff':1.}.get(h[1] if h else 'f'),p))
        ks=sorted(s.z); off=[pitch(load(s.z[k][0][1]),k)-k for k in ks[::max(1,len(ks)//8)]]; s.oct=int(round(np.median(off)/12)*12); s.cent={}; print('  ',name,min(ks)+s.oct,max(ks)+s.oct,'octave',s.oct//12,flush=True)
    def take(s,n,hard):
        k=min(s.z,key=lambda q:abs(q+s.oct-n)); l=s.z[k]; v=min(l,key=lambda q:abs(q[0]-hard))[1]
        if v not in s.cent: c=pitch(load(v),k+s.oct); s.cent[v]=c if abs(c-k-s.oct)<.9 else k+s.oct
        return load(v),s.cent[v]
    def note(s,n,d,hard=.7,rel=.25): x,c=s.take(n,hard); return cut(nz(rate(x,2**((n-c)/12))),d+rel,rel)
    def sing(s,ns,b,glide=.05,vib=.0,join=.07,hard=None): # a whole phrase: each note a new recording, bent in from the note before it
        T=max(q+d for q,_,d,_ in ns)*b+.6; o=np.zeros((int(T*SR),2)); was=None; end=-9
        for j,(q,n,d,v) in enumerate(ns):
            a=q*b; tied=was is not None and a-end<.08; m=int((d*b+(.30 if not(j+1<len(ns) and ns[j+1][0]*b-a-d*b<.08) else join))*SR); x,c=s.take(n,hard if hard is not None else .3+.7*v); t=np.arange(m)/SR
            st=(was-n) if tied and abs(was-n)<=7 else (-.55 if v>.7 else -.25); p=n+st*np.exp(-(t/glide)**1.5)+vib*np.sin(2*np.pi*5.6*t)*np.clip((t-.25)/.4,0,1); pos=np.cumsum(2**((p-c)/12)); over=pos>len(x)-3000
            if over.any(): L=int(.5*(len(x)-3000)); e=pos-(len(x)-3000); pos=np.where(over,len(x)-3000-L*.5+np.abs((e%(L))-L*.5),pos) # a note longer than the recording goes back and forth in its steady part
            i=pos.astype(int); f=(pos-i)[:,None]; y=x[i]*(1-f)+x[i+1]*f; y=y/(np.abs(x[:int(1.5*SR)]).max()); g=np.clip(t/(join if tied else .012),0,1)*np.clip((m/SR-t)/(join if j+1<len(ns) and ns[j+1][0]*b-a-d*b<.08 else .28),0,1)
            g*=v*(.80+.28*np.sin(np.pi*np.clip(t/(d*b),0,1)**.75)); k=int(a*SR); o[k:k+m]+=(y*g[:,None])[:len(o)-k]; was=n; end=a+d*b
        return o
DT=K+'Chordophones/Zithers/Dan Tranh/'; zn=Voice('zither',found(DT+'Normal/*.wav')); zv=Voice('zither, pressed',found(DT+'Vibrato/*.wav')); zt=Voice('zither, rolled',found(DT+'Tremolo/*.wav'))
vio=Voice('solo violin',pick('Strings/Solo Violin/Arco Vib/*.wav')); flu=Voice('flute',pick('Woodwinds/Flute/expvib/*.wav')); rec=Voice('wooden flute',found(K+'Aerophones/Edge-blown Aerophones/Baroque Tenor Recorder/SusVib/*.wav'))
def erhu(ns,b): return eq(vio.sing(ns,b,.065,.10),(260,-5,.7),(640,3.5,.45),(1250,3,.35),(2700,2.5,.4),(7500,-5,.8)) # the box of the fiddle is small and speaks through the nose
def dizi(ns,b): # a flute with a skin over its side hole: the skin buzzes when it is blown hard
    y=flu.sing(ns,b,.030,.05); z=band(np.tanh(y*6)*.35,2200,9000); return eq(y+.30*z,(450,-3,.7),(2900,3,.6))
def xiao(ns,b): return eq(rec.sing(ns,b,.05,.06),(420,2,.6),(6000,-4,.8))
ROOT=50; S=[0,3,5,7,10]
def deg(k): return ROOT+12*(k//5)+S[k%5]
vln=Many(Ins('Strings/Violin Section/susVib/*.wav')); vla=Many(Ins('Strings/Viola Section/susvib/*.wav')); vc=Many(Ins('Strings/Cello Section/susvib/*.wav')); cb=Ins('Strings/Solo Contrabass/SusVib/*.wav')
vlnt=Many(Ins('Strings/Violin Section/Trem/*.wav'),2); vlat=Many(Ins('Strings/Viola Section/trem/*.wav'),2); vct=Many(Ins('Strings/Cello Section/trem/*.wav'),2)
vlns=Many(Ins('Strings/Violin Section/Spic/*.wav'),2,6,.008); vlas=Many(Ins('Strings/Viola Section/spic/*.wav'),2,6,.008); vcs=Many(Ins('Strings/Cello Section/spic/*.wav'),2,5,.008); cbs=Ins('Strings/Solo Contrabass/Spic/*.wav')
hn=Many(Ins('Brass/F Horn/sus/*.wav'),4,8,.02); hns=Many(Ins('Brass/F Horn/stac/*.wav'),3,8,.012); tpt=Many(Ins('Brass/Trumpet/sus/*.wav'),2,6,.015); tb=Many(Ins('Brass/Tenor Trombone/sus/*.wav'),3,7,.02); tbs=Many(Ins('Brass/Tenor Trombone/stac/*.wav'),3,7,.012); tu=Ins('Brass/Tuba/sus/*.wav')
P='VSCO 1 Percussion/drums/'; M=K+'Membranophones/Struck Membranophones/'; I=K+'Idiophones/Struck Idiophones/'
big=[load(p) for p in pick(P+'bass/bdrum_f*_1.wav')+pick(P+'bass/bdrum3_fff*.wav')]; tai=[load(p) for p in pick(P+'other/ethnic/giant/sticks/*_f_*.wav')+pick(P+'other/ethnic/giant/mallet/*_f*.wav')]; rim=[load(p) for p in found(I+'Woodblock/*_f*.wav')]; frame=[load(p) for p in found(M+'Frame Drum/HDrumL_Hit_v3*.wav')+found(M+'Frame Drum/HDrumS_Hit_v3*.wav')]; clap=[load(p) for p in found(I+'Claves/*v3*.wav')]
gg=load(I+'Gong 1/gong_fff.wav'); gs=load(I+'Gong 1/gong_mf.wav'); crash=[load(p) for p in found(I+'Clash Cymbals 1/*crash1_*f*.wav') or found(I+'Clash Cymbals 1/*.wav')]; roll=load(found(I+'Suspended Cymbal 1/susCymb1_roll_f1*.wav')[0]); bell=[load(p) for p in found(I+'Tubular Bells 1/*.wav')][:3]
one=lambda l:nz(l[rng.integers(len(l))])
def dagu(v=1.,k=.82,s=2.4): x=cut(rate(one(tai),k*(1+rng.normal()*.014)),s,.9); return mix((nz(x),0,1.),(nz(cut(rate(one(big),.88),s,.9)),0,.8))*v**1.25
def gu(v,k=1.5): return cut(rate(one(tai),k+rng.normal()*.03),.5,.25)*v**1.2
def fr(v): return cut(rate(one(frame),1.05+rng.normal()*.02),.5,.2)*v
def gong(v=1.,k=.82): return cut(rate(nz(gg if v>.6 else gs),k),7,4.)*v
def crashes(v=1.): return cut(rate(one(crash),.94),2.8,1.6)*v
def swell(s): x=nz(roll); x=x[:int(s*SR)]; return x*(np.linspace(0,1,len(x))**2.2)[:,None] # a cymbal that grows into the next part
def chime(n,v=1.): return cut(nz(rate(bell[0],2**((n-pitch(bell[0],72))/12))),5,3.)*v
CHIME=None
# chords of the eight bars: root, and what stands on it
MIN=(0,7,12,15); MAJ=(0,7,12,16)
CH=[(0,MIN),(-2,MAJ),(-7,MIN),(-5,MIN),(-4,MAJ),(-9,MAJ),(-4,MAJ),(0,MIN)]
A=[(0,5,1.5,.8),(1.5,7,.5,.7),(2,8,2,.95),(4,7,1,.75),(5,6,.5,.7),(5.5,5,.5,.7),(6,4,2,.85),(8,5,1,.8),(9,7,1,.85),(10,9,1.5,1.),(11.5,10,.5,.9),(12,8,3.6,.95)]
B=[(16,10,1.5,1.),(17.5,9,.5,.85),(18,8,1,.9),(19,7,1,.85),(20,9,1.5,.95),(21.5,8,.5,.8),(22,7,2,.85),(24,5,1,.75),(25,6,.5,.7),(25.5,7,.5,.75),(26,8,1,.9),(27,6,1,.8),(28,5,3.7,.9)]
# a second tune, for blood: it falls where the first one climbs
E=[(0,10,.75,1.),(.75,9,.25,.8),(1,10,1,.95),(2,8,1,.85),(3,7,1,.8),(4,9,.75,.95),(4.75,8,.25,.75),(5,7,1,.85),(6,5,2,.9),(8,7,.5,.8),(8.5,8,.5,.85),(9,9,1,.9),(10,10,1,.95),(11,12,1,1.),(12,10,3.6,1.)]
F=[(16,12,1.5,1.),(17.5,11,.5,.9),(18,10,1,.95),(19,9,1,.85),(20,10,.5,.9),(20.5,9,.5,.8),(21,8,1,.85),(22,7,2,.9),(24,8,1,.85),(25,7,.5,.8),(25.5,5,.5,.8),(26,6,1,.9),(27,4,1,.85),(28,5,3.7,1.)]
def orn(ns,every=3): # the quick note from above that a flute or a fiddle throws in before a long one
    o=[]
    for j,(s,n,d,v) in enumerate(ns):
        if d>=1 and j%every==1: o+=[(s,n+(2 if (n-ROOT)%12 in(5,7,10) else 3),.11,v*.8),(s+.11,n,d-.11,v)]
        else: o.append((s,n,d,v))
    return o
notes=lambda m,up=0,off=0:[(s-off,deg(k)+up,d*.985,v) for s,k,d,v in m]
def lead(t,fn,ns,at,b,v,pan=0.,far=.55): t.put(nz(fn(orn(ns),b)),at,v,pan,far)
def zh(t,n,at,v,pan=-.3,d=3.,far=.4): t.put((zv if v>.75 and d>2 else zn).note(n,d,min(1.,.35+.65*v),.5),at,.62*v,pan,far)
def run(t,at,ks,step,v,pan=-.3): [zh(t,deg(k),at+i*step,v*(.6+.4*i/len(ks)),pan+.02*i,1.8) for i,k in enumerate(ks)]
def pad(t,at,d,bar,v,hi=True,trem=False,low=True):
    r,c=CH[bar%8]; lo,mi,up=(vct,vlat,vlnt) if trem else (vc,vla,vln); rel=.5 if not trem else .25
    if low: t.put(cb(ROOT-12+r if r<-6 else ROOT-24+r+(12 if r<-9 else 0),d+.3,.6,.4,.12),at,.62*v,.05,.35)
    t.put(lo(ROOT-12+r+(12 if r<-4 else 0),d+.3,.5,rel,.18),at,.36*v,-.1,.5); [t.put(mi(ROOT+r+q,d+.3,.45,rel,.2),at,.17*v,.3,.6) for q in(c[1],c[3])]
    if hi: [t.put(up(ROOT+12+r+q,d+.3,.45,rel,.2),at,.13*v,-.4,.65) for q in(c[1],c[3])]
def brass(t,at,d,bar,v,top=True): r,c=CH[bar%8]; r=r+12 if r<-5 else r; t.put(tu(ROOT-24+r+12*(ROOT-24+r<28),d,.8,.25),at,.34*v,.1,.5); t.put(tb(ROOT-12+r,d,.85,.25),at,.28*v,.35,.55); t.put(tb(ROOT-12+r+7,d,.8,.25),at,.18*v,.45,.55); top and [t.put(hn(ROOT+r+q,d,.8,.25,.03),at,.16*v,-.35,.65) for q in(c[2]-12+c[3]-12,7)]
def brassline(t,ns,at,b,v,up=0): [t.put(hn(n+up,d*b,min(1,.55+.45*q),.22,.03),at+s*b,v*q,-.3,.65) for s,n,d,q in ns]
def trumpets(t,ns,at,b,v): [t.put(tpt(n,d*b,min(1,.5+.5*q),.2,.02),at+s*b,v*q,.25,.7) for s,n,d,q in ns]
def rollup(t,at,b,v=1.,n=12,beats=2): [t.put(dagu((.30+.065*i*12/n)*v,.86,1.2),at+beats*i/n*b,.8,(-1)**i*.35,.45) for i in range(n)]
def finish(t,name,shape,lufs,dark=0.):
    Fq=lambda q:np.fft.rfft(q,t.n,axis=0); w=lambda b:sum(np.pad(b[i*t.n:(i+1)*t.n],((0,max(0,t.n-len(b[i*t.n:(i+1)*t.n]))),(0,0))) for i in range(3)); u=np.arange(t.n)/t.n; g=10**(np.interp(u,[a for a,_ in shape],[b for _,b in shape])/20)[:,None]
    dry,send=w(t.dry)*g,w(t.send)*g; f=np.fft.rfftfreq(t.n,1/SR); y=dry+1.15*np.fft.irfft(Fq(send)*Fq(hall(2.9,8)[:t.n])*(1/(1+(190/np.maximum(f,1))**4))[:,None],t.n,axis=0)
    X=np.fft.rfft(y,axis=0); ff=np.maximum(f,1); db=3.0/(1+(f/110)**4)-2.5*np.exp(-(np.log2(ff/330)/.8)**2)+(5.0-dark)/(1+(2600/ff)**2)+4.5/(1+(6000/ff)**2)+1.5*np.exp(-(np.log2(ff/3200)/.7)**2); hp=1/(1+(34/ff)**6)/(1+(ff/15500)**8); y=np.fft.irfft(X*(hp*10**(db/20))[:,None],t.n,axis=0)
    low=band(y,45,150); k=np.percentile(np.abs(low),99); y=y+.28*band(np.tanh(low/k*2.2)*k,150,520) # a small speaker cannot sound the basses: their overtones let the ear hear them all the same
    e=np.sqrt(np.convolve((y**2).mean(1),np.ones(13230)/13230,'same')); y=y/(np.maximum(e,np.percentile(e,25))[:,None]/np.percentile(e,80))**.16; put(name,y,lufs)
def lufs_of(p): r=subprocess.run(['ffmpeg','-hide_banner','-i',p,'-af','ebur128=framelog=quiet:peak=true','-f','null','-'],capture_output=True,text=True).stderr; return float(re.findall(r'I:\s+(-?[\d.]+) LUFS',r)[-1])
def put(name,y,lufs):
    tmp=f'{O}/_{name}.wav'
    def w_(z): p=(np.clip(z,-1,1)*32767).astype('<i2'); w=wave.open(tmp,'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(p.tobytes()); w.close()
    y=y/np.abs(y).max()*.9; w_(y); y=y*10**((lufs-lufs_of(tmp))/20); y=np.where(np.abs(y)>.66,np.sign(y)*(.66+.28*np.tanh((np.abs(y)-.66)/.28)),y); w_(y); subprocess.run(['ffmpeg','-v','error','-y','-i',tmp,'-ar','32000','-c:a','pcm_s16le','-map_metadata','-1','-fflags','+bitexact',f'{O}/{name}.wav'],check=True); print('DONE',name,round(len(y)/SR,1),'s',lufs_of(tmp),'LUFS peak',round(float(np.abs(y).max()),2),flush=True); os.remove(tmp)
# ---------------------------------------------------------------- the pieces
def menu(): # the pass at dusk: one zither alone, a fiddle joins, then the whole host. 78 to the minute, 32 bars
    b=60/78; t=Track(32*4*b)
    for bar in range(32):
        at=bar*4*b; sec=bar//8; r,c=CH[bar%8]; base={0:0,-2:-1,-7:2,-5:-2,-4:1,-9:1}[r]
        pad(t,at,4*b,bar,(.55,.85,1.15,1.05)[sec],sec>0,sec==2)
        if sec==0: bar%2==0 and t.put(dagu(.55,.70,3.2),at,.7,0,.7)
        else:
            for q,v in((0,1.),(1.5,.35),(2,.65),(3,.45),(3.5,.6)): t.put(dagu(v*(.75 if sec==1 else 1.),.76,2.6),at+q*b,.85,-.1 if q%1 else .1,.5)
        if sec>=2:
            for i in range(8): t.put(gu((.75,.3,.5,.35,.65,.3,.55,.45)[i]),at+i*b/2,.26,.45 if i%2 else -.45,.4)
            brass(t,at,3.8*b,bar,.9 if sec==2 else .7)
        if sec in(1,3):
            for i,k in enumerate((0,2,5,7,8,7,5,2)): zh(t,deg(base+k),at+i*b/2,.62 if i%4==0 else .36,-.4,2.2)
        if sec==2: [t.put(vcs(deg(base+k)-12,.22,.9 if i%4==0 else .55),at+i*b/2,.34,-.25,.25) for i,k in enumerate((0,0,2,0,3,0,2,-1))]
        if bar in(0,8,16,24): t.put(gong(.55 if bar in(0,8) else 1.,.80),at,.34 if bar!=16 else .5,.15,.8)
        if bar in(16,24): t.put(crashes(),at,.34,-.2,.6)
        if bar in(7,15,23): t.put(swell(2*b),at+2*b,.30,.2,.6)
        if bar in(15,23): rollup(t,at+2*b,b)
        if bar in(3,11,27): run(t,at+2*b,range(14,2,-1),.06,.62,-.2)
    for s,k,d,v in A+B: zh(t,deg(k)+(0 if k<10 else 0),s*b,.95*v,-.1,max(2.2,d*b+1.2),.5); d>=2 and zh(t,deg(k)-12,s*b+.02,.5*v,-.3,3.,.5) # alone, the tune in the open
    lead(t,erhu,notes(A),8*4*b,b,.66,-.12); lead(t,erhu,notes(B,0,16),12*4*b,b,.66,-.12); lead(t,xiao,notes([(0,7,7,.5),(8,8,7,.55),(16,9,7,.5),(24,8,7,.6)],12),8*4*b,b,.20,.4,.9)
    brassline(t,notes(A),16*4*b,b,.50); brassline(t,notes(B,0,16),20*4*b,b,.50); trumpets(t,notes(A,12),16*4*b,b,.13); trumpets(t,notes(B,12,16),20*4*b,b,.13); lead(t,erhu,notes(A,12),16*4*b,b,.30,.15,.6); lead(t,erhu,notes(B,12,16),20*4*b,b,.30,.15,.6)
    lead(t,dizi,notes(A,12),24*4*b,b,.46,.25,.7); lead(t,erhu,notes(B,0,16),28*4*b,b,.62,-.12); lead(t,dizi,notes(B,12,16),28*4*b,b,.28,.3,.8); brassline(t,notes(A+B),24*4*b,b,.26,-12)
    finish(t,'music_menu',((0,-3.5),(.2,-2),(.25,-1.5),(.49,-.5),(.5,1),(.74,1),(.76,0),(.95,-1),(1,-3.5)),-16.)
def field(): # a land before the battle: wide, unhurried. 70 to the minute, 28 bars
    b=60/70; t=Track(28*4*b)
    for bar in range(28):
        at=bar*4*b; sec=0 if bar<4 else 1+(bar-4)//8; r,c=CH[bar%8]; base={0:0,-2:-1,-7:2,-5:-2,-4:1,-9:1}[r]
        if bar==19: zh(t,deg(5),at,.8,-.1,4.); pad(t,at,4*b,bar,.6,False); run(t,at+1.5*b,range(3,15),.09,.45); t.put(swell(2*b),at+2*b,.16,.2,.6); continue
        pad(t,at,4*b,bar,(.5,.65,.8,.75)[sec],sec>1)
        for q,v in ((0,.8),(2.5,.25)) if bar%2==0 else ((0,.4),(3,.25),(3.5,.35)): t.put(dagu(v,.72,3.),at+q*b,.62,0,.65)
        if sec>0: t.put(cut(one(clap),.3,.1),at+2*b,.07,.35,.7); t.put(fr(.5),at+3*b,.14,-.35,.5)
        for i,k in enumerate((0,2,5,7,5,8,7,5) if bar%2==0 else (0,3,5,6,8,6,5,3)):
            if i%2==0 or bar%4!=1: zh(t,deg(base+k),at+i*b/2+(.02 if i%2 else 0),.58 if i%4==0 else .32,-.4+.1*(i%3),2.6)
        if bar%8==3: run(t,at+2.5*b,range(14,2,-1),.06,.5)
        if bar in(0,12,20): t.put(gong(.5,.78),at,.26,.2,.9)
    lead(t,xiao,notes(A),4*4*b,b,.50,.2,.7); lead(t,xiao,notes(B,0,16),8*4*b,b,.50,.2,.7); lead(t,erhu,notes(A),12*4*b,b,.56,-.2,.6); lead(t,erhu,notes(B[:-4],0,16),16*4*b,b,.56,-.2,.6)
    lead(t,dizi,notes(A,12),20*4*b,b,.36,.25,.8); lead(t,dizi,notes(B,12,16),24*4*b,b,.36,.25,.8); lead(t,erhu,notes([(0,5,7.5,.6),(8,7,7.5,.6),(16,8,7.5,.65),(24,5,7.5,.6)]),20*4*b,b,.34,-.25,.7)
    finish(t,'music_field',((0,-4),(.14,-2),(.43,-1),(.5,-1),(.72,0),(.95,0),(1,-4)),-18.,1.)
def drive(t,bar,b,v,pat,fast=True): # the drums of an army
    at=bar*4*b
    for q,x in pat: t.put(dagu(x*v,.80 if q else .73,2.),at+q*b,.92,(-.2,.2)[int(q*2)%2],.42)
    if fast:
        for i in range(16): t.put(gu((.9,.22,.42,.32,.7,.25,.55,.42)[i%8]*v,1.45 if i%4 else 1.3),at+i*b/4,.30,.5 if i%2 else -.5,.32)
        for q in(1,3): t.put(cut(one(rim),.3,.1),at+q*b,.12*v,.3,.45); t.put(fr(.8*v),at+q*b,.24,-.3,.4)
def ost(t,bar,b,v,pat,up=0): # bows that bounce, low and middle
    at=bar*4*b; r=CH[bar%8][0]; base={0:0,-2:-1,-7:-3,-5:-2,-4:1,-9:-4}[r]
    for i,k in enumerate(pat): n=(ROOT+r if k==0 else deg(base+k))-12+up; n+=12*(n<36); h=.95 if i%4==0 else .6; t.put(vcs(n,.2,h),at+i*4*b/len(pat),.46*v,-.25,.25); i%2==0 and t.put(cbs(max(28,n-12),.24,.9),at+i*4*b/len(pat),.55*v,.15,.2); t.put(vlas(n+12,.16,h),at+i*4*b/len(pat),.26*v,.3,.3)
def war(): # two armies meet: 112 to the minute, 40 bars
    b=60/112; t=Track(40*4*b); pat=((0,1.),(.75,.5),(1.5,.8),(2.5,.55),(3,.85),(3.5,.6))
    for bar in range(40):
        sec=bar//8; calm=sec==2; at=bar*4*b; r,c=CH[bar%8]; base={0:0,-2:-1,-7:-3,-5:-2,-4:1,-9:1}[r]
        if bar==23: rollup(t,at,b,1.,20,4); t.put(swell(3.6*b),at+.4*b,.32,0,.6); continue
        drive(t,bar,b,1. if not calm else .7,pat if not calm else ((0,1.),(3,.4),(3.5,.55)),not calm); ost(t,bar,b,1. if not calm else .45,(0,0,2,0,3,0,2,0)); pad(t,at,4*b,bar,.75 if not calm else .6,sec>0,sec in(1,4))
        if sec in(0,1,3,4):
            for i,k in enumerate((5,5,7,5,8,5,7,6,5,5,7,8,10,8,7,6)): zh(t,deg(base+k),at+i*b/4,(.8 if i%4==0 else .42)*(1. if sec!=3 else .7),.38,.9,.25)
        if sec in(1,3,4): brass(t,at,3.7*b,bar,.85)
        if bar%8==7: rollup(t,at+2*b,b)
        if bar%8==0: t.put(gong(1. if not calm else .5,.9),at,.40,-.2,.7); t.put(crashes(),at,.34,.2,.5)
        if bar%8==4 and not calm: t.put(crashes(.7),at,.24,-.3,.5)
    brassline(t,notes(A),8*4*b,b,.52); brassline(t,notes(B,0,16),12*4*b,b,.52); lead(t,erhu,notes(A),16*4*b,b,.70,-.1); lead(t,erhu,notes(B[:-3],0,16),20*4*b,b,.70,-.1)
    for s in(24,32): brassline(t,notes(E if s==32 else A,-12 if s==32 else 0),s*4*b,b,.50); brassline(t,notes(F if s==32 else B,-12 if s==32 else 0,16),(s+4)*4*b,b,.50); lead(t,erhu,notes(E if s==32 else A,0 if s==32 else 12),s*4*b,b,.42,.1,.5); lead(t,dizi if s==32 else erhu,notes(F if s==32 else B,0 if s==32 else 12,16),(s+4)*4*b,b,.42,.1,.5)
    trumpets(t,notes(E),32*4*b,b,.16); trumpets(t,notes(F,0,16),36*4*b,b,.16); finish(t,'music_war',((0,-1.5),(.19,-.5),(.2,0),(.39,0),(.41,-3),(.58,-1),(.6,.5),(.8,1),(.97,1),(1,-1.5)),-15.)
def battle(): # the city on the wall: steady, upright. 104 to the minute, 32 bars
    b=60/104; t=Track(32*4*b); pat=((0,1.),(1,.55),(1.5,.45),(2,.9),(3,.6),(3.5,.5))
    for bar in range(32):
        sec=bar//8; at=bar*4*b; r=CH[bar%8][0]; base={0:0,-2:-1,-7:-3,-5:-2,-4:1,-9:1}[r]; drive(t,bar,b,(.85,.95,.7,1.)[sec],pat,sec!=2); ost(t,bar,b,(.8,.9,.4,1.)[sec],(0,2,0,3,0,2,0,5)); pad(t,at,4*b,bar,.8,sec>0)
        if sec!=3: [zh(t,deg(base+k),at+i*b/2,.75 if i%4==0 else .45,.35,1.5,.3) for i,k in enumerate((5,7,8,10,8,7,5,7))]
        if sec in(1,3): brass(t,at,3.8*b,bar,.75)
        if bar%8==7: rollup(t,at+2*b,b,.9)
        if bar%8==0: t.put(gong(.9,.88),at,.34,-.2,.7); t.put(crashes(.8),at,.28,.2,.5)
    lead(t,dizi,notes(A,12),0,b,.44,.1); lead(t,dizi,notes(B,12,16),4*4*b,b,.44,.1); brassline(t,notes(A),8*4*b,b,.50); brassline(t,notes(B,0,16),12*4*b,b,.50); lead(t,erhu,notes(E),16*4*b,b,.62,-.1); lead(t,erhu,notes(F,0,16),20*4*b,b,.62,-.1)
    brassline(t,notes(A+B),24*4*b,b,.48); trumpets(t,notes(A+B),24*4*b,b,.14); lead(t,erhu,notes(A+B,12),24*4*b,b,.36,-.1); finish(t,'music_battle',((0,-1.5),(.25,0),(.49,0),(.52,-2),(.74,-.5),(.76,1),(.97,.5),(1,-1.5)),-16.)
def siege(): # engines before a wall: slow and heavy. 92 to the minute, 32 bars
    b=60/92; t=Track(32*4*b); pat=((0,1.),(.5,.7),(2,1.),(2.5,.55),(3.25,.45),(3.5,.75))
    for bar in range(32):
        sec=bar//8; at=bar*4*b; drive(t,bar,b,(.9,1.,.75,1.)[sec],pat,sec in(1,3)); ost(t,bar,b,(.9,1.,.6,1.)[sec],(0,0,0,3,0,0,2,0)); pad(t,at,4*b,bar,.9,sec in(1,3),sec in(0,2))
        r=CH[bar%8][0]; n=ROOT-12+r+12*(r<-5); [t.put(tbs(n+q,.3,1.),at+x*b,.34,.35,.5) for x in(0,.5,2) for q in(0,7)]; t.put(tu(max(28,n-12),1.6*b,.9,.3),at,.40,.1,.5)
        if sec in(1,3): brass(t,at,3.6*b,bar,.7)
        if bar%4==3: rollup(t,at+2*b,b,.95)
        if bar%4==0: t.put(gong(1.,.74),at,.38,-.15,.8)
        if bar%8==0: t.put(crashes(),at,.34,.2,.5)
        if sec==2: [t.put(nz(zt.note(deg(k),2*b,.8,.4)),at+i*2*b,.20,.3,.5) for i,k in enumerate((5,7) if bar%2==0 else (8,6))]
    brassline(t,notes(E,-12),8*4*b,b,.55); brassline(t,notes(F,-12,16),12*4*b,b,.55); lead(t,erhu,notes(A),16*4*b,b,.62,-.1); lead(t,erhu,notes(B,0,16),20*4*b,b,.62,-.1)
    brassline(t,notes(E+F,-12),24*4*b,b,.55); trumpets(t,notes(E+F),24*4*b,b,.17); lead(t,erhu,notes(E+F),24*4*b,b,.40,-.1); finish(t,'music_siege',((0,-2),(.25,0),(.49,0),(.51,-2),(.74,-.5),(.76,1),(.97,.5),(1,-2)),-15.5)
def boss(): # the warlord rides out: three, three and two. 132 to the minute, 40 bars
    b=60/132; t=Track(40*4*b); pat=((0,1.),(.75,.55),(1.5,.95),(2.25,.55),(3,1.),(3.5,.6))
    for bar in range(40):
        sec=bar//8; at=bar*4*b; drive(t,bar,b,1. if sec!=2 else .75,pat,sec!=2); ost(t,bar,b,1. if sec!=2 else .6,(0,0,0,2,0,0,3,0,0,2,0,0,5,0,3,2) if sec!=2 else (0,0,0,2,0,0,3,0)); pad(t,at,4*b,bar,.8,sec>0,True)
        r=CH[bar%8][0]; n=ROOT-12+r+12*(r<-5)
        if sec!=2: [t.put(tbs(n+q,.26,1.),at+x*b,.32*v,.35,.45) for x,v in((0,1.),(1.5,.9),(3,1.)) for q in(0,7)]; [t.put(hns(n+12+q,.26,1.),at+x*b,.22,-.35,.55) for x in(0,1.5,3) for q in(0,7)]
        if sec in(1,3,4): brass(t,at,3.6*b,bar,.6,False)
        if bar%8==7: rollup(t,at,b,1.,20,4)
        if bar%8==0: t.put(gong(1.,.95),at,.40,-.15,.7); t.put(crashes(),at,.38,.2,.5)
        if bar%2==0 and sec!=2: t.put(crashes(.5),at+3*b,.18,-.3,.4)
        if bar%8==3: run(t,at+2*b,range(3,19),.045,.85,.1)
    lead(t,erhu,notes(E,12),0,b,.55,-.1,.45); lead(t,erhu,notes(F,0,16),4*4*b,b,.60,-.1,.45)
    for s in(8,24,32): brassline(t,notes(E,-12 if s!=32 else 0),s*4*b,b,.55); brassline(t,notes(F,-12,16),(s+4)*4*b,b,.55); s>8 and trumpets(t,notes(E+F),s*4*b,b,.18); s>8 and lead(t,erhu,notes(E+F,0 if s==24 else 12),s*4*b,b,.36,-.1,.5)
    lead(t,dizi,notes(A,12),16*4*b,b,.44,.2,.7); lead(t,erhu,notes(B,0,16),20*4*b,b,.62,-.1,.6); finish(t,'music_boss',((0,-.5),(.19,0),(.39,0),(.41,-3),(.58,-1),(.6,.5),(.97,1),(1,-.5)),-14.5)
def check(): # nobody here can listen, so the tuning is measured: each leading voice plays a scale, each note is read back
    bad=0
    for nm,fn,lo in(('erhu',erhu,0),('dizi',dizi,12),('xiao',xiao,0),('zither',None,0)):
        for k in(0,2,4,5,7,8,9,10,12):
            n=deg(k)+lo; x=fn([(0,n,1.5,.9)],1.)[int(.3*SR):] if fn else zn.note(n,2.,.8); g=pitch(x,n); e=g-n; bad+=abs(e)>.25; print('TUNE',nm,n,round(e,2),'<<' if abs(e)>.25 else '')
    for nm,fn in(('horn',hn),('trumpet',tpt),('trombone',tb),('cello',vc),('viola',vla),('violins',vln),('cello short',vcs),('viola short',vlas),('trem v',vlnt),('trem c',vct)):
        for n in((50,57,62) if nm not in('trombone','cello','cello short','trem c') else (38,45,50)) if nm not in('violins','trem v','trumpet') else (62,69,74): x=fn(n,1.5,.8); g=pitch(np.r_[x,np.zeros((SR,2))],n); e=g-n; bad+=abs(e)>.3; print('TUNE',nm,n,round(e,2),'<<' if abs(e)>.3 else '')
    print('BAD',bad)
for n_ in WANT.split(','): globals()[n_]()
