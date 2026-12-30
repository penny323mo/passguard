"""The grain boat of the strategy mode. blender -b --factory-startup --python boat.py -- <any dir> <out dir>
Helpers and part names are those of sources.py. y is forward, z up."""
import os,sys; D1=os.path.dirname(os.path.abspath(__file__)); s1=open(D1+'/sources.py').read(); exec(s1[:s1.index('def sheaf')])
def boat():
    P=NEW('wood','cloth','burlap','rope','iron'); L=1.28; N=16
    def half(t): return .40*(max(0.,1-abs(t)**2.7))**.55+.012 # how wide it is, and how high its side, along its length
    def rim(t): return .34+.20*abs(t)**2.4
    for s,off in((1,0.),(-1,.035)): # an outer and an inner skin, so that one looks into a hull and not at a sheet
        V=[];F=[]; m=9
        for i in range(N+1):
            t=-1+2*i/N; w=max(.006,half(t)-off); h=rim(t)
            for j in range(m): a=math.pi*j/(m-1); c=math.cos(a); V.append((w*(abs(c)**.6)*(1 if c>0 else -1),t*L,.02+off+(h-.02-off)*(1-math.sin(a)**.8)))
        for i in range(N):
            for j in range(m-1): q=(i*m+j,i*m+j+1,(i+1)*m+j+1,(i+1)*m+j); F.append(q if s>0 else q[::-1])
        P['wood'].add(V,F,at(0,0,0))
    for s in(-1,1):
        P['wood'].add(*tube([(s*half(-1+2*i/N),(-1+2*i/N)*L,rim(-1+2*i/N)) for i in range(N+1)],.030,7))
        P['wood'].add(*tube([(s*(half(-1+2*i/N)+.012),(-1+2*i/N)*L,rim(-1+2*i/N)-.12) for i in range(1,N)],.018,6))
    for y in(-.78,-.30,.20,.66): P['wood'].add(*box(2*half(y/L)-.03,.10,.035,.008),at(0,y,.26))
    for t in(-1,1): P['wood'].add(*tube([(0,t*L*.98,.20),(0,t*L*1.04,.56),(0,t*L*(1.10 if t>0 else 1.06),.80 if t>0 else .66)],.034,8))
    P['wood'].add(*tube([(0,.10,.05),(0,.10,1.0),(0,.10,1.86)],lambda u:.040-.014*u,9)); P['wood'].add(*tube([(-.62,.14,1.66),(0,.14,1.68),(.62,.14,1.66)],.024,7)); P['wood'].add(*tube([(-.56,.17,.82),(.56,.17,.82)],.018,6))
    V=[];F=[]; a,b=11,9 # a square sail with wind in it
    for j in range(b):
        for i in range(a): u=i/(a-1)*2-1; v=j/(b-1); V.append((u*(.60-.05*v),.17+.27*(1-u*u)*math.sin(math.pi*(.12+.80*v)),1.64-.82*v))
    for j in range(b-1):
        for i in range(a-1): q=(j*a+i,j*a+i+1,(j+1)*a+i+1,(j+1)*a+i); F.append(q)
    P['cloth'].add(V,F,at(0,0,0)); P['cloth'].add([(x,y-.022,z) for x,y,z in V],[f[::-1] for f in F],at(0,0,0))
    for x,y in((-.60,-.9),(.60,-.9),(-.30,1.05),(.30,1.05)): P['rope'].add(*tube([(x*.98 if y<0 else 0,.14,1.66 if y<0 else 1.80),(x*.5,(y+.14)/2,1.05),(x*(.34 if y<0 else .5),y,.44)],.008,5))
    for x,y,s in((-.16,-.52,1.),(.15,-.50,.95),(0,-.66,.9),(-.15,-.14,.95),(.17,-.12,1.),(.02,-.30,1.05),(-.12,.42,.9),(.13,.44,.95)): c,d=sack(.125*s,.27*s,x*9+y); P['burlap'].add(*c,at(x,y,.24)); P['rope'].add(*d,at(x,y,.24))
    P['wood'].add(*box(.12,.42,.07,.01),at(0,.84,.50)); P['wood'].add(*tube([(0,.84,.24),(0,.84,.48)],.030,8)); P['wood'].add(*tube([(-.30,.90,.54),(-.16,1.0,.55),(0,1.03,.55),(.16,1.0,.55),(.30,.90,.54)],.018,6)); P['rope'].add(*tube([(-.30,.90,.54),(0,.70,.55),(.30,.90,.54)],.007,5)); P['iron'].add(*tube([(0,.62,.56),(0,1.12,.56)],.012,6))
    P['wood'].add(*tube([(.20,-1.12,.62),(.30,-1.30,.30),(.34,-1.40,.02)],.020,6)); P['wood'].add(*box(.03,.16,.30,.008),at(.34,-1.42,.02))
    return P
tail=s0[s0.index('for name,make in'):].replace("(('tower',tower),('market',market),('foundry',foundry),('drill',drill))","(('boat',boat),)").replace('mark_{name}','{name}'); exec(tail)
