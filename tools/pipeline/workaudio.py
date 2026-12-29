"""The sounds of the peasants at work: axe in wood, pick on ore, sickle through straw. Synthesised like the rest. Usage: python workaudio.py -- <outdir>  (needs only numpy)"""
import os
D=os.path.dirname(os.path.abspath(__file__)); L=open(D+'/audio.py').read(); exec(L[:L.index('# ---- battle')]); exec('\n'.join(q for q in L.split('\n') if q.startswith('def oak')))
def hush(s,a,d): return env(int(s*SR),a,d)
for i in range(3):
    j=1+.09*(i-1)
    save(f'chop{i}',room(mix(oak(310*j,.26,.045)*.9,sweep(.14,190*j,80,34)*hush(.14,.001,.035)*.8,band(noise(.07),500,3600)*hush(.07,.0006,.011)*1.3,late(band(noise(.10)*(rng.random(int(.10*SR))>.97),900,5200)*hush(.10,.002,.03)*2.2,.03)),.28,.20),.6)
    save(f'mine{i}',room(mix(metal([2050*j,3170*j,4480*j,5900*j],.30,.045)*.45,band(noise(.05),1200,7000)*hush(.05,.0005,.008)*1.3,sweep(.10,260*j,120,40)*hush(.10,.001,.022)*.7,late(band(noise(.22)*(rng.random(int(.22*SR))>.985),700,4200)*hush(.22,.01,.07)*2.6,.05)),.30,.22),.55)
    n=int(.26*SR); save(f'reap{i}',mix(band(noise(.26),1800*j,7500)*np.hanning(n)**1.6,late(band(noise(.12)*(rng.random(int(.12*SR))>.93),1200,6000)*hush(.12,.004,.03)*1.1,.12)),.5)
