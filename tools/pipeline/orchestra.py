"""Music and sound from real recordings: VSCO 2 Community Edition (CC0) and public-domain recordings from Wikimedia Commons.
$PY orchestra.py <source-assets/audio> <outdir> [music|sfx]      needs numpy and ffmpeg. Takes: see docs/assets/ASSET-REGISTER.md"""
import sys,os,re,glob,wave,subprocess
import numpy as np
SRC,O=sys.argv[1:3]; WHAT=sys.argv[3] if len(sys.argv)>3 else ''; SR=44100; V=SRC+'/vsco2-ce/'; C=SRC+'/commons/'; rng=np.random.default_rng(12); mem={}
def load(p):
    if p not in mem:
        r=subprocess.run(['ffmpeg','-v','error','-i',p,'-f','f32le','-ac','2','-ar',str(SR),'-'],capture_output=True); assert r.returncode==0,p; a=np.frombuffer(r.stdout,'<f4').reshape(-1,2).astype('f8'); m=np.abs(a).max(1); on=np.argmax(m>m.max()*.02); mem[p]=a[max(0,on-60):]
    return mem[p]
def pick(pat): r=sorted(glob.glob(V+pat)); assert r,pat; return r
def rate(x,k): # play faster (k > 1) or slower
    n=int(len(x)/k); p=np.arange(n)*k; i=np.minimum(p.astype(int),len(x)-2); f=(p-i)[:,None]; return x[i]*(1-f)+x[i+1]*f
def band(x,lo,hi):
    n=len(x); X=np.fft.rfft(x,axis=0); f=np.fft.rfftfreq(n,1/SR); g=(1/(1+(lo/np.maximum(f,1))**4))*(1/(1+(f/hi)**4)); return np.fft.irfft(X*g[:,None],n,axis=0)
def tilt(x,low,high): # a phone has no bass to give and hides what is dull
    n=len(x); X=np.fft.rfft(x,axis=0); f=np.fft.rfftfreq(n,1/SR); d=low/(1+(f/170)**3)+high/(1+(900/np.maximum(f,1))**2); return np.fft.irfft(X*(10**(d/20))[:,None],n,axis=0)
def cut(x,s,rel=.06,at=.0): n=min(int(s*SR),len(x)); x=x[:n].copy(); r=min(int(rel*SR),n); x[n-r:]*=np.linspace(1,0,r)[:,None]**1.5; a=int(at*SR); x[:a]*=np.linspace(0,1,a)[:,None]; return x
def nz(x,p=1.): return x/np.abs(x).max()*p
def mix(*xs):
    n=max(len(x)+int(t*SR) for x,t,_ in xs); o=np.zeros((n,2))
    for x,t,v in xs: a=int(t*SR); o[a:a+len(x)]+=x*v
    return o
def hall(s,seed): # a real room has early walls and a darker tail
    g=np.random.default_rng(seed); n=int(s*SR); t=np.arange(n)/SR; ir=np.stack([g.normal(size=n) for _ in 'lr'],1)*np.exp(-t*6.9/s)[:,None]; ir=band(ir,150,5200); ir[:int(.018*SR)]=0
    for k in range(9): ir[int((.012+.011*k*g.random()+.004*k)*SR)]+=g.normal(size=2)*8*.82**k
    return ir/np.sqrt((ir**2).sum(0))
def wet(x,s=1.4,w=.25,seed=5): ir=hall(s,seed); n=len(x)+len(ir); F=lambda q:np.fft.rfft(q,n,axis=0); return np.concatenate([x,np.zeros((len(ir),2))])+w*np.fft.irfft(F(x)*F(ir),n,axis=0)
LAST=dict(boom=2.6,ice=1.5,zap=1.3) # seconds: a tail nobody hears still holds a voice in the game
def save(name,x,peak,mono=True,loop=False):
    if not loop and re.sub(r'\d','',name) in LAST: x=cut(np.asarray(x),LAST[re.sub(r'\d','',name)],.5)
    x=x if loop else tilt(x-x.mean(0),-10,7); x=np.asarray(x); x=x.mean(1,keepdims=True) if mono else x; x=x/np.abs(x).max()
    if not loop: # stop when it can no longer be heard
        m=np.abs(x).max(1); e=len(m)-np.argmax(m[::-1]>.004); x=x[:e].copy(); f=min(1500,e//6); x[e-f:]*=np.linspace(1,0,f)[:,None]
    p=(np.clip(x*peak,-1,1)*32767).astype('<i2'); w=wave.open(f'{O}/{name}.wav','wb'); w.setnchannels(p.shape[1]); w.setsampwidth(2); w.setframerate(SR); w.writeframes(p.tobytes()); w.close(); print(name,round(len(p)/SR,2),flush=True)
# ---------------------------------------------------------------- instruments: the nearest recorded note, bent to pitch
NOTE=dict(C=0,D=2,E=4,F=5,G=7,A=9,B=11)
def hear(x): # pitch of a recording
    a=x[int(.08*SR):int(.08*SR)+16384].mean(1)
    if len(a)<8192: a=x[:8192].mean(1)
    a=a-a.mean(); X=np.fft.rfft(a,65536); r=np.fft.irfft(np.abs(X)**2)[:3000]; r/=r[0]; lo=20; d=np.argmax(r[lo:]<0)+lo; b=r[d:]; k=d+np.argmax(b>b.max()*.9); 
    while k+1<len(r) and r[k+1]>r[k]: k+=1
    return 69+12*np.log2(SR/k/440)
class Ins:
    def __init__(s,pat,vol=None):
        s.z={}
        for p in pick(pat):
            m=re.search(r'_([A-G])(#?)(-?\d)(?:_|\.)',os.path.basename(p)); v=re.search(r'_v(\d)',os.path.basename(p)); v=int(v[1]) if v else 1
            if m: s.z.setdefault(12*(int(m[3])+1)+NOTE[m[1]]+(1 if m[2] else 0),{}).setdefault(v,[]).append(p)
        off=[hear(load(next(iter(s.z[k].values()))[0]))-k for k in sorted(s.z)[1::max(1,len(s.z)//7)]]; s.off=int(round(np.median(off)/12)*12); s.z={k+s.off:v for k,v in s.z.items()}; print('  ',pat[:42],'notes',min(s.z),max(s.z),'octave',s.off//12,flush=True)
    def __call__(s,n,d,hard=1.,rel=.18,at=0.):
        k=min(s.z,key=lambda q:abs(q-n)); vs=sorted(s.z[k]); l=s.z[k][vs[min(len(vs)-1,int(hard*len(vs)))]]; f=l[rng.integers(len(l))]; x=load(f); s.cent=getattr(s,'cent',{}); e=s.cent.setdefault(f,hear(x)-k); x=rate(x,2**((n-k-(e if abs(e)<.6 else 0))/12)); return cut(nz(x),d+rel,rel,at)
class Track:
    def __init__(s,sec): s.n=int(sec*SR); s.dry=np.zeros((s.n*2+SR*12,2)); s.send=np.zeros_like(s.dry)
    def put(s,x,t,v=1.,pan=0.,far=.35): a=int(max(0,t+rng.normal()*.004)*SR); x=x*v*np.array([np.cos((pan+1)*np.pi/4),np.sin((pan+1)*np.pi/4)])*1.41; s.dry[a:a+len(x)]+=x; s.send[a:a+len(x)]+=x*far
    def out(s,name,peak,shape=((0,0),(1,0))):
        """shape: (place in the piece 0..1, dB) - how the whole orchestra grows and falls away; the last must equal the first, the piece goes round."""
        F=lambda q:np.fft.rfft(q,s.n,axis=0); w=lambda b:sum(np.pad(b[i*s.n:(i+1)*s.n],((0,max(0,s.n-len(b[i*s.n:(i+1)*s.n]))),(0,0))) for i in range(3)) # tails wrap round: no seam
        u=np.arange(s.n)/s.n; g=10**(np.interp(u,[a for a,_ in shape],[b for _,b in shape])/20)[:,None]; ir=hall(3.0,8); dry,send=w(s.dry)*g,w(s.send)*g
        y=dry+1.25*np.fft.irfft(F(send)*F(ir[:s.n]),s.n,axis=0); y=tilt(band(y,34,16000),2.5,3.0)
        low=band(y,45,150); k=np.percentile(np.abs(low),99); y=y+.30*band(np.tanh(low/k*2.2)*k,150,520) # a small speaker cannot sound the basses: their overtones let the ear hear them all the same
        e=np.sqrt(np.convolve((y**2).mean(1),np.ones(8820)/8820,'same')); y=y/(np.maximum(e,np.percentile(e,20))[:,None]/np.percentile(e,80))**.10
        y=y/np.percentile(np.abs(y),99.9); y=np.where(np.abs(y)>.8,np.sign(y)*(.8+.2*np.tanh((np.abs(y)-.8)/.2)),y); save(name,y,peak,False,True)
class Many: # a section: the same line from several players, none quite together or quite in tune, spread over their seats
    def __init__(s,ins,n=3,cents=7,late=.022): s.i,s.k,s.c,s.l=ins,n,cents,late
    def __call__(s,n,d,hard=1.,rel=.18,at=0.):
        o=np.zeros((int((d+rel+.2)*SR),2))
        for q in range(s.k):
            x=s.i(n+rng.normal()*s.c/100,d,min(1.,max(.05,hard+rng.normal()*.06)),rel,at); m=np.arange(len(x))/max(1,len(x)); x=x*(.80+.20*np.sin(np.pi*np.minimum(1,m*1.15)))[:,None] # every long note leans forward and lets go
            p=(q-(s.k-1)/2)/max(1,s.k)*.9; a=int(abs(rng.normal())*s.l*SR) if q else 0; x=x[:len(o)-a]; o[a:a+len(x)]+=x*np.array([1-p*.5,1+p*.5])
        return o/s.k**.62
D3=50
def music():
    vln=Many(Ins('Strings/Violin Section/susVib/*.wav')); vla=Many(Ins('Strings/Viola Section/susvib/*.wav')); vc=Many(Ins('Strings/Cello Section/susvib/*.wav')); cb=Ins('Strings/Solo Contrabass/SusVib/*.wav'); vcs=Ins('Strings/Cello Section/spic/*.wav'); vas=Ins('Strings/Viola Section/spic/*.wav'); vns=Ins('Strings/Violin Section/Spic/*.wav'); cbs=Ins('Strings/Solo Contrabass/Spic/*.wav'); vtr=Ins('Strings/Violin Section/Trem/*.wav')
    hn=Many(Ins('Brass/F Horn/sus/*.wav')); hns=Ins('Brass/F Horn/stac/*.wav'); tb=Ins('Brass/Tenor Trombone/sus/*.wav'); tbs=Ins('Brass/Tenor Trombone/stac/*.wav'); tp=Ins('Brass/Trumpet/sus/*.wav'); hp=Ins('Strings/Harp/*.wav'); fl=Ins('Woodwinds/Flute/susvib/*.wav')
    P='VSCO 1 Percussion/drums/'; big=[load(p) for p in pick(P+'bass/bdrum_f*_1.wav')+pick(P+'bass/bdrum3_fff*.wav')]; tai=[load(p) for p in pick(P+'other/ethnic/giant/sticks/*_f_*.wav')+pick(P+'other/ethnic/giant/mallet/*_f*.wav')]; ten=[load(p) for p in pick(P+'tenor/tenor_lower/tenor_f*.wav')+pick(P+'tenor/tenor_higher/tenorH_f*.wav')]; crash=load(pick('Percussion/cymbal-crash1_ff_rr1.wav')[0]); swell=load(pick('Percussion/susCymb1-cresc-Median*.wav')[0]); snr=[load(p) for p in pick(P+'snare/drum3_marching/snare3_[fm]*.wav')]; gong=load(pick('VSCO 1 Percussion/varMetal/Gong/gong_hit_f.wav')[0]); tim=[load(p) for p in pick('Percussion/Timpani/Timpani[23]_Hit_v[34]*.wav')]
    one=lambda l:nz(l[rng.integers(len(l))])
    # ---- battle: D minor, 126 beats a minute, 32 bars
    b=60/126; t=Track(32*4*b); prog=[(0,(0,3,7)),(0,(0,3,7)),(-4,(0,4,7)),(-2,(0,4,7)),(0,(0,3,7)),(3,(0,4,7)),(-2,(0,4,7)),(-5,(0,4,7))]; mel=[(0,0,1.5),(1.5,3,.5),(2,7,2),(4,5,1),(5,3,1),(6,2,1),(7,3,1),(8,8,1.5),(9.5,7,.5),(10,3,2),(12,5,1),(13,7,.5),(13.5,5,.5),(14,2,2),(16,0,1.5),(17.5,3,.5),(18,7,2),(20,10,1.5),(21.5,8,.5),(22,7,2),(24,5,1),(25,7,.5),(25.5,8,.5),(26,10,2),(28,9,1),(29,7,1),(30,4,2)]
    ost=[0,0,12,0,0,7,0,3]
    for bar in range(32):
        root,ch=prog[bar%8]; at=bar*4*b; sec=bar//8; full=sec in(1,3)
        for i in range(16): # the driving strings
            if sec==2 and i%2: continue
            acc=1. if i%4==0 else (.62 if i%2==0 else .42); k=ost[i//2]; k=k if k!=3 else ch[1]; t.put(vcs(D3-12+root+k,.16,acc*.9),at+i*b/4,.50*acc,-.25,.18)
            if i%2==0: t.put(cbs(D3-24+root,.2,acc*.9),at+i*b/4,.60*acc,.3,.15)
            if sec!=2: t.put(vas(D3+root+ch[(i*2)%3]+(12 if i%4==2 else 0),.14,acc*.8),at+i*b/4,.30*acc,.15,.25)
            if full: t.put(vns(D3+12+root+ch[(i+1)%3],.12,acc*.8),at+i*b/4,.22*acc,-.45,.3)
        for q in ch: t.put(vla(D3+root+q,4*b,.5,.3,.12),at,.17 if sec!=2 else .28,.2,.5)
        t.put(vc(D3-12+root,4*b,.6,.3,.05),at,.34,-.1,.4); t.put(tb(D3-12+root,3.6*b,.55 if not full else .95),at,.20 if not full else .36,.35,.45); full and t.put(tb(D3-12+root+7,3.6*b,.9),at,.24,.45,.45)
        pat=((0,1.),(1.5,.62),(2,.8),(3,.55),(3.5,.75)) if sec!=2 else ((0,.9),(2,.55))
        for q,v in pat: t.put(cut(one(tai),1.3,.4),at+q*b,.95*v,-.12,.4)
        t.put(cut(one(big),2.,.6),at,.95,.05,.4); full and t.put(cut(one(big),1.6,.6),at+2*b,.6,.05,.4)
        for i in range(16):
            v=[.0,.22,.40,.26][i%4] if sec!=2 else 0
            if v: t.put(cut(one(ten),.5,.2),at+i*b/4,v*.62,.35 if i%2 else -.35,.35)
        if full or bar%8>5: [t.put(cut(one(snr),.35,.15),at+i*b/4,.16+.12*(i%4==2)+.10*(i in(14,15)),.1,.4) for i in range(16) if i%2==0 or i>11]
        if bar%4==3: [t.put(cut(one(ten),.6,.2),at+(3+i/6)*b,.32+.07*i,(-1)**i*.3,.4) for i in range(6)]
        if bar%8==0: t.put(cut(crash,3.5,1.),at,.42 if sec!=2 else .16,-.2,.4)
        if bar%8==7: s=nz(swell); L=min(len(s),int(4*b*SR)); t.put(cut(s[:L],4*b,.05),at,.34,.2,.3)
        if full and bar%2==0: [t.put(hns(D3+root+q,.3,.95),at+z*b,.26,-.3,.5) for q in(0,7) for z in(0,1.5)]
    for sec in range(4):
        for s0,k,d in mel:
            at=(sec*32+s0)*b; L=d*b*.96
            if sec==1: t.put(hn(D3+k,L,.85),at,.62,-.35,.6); t.put(hn(D3+k+(.06),L,.7),at+.01,.34,-.5,.6); t.put(vc(D3+k,L,.8),at,.30,.0,.4)
            if sec==2: t.put(vc(D3+k,L,.9,.25,.04),at,.75,-.15,.5); t.put(vla(D3+12+k,L,.6,.25,.05),at,.26,.2,.5)
            if sec==3: t.put(tp(D3+12+k,L,.85),at,.44,.25,.6); t.put(hn(D3+k,L,.95),at,.55,-.35,.6); t.put(vln(D3+24+k,L,.9,.2,.02),at,.42,-.4,.5); t.put(vln(D3+12+k,L,.9,.2,.02),at,.34,-.2,.5)
        if sec==2:
            for bar in range(8): r,c=prog[bar]; [t.put(vtr(D3+12+r+q,4*b,.3+.08*bar,.3,.15),(64+bar*4)*b,.15+.025*bar,-.3,.5) for q in c]
    t.out('music_battle',.88,((0,-5),(.10,-3.5),(.24,-1),(.25,0),(.48,1),(.51,-6),(.62,-5),(.74,-.5),(.75,1),(.96,2),(.985,-2),(1,-5)))
    # ---- menu: the same tune, slow: harp and strings, a horn far off, then flute
    b=60/69; t=Track(16*4*b); chords=[(0,(0,3,7)),(-4,(0,4,7)),(3,(0,4,7)),(-2,(0,4,7)),(0,(0,3,7)),(-4,(0,4,7)),(-7,(0,3,7)),(-5,(0,4,7))]; song=[(0,7,3),(3,8,.5),(3.5,7,.5),(4,3,3),(7,5,1),(8,7,2),(10,10,2),(12,9,1.5),(13.5,7,.5),(14,5,2),(16,7,3),(19,10,1),(20,12,2.5),(22.5,10,.5),(23,8,1),(24,7,2),(26,5,1),(27,3,1),(28,4,3.5)]
    for bar in range(16):
        r,c=chords[bar%8]; at=bar*4*b; B=bar>=8
        for i in range(8): q=[0,7,12,12+c[1],19,12+c[1],12,7][i]; t.put(hp(D3-12+r+q,2.4,.7,1.2),at+i*b/2,.50 if i%4==0 else .34,.35,.45)
        for q in c: t.put(vla(D3+r+q,4*b+.5,.35,.7,.5),at,.24,.15,.5); t.put(vln(D3+12+r+q,4*b+.5,.3,.7,.6),at,.13 if not B else .20,-.35,.6)
        t.put(vc(D3-12+r,4*b+.4,.45,.6,.3),at,.42,-.1,.45); t.put(cb(D3-24+r,4*b+.4,.4,.6,.3),at,.36,.2,.4)
        if bar%2==0: t.put(cut(one(tim),2.2,1.),at,.22,.0,.6); t.put(cut(one(big),2.5,1.),at,.26,0,.6)
        if bar in(7,15): s=nz(swell); t.put(cut(s,4*b,.1),at,.13,.2,.6)
    for s0,k,d in song:
        L=d*b*.98; t.put(hn(D3+k,L,.45,.3,.05),s0*b,.60,-.3,.8); t.put(fl(D3+24+k,L,.6,.25,.04),(32+s0)*b,.34,.25,.7); t.put(vln(D3+12+k,L,.6,.3,.08),(32+s0)*b,.42,-.3,.6); t.put(vc(D3+k,L,.7,.3,.08),(32+s0)*b,.40,0,.5)
    t.out('music_menu',.84,((0,-5),(.20,-2.5),(.45,-3.5),(.52,-1),(.78,1.5),(.90,-1),(1,-5))); globals().update(hn=hn,tb=tb,tp=tp,hp=hp,vc=vc,vtr=vtr,tbs=tbs,vns=vns,vcs=vcs)
def more():
    """Two more battle pieces: a march in six-eight for the attack, and a hunt for the enemy general."""
    I=Ins; vcs=I('Strings/Cello Section/spic/*.wav'); vas=I('Strings/Viola Section/spic/*.wav'); vns=I('Strings/Violin Section/Spic/*.wav'); cbs=I('Strings/Solo Contrabass/Spic/*.wav'); vtr=I('Strings/Violin Section/Trem/*.wav'); vln=Many(I('Strings/Violin Section/susVib/*.wav')); vla=Many(I('Strings/Viola Section/susvib/*.wav')); vc=Many(I('Strings/Cello Section/susvib/*.wav'))
    hn=Many(I('Brass/F Horn/sus/*.wav')); hns=I('Brass/F Horn/stac/*.wav'); tb=I('Brass/Tenor Trombone/sus/*.wav'); tbs=I('Brass/Tenor Trombone/stac/*.wav'); tp=I('Brass/Trumpet/sus/*.wav')
    P='VSCO 1 Percussion/drums/'; big=[load(p) for p in pick(P+'bass/bdrum_f*_1.wav')+pick(P+'bass/bdrum3_fff*.wav')]; tai=[load(p) for p in pick(P+'other/ethnic/giant/sticks/*_f_*.wav')+pick(P+'other/ethnic/giant/mallet/*_f*.wav')]; ten=[load(p) for p in pick(P+'tenor/tenor_lower/tenor_f*.wav')+pick(P+'tenor/tenor_higher/tenorH_f*.wav')]; snr=[load(p) for p in pick(P+'snare/drum3_marching/snare3_[fm]*.wav')]; crash=load(pick('Percussion/cymbal-crash1_ff_rr1.wav')[0]); one=lambda l:nz(l[rng.integers(len(l))])
    # ---- siege: G minor, two swinging beats to the bar, 48 bars. Drums and low brass first, then horns, then everyone
    e=60/100/3; R=43; t=Track(48*6*e); prog=[(0,(0,3,7)),(0,(0,3,7)),(-2,(0,4,7)),(-2,(0,4,7)),(-4,(0,4,7)),(-4,(0,4,7)),(-5,(0,3,7)),(-5,(0,4,7))]
    tune=[(0,7,3),(3,7,2),(5,8,1),(6,7,3),(9,3,3),(12,5,3),(15,5,2),(17,7,1),(18,5,3),(21,2,3),(24,3,3),(27,3,2),(29,5,1),(30,8,3),(33,7,3),(36,5,2),(38,3,1),(39,2,3),(42,2,6),(48,7,3),(51,10,2),(53,8,1),(54,7,3),(57,12,3),(60,10,3),(63,10,2),(65,12,1),(66,14,3),(69,10,3),(72,12,3),(75,8,2),(77,7,1),(78,8,3),(81,3,3),(84,5,3),(87,6,3),(90,7,6)]
    for bar in range(48):
        r,c=prog[bar%8]; at=bar*6*e; sec=bar//16; last=bar%8==7
        for i in range(6):
            a=(1.,.35,.6,.85,.35,.65)[i]
            if i not in(1,4): t.put(vcs(R+r+(7 if i==5 else 0),.2,a),at+i*e,.52*a,-.25,.2); t.put(cbs(R-12+r,.22,a),at+i*e,.55*a,.3,.15)
            if sec: t.put(vas(R+12+r+c[i%3],.15,a*.8),at+i*e,.30*a,.2,.25)
            if sec==2: t.put(vns(R+24+r+c[(i*2)%3],.13,a*.8),at+i*e,.24*a,-.45,.3)
        for i,v in((0,1.),(2,.45),(3,.8),(5,.6)): t.put(cut(one(tai),1.4,.4),at+i*e,.95*v,-.12,.45)
        t.put(cut(one(big),2.,.6),at,.95,.05,.4); sec==2 and t.put(cut(one(big),1.4,.5),at+3*e,.6,.05,.4)
        for i in range(6): t.put(cut(one(snr),.3,.12),at+i*e,(.26,.08,.14,.22,.08,.18)[i]*(1 if sec else .7),.12,.4)
        if last: [t.put(cut(one(ten),.6,.2),at+(3+i*.5)*e,.34+.08*i,(-1)**i*.35,.4) for i in range(6)]
        if bar%16==0: t.put(cut(crash,3.5,1.),at,.40,-.2,.4)
        t.put(tb(R+r,5.4*e,.6+.17*sec),at,.30+.06*sec,.35,.45); t.put(tb(R+r+7,5.4*e,.6+.15*sec),at,.20+.05*sec,.45,.45)
        if sec==0 and bar%2==0: [t.put(hns(R+12+r+q,.3,.9),at+z*e,.24,-.3,.5) for q in(0,7) for z in(0,3,5)]
        if sec: [t.put(vla(R+12+r+q,5.8*e,.55,.3,.08),at,.18,.15,.5) for q in c]
    for sec in(1,2):
        for s0,k,d in tune:
            at=(sec*96+s0)*e; L=d*e*.95
            t.put(hn(R+12+k,L,.9),at,.60,-.35,.6); t.put(hn(R+12+k+.06,L,.75),at+.01,.32,-.5,.6); t.put(vc(R+12+k,L,.85),at,.30,0,.4)
            if sec==2: t.put(tp(R+24+k,L,.85),at,.42,.25,.6); t.put(vln(R+24+k,L,.9,.2,.02),at,.40,-.4,.5); t.put(vln(R+36+k,L,.8,.2,.02),at,.22,-.2,.5)
    t.out('music_siege',.88,((0,-5),(.30,-2),(.335,-1),(.60,0),(.665,.5),(.95,2),(.985,-2),(1,-5)))
    # ---- the general: C minor with the flat second leaning on it, 148 beats a minute, 32 bars
    b=60/148; R=48; t=Track(128*b); prog=[0,0,1,0,0,-4,1,-1]; cry=[(0,0,1.5),(1.5,1,.5),(2,3,1),(3,1,1),(4,0,4),(8,3,1.5),(9.5,5,.5),(10,6,1),(11,5,1),(12,3,4),(16,7,1.5),(17.5,8,.5),(18,10,1),(19,8,1),(20,7,2),(22,8,2),(24,6,1.5),(25.5,5,.5),(26,3,1),(27,1,1),(28,-1,4)]
    for bar in range(32):
        r=prog[bar%8]; at=bar*4*b; sec=bar//8; hot=sec in(1,3); c=(0,3,7) if r in(0,-4) else (0,4,7)
        for i in range(16):
            a=1. if i in(0,3,6,8,11,14) else .40
            if sec==2 and a<1: continue
            t.put(vcs(R-12+r+(1 if i==14 else 0),.14,a),at+i*b/4,.52*a,-.25,.18); i%2==0 and t.put(cbs(R-24+r,.18,a),at+i*b/4,.55*a,.3,.15)
            t.put(vas(R+r+c[i%3],.12,a*.8),at+i*b/4,.28*a,.2,.25); hot and t.put(vns(R+12+r+c[(i*2)%3],.11,a*.85),at+i*b/4,.25*a,-.45,.3)
        for q in((0,1.),(.75,.7),(1.5,.85),(2,.6),(2.75,.75),(3.5,.9)): t.put(cut(one(tai),1.2,.4),at+q[0]*b,.92*q[1],-.12,.4)
        t.put(cut(one(big),1.8,.6),at,1.,.05,.45); t.put(cut(one(big),1.4,.5),at+2.75*b,.55,.05,.4)
        for z in(0,1.5,2.75): [t.put(tbs(R-12+r+q,.3,1.),at+z*b,.34 if hot else .22,.38,.5) for q in(0,7)]; hot and t.put(hns(R+r+c[1],.3,.95),at+z*b,.26,-.35,.5)
        for q in c: t.put(vtr(R+12+r+q,4*b,.45+.1*hot,.25,.05),at,.15+.05*hot,-.3,.5)
        if hot or sec==2: [t.put(cut(one(ten),.4,.15),at+i*b/4,(.34,.12,.18,.30)[i%4],.35 if i%2 else -.35,.35) for i in range(16)]
        if bar%4==3: [t.put(cut(one(snr),.4,.15),at+(2+i/4)*b,.12+.04*i,.1,.4) for i in range(8)]
        if bar%8==0: t.put(cut(crash,3.,1.),at,.44,-.2,.4)
        t.put(tb(R-12+r,3.7*b,.95),at,.34,.4,.5)
    for sec in(1,2,3):
        for s0,k,d in cry:
            at=(sec*32+s0)*b; L=d*b*.95; t.put(hn(R+k,L,.95),at,.60,-.35,.6); t.put(tb(R-12+k,L,.95),at,.36,.3,.5)
            if sec!=1: t.put(vln(R+12+k,L,.9,.2,.02),at,.40,-.4,.5)
            if sec==3: t.put(tp(R+12+k,L,.95),at,.46,.25,.6); t.put(vln(R+24+k,L,.9,.2,.02),at,.32,-.2,.5)
    t.out('music_boss',.88,((0,-4),(.22,-1),(.25,0),(.48,1),(.51,-5),(.70,-2),(.75,1),(.96,2),(.985,-1.5),(1,-4)))
# ---------------------------------------------------------------- sounds
def noise(s,lo,hi): return band(np.repeat(rng.normal(size=(int(s*SR),1)),2,1),lo,hi)
def bell(n,at): t=np.arange(n)/SR; return (np.minimum(t/at,1)*np.exp(-np.maximum(t-at,0)*0))[:,None]
def dec(x,a,d): t=np.arange(len(x))/SR; return x*(np.minimum(t/max(a,1e-4),1)*np.exp(-np.maximum(t-a,0)/d))[:,None]
def loud(p,s,skip=0,floor=1): # the liveliest stretch of a long recording
    x=load(p); m=(x**2).mean(1); k=int(s*SR); e=np.convolve(m,np.ones(k),'valid')[::2000].copy()
    for _ in range(skip): i=np.argmax(e); e[max(0,i-k//2000):i+k//2000]=0
    i=np.argmax(e)*2000; return nz(x[i:i+k].copy())
def sfx():
    P='VSCO 1 Percussion/'; g=lambda p,i=0:nz(load(pick(p)[i%len(pick(p))])); DR=P+'drums/'; hand=DR+'other/ethnic/giant/hand/*hit_f*.wav'; mal=DR+'other/ethnic/giant/mallet/*hit_f*.wav'; bd=DR+'bass/bdrum*fff*.wav'; anv='Percussion/Anvil*.wav'; brk=P+'varMetal/various/brake_f*.wav'; tri=P+'varMetal/triangle/1/*mf*.wav'; tree=P+'varMetal/various/bell_tree_scrape*.wav'; cab=P+'varMetal/various/cabasa_[1-6].wav'; slap=P+'varWood/slapstick[23].wav'; gongs=P+'varMetal/Gong/gong_hit_f.wav'; crash='Percussion/cymbal-crash1_ff*.wav'; rev=lambda x:x[::-1]
    rocks=C+'Assorted_gravel_rock_and_stones.ogg'; snap=C+'Bones_breaking_wood_fire_ice_crackling.ogg'; blaze=C+'Dry_grass_burning_in_open_fireplace.ogg'; crackle=C+'Fire_Crackle.wav'
    i_=dict(hn=Ins('Brass/F Horn/sus/*.wav'),tb=Ins('Brass/Tenor Trombone/sus/*.wav'),tp=Ins('Brass/Trumpet/sus/*.wav'),hp=Ins('Strings/Harp/*.wav'),vc=Ins('Strings/Cello Section/susvib/*.wav'),vt=Ins('Strings/Violin Section/Trem/*.wav'),vs=Ins('Strings/Violin Section/Spic/*.wav'),ts=Ins('Brass/Trumpet/stac/*.wav')); hn,tb,tp,hp,vc,vt,vs,ts=i_.values()
    for i in range(3):
        k=1+.09*(i-1); save(f'bow{i}',mix((dec(rate(g(slap,i),1.7*k),.001,.022),0,.55),(dec(band(vs(62+2*i,.25,.9),250,6000),.001,.05),.004,.8),(dec(noise(.24,900*k,5200),.05,.05),.012,.75)),.6)
        save(f'hit{i}',mix((dec(rate(g(hand,i),1.25*k),.001,.07),0,1),(dec(rate(g(slap,i+1),.8*k),.001,.03),.002,.5),(dec(g(cab,i),.001,.05),.01,.25)),.65)
        a=[g(anv),g(brk),g(anv)][i]; save(f'clang{i}',wet(mix((dec(rate(a,[1.55,1.9,1.25][i]),.0005,.13),0,.8),(dec(rate(g(tri,i),1.3+.3*i),.0005,.11),.004,.45),(dec(rate(g(crash,i),1.5),.0005,.05),0,.45)),.5,.16),.6)
        save(f'fall{i}',mix((dec(rate(g(hand,i+2),.75*k),.002,.10),.05,1),(dec(g(cab,i+2),.01,.09),.02,.35),(dec(rate(loud(rocks,.4,i),1.1),.01,.09),.06,.6),(dec(rate(g(tri,1),2.2),.001,.03),.09,.10)),.6)
        save(f'ram{i}',wet(mix((dec(rate(g(bd,i),1.25*k),.001,.16),0,.9),(dec(rate(g(P+'varWood/log_drum/*ff*.wav',i),.55*k),.001,.14),0,1.),(dec(rate(loud(snap,.5,i+1),.8),.001,.13),.015,.8)),.6,.18),.9)
    save('slam',wet(mix((dec(rate(g(bd),1.05),.001,.30),0,1),(dec(rate(g(mal),.8),.001,.2),0,.8),(dec(rate(loud(rocks,.8,2),.85),.004,.18),.02,.9)),.9,.22),.9)
    save('sweep',mix((dec(band(noise(.5,350,3200),350,3200),.16,.09),0,1),(dec(rate(g(anv),1.35),.001,.16),.20,.5),(dec(rate(g(crash),1.2),.001,.12),.20,.35)),.75)
    save('boom',wet(mix((dec(rate(g(bd,1),.85),.001,.55),0,1),(dec(g(gongs),.001,.35),0,.35),(dec(noise(.9,60,2600),.001,.16),0,.9),(dec(loud(rocks,1.4,0),.01,.45),.10,.8),(dec(loud(crackle,1.2),.05,.4),.12,.4)),1.3,.25),.95)
    save('throw',mix((dec(rate(g('Percussion/Ratchet1-Fast*.wav'),.8),.002,.10),0,.35),(dec(rate(g(P+'varWood/log_drum/*ff*.wav',3),.6),.001,.12),.10,1),(dec(rate(g(bd),1.4),.001,.14),.10,.7),(dec(noise(.6,250,1800),.18,.14),.12,.55)),.8)
    save('breach',wet(mix((dec(rate(g(bd),1.),.001,.4),0,1),(loud(snap,1.4,0),.0,1.),(dec(rate(g(P+'varWood/log_drum/*ff*.wav',1),.45),.001,.3),0,.9),(dec(rate(g(bd,1),.8),.001,.5),.62,1.),(dec(loud(rocks,1.6,1),.01,.5),.62,1.),(dec(g(gongs),.001,.4),.62,.25)),1.4,.28),.95)
    h=nz(band(load(C+'Six_Horses_Galloping_By.ogg'),70,7000)); e=np.convolve((h**2).mean(1),np.ones(SR),'same'); i=int(np.argmax(e)); a=max(0,i-int(1.3*SR)); save('hoof',mix((cut(h[a:a+int(2.6*SR)],2.6,1.,.15),0,1),(cut(rate(h[a:a+int(2.6*SR)],.8),2.6,1.,.15),.07,.6)),.9)
    save('horn',wet(mix((hn(50,1.5,.95,.4),0,1),(hn(57,1.3,.95,.4),.16,.8),(tb(38,1.4,.8,.4),0,.5)),1.8,.35),.8)
    save('gate',wet(mix((dec(rate(g(bd),.9),.001,.45),0,1),(dec(rate(g(P+'varWood/log_drum/*ff*.wav'),.5),.001,.2),0,.8),(dec(rate(g(gongs),1.6),.001,.8),.02,.55),(dec(loud(snap,.6,2),.002,.2),.02,.6)),1.4,.3),.95)
    save('ice',wet(mix(*[(dec(rate(g(tri,k),r),.001,.22),t,v) for k,(r,t,v) in enumerate(((1.5,0,.8),(2.0,.035,.6),(2.6,.07,.5),(1.8,.12,.35)))],(dec(rate(loud(snap,.6,4),1.9),.001,.11),0,1.),(dec(band(g(tree),2500,16000),.01,.25),.05,.4)),1.,.28),.65)
    z=noise(.5,700,11000)*(np.convolve(rng.random(int(.5*SR))>.997,np.ones(60),'same')[:,None]); save('zap',wet(mix((dec(nz(z),.0005,.09),0,1),(dec(noise(.4,300,9000),.0005,.03),0,1.),(dec(rate(g(DR+'bass/bdrum_roll_short*.wav'),1.1),.02,.5),.05,.65),(dec(rate(g(bd),1.3),.001,.2),0,.8)),1.1,.25),.85)
    save('fire',mix((dec(noise(.8,90,1500),.05,.20),0,1),(cut(loud(blaze,1.3),1.3,.7,.02),0,.75),(cut(loud(crackle,1.3,1),1.3,.7,.02),.05,.6),(dec(rate(g(bd),1.2),.001,.15),0,.6)),.8)
    save('arcane',wet(mix((cut(rev(dec(rate(g(crash),1.8),.001,.12)[:int(.22*SR)]),.22,.01),0,.45),(dec(rate(g(tree,1),1.1),.001,.3),.18,.6),(hp(74,.6,.8,.4),.18,.7),(hp(81,.6,.8,.4),.21,.6),(dec(rate(g(mal),1.6),.001,.1),.18,.6)),1.4,.4),.65)
    w=load(C+'Howling_wind.ogg'); w=loud(C+'Howling_wind.ogg',2.4); save('wind',mix((cut(rate(w,1.15),2.0,.7,.35),0,1),(cut(noise(2.,120,1300),2.,.8,.4)*(.6+.4*np.sin(np.arange(int(2.*SR))/SR*2*np.pi*3.2))[:,None],0,.9),(cut(loud(rocks,1.6,3),1.6,.6,.3),.2,.25)),.85)
    gl=[50,53,57,60,62,65,69,72,74,77,81,84]; save('enchant',wet(mix(*[(hp(n+12,.9,.8,.6),.035*k,.45+.03*k) for k,n in enumerate(gl)],(g(tree,2)[:int(2*SR)],.12,.35),(hn(62,.9,.6,.5,.1),.30,.35),(dec(rate(g(mal),1.1),.001,.2),.40,.6)),1.9,.4),.75)
    save('mend',wet(mix(*[(hp(n+7,1.,.6,.8),.075*k,.6) for k,n in enumerate([55,59,62,67,71,74])],(vc(55,1.3,.5,.6,.25),0,.45),(vc(62,1.3,.5,.6,.25),0,.35)),2.,.45),.7)
    save('dread',wet(mix((g(gongs)[:int(3*SR)],0,.8),(tb(38,1.5,1.,.6,.03),0,.8),(tb(39,1.5,1.,.6,.03),.02,.6),(vt(62,1.4,.8,.5,.2),0,.25),(dec(rate(g(bd),.8),.001,.5),0,.8)),2.2,.35),.85)
    save('drum',wet(mix(*[(dec(rate(g(mal,k),.95),.001,.35),t,v) for k,(t,v) in enumerate(((0,1),(.22,.7),(.33,.8),(.44,1.)))],(hn(57,.7,.9,.4),.44,.5)),1.2,.28),.85)
    save('volley',mix(*[(dec(noise(.35,700+90*k,4800),.07+.01*k,.07),.028*k+.02*rng.random(),.5) for k in range(12)],*[(dec(rate(g(hand,k),1.5),.001,.04),.30+.05*k*rng.random()+.03*k,.45) for k in range(8)]),.8)
    # interface
    wc=P+'varWood/wood_click_*.wav'; save('tap',mix((dec(g(wc),.0005,.03),0,1),(dec(rate(g(hand),1.8),.001,.03),0,.4)),.45); save('pick',mix((dec(rate(g(cab,3),1.1),.004,.04),0,.6),(dec(rate(g(wc,1),.8),.0005,.03),.01,.7)),.45)
    save('place',wet(mix((dec(rate(g(mal),1.15),.001,.16),0,1),(dec(rate(loud(rocks,.4,1),1.),.002,.07),.01,.45),(dec(rate(g(anv),1.8),.001,.05),.005,.12)),.5,.15),.75); save('deny',mix((dec(rate(g(DR+'other/ethnic/congo/muted/*.wav'),.8),.001,.08),0,1),(dec(rate(g(DR+'other/ethnic/congo/muted/*.wav'),.68),.001,.09),.12,1)),.55)
    save('card',wet(mix((dec(noise(.18,1800,8000),.05,.04),0,.25),(hp(74,.7,.7,.5),.04,.8),(hp(81,.7,.7,.5),.11,.7)),1.,.25),.6); save('merge',wet(mix((dec(g(mal),.001,.3),0,1),(hn(57,.6,.9,.4),.03,.6),(hn(62,.6,.9,.4),.03,.6),(tp(69,.5,.8,.3),.05,.35),*[(hp(n,.8,.8,.5),.04*k+.05,.4) for k,n in enumerate((62,69,74,81))]),1.4,.3),.8)
    save('count',wet(dec(rate(g(mal),.9),.001,.35),1.,.25),.8); save('start',wet(mix((g(gongs)[:int(3.5*SR)],0,.75),(dec(rate(g(bd),.9),.001,.6),0,1),(hn(50,1.6,1.,.7),.05,.7),(hn(57,1.6,1.,.7),.05,.6),(tb(38,1.6,1.,.7),.05,.6)),2.,.3),.9)
    fan=[(50,57,62,0,.20),(50,57,62,.24,.10),(50,57,62,.38,.22),(48,55,64,.64,.22),(50,57,66,.90,1.7)]; pal=[]
    for a,m,c,t,d in fan: pal+=[(tp(c+12,d,1.,.25),t,.55),(tp(c+7 if c!=66 else 74,d,1.,.25),t,.3),(hn(c,d,1.,.3),t,.6),(hn(m,d,1.,.3),t,.5),(tb(a-12,d,1.,.3),t,.55),(tb(a-5,d,1.,.3),t,.4)]
    save('win',wet(mix(*pal,(dec(rate(g(bd),1.),.001,.4),0,.8),(dec(rate(g(bd),1.),.001,.4),.38,.7),(dec(g(bd),.001,.7),.90,1.2),(g(crash)[:int(3*SR)],.90,.45),(cut(g('Percussion/Timpani/Rolls/*v[35]*.wav'),1.7,.8),.90,.5)),2.2,.33),.92,False)
    save('lose',wet(mix(*[(hn(n,d,.6,.4,.04),t,.6) for n,t,d in((57,0,.8),(56,.8,.8),(53,1.6,.8),(50,2.4,2.0))],*[(vc(n-12,d,.7,.5,.08),t,.7) for n,t,d in((50,0,1.6),(46,1.6,.8),(38,2.4,2.2))],(tb(38,2.,.6,.8,.05),2.4,.5),(dec(rate(g(bd),.8),.001,.8),2.4,1.),(g(gongs)[:int(3*SR)],2.4,.3)),2.4,.4),.85,False)
def shout(x,k=1.,drive=1.1): # people talking become people shouting: pitch bent, the mouth wide open (600 to 2800 Hz), pressed hard
    y=band(rate(x,k),230,5200); y=y+2.2*band(y,650,2900); e=np.sqrt(np.convolve((y**2).mean(1),np.ones(35280)/35280,'same'))[:,None]; return np.tanh(y/(np.maximum(e,np.percentile(e,20))*3.4)*drive)/np.tanh(drive)
def surge(n,seed,rate_=2.2,deep=.6): # voices rise and fall together, never evenly
    g=np.random.default_rng(seed); k=int(n/SR*rate_)+4; v=1-deep*g.random(k); return np.interp(np.arange(n)/SR*rate_,np.arange(k),v)[:,None]
def crowd():
    big=C+'360703_eguobyte_large-crowd-medium-distance-stereo.wav'; fest=C+'Festival_concert_people_crowd.ogg'; few=C+'211146_unfa_another-crowd.flac'; P='VSCO 1 Percussion/'; g=lambda p,i=0:nz(load(pick(p)[i%len(pick(p))])); anv='Percussion/Anvil*.wav'; brk=P+'varMetal/various/brake_f*.wav'; hand=P+'drums/other/ethnic/giant/hand/*hit_f*.wav'; seg=lambda p,a,l:load(p)[int(a*SR):int((a+l)*SR)]
    s=12.; f=1.5; n=int((s+f)*SR); lay=[]
    for q,(src,a,k,v) in enumerate(((big,3,.86,.55),(fest,8,.90,1.),(fest,30,1.02,.9))): y=shout(seg(src,a,17),k)[:n]; lay.append((y*surge(len(y),q+1,1.6,.8),0,v))
    far=[]; rg=np.random.default_rng(4)
    for q in range(46): x=g(anv if q%3 else brk,q); far.append((dec(band(rate(x,rg.uniform(1.1,2.1)),500,7000),.001,rg.uniform(.04,.12)),rg.uniform(0,s),rg.uniform(.3,1.)**2))
    for q in range(30): far.append((dec(rate(g(hand,q),rg.uniform(.8,1.4)),.002,.08),rg.uniform(0,s),rg.uniform(.2,.6)))
    x=mix(*lay); x=x/np.percentile(np.abs(x),99)*.8; m=wet(mix(*far),1.1,.7)[:n]; x[:len(m)]+=m*1.1; x=tilt(wet(x,1.2,.25)[:n],-10,4); a=int(f*SR); r=np.linspace(0,1,a)[:,None]; x[:a]=x[:a]*np.sqrt(r)+x[n-a:n]*np.sqrt(1-r); x=x[:n-a]; save('din',np.tanh(x/np.percentile(np.abs(x),99.9)*1.1),.8,True,True)
    s=3.6; n=int(s*SR); t=np.arange(n)/SR; lay=[]
    for q,(src,a,k) in enumerate(((fest,14,1.1),(fest,40,.94),(fest,27,1.2))): y=shout(seg(src,a,5),k,1.5)[:n]; rise=.10+.05*q; lay.append((y*(np.minimum(t/rise,1)**1.4*np.exp(-np.maximum(t-1.3,0)/.75)*(1+.35*np.sin(2*np.pi*(1.9+.07*q)*t+q)*np.minimum(t,1)))[:,None],.03*q,1.))
    save('cheer',wet(mix(*lay,*[(dec(band(rate(g(anv,q),1.4+.1*q),500,6000),.001,.07),.45+.31*q,.5) for q in range(7)]),1.3,.18),.85)
    s=1.9; n=int(s*SR); t=np.arange(n)/SR; w=2*np.pi*np.cumsum(118*(1+.35*np.exp(-t*3))*(1-.22*np.minimum(t/s,1)))/SR; rg=np.random.default_rng(8); jit=np.interp(t*34,np.arange(80),rg.normal(size=80))
    throat=sum(np.sin(w*k+.12*jit*k**.5)/k**.55 for k in range(1,26))*(1+.75*np.sign(np.sin(w*.5))*.5+.15*jit); y=np.repeat(throat[:,None],2,1); y=1.6*band(y,380,950)+1.1*band(y,1100,2100)+.4*band(y,90,300); y=y/np.abs(y).max()+.18*nz(shout(seg(fest,20,4),.45,1.2)[:n])+.03*noise(s,500,3800)[:n]*(1+.6*jit[:,None])
    save('roar',wet(mix((np.tanh(y*1.1)*(np.minimum(t/.09,1)*np.exp(-np.maximum(t-.75,0)/.36))[:,None],0,1.),(dec(rate(g('Percussion/Gong*.wav') if glob.glob(V+'Percussion/Gong*.wav') else g(P+'drums/bass/bdrum*fff*.wav'),.8),.002,.5),0,.4)),1.5,.16),.9)
def variety():
    """Four more of each blow that is heard all the time: other drums, other metal, other distances, and a voice in some of the falls."""
    P='VSCO 1 Percussion/'; g=lambda p,i=0:nz(load(pick(p)[i%len(pick(p))])); DR=P+'drums/'; hand=DR+'other/ethnic/giant/hand/*hit_f*.wav'; mal=DR+'other/ethnic/giant/mallet/*hit_f*.wav'; anv='Percussion/Anvil*.wav'; brk=P+'varMetal/various/brake_f*.wav'; tri=P+'varMetal/triangle/1/*mf*.wav'; cab=P+'varMetal/various/cabasa_[1-6].wav'; slap=P+'varWood/slapstick[23].wav'; crash='Percussion/cymbal-crash1_ff*.wav'
    rocks=C+'Assorted_gravel_rock_and_stones.ogg'; snap=C+'Bones_breaking_wood_fire_ice_crackling.ogg'; vs=Ins('Strings/Violin Section/Spic/*.wav'); few=load(C+'211146_unfa_another-crowd.flac'); few=few[:60*SR]; e=np.convolve((band(few,300,3000)**2).mean(1),np.ones(int(.35*SR)),'valid'); at=[]
    while len(at)<4: k=int(np.argmax(e)); at.append(k); e[max(0,k-SR):k+SR]=0 # the four loudest moments, a second or more apart
    for i in range(3,7):
        k=(.84,.95,1.07,1.2)[i-3]
        save(f'bow{i}',mix((dec(rate(g(slap,i),1.6*k),.001,.02),0,.5),(dec(band(vs(60+3*(i-3),.25,.9),220,6500),.001,.045+.01*(i%2)),.003,.8),(dec(noise(.3,700*k,4600),.04+.02*(i%2),.06),.014,.7),(dec(g(cab,i),.001,.02),.0,.2)),.6)
        save(f'hit{i}',mix((dec(rate(g(hand,i+1),1.1*k),.001,.08),0,1),(dec(rate(loud(snap,.3,i),1.2*k),.001,.05),.004,.45),(dec(rate(g(slap,i),.9*k),.001,.03),.0,.4),(dec(noise(.2,300,2400),.001,.03),0,.35))[:int(.3*SR)],.65)
        a=[g(brk,1),g(anv,1),g(brk,2),g(anv,2)][i-3]; scrape=dec(band(rate(g(crash,i),1.9*k),1800,9000),.03,.09)
        save(f'clang{i}',wet(mix((dec(rate(a,(1.35,1.75,2.2,1.45)[i-3]),.0005,(.09,.16,.07,.20)[i-3]),0,.85),(dec(rate(g(tri,i),1.1+.25*(i-3)),.0005,.08),.006,.3),(scrape,.02,.30 if i%2 else .55)),.45,.15),.6)
        v=few[at[i-3]:at[i-3]+int(1.6*SR)]; voice=dec(shout(v,(.80,.88,.94,.74)[i-3],1.3)[:int(.5*SR)],.03,.13)
        save(f'fall{i}',mix((nz(voice),0,.55),(dec(rate(g(hand,i),.7*k),.002,.11),.12,1),(dec(rate(loud(rocks,.4,i),1.),.01,.10),.13,.55),(dec(rate(g(anv,i),2.),.001,.04),.16,.10 if i%2 else .2)),.36)
def march(): # an army on the road: many boots a little out of step, leather and mail over them. Tails wrap round, so the loop has no seam
    global rng
    rng=np.random.default_rng(31); rocks=load(C+'Assorted_gravel_rock_and_stones.ogg'); e=(band(rocks,200,7000)**2).mean(1); w=int(.05*SR); m=np.sqrt(np.convolve(e,np.ones(w)/w,'same')); at=[]
    for i in np.argsort(-m[::w//2])*(w//2): # the liveliest crunches, no two from the same moment
        if m[i]<m.max()*.9 and SR//4<i<len(m)-SR//2 and all(abs(i-q)>int(.16*SR) for q in at): at.append(i)
        if len(at)==48: break
    boots=[nz(dec(band(rocks[i-int(.02*SR):i+int(.13*SR)],140,4200),.012,.035)) for i in at]; drums=[nz(dec(band(load(p)[:int(.16*SR)],45,260),.004,.05)) for p in pick('VSCO 1 Percussion/drums/other/ethnic/giant/hand/*hit_f*.wav')[:6]]; mail=[nz(dec(band(rate(load(p),1.9)[:int(.12*SR)],2600,9000),.004,.030)) for p in pick('VSCO 1 Percussion/varMetal/various/brake_f*.wav')[:6]]
    beat=.52; n=int(12*beat*SR); o=np.zeros((n,2))
    def put(x,t,v):
        i=(int(t*SR)+np.arange(len(x)))%n; pan=rng.uniform(-.7,.7); o[i]+=x*v*np.array([np.sqrt(.5-.5*pan),np.sqrt(.5+.5*pan)])
    for b in range(12):
        for q in range(20): put(rate(boots[rng.integers(len(boots))],rng.uniform(.72,1.05)),b*beat+rng.normal(0,.038),rng.uniform(.25,1.)*(1. if b%2 else .85))
        for q in range(5): put(rate(drums[rng.integers(len(drums))],rng.uniform(.8,1.1)),b*beat+rng.normal(0,.022),rng.uniform(.5,.9))
        for q in range(6): put(rate(mail[rng.integers(len(mail))],rng.uniform(.9,1.5)),(b+rng.uniform(0,1))*beat,rng.uniform(.02,.07))
    save('march',np.tanh(tilt(np.concatenate([o,o,o]),-3,2)[n:2*n]/np.percentile(np.abs(o),99.8)*1.2),.8,True,True)
if WHAT in('','music'): music()
if WHAT in('','more'): more()
if WHAT in('','crowd'): crowd()
if WHAT in('','sfx'): sfx()
if WHAT in('','variety'): variety()
if WHAT in('','march'): march()
def rainfall(): # rain on leaves, earth and mail: a soft hiss that comes and goes, and single near drops. No recording is used
    global rng
    rng=np.random.default_rng(77); n=9*SR; f=np.fft.rfftfreq(n,1/SR); g=1/(1+(500/np.maximum(f,1))**3)*1/(1+(f/6500)**2)/np.sqrt(1+f/1800); o=np.stack([np.fft.irfft(np.fft.rfft(rng.normal(size=n))*g,n) for _ in 'lr'],1); t=np.arange(n)/n*2*np.pi
    o=o/o.std()*.16*(1+.22*np.sin(t+1)+.12*np.sin(3*t))[:,None]
    for k in range(1500): # each drop is a click that rings for a moment; louder ones are rarer
        m=int(.018*SR); q=np.arange(m)/SR; h=rng.uniform(1400,5200); x=np.sin(2*np.pi*(h+rng.uniform(-9000,9000)*q)*q)*np.exp(-q/rng.uniform(.0012,.0045)); p=rng.uniform(-.8,.8); i=(rng.integers(n)+np.arange(m))%n; o[i]+=x[:,None]*(rng.pareto(2.6)*.10)*np.array([np.sqrt(.5-.5*p),np.sqrt(.5+.5*p)])
    save('rain',np.tanh(o*1.4),.7,True,True)
if WHAT in('','rain'): rainfall()
def thunder(): # far off: a dull crack smeared by the hills, then rolls that overtake each other. Built from noise, no recording
    global rng
    rng=np.random.default_rng(404); n=int(4.6*SR); t=np.arange(n)/SR; o=np.zeros((n,2))
    for k,(a,d,g,hi) in enumerate(((0,.35,.8,900),(.18,.9,1.,420),(.75,1.1,.75,300),(1.5,1.3,.55,240),(2.2,1.2,.35,200))):
        x=band(rng.normal(size=(n,2)),38,hi); e=np.where(t>a,np.minimum((t-a)/(.03+.12*(k>0)),1)*np.exp(-np.maximum(t-a,0)/d),0); w=1+.45*np.sin(2*np.pi*(5.3+k)*t+k*2); o+=x/x.std()*(e*w)[:,None]*g
    save('thunder',np.tanh(tilt(o,-4,3)/np.abs(o).max()*2.2),.85)
if WHAT in('','thunder'): thunder()
def blows(): # two more of each skill, from other drums, other fire and other sparks, so that no skill sounds the same twice running
    global rng
    P='VSCO 1 Percussion/'; g=lambda p,i=0:nz(load(pick(p)[i%len(pick(p))])); DR=P+'drums/'; bd=DR+'bass/bdrum*fff*.wav'; mal=DR+'other/ethnic/giant/mallet/*hit_f*.wav'; anv='Percussion/Anvil*.wav'; tri=P+'varMetal/triangle/1/*mf*.wav'; tree=P+'varMetal/various/bell_tree_scrape*.wav'; crash='Percussion/cymbal-crash1_ff*.wav'; roll=DR+'bass/bdrum_roll_short*.wav'
    rocks=C+'Assorted_gravel_rock_and_stones.ogg'; snap=C+'Bones_breaking_wood_fire_ice_crackling.ogg'; blaze=C+'Dry_grass_burning_in_open_fireplace.ogg'; crackle=C+'Fire_Crackle.wav'; hp=Ins('Strings/Harp/*.wav')
    for i in (1,2):
        rng=np.random.default_rng(600+i); k=(.90,1.12)[i-1]
        save(f'slam{i}',wet(mix((dec(rate(g(bd,i),1.05*k),.001,.30),0,1),(dec(rate(g(mal,i),.8*k),.001,.2),.008*i,.8),(dec(rate(loud(rocks,.8,2+i),.85*k),.004,.20),.02,.95)),.9,.22),.9)
        save(f'sweep{i}',mix((dec(band(noise(.5,350,3200),300*k,3000*k),.12+.04*i,.09),0,1),(dec(rate(g(anv,i),1.35*k),.001,.14),.18+.03*i,.45),(dec(rate(g(crash,i),1.2*k),.001,.12),.18+.03*i,.35)),.75)
        z=noise(.6,600,11000)*(np.convolve(rng.random(int(.6*SR))>.9965,np.ones(40+40*i),'same')[:,None]); again=dec(noise(.3,400,9000),.0005,.02)
        save(f'zap{i}',wet(mix((dec(nz(z),.0005,.08+.03*i),0,1),(dec(noise(.4,300,9000),.0005,.03),0,1.),(again,.07+.05*i,.6),(dec(rate(g(roll,i),1.1*k),.02,.55),.05,.65),(dec(rate(g(bd,i),1.3*k),.001,.2),0,.8)),1.1,.25),.85)
        save(f'fire{i}',mix((dec(noise(.8,90,1500),.04+.03*i,.20),0,1),(cut(loud(blaze,1.3,i),1.3,.7,.02),0,.75),(cut(loud(crackle,1.3,1+i),1.3,.7,.02),.05,.6),(dec(rate(g(bd,i),1.2*k),.001,.15),0,.6)),.8)
        save(f'ice{i}',wet(mix(*[(dec(rate(g(tri,q+i),r*k),.001,.20),t,v) for q,(r,t,v) in enumerate(((1.7,0,.7),(2.2,.03*i,.6),(1.9,.11,.4)))],(dec(rate(loud(snap,.6,4+i),1.9*k),.001,.12),0,1.),(dec(band(g(tree,i),2500,16000),.01,.22),.05,.4)),1.,.28),.65)
        save(f'arcane{i}',wet(mix((cut(dec(rate(g(crash,i),1.8*k),.001,.12)[:int(.22*SR)][::-1],.22,.01),0,.45),(dec(rate(g(tree,1+i),1.1*k),.001,.3),.18,.6),(hp((69,77)[i-1],.6,.8,.4),.18,.7),(hp((76,84)[i-1],.6,.8,.4),.21,.6),(dec(rate(g(mal,i),1.6*k),.001,.1),.18,.6)),1.4,.4),.65)
if WHAT in('','blows'): blows()
def air(): # the field when nobody fights: wind through leaves by day; softer wind and crickets by night. Built from noise and tones, no recording
    n=10*SR; f=np.fft.rfftfreq(n,1/SR); t=np.arange(n)/SR; turn=2*np.pi/10 # every slow movement fits the loop a whole number of times
    def wind(seed,lo,hi): r=np.random.default_rng(seed); g=1/(1+(lo/np.maximum(f,1))**3)/(1+(f/hi)**2)/np.sqrt(1+f/400); x=np.stack([np.fft.irfft(np.fft.rfft(r.normal(size=n))*g,n) for _ in 'lr'],1); return x/x.std()
    gust=.45+.30*np.sin(turn*t+.6)+.18*np.sin(turn*3*t+2.)+.07*np.sin(turn*7*t); low=wind(11,140,900)*gust[:,None]; leaf=wind(12,1500,6500)*(np.clip(gust,0,None)**2)[:,None]
    save('air',np.tanh((low*.16+leaf*.13)*1.2),.6,True,True)
    r=np.random.default_rng(21); o=low*.10
    for q in range(7): # each cricket has its own pitch, pace and place; a chirp is three or four quick strokes
        h=r.uniform(3900,4700); far=r.uniform(.15,1.)**1.5; m=int(r.integers(11,18)); off=r.uniform(0,10)
        for c in range(m):
            for s in range(int(r.integers(3,5))): d=int(.017*SR); u=np.arange(d)/SR; i=(int((off+c*10/m+s*.026+r.normal(0,.006))*SR)+np.arange(d))%n; o[i]+=(np.sin(2*np.pi*h*u)*np.sin(np.pi*np.arange(d)/d)**2)[:,None]*.05*far
    save('night',np.tanh(o*1.2),.5,True,True)
if WHAT in('','air'): air()
