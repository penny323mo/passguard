"""The music of the Three Kingdoms campaign and of the title: our own tunes on zither, two-stringed fiddle, bamboo flute and great drums, over recorded strings and brass (VSCO 2 CE, CC0).
The zither, fiddle and flute are played by sums here, not from recordings. $PY saga_music.py <source-assets/audio> <outdir>"""
import sys,os; D=os.path.dirname(os.path.abspath(__file__)); s0=open(D+'/orchestra.py').read(); exec(s0[:s0.index('def music():')]); OUT=O
def stereo(x): return np.repeat(x[:,None],2,1)
def peaks(f,ps): return sum(a*np.exp(-((np.log2(np.maximum(f,20)/c))/w)**2) for c,a,w in ps)
def pluck(n,d,hard=.8,bend=0.,dark=.5,ring=1.): # a string let go: what goes round the string loses a little of its edge each time
    f=440*2**((n-69)/12); P=max(8,int(SR/f)); m=int((d+.3)*SR/P)+2; r=np.random.default_rng(int(n*100+hard*977)); e=r.uniform(-1,1,P); k=np.fft.rfft(e); h=np.arange(len(k)); k*=np.abs(np.sin(np.pi*h*.13))*np.exp(-h*f/(2200+7000*hard)); k[0]=0
    w=2*np.pi*h/P; loss=(1-dark*.5*(1-np.cos(w)))*(.001**(1/(f*(2.6+2.2*(60/max(n,40))**2)*ring))); g=np.cumprod(np.vstack([np.ones(len(h)),np.tile(loss,(m-1,1))]),0); y=np.fft.irfft(k*g,P,axis=1).reshape(-1)
    t=np.arange(len(y)); pr=f*P/SR; cents=bend*100*np.exp(-t/SR*6)+3*np.sin(2*np.pi*5*t/SR)*np.minimum(1,t/SR*2); pos=np.cumsum(pr*2**(cents/1200)); pos=pos[pos<len(y)-2]; i=pos.astype(int); q=pos-i; y=y[i]*(1-q)+y[i+1]*q
    c=np.zeros(len(y)); a=int(.006*SR); c[:a]=r.normal(size=a)*np.linspace(1,0,a)**2*.25*hard; y=y/np.abs(y).max()+c; X=np.fft.rfft(y); fr=np.fft.rfftfreq(len(y),1/SR); y=np.fft.irfft(X*(.55+peaks(fr,((210,.9,.5),(430,.7,.4),(1150,.5,.5),(3200,.45,.8)))),len(y)); y*=np.minimum(1,(len(y)-np.arange(len(y)))/(.08*SR)); return stereo(nz(y)*(.35+.65*hard))
def line(ns,b,glide,vib,late=.18): # a phrase on one breath or one bow: (beat, note, beats, loudness) -> pitch and loudness from instant to instant
    T=max(s+d for s,_,d,_ in ns)*b+.5; N=int(T*SR); p=np.full(N,float(ns[0][1])); a=np.zeros(N); t=np.arange(N)/SR
    for j,(s,n,d,v) in enumerate(ns):
        i0=int(s*b*SR); i1=int((s+d)*b*SR); u=np.maximum(0,t[i0:]-s*b); was=p[max(0,i0-1)] if j and s*b-(ns[j-1][0]+ns[j-1][2])*b<.06 else n-.7; gl=glide*(1+.5*(abs(n-was)>4)); p[i0:]=n+(was-n)*np.exp(-(u/gl)**1.6); p[i0:]+=vib*np.clip((u-late)/.35,0,1)*np.sin(2*np.pi*(5.6+.3*np.sin(u))*u)
        e=np.clip((t[i0:i1]-s*b)/.07,0,1)*(.72+.28*np.sin(np.pi*np.linspace(0,1,i1-i0)**.8)); a[i0:i1]=np.maximum(a[i0:i1],e*v)
    k=int(.035*SR); a=np.convolve(a,np.hanning(k)/np.hanning(k).sum(),'same'); f=440*2**((p-69)/12); return f,a,2*np.pi*np.cumsum(f)/SR
def fiddle(ns,b): # silk-dark below, a voice-like peak in the nose, rosin on the string
    f,a,ph=line(ns,b,.055,.34); y=np.zeros(len(f))
    for h in range(1,26):
        fh=f*h; y+=np.sin(ph*h+h*h*.7)/h**.85*(.10+peaks(fh,((620,1.0,.55),(1250,.75,.35),(2700,.55,.40),(4200,.16,.35))))*(fh<13000)*(.55+.45*a if h<4 else a**.6)
    r=np.random.default_rng(3).normal(size=len(f)); r=band(stereo(r),1400,6000)[:,0]; return stereo((y+r*.030*(1+.5*np.sin(ph)))*a)
def bamboo(ns,b): # the thin skin over the side hole buzzes along with every second overtone
    f,a,ph=line(ns,b,.030,.22,.25); y=np.zeros(len(f)); trem=1+.10*np.sin(2*np.pi*5.2*np.arange(len(f))/SR)
    for h,g in enumerate((1.,.62,.50,.30,.26,.13,.10,.06,.045,.03),1): y+=np.sin(ph*h+h)*g*a**(.7+.10*h)
    r=band(stereo(np.random.default_rng(5).normal(size=len(f))),900,5200)[:,0]; return stereo((np.tanh(y*.9)+.05*r*(1+.6*np.sin(ph)))*a*trem)
def finish(t,name,peak,shape,lufs): # bottom from the drums, air from the strings, the middle left open for the battle
    F=lambda q:np.fft.rfft(q,t.n,axis=0); w=lambda b:sum(np.pad(b[i*t.n:(i+1)*t.n],((0,max(0,t.n-len(b[i*t.n:(i+1)*t.n]))),(0,0))) for i in range(3)); u=np.arange(t.n)/t.n; g=10**(np.interp(u,[a for a,_ in shape],[b for _,b in shape])/20)[:,None]
    dry,send=w(t.dry)*g,w(t.send)*g; f=np.fft.rfftfreq(t.n,1/SR); y=dry+1.35*np.fft.irfft(F(send)*F(hall(3.4,8)[:t.n])*(1/(1+(170/np.maximum(f,1))**4))[:,None],t.n,axis=0); # the room does not hold the low notes
    X=np.fft.rfft(y,axis=0); db=6.0/(1+(f/120)**4)-3.5*np.exp(-(np.log2(np.maximum(f,1)/480)/.9)**2)+6.0/(1+(2600/np.maximum(f,1))**2); hp=1/(1+(32/np.maximum(f,1))**6); y=np.fft.irfft(X*(hp*10**(db/20))[:,None],t.n,axis=0); save_ogg(name,y,lufs)
def loudness(p): r=subprocess.run(['ffmpeg','-hide_banner','-i',p,'-af','ebur128=framelog=quiet','-f','null','-'],capture_output=True,text=True).stderr; return float(re.findall(r'I:\s+(-?[\d.]+) LUFS',r)[-1])
def save_ogg(name,y,lufs):
    tmp=f'{OUT}/_{name}.wav'
    def put(z): p=(np.clip(z,-1,1)*32767).astype('<i2'); w=wave.open(tmp,'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(p.tobytes()); w.close()
    y=y/np.abs(y).max()*.9; put(y); y=y*10**((lufs-loudness(tmp))/20); y=np.where(np.abs(y)>.7,np.sign(y)*(.7+.28*np.tanh((np.abs(y)-.7)/.28)),y); put(y); print(name,round(len(y)/SR,1),'s',loudness(tmp),'LUFS',flush=True)
ROOT=50; S=[0,3,5,7,10] # re, with the five tones of the yu mode: d f g a c
def deg(k): return ROOT+12*(k//5)+S[k%5]
vln=Many(Ins('Strings/Violin Section/susVib/*.wav')); vla=Many(Ins('Strings/Viola Section/susvib/*.wav')); vc=Many(Ins('Strings/Cello Section/susvib/*.wav')); cb=Ins('Strings/Solo Contrabass/SusVib/*.wav'); vcs=Ins('Strings/Cello Section/spic/*.wav'); cbs=Ins('Strings/Solo Contrabass/Spic/*.wav'); hn=Many(Ins('Brass/F Horn/sus/*.wav')); tb=Ins('Brass/Tenor Trombone/sus/*.wav')
P='VSCO 1 Percussion/drums/'; big=[load(p) for p in pick(P+'bass/bdrum_f*_1.wav')+pick(P+'bass/bdrum3_fff*.wav')]; tai=[load(p) for p in pick(P+'other/ethnic/giant/sticks/*_f_*.wav')+pick(P+'other/ethnic/giant/mallet/*_f*.wav')]; rim=[load(p) for p in pick('VSCO 1 Percussion/varWood/wood_click_f*.wav')+pick('VSCO 1 Percussion/varWood/claves_mf*.wav')]; gong=[load(p) for p in pick('VSCO 1 Percussion/varMetal/Gong/*.wav')]
one=lambda l:nz(l[rng.integers(len(l))])
def dagu(v=1.,k=.82,s=2.2): x=cut(rate(one(tai),k*(1+rng.normal()*.012)),s,.9); return mix((nz(x),0,1.),(nz(cut(rate(one(big),.9),s,.9)),0,.75))*v
def gu(v): return cut(rate(one(tai),1.55+rng.normal()*.03),.5,.25)*v
def zheng(t,at,ks,step,v,pan=-.35,d=2.6): [t.put(pluck(deg(k),d,min(1,v+.15)),at+i*step,.50*v,pan+.05*(i%3),.45) for i,k in enumerate(ks)]
def tune(t,fn,ns,at,b,v,pan,far): x=fn(ns,b); t.put(nz(x),at,v,pan,far)
# our own tune: it climbs from the deep string, hangs upon the sixth step and comes home; eight bars
A=[(0,5,1.5,.8),(1.5,7,.5,.7),(2,8,2,.95),(4,7,1,.75),(5,6,.5,.7),(5.5,5,.5,.7),(6,4,2,.85),(8,5,1,.8),(9,7,1,.85),(10,9,1.5,1.),(11.5,10,.5,.9),(12,8,3.4,.95)]
B=[(16,10,1.5,1.),(17.5,9,.5,.85),(18,8,1,.9),(19,7,1,.85),(20,9,1.5,.95),(21.5,8,.5,.8),(22,7,2,.85),(24,5,1,.75),(25,6,.5,.7),(25.5,7,.5,.75),(26,8,1,.9),(27,6,1,.8),(28,5,3.5,.9)]
notes=lambda m,up=0,off=0:[(s-off,deg(k)+up,d*.985,v) for s,k,d,v in m]
CH=[(0,(0,7,12)),(0,(0,7,12)),(-2,(0,7,12)),(-5,(0,7,12)),(3,(0,7,12)),(-2,(0,7,12)),(-5,(0,5,12)),(0,(0,7,12))]
def field(): # the land before the battle: wide, unhurried, a drum far off.  72 to the minute, 28 bars
    b=60/72; t=Track(28*4*b)
    for bar in range(28):
        if bar==19: continue # everything stops and the tune is left alone
        r,c=CH[bar%8]; at=bar*4*b; sec=0 if bar<4 else 1+(bar-4)//8; t.put(cb(ROOT-24+r,4*b+.6,.5,.7,.35),at,.62,.1,.35); t.put(vc(ROOT-12+r,4*b+.5,.4,.7,.5),at,.28 if sec<2 else .38,-.1,.5)
        if sec>0: [t.put(vla(ROOT+r+q,4*b+.5,.28+.08*sec,.8,.7),at,.13+.02*sec,.3,.6) for q in c[1:]]
        if sec>1: t.put(vln(ROOT+12+r+(7 if bar%2 else 12),4*b+.6,.3,.8,.7),at,.11+.04*(sec-2),-.4,.7)
        for q,v in ((0,1.),(2.5,.35)) if bar%2==0 else ((0,.55),(3,.3),(3.5,.42)): t.put(dagu(v,.74,3.),at+q*b,.78 if sec!=0 else .5,0,.6)
        base={0:0,-2:-1,-5:-2,3:1}[r]
        for i,k in enumerate((0,2,5,7,5,8,7,5) if bar%2==0 else (0,3,5,6,8,6,5,3)): t.put(pluck(deg(base+k),2.4,.45+.25*(i%4==0),.0),at+i*b/2,.30 if i%4 else .42,-.4+.1*(i%3),.5)
        if bar%8==3: zheng(t,at+2.5*b,range(14,2,-1),.055,.55,-.2,1.8)
        if bar in(0,12,20): t.put(cut(rate(one(gong),.8),6,3.),at,.20,.2,.8)
    tune(t,fiddle,notes(A),4*4*b,b,.66,-.15,.65); tune(t,fiddle,notes(B,0,16),8*4*b,b,.66,-.15,.65)
    tune(t,bamboo,notes(A,12),12*4*b,b,.40,.30,.85); tune(t,bamboo,notes(B,12,16),16*4*b,b,.42,.30,.85); tune(t,fiddle,[(0,deg(3),7,.5),(8,deg(4),7,.55),(16,deg(3),7,.55),(24,deg(5),7,.6)],12*4*b,b,.34,-.3,.7)
    tune(t,fiddle,notes(A),20*4*b,b,.62,-.2,.6); tune(t,fiddle,notes(B,0,16),24*4*b,b,.62,-.2,.6); tune(t,bamboo,notes(A,12),20*4*b,b,.24,.35,.9); [t.put(hn(deg(k)-12,d*b,.45,.3,.06),(80+s)*b,.26,.3,.8) for s,k,d,v in A+B]
    finish(t,'music_field',.9,((0,-5),(.14,-2),(.43,-1),(.5,-1.5),(.72,0),(.95,0),(1,-5)),-17.)
def war(): # two armies meet: 104 to the minute, 40 bars
    b=60/104; t=Track(40*4*b); ost=(0,0,2,0,3,0,2,-1)
    for bar in range(40):
        if bar==23: [t.put(dagu(.3+.055*i,.85,1.2),(bar*4+2+i/6)*b,.8,(-1)**i*.3,.45) for i in range(12)]; continue
        r,c=CH[bar%8]; at=bar*4*b; sec=bar//8; calm=sec==2; full=sec in(1,3,4); base={0:0,-2:-1,-5:-2,3:1}[r]
        for q,v in ((0,1.),(.75,.5),(1.5,.8),(2.5,.55),(3,.85),(3.5,.6)) if not calm else ((0,1.),(3,.4),(3.5,.55)): t.put(dagu(v,.80 if q else .72,2.),at+q*b,.92,0,.45)
        if not calm:
            for i in range(16):
                v=(.9,.25,.45,.35,.7,.25,.55,.4)[i%8]; t.put(gu(v),at+i*b/4,.30,.4 if i%2 else -.4,.35)
            for q in(1,3): t.put(cut(one(rim),.3,.1),at+q*b,.16,.25,.5)
        if bar%8==7: [t.put(dagu(.35+.05*i,.85,1.2),at+(2+i/6)*b,.8,(-1)**i*.3,.45) for i in range(12)]
        for i in range(8): k=ost[i]; n=deg(base+k)-12; t.put(vcs(n,.2,.9 if i%4==0 else .6),at+i*b/2,.44 if not calm else .2,-.25,.25); t.put(cbs(n-12,.24,.9),at+i*b/2,.62 if i%2==0 else .34,.2,.2)
        for i in range(16): # the plucked strings drive it on
            if calm and i%2: continue
            k=(5,5,7,5,8,5,7,6,5,5,7,8,10,8,7,6)[i]; t.put(pluck(deg(base+k),.9,.95 if i%4==0 else .6,.25 if i%8==4 else 0,.35,.5),at+i*b/4,.34 if i%4==0 else .22,.35,.3)
        t.put(cb(ROOT-24+r,4*b,.7,.3,.08),at,.50,0,.3); [t.put(vla(ROOT+r+q,4*b,.5,.3,.12),at,.14,.3,.5) for q in c]
        if full: t.put(tb(ROOT-12+r,3.7*b,.85),at,.26,.35,.5); t.put(tb(ROOT-12+r+7,3.7*b,.8),at,.17,.45,.5)
        if sec==4: [t.put(vln(ROOT+12+r+q,4*b,.7,.3,.08),at,.17,-.4,.5) for q in(7,12)]
        if bar%8==0: t.put(cut(rate(one(gong),.9),5,2.5),at,.34 if not calm else .2,-.2,.7)
        if bar%8==3 and full: zheng(t,at+3*b,range(3,17),.038,.8,-.1,1.)
    def horns(m,at,v): [t.put(hn(deg(k)-(0 if k<9 else 12),d*b,.9,.2,.03),at+s*b,v,-.35,.6) for s,k,d,_ in m]
    horns(A,8*4*b,.50); horns([(s-16,k,d,v) for s,k,d,v in B],12*4*b,.50); tune(t,fiddle,notes(A),16*4*b,b,.72,-.1,.6); tune(t,fiddle,notes(B,0,16),20*4*b,b,.72,-.1,.6)
    for s in(24,32): horns(A,s*4*b,.44); tune(t,fiddle,notes(A,12),s*4*b,b,.34,.1,.5); horns([(q-16,k,d,v) for q,k,d,v in B],(s+4)*4*b,.44); tune(t,bamboo if s==32 else fiddle,notes(B,12,16),(s+4)*4*b,b,.34,.1,.5)
    finish(t,'music_war',.9,((0,-3),(.19,-1.5),(.2,0),(.39,0),(.41,-4),(.58,-2),(.6,0),(.8,1),(.97,1.5),(1,-3)),-15.)
def title(): # the same tune as a procession: 80 to the minute, 32 bars
    b=60/80; t=Track(32*4*b)
    for bar in range(32):
        if bar==15: [t.put(dagu(v,.74,2.),(bar*4+q)*b,.8,0,.5) for q,v in ((2,.4),(3,.6),(3.5,.8))]; continue
        r,c=CH[bar%8]; at=bar*4*b; sec=bar//8; base={0:0,-2:-1,-5:-2,3:1}[r]; t.put(cb(ROOT-24+r,4*b+.5,.6,.5,.2),at,.60,0,.35); t.put(vc(ROOT-12+r,4*b+.4,.5,.5,.3),at,.36,-.1,.5); [t.put(vla(ROOT+r+q,4*b+.4,.3+.12*sec,.6,.4),at,.13+.03*sec,.3,.6) for q in c[1:]]
        for q,v in ((0,1.),(2,.5),(3,.35),(3.5,.5)) if sec else ((0,.9),): t.put(dagu(v,.74,2.8),at+q*b,.85,0,.55)
        if sec>1: [t.put(gu((.7,.3,.5,.35)[i%4]),at+i*b/2,.22,.4 if i%2 else -.4,.4) for i in range(8)]; t.put(tb(ROOT-12+r,3.8*b,.6),at,.20,.4,.5)
        if sec>1: [t.put(vln(ROOT+12+r+q,4*b+.4,.5,.5,.3),at,.12,-.4,.6) for q in(7,12)]
        for i,k in enumerate((0,2,5,7,8,7,5,2)): t.put(pluck(deg(base+k),2.2,.5+.3*(i%4==0)),at+i*b/2,.30 if i%4 else .42,-.35,.5)
        if bar%8==7: zheng(t,at+2.6*b,range(2,16),.05,.6,-.2,1.6)
        if bar%8==0: t.put(cut(rate(one(gong),.8),6,3.),at,.26,.2,.8)
    tune(t,bamboo,notes(A,12),0,b,.38,.2,.9); tune(t,bamboo,notes(B,12,16),16*b,b,.40,.2,.9); tune(t,fiddle,notes(A),32*b,b,.68,-.15,.6); tune(t,fiddle,notes(B,0,16),48*b,b,.68,-.15,.6)
    for s in(64,96): [t.put(hn(deg(k)-(0 if k<9 else 12),d*b,.75,.25,.04),(s+q)*b,.44,-.3,.7) for q,k,d,v in A+B]; tune(t,fiddle,notes(A+B,12 if s==96 else 0),s*b,b,.40,.15,.6)
    finish(t,'music_title',.9,((0,-5),(.24,-2),(.25,-1),(.49,-1),(.5,0),(.97,1),(1,-5)),-16.)
# ---- what lies under a battle, each layer by itself so that the game can raise and lower it
def bed(name,x,n,lufs): a=len(x)-n; r=np.linspace(0,1,a)[:,None]; x=x.copy(); x[:a]=x[:a]*np.sqrt(r)+x[n:n+a]*np.sqrt(1-r); save_ogg(name,x[:n],lufs)
def drums(): # great drums behind the lines: 88 to the minute, eight bars, never twice the same
    b=60/88; t=Track(32*b)
    for bar in range(8):
        for q,v in (((0,1.),(1.5,.45),(2,.8),(3,.5),(3.5,.65)),((0,1.),(.5,.4),(2,.8),(2.75,.4),(3.25,.6)))[bar%2]: t.put(dagu(v*rng.uniform(.85,1.),.76,2.4),(bar*4+q)*b,.8,-.2 if q%1 else .15,.8)
    for i in range(10): t.put(dagu(.25+.05*i,.9,1.2),(30+i/5)*b,.7,(-1)**i*.3,.8)
    finish(t,'bed_drums',.9,((0,0),(1,0)),-20.)
def hooves(): # many horses: one recorded gallop laid over itself at other speeds and distances
    h=band(load(C+'Six_Horses_Galloping_By.ogg'),60,6000); e=np.convolve((h**2).mean(1),np.ones(SR*3)/SR/3,'same'); c=int(np.argmax(e)); k=int(2.6*SR); src=h[max(0,c-k):c+k]; n=int(9*SR); N=n+int(1.2*SR); o=np.zeros((N+8*SR,2)); g=np.random.default_rng(6)
    for q in range(16): x=rate(src,g.uniform(.82,1.18)); x=x*np.hanning(len(x))[:,None]; p=g.uniform(-.7,.7); a=int(q/16*N); x=x*np.array([1-p*.5,1+p*.5])*g.uniform(.5,1.); o[a:a+len(x)]+=x
    o[:8*SR]+=o[N:]; bed('bed_hooves',o[:N],n,-20.)
def flags(): # heavy silk on poles: gusts that fill it, and the edge that cracks
    n=int(11*SR); N=n+int(1.5*SR); g=np.random.default_rng(9); o=np.zeros((N+2*SR,2))
    for f in range(6):
        pan=g.uniform(-.8,.8); far=g.uniform(.35,1.); at=g.uniform(0,.5)
        while at<N/SR:
            d=g.uniform(.05,.16); m=int(d*SR); x=band(stereo(g.normal(size=m+800)),140,g.uniform(900,3200))[:m]*(np.linspace(0,1,m)**g.uniform(.3,1.5)*np.linspace(1,0,m)**1.2)[:,None]; i=int(at*SR); gust=.35+.65*(.5+.5*np.sin(at*.9+f))**2; x=x*far*gust*g.uniform(.4,1.)*np.array([1-pan*.5,1+pan*.5]); o[i:i+m]+=x[:len(o)-i]; at+=g.uniform(.07,.22)/(.5+gust)
    bed('bed_flags',o[:N],n,-24.)
if __name__=='__main__': [globals()[n]() for n in (sys.argv[3].split(',') if len(sys.argv)>3 else ('field','war','title'))]
