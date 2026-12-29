"""The air of two fields, made from shaped noise, ten seconds that join end to end: a river under a bridge, and wind over snow.
python3 airs.py <game/assets/audio>"""
import sys,wave,numpy as np
SR=44100; N=SR*10; g=np.random.default_rng(12); f=np.fft.rfftfreq(N,1/SR); t=np.arange(N)/SR
def band(lo,hi,tilt=0.): # noise between two pitches; made on a circle, so it has no seam
    s=g.normal(size=len(f))+1j*g.normal(size=len(f)); a=np.exp(-np.clip(np.log(lo/np.maximum(f,1)),0,None)**2*6-np.clip(np.log(np.maximum(f,1)/hi),0,None)**2*6)*np.maximum(f,20.)**tilt; x=np.fft.irfft(s*a,N); return x/x.std()
def slow(rate): # a gust: rises and falls, also on a circle
    s=np.zeros(len(f),complex); k=max(2,int(rate*10)); s[1:k+1]=g.normal(size=k)+1j*g.normal(size=k); x=np.fft.irfft(s,N); return np.clip(.5+x/x.std()*.25,0,1)
def save(name,x,peak=.5):
    x=x/np.abs(x).max()*peak; w=wave.open(f'{sys.argv[1]}/{name}.wav','wb'); w.setparams((1,2,SR,N,'NONE','')); w.writeframes((x*32767).astype('<i2').tobytes()); w.close(); print(name,'rms',round(float(np.sqrt((x**2).mean())),3),'seam',round(float(abs(x[0]-x[-1])),4))
river=band(90,420,-.5)*(.55+.3*slow(.6))+band(500,1800,-.4)*(.22+.25*slow(1.6))+band(2200,6000,-.6)*.10*(.4+slow(3.))
for _ in range(150): # water closing over stones: short rising drops of sound
    a=int(g.integers(N)); n=int(SR*g.uniform(.03,.09)); q=np.arange(n)/SR; p=g.uniform(380,1100); river[(a+np.arange(n))%N]+=np.sin(2*np.pi*(p*q+p*g.uniform(1.,4.)*q*q))*np.hanning(n)*g.uniform(.10,.45)
save('river',river)
gale=band(120,380,-.3)*(.25+.9*slow(.5))+band(420,760)*.30*slow(.8)**2+band(900,1300)*.10*slow(.7)**2+band(3000,8000,-.4)*.05*slow(1.)
save('gale',gale)
# a man falls into the river: a slap, a deep gulp, then drops coming down
n=int(SR*1.3); q=np.arange(n)/SR; w=lambda lo,hi: band(lo,hi)[:n]
x=w(300,3500)*np.exp(-q/.07)*.9+w(90,260)*np.exp(-((q-.10)/.09)**2)*1.1+w(1500,7000)*(np.exp(-((q-.22)/.16)**2)*.35)
for _ in range(34): a=int(SR*g.uniform(.12,.95)); m=int(SR*g.uniform(.02,.06)); r=np.arange(m)/SR; p=g.uniform(500,1700); x[a:a+m]+=(np.sin(2*np.pi*(p*r+p*5*r*r))*np.hanning(m)*g.uniform(.1,.5)*(1-a/n))[:len(x[a:a+m])]
x*=np.minimum(1,(n-np.arange(n))/(SR*.2)); N=n; save('splash',x,.8)
# a city on fire: a low roar that swells, and timber that cracks
N=SR*10; g=np.random.default_rng(31); x=band(50,160,-.3)*(.45+.5*slow(.7))+band(250,900,-.5)*(.12+.22*slow(1.2)); 
for _ in range(330):
    a=int(g.integers(N)); m=int(SR*g.uniform(.002,.016)); k=g.normal(size=m)*np.exp(-np.arange(m)/m*5); x[(a+np.arange(m))%N]+=k*g.uniform(.2,1.)**3*2.6
save('blaze',np.tanh(x/x.std()*.55),.22)
