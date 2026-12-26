"""All game sound is synthesised here, so there is nothing to license. Usage: blender -b --python audio.py -- <outdir>  (needs only numpy)"""
import sys,wave,os
import numpy as np
SR=44100; O=sys.argv[sys.argv.index('--')+1]; rng=np.random.default_rng(7)
def T(s): return np.arange(int(s*SR))/SR
def noise(s): return rng.normal(size=int(s*SR))
def band(x,lo,hi,sr=SR):
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/sr); return np.fft.irfft(X*(1/(1+(lo/np.maximum(f,1))**6))*(1/(1+(f/hi)**6)),len(x))
def env(n,a,d,p=1.): t=np.arange(n)/SR; return np.minimum(t/max(a,1e-4),1)*np.exp(-np.maximum(t-a,0)/d)**p
def sweep(s,f0,f1,k=6.): t=T(s); f=f1+(f0-f1)*np.exp(-t*k); return np.sin(2*np.pi*np.cumsum(f)/SR)
def mix(*xs):
    n=max(len(x) for x in xs); o=np.zeros(n)
    for x in xs: o[:len(x)]+=x
    return o
def late(x,s): return np.concatenate([np.zeros(int(s*SR)),x])
def room(x,s=.35,w=.22):
    ir=noise(s)*np.exp(-T(s)/(s*.28)); ir=band(ir,200,5000); ir/=np.sqrt((ir**2).sum()); n=len(x)+len(ir); return np.concatenate([x,np.zeros(len(ir))])+w*np.fft.irfft(np.fft.rfft(x,n)*np.fft.rfft(ir,n),n)
def save(name,x,peak=.8,sr=SR):
    x=np.asarray(x); x=x/np.abs(x).max()*peak; fade=min(400,len(x)//8)
    if name[:5]!='music': x[-fade:]*=np.linspace(1,0,fade)
    p=(np.clip(x,-1,1)*32767).astype('<i2'); w=wave.open(f'{O}/{name}.wav','wb'); w.setnchannels(1 if x.ndim==1 else 2); w.setsampwidth(2); w.setframerate(sr); w.writeframes(p.tobytes()); w.close(); print(name,round(len(x)/sr,2))
def metal(fs,s,d): t=T(s); return sum(np.sin(2*np.pi*f*t+rng.random()*6)*np.exp(-t/(d*(900/f)**.5))/(i+1)**.6 for i,f in enumerate(fs))
def taiko(f=62,s=1.1,p=1.): return mix(sweep(s,f*2.1,f,26)*env(int(s*SR),.002,.26),band(noise(.09),200,2600)*env(int(.09*SR),.001,.016)*.35*p)
def pluck(f,s=1.8,b=.5,v=1.): # Karplus-Strong string
    n=int(SR/f); y=np.zeros(int(s*SR)+n); e=noise(n/SR+.001)[:n]; e=np.convolve(np.r_[e,e],np.ones(3)/3,'same')[:n]; y[:n]=e
    k=0.4985+.001*b
    for i in range(n,len(y),n-1):
        m=min(n-1,len(y)-i); y[i:i+m]=k*(y[i-n:i-n+m]+y[i-n+1:i-n+1+m])
    return y[:int(s*SR)]*np.exp(-T(s)/(s*.45))*v
# ---- battle
for i in range(3):
    j=1+.08*(i-1); save(f'bow{i}',mix(band(noise(.16),900,6500)*env(int(.16*SR),.012,.035)*.8,pluck(150*j,.18,.2)*.8,sweep(.16,1700*j,500,18)*env(int(.16*SR),.01,.03)*.10),.55)
    save(f'hit{i}',mix(band(noise(.14),150,2600*j)*env(int(.14*SR),.001,.020),sweep(.14,230*j,85,30)*env(int(.14*SR),.001,.045)),.6)
    f=(1850+260*i); save(f'clang{i}',room(mix(metal([f,f*1.47,f*2.09,f*2.76,f*3.6],.42,.085),band(noise(.03),2500,9000)*env(int(.03*SR),.0005,.007)*1.6),.2,.15),.5)
    save(f'fall{i}',mix(band(noise(.30),90,900)*env(int(.30*SR),.006,.06),late(sweep(.2,120*j,55,20)*env(int(.2*SR),.002,.05)*1.2,.05),late(metal([900*j,1500,2300],.12,.03)*.12,.07)),.5)
save('slam',room(mix(sweep(.7,130,38,14)*env(int(.7*SR),.002,.18)*1.4,band(noise(.5),60,1400)*env(int(.5*SR),.002,.09)),.5,.3),.85)
save('sweep',mix(band(noise(.45),300,2600)*np.hanning(int(.45*SR))**2,late(metal([1200,1890,2700],.4,.12)*.25,.2)),.6)
save('boom',room(mix(sweep(.8,170,34,12)*env(int(.8*SR),.001,.2)*1.3,band(noise(.7),80,3200)*env(int(.7*SR),.001,.10),late(band(noise(.5),900,5000)*env(int(.5*SR),.01,.12)*.18,.1)),.6,.3),.9)
save('throw',mix(band(noise(.25),200,1500)*env(int(.25*SR),.004,.05),sweep(.3,95,60,10)*env(int(.3*SR),.002,.08)*1.4,late(band(noise(.4),250,1600)*np.hanning(int(.4*SR))*.35,.08)),.7)
h=np.zeros(int(2.3*SR))
for k in range(14):
    for q,(dt,g) in enumerate(((0,1),(.055,.7),(.12,.9))):
        for r in range(3): x=mix(sweep(.09,190+20*r,70,40)*env(int(.09*SR),.001,.022),band(noise(.05),300,1800)*env(int(.05*SR),.001,.010)*.5); a=int((k*.155+dt+rng.random()*.02)*SR); h[a:a+len(x)]+=x*g*np.sin(np.pi*min(1,(k+1)/14))**.6
save('hoof',room(h,.3,.15),.75)
t=T(1.5); f=146.8*(1+.006*np.sin(2*np.pi*5*t))*(1-.10*np.exp(-t*14)); ph=2*np.pi*np.cumsum(f)/SR; br=np.minimum(t/.12,1)*np.minimum((1.5-t)/.35,1)
horn=sum(np.sin(ph*k)*np.exp(-k*.32*(1.6-br))*1.0/k**.35 for k in range(1,15))*br; save('horn',room(horn,1.0,.5),.7)
save('gate',room(mix(taiko(48,1.0)*1.4,late(metal([430,690,1130,1580],1.1,.30)*.4,.0),band(noise(.25),200,1500)*env(int(.25*SR),.001,.05)),.7,.35),.9)
# ---- elements
save('ice',room(mix(*[late(metal([f,f*1.51,f*2.3],.35,.10)*g,d) for f,g,d in((2350,1,0),(3100,.7,.03),(4150,.6,.055),(2800,.5,.09))],band(noise(.18),3000,11000)*env(int(.18*SR),.001,.03)*.9),.35,.25),.5)
z=noise(.32)*(rng.random(int(.32*SR))>.86); save('zap',mix(band(z,700,9000)*env(int(.32*SR),.001,.06)*2.4,band(noise(.22),100,2600)*env(int(.22*SR),.001,.045)*.8,sweep(.18,2400,180,22)*env(int(.18*SR),.001,.05)*.35),.6)
save('fire',mix(band(noise(.6),120,1700)*env(int(.6*SR),.06,.14),band(noise(.6)*(rng.random(int(.6*SR))>.985),900,7000)*env(int(.6*SR),.01,.2)*3),.6)
save('arcane',room(mix(sweep(.3,420,1250,9)*env(int(.3*SR),.01,.08)*.7,sweep(.3,640,1880,9)*env(int(.3*SR),.01,.06)*.4,band(noise(.2),1800,8000)*env(int(.2*SR),.01,.04)*.35),.35,.3),.5)
w=band(noise(1.7),150,1500); t=T(1.7); save('wind',w*np.sin(np.pi*t/1.7)**1.2*(1+.55*np.sin(2*np.pi*(4+3*t)*t)),.75)
save('enchant',room(mix(*[late(mix(metal([f,f*2.0,f*3.01],.6,.22)),.055*i)*.8 for i,f in enumerate((587,784,880,1175))]),.6,.4),.55)
# ---- interface
save('tap',mix(sweep(.07,900,520,40)*env(int(.07*SR),.001,.016),band(noise(.03),1200,6000)*env(int(.03*SR),.0005,.005)*.4),.4)
save('pick',mix(band(noise(.10),1500,7000)*env(int(.10*SR),.010,.022),sweep(.09,480,720,20)*env(int(.09*SR),.002,.025)*.5),.4)
save('place',room(mix(taiko(95,.4)*1.1,band(noise(.12),300,2600)*env(int(.12*SR),.001,.022)*.7,metal([1500,2350],.16,.04)*.12),.2,.15),.65)
save('deny',mix(taiko(120,.25)*.7,late(taiko(98,.25)*.8,.09)),.45)
save('card',room(mix(band(noise(.16),1800,8000)*np.hanning(int(.16*SR))*.6,late(pluck(587,.8,.6),.05),late(pluck(880,.8,.6)*.8,.12)),.35,.25),.5)
save('merge',room(mix(taiko(70,.8)*1.2,late(metal([780,1170,1560],.8,.25)*.4,.05),late(pluck(392,.9)*.7,.05),late(pluck(587,.9)*.7,.12)),.5,.3),.7)
save('count',room(taiko(70,.7),.4,.25),.7); save('start',room(mix(taiko(52,1.2)*1.3,taiko(78,.8)*.7,metal([210,340,560,830,1240],2.4,.9)*.22),1.0,.4),.85)
def brass(f,s,v=1.): t=T(s); a=np.minimum(t/.05,1)*np.minimum((s-t)/.12,1); p=2*np.pi*f*t+.25*np.sin(2*np.pi*5.2*t)*np.minimum(t*2,1); return sum(np.sin(p*k)/k**(1.1+.6*(1-a)) for k in range(1,11))*a*v
save('win',room(mix(*[late(mix(brass(f,d),brass(f*1.5,d,.6),brass(f/2,d,.7)),s) for f,s,d in((293.7,0,.22),(293.7,.24,.12),(392,.38,.24),(440,.64,.24),(587.3,.90,1.5))],late(taiko(55)*2.4,0),late(taiko(55)*2.4,.38),late(taiko(50,1.4)*3.4,.90)),1.2,.4),.85)
save('lose',room(mix(*[late(mix(brass(f,d,.8),brass(f/2,d,.9)),s) for f,s,d in((293.7,0,.5),(261.6,.5,.5),(220,1.0,.5),(146.8,1.5,1.6))],late(taiko(44,1.4)*3,1.5)),1.3,.45),.8)
# ---- music. Pentatonic on D; tails wrap round so that the loop has no seam
N=lambda s:146.83*2**(s/12); P=[0,3,5,7,10]; deg=lambda k:P[k%5]+12*(k//5)
def bowed(f,s,cut=1400,v=1.,vib=.004): # soft string section
    t=T(s); o=np.zeros(len(t))
    for d in(-.006,-.002,.003,.007): ph=np.cumsum(f*(1+d)*(1+vib*np.sin(2*np.pi*(5+d*60)*t+d*900)))/SR+rng.random(); o+=2*(ph%1)-1
    return band(o,f*.7,cut)*np.minimum(t/.10,1)*np.minimum((s-t)/.10,1)*v/3
class Track:
    def __init__(s,sec): s.n=int(sec*SR); s.b=np.zeros((2*s.n+SR*6,2))
    def put(s,x,t,v=1.,pan=0.): a=int(t*SR); s.b[a:a+len(x),0]+=x*v*np.sqrt(.5-.5*pan); s.b[a:a+len(x),1]+=x*v*np.sqrt(.5+.5*pan)
    def out(s,name,peak,sr=32000):
        o=s.b[:s.n].copy(); r=s.b[s.n:2*s.n]; o[:len(r)]+=r; ir=np.stack([band(noise(1.6)*np.exp(-T(1.6)/.42),180,4200) for _ in 'lr'],1); ir/=np.sqrt((ir**2).sum(0))
        F=lambda x:np.fft.rfft(x,s.n,axis=0); o=o+.30*np.fft.irfft(F(o)*F(ir),s.n,axis=0); m=int(s.n*sr/SR); X=np.fft.rfft(o,axis=0)[:m//2+1]; y=np.fft.irfft(X,m,axis=0); y=np.tanh(y/np.abs(y).max()*1.5); save(name,y,peak,sr)
def menu():
    b=60/72; t=Track(16*4*b); mel=[7,None,8,9,10,None,9,8,7,None,5,7,8,None,None,None,10,None,12,11,10,9,None,8,7,8,9,7,5,None,None,None]
    for rep in range(2):
        for i,k in enumerate(mel):
            if k is None: continue
            at=(rep*32+i)*b; t.put(pluck(N(deg(k)),2.6,.6),at,.50,.15)
            if i%4==0: t.put(pluck(N(deg(k-5)),2.6,.6),at,.28,-.2); t.put(pluck(N(deg(k)+12),1.6,.4),at+.09,.12,.4)
            if rep and i%8==6: [t.put(pluck(N(deg(k+q)),1.6,.5),at+q*.075,.16,.3-.1*q) for q in range(5)]
    for bar,root in enumerate([0,0,-4,-2,0,3,-2,0]*2):
        for q,v in((0,.30),(7,.20),(12,.16)): t.put(bowed(N(root+q-12),4*b+.2,900,v),bar*4*b,1,(q-6)/16)
        t.put(taiko(55,1.2),bar*4*b,.42); bar%2 and t.put(taiko(74,.8),(bar*4+3)*b,.22); bar%4==3 and t.put(taiko(74,.8),(bar*4+3.5)*b,.26)
    t.out('music_menu',.62)
def battle():
    b=60/116; t=Track(24*4*b); prog=[0,0,-4,-2,0,0,3,-2]; ost=[0,0,12,0,7,0,10,7]; A=[(0,7,1.5),(1.5,8,.5),(2,9,1),(3,8,1),(4,7,2),(6,5,1),(7,7,1),(8,10,1.5),(9.5,9,.5),(10,8,1),(11,9,1),(12,7,3.5)]
    for bar in range(24):
        root=prog[bar%8]; at=bar*4*b; sec=bar//8
        for i,o in enumerate(ost): t.put(bowed(N(root+o-24),b*.46,1100 if sec!=1 else 800,.62 if i%4==0 else .42,0),at+i*b/2,1,-.15)
        for i,(k,v,f) in enumerate(((0,1,50),(.75,.45,74),(1.5,.55,74),(2,.8,52),(2.75,.40,78),(3,.5,74),(3.5,.55,74))):
            if sec==1 and i in(1,2,4): continue
            t.put(taiko(f,.9),at+k*b,.72*v,(i%3-1)*.25)
        for i in range(8): t.put(band(noise(.05),4500,12000)*env(int(.05*SR),.001,.012 if i%2 else .02),at+i*b/2,.055,.4)
        if bar%8==7: [t.put(taiko(60+6*q,.6),at+(2+q*.25)*b,.35+.05*q,(q%2-.5)*.6) for q in range(8)]
        for q in(0,7,12): t.put(bowed(N(root+q-12),4*b+.1,1000,.16),at,1,(q-6)/14)
    for s0,v in((0,.34),(16,.42)):
        for bt,k,d in A:
            x=bowed(N(deg(k)),d*b+.12,3200,1.,.008); t.put(x,(s0*4+bt)*b,v,.12); t.put(x,((s0+4)*4+bt)*b,v,.12)
            if s0: y=brass(N(deg(k)-12),d*b+.05); [t.put(y,((s0+u)*4+bt)*b,.10,-.3) for u in(0,4)]
    for i in range(64): k=[7,8,10,8,9,7,10,12][(i*3+i//8)%8]; t.put(pluck(N(deg(k)),1.0,.4),(8*4+i*.5)*b,.42,.3*(-1)**i)
    t.out('music_battle',.62)
menu(); battle()
# the enemy's gate: a heavy knock on oak with splintering, then both leaves coming down (last, so the sounds above keep their random numbers)
def oak(f,s,d): t=T(s); return sum(np.sin(2*np.pi*f*r*t+rng.random()*6)*np.exp(-t/(d/r**.8))/r**.7 for r in (1,2.32,3.87,5.41))
def crack(n,s,lo=700,hi=5200): # n short snaps, thinning out
    x=np.zeros(int(s*SR))
    for a in np.sort(rng.random(n)**1.8)*(s-.05): k=int(a*SR); c=band(noise(.03),lo,hi)*env(int(.03*SR),.0005,.006); x[k:k+len(c)]+=c*(.35+.65*rng.random())
    return x
for i in range(3): save('ram%d'%i,room(mix(sweep(.45,125-8*i,52,18)*env(int(.45*SR),.002,.07)*.55,oak(196+19*i,.4,.085)*.9,band(noise(.12),180,1700)*env(int(.12*SR),.001,.025)*1.1,late(crack(9+3*i,.32)*.6,.02)),.35,.24),.85)
save('breach',room(mix(sweep(1.0,140,36,10)*env(int(1.0*SR),.002,.18)*.6,crack(46,.9)*.95,oak(168,.8,.17)*.9,late(mix(sweep(.6,105,40,14)*env(int(.6*SR),.002,.14)*.6,band(noise(.5),160,1900)*env(int(.5*SR),.003,.11)*1.6),.55),late(metal([310,540,870],.7,.16)*.14,.58)),.6,.3),.9)
