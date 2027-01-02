"""Sounds of the interface and the great moments (PG-REQ-420): one zither, one wood block, one gong and one set of drums, all in the key of the music, so that a pressed button belongs to the piece that is playing.
tools/blender.sh -b --factory-startup --python chimes.py -- <source-assets/audio> <outdir> <dir with the sounds of v1.105.0> """
import sys,os,wave; D=os.path.dirname(os.path.abspath(__file__)); a_=sys.argv[sys.argv.index('--')+1:]; OLD=a_[2]; sys.argv=['','--',a_[0],a_[1],'none']
s1=open(D+'/score.py').read(); __file__=D+'/score.py'; exec(s1[:s1.index('# ---------------------------------------------------------------- the pieces')])
save_=save
def save(n,x,p,mono=True): # as many channels as the sound had before; a new one has one
    f=f'{OLD}/{n}.wav'; save_(n,x,p,not(os.path.exists(f) and wave.open(f).getnchannels()==2))
def dec(x,a,d): t=np.arange(len(x))/SR; return nz(x*(np.minimum(t/max(a,1e-5),1)*np.exp(-np.maximum(t-a,0)/d))[:,None])
def noise(s,lo,hi): return band(rng.normal(size=(int(s*SR),2)),lo,hi)
def pl(k,d=.6,v=.6,tail=.3): return cut(zn.note(deg(k),d,v,tail),d+tail,tail)
wood=[load(p) for p in found(I+'Woodblock/*click_f*.wav')+found(I+'Woodblock/*click_ff.wav')]; hb=[load(p) for p in found(I+'Hand Bells*/*.wav')]; gup=load(found(DT+'Gliss/Gliss_Up_Swl_mf_1.wav')[0]); gdn=load(found(DT+'Gliss/Gliss_Dwn_Med_mf_1.wav')[0])
bd=load(found(M+'Bass Drum 2/bassdrum_hit_f*.wav')[-1])[:int(2.4*SR)]; w=lambda i:nz(wood[i%len(wood)]); paper=lambda s,a,d:dec(noise(s,1400,7500),a,d)
for i,k in enumerate((10,12,13,15)): save('tap' if i==0 else f'tap{i}',wet(mix((dec(rate(w(i),1.05),.0005,.03),0,1.),(dec(pl(k,.3,.45,.15),.001,.10),.004,.42),(dec(rate(one(frame),1.5),.001,.03),0,.35)),.35,.07),.45)
save('page',wet(mix((paper(.28,.07,.05),0,.34),(dec(gu(.7,1.2),.001,.11),.05,.8),(pl(5,.6,.5),.06,.5),(pl(8,.6,.45),.10,.42)),.9,.16),.6)
save('pick',mix((dec(w(1),.0005,.025),0,.7),(dec(pl(12,.3,.5,.1),.001,.09),.004,.6),(paper(.12,.02,.025),0,.22)),.45)
save('place',wet(mix((dec(dagu(.9,1.1,.7),.001,.16),0,1.),(dec(rate(w(2),.8),.0005,.05),0,.5),(pl(2,.5,.7),.01,.45)),.6,.14),.75)
low=zn.note(deg(0),.5,.6,.1); save('deny',mix((dec(rate(one(frame),.8),.001,.09),0,.9),(dec(rate(low,.94),.001,.07),0,.6),(dec(rate(one(frame),.7),.001,.10),.13,1.),(dec(rate(low,.84),.001,.08),.13,.7)),.55)
save('card',wet(mix((paper(.2,.05,.04),0,.28),(pl(7,.8,.6,.4),.04,.75),(pl(10,.9,.7,.5),.12,.85),(dec(rate(w(0),1.2),.0005,.02),.04,.3)),1.,.2),.6)
save('coin',wet(mix(*[(dec(rate(nz(hb[i%len(hb)]),r),.0005,.16),t,v) for i,(r,t,v) in enumerate(((2.,0,.7),(2.67,.06,.8),(3.0,.13,1.)))],(pl(15,.6,.6,.4),.13,.5),(dec(w(1),.0005,.015),0,.3)),1.,.2),.55)
save('count',wet(mix((dagu(1.,.86,1.2),0,1.),(dec(w(3),.0005,.04),0,.35)),1.,.2),.8)
save('merge',wet(mix((dagu(1.,.80,1.6),0,1.),*[(pl(k,.9,.9,.6),.03+.045*i,.5) for i,k in enumerate((5,7,8,10,12))],(hn(deg(5),.8,.9,.5),.05,.5),(hn(deg(5)+7,.8,.9,.5),.05,.45),(dec(crashes(.8),.002,.5),.02,.35)),1.5,.28),.8)
save('enchant',wet(mix((cut(nz(gup),1.3,.5),0,.9),(nz(rate(hb[0],1.5))[:int(2*SR)],.55,.35),(hn(deg(5)+12,.9,.5,.6,.1),.45,.25),(dec(gu(.8,1.),.001,.2),.5,.5)),2.,.34),.75)
save('mend',wet(mix((nz(xiao(notes([(0,5,.35,.8),(.35,7,.35,.85),(.7,10,1.2,.9)]),1.)),0,.6),*[(pl(k,1.,.5,.8),.09*i,.45) for i,k in enumerate((5,7,8,10))],(vc(deg(0)+12,1.4,.4,.6,.25),0,.3)),1.9,.36),.7)
save('drum',wet(mix(*[(dagu(v,.84,1.6),t,v) for t,v in ((0,1.),(.22,.7),(.33,.8),(.44,1.))],(hn(57,.8,.9,.4),.44,.5),(hn(50,.8,.9,.4),.44,.5)),1.3,.25),.88)
save('horn',wet(mix((hn(50,1.5,.95,.4),0,1.),(hn(57,1.3,.95,.4),.16,.85),(tb(38,1.5,.85,.4),0,.55),(tu(26+12,1.5,.8,.4),0,.3),(dagu(.8,.72,2.),0,.5)),1.9,.33),.85)
save('dread',cut(wet(mix((gong(1.,.66)[:int(3.2*SR)],0,.9),(tb(38,1.6,1.,.6,.03),0,.8),(tb(39,1.6,1.,.6,.03),.02,.6),(vlnt(62,1.5,.8,.5,.2),0,.22),(vlnt(63,1.5,.8,.5,.2),0,.2),(dagu(1.,.66,2.5),0,.9)),2.2,.32),3.3,1.2),.88)
save('start',wet(mix(*[(dagu(.4+.06*i,.86,1.),.075*i,.7) for i in range(8)],(gong(1.,.80)[:int(4*SR)],.62,.75),(crashes(),.62,.45),(dagu(1.,.72,2.6),.62,1.1),(hn(50,1.7,1.,.8),.64,.7),(hn(57,1.7,1.,.8),.64,.6),(hn(62,1.7,1.,.8),.66,.45),(tb(38,1.7,1.,.8),.64,.65)),2.2,.28),.92)
b=60/126; fan=[(0,5,.5),(.5,5,.25),(.75,7,.25),(1,8,1),(2,7,.5),(2.5,8,.5),(3,10,3.6)]; o=[]
for s,k,d in fan: n=deg(k); o+=[(tpt(n,d*b,1.,.2),s*b,.45),(hn(n-12+12*(n<62),d*b,1.,.25),s*b,.6),(tb(n-24,d*b,1.,.25),s*b,.5)]
o+=[(nz(erhu(notes([(s,k,d,.9) for s,k,d in fan],12),b)),0,.35)]+[(dagu(v,.78,2.),q*b,.9) for q,v in ((0,1.),(.5,.5),(1,.8),(1.5,.5),(2,.9),(2.5,.7),(3,1.2))]+[(hn(50+q,3.4*b,.9,.5),3*b,.35) for q in(0,7)]+[(tb(38,3.4*b,1.,.5),3*b,.5),(gong(1.,.88)[:int(4*SR)],3*b,.6),(crashes(),3*b,.5)]+[(pl(k,1.4,.9,.8),(3+.11*i)*b,.35) for i,k in enumerate((5,7,8,10,12,13,15,17))]
save('win',wet(mix(*o),2.2,.30),.92,False)
b=60/66; save('lose',wet(mix((nz(erhu(notes([(0,10,.75,.9),(.75,9,.25,.7),(1,8,1,.8),(2,7,.5,.7),(2.5,6,.5,.7),(3,5,2.6,.85)]),b)),0,.75),(vc(50,2*b,.5,.5,.1),0,.4),(vc(46,1*b,.5,.5,.1),2*b,.45),(vc(38,2.6*b,.6,.8,.1),3*b,.6),(vla(57,2.6*b,.4,.8,.2),3*b,.3),(hn(50,2.4*b,.5,.8,.1),3*b,.3),(dagu(.9,.66,3.),3*b,1.),(gong(.5,.70)[:int(4*SR)],3*b,.5)),2.6,.38),.85,False)
# great blows keep their recordings and gain a floor and a crown: the skin of a concert drum, the edge of a cymbal
def over(name,peak,*xs): x=load(f'{OLD}/{name}.wav'); p=np.abs(x).max(); save(name,mix((x/p,0,1.),*xs),peak)
def sub(f,s,d): t=np.arange(int(s*SR))/SR; return stereo(np.sin(2*np.pi*np.cumsum(f*(1+1.1*np.exp(-t*22)))/SR)*np.exp(-t/d))
over('boom',.95,(dec(bd,.001,.5),0,.7),(sub(46,1.,.25),0,.45),(dec(crashes(),.001,.18),0,.28)); over('breach',.95,(dec(bd,.001,.5),.0,.6),(sub(42,1.2,.35),.6,.5)); over('gate',.95,(dec(bd,.001,.5),0,.6),(gong(.9,1.1)[:int(2.*SR)],0,.35))
for i in('','1','2'): over('slam'+i,.92,(dec(bd,.001,.28),0,.6),(sub(50,.6,.16),0,.4))
t=np.arange(int(5.5*SR))/SR; g=np.random.default_rng(77); crk=noise(5.5,500,7000)*(np.exp(-t/.05)+.6*np.exp(-np.abs(t-.16)/.03)+.4*np.exp(-np.abs(t-.31)/.05))[:,None]; rl=noise(5.5,28,170)*(np.interp(t*7,np.arange(40),g.random(40)**1.5)*np.minimum(t/.12,1)*np.exp(-t/1.5))[:,None]; md=noise(5.5,150,900)*(np.interp(t*11,np.arange(70),g.random(70)**2)*np.minimum(t/.05,1)*np.exp(-t/.8))[:,None]; save('thunder',cut(wet(mix((nz(crk),0,.55),(nz(rl),.05,1.),(nz(md),.05,.5),(dec(bd,.001,.6),.02,.5)),3.,.3),6.5,2.),.9)
print('ALL DONE')
