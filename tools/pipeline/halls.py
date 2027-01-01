"""The buildings of the free camp (PG-REQ-359). blender -b --factory-startup --python halls.py -- <any dir> <out dir>
Helpers and part names are those of landmarks.py. Footprints fit `half` in game/data/camp.json."""
import os,sys; D2=os.path.dirname(os.path.abspath(__file__)); s2=open(D2+'/landmarks.py').read(); exec(s2[:s2.index('for name,make in')].replace('os.path.abspath(__file__)','D2+"/x"'))
def slab(w,d,h,b=0,wob=0): # a stone or a tile the eye never comes near: no rounded edges, nothing underneath
    x,y,z=w/2,d/2,h/2; V=[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x*.96,-y*.94,z),(x*.96,-y*.94,z),(x*.96,y*.94,z),(-x*.96,y*.94,z)]; return V,[(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
i2=s2.index('def tiles'); exec(s2[i2:s2.index('def new')].replace('box(','slab('))
def wall(P,x0,y0,x1,y1,h,z=0.,t=.13,c=.14,w=.24,k='stone'): # courses of dressed stone
    L=math.hypot(x1-x0,y1-y0); a=math.atan2(y1-y0,x1-x0); n=max(1,round(L/w))
    for j in range(max(1,round(h/c))):
        o=.5*(j%2)
        for i in range(n+(1 if o else 0)):
            u0=max(0,(i-o)/n); u1=min(1,(i+1-o)/n); m=(u0+u1)/2; P[k].add(*slab(L*(u1-u0)*.97,t,c*.95,.012,.002),at(x0+(x1-x0)*m,y0+(y1-y0)*m,z+(j+.5)*c,R.gauss(0,.008),0,a))
def merlons(P,x0,y0,x1,y1,z,step=.26):
    L=math.hypot(x1-x0,y1-y0); a=math.atan2(y1-y0,x1-x0); n=max(2,round(L/step))
    for i in range(n): t=(i+.5)/n; P['stone'].add(*slab(step*.58,.10,.16,.012,.002),at(x0+(x1-x0)*t,y0+(y1-y0)*t,z+.08,0,0,a))
def turret(P,x,y,r,h,roof=True):
    n=max(9,round(r*34))
    for j in range(round(h/.14)):
        for i in range(n): a=(i+.5*(j%2))*math.tau/n; P['stone'].add(*slab(math.tau*r/n*.97,.10,.133,.012,.002),at(x+r*math.cos(a),y+r*math.sin(a),(j+.5)*.14,0,0,a+math.pi/2))
    P['wood'].add(*tube([(x,y,h),(x,y,h+.06)],r*1.28,18))
    for i in range(n): a=i*math.tau/n; P['stone'].add(*slab(math.tau*r/n*.62,.08,.15,.01,.002),at(x+r*1.15*math.cos(a),y+r*1.15*math.sin(a),h+.13,0,0,a+math.pi/2))
    if roof:
        for i in range(6): a=i*math.tau/6; P['wood'].add(*box(.04,.04,.34,.004),at(x+r*.95*math.cos(a),y+r*.95*math.sin(a),h+.3,0,0,a))
        P2={'roof':Part()}; tiles(P2['roof'],r*1.5,.03,h+.44,h+.44+r*1.5,round(r*42),6); P['roof'].add(P2['roof'].V,P2['roof'].F,at(x,y,0))
def timber(P,x0,x1,y0,y1,h,z=0.): # plank walls between posts
    for a,b,c,d in((x0,y0,x1,y0),(x0,y1,x1,y1),(x0,y0,x0,y1),(x1,y0,x1,y1)):
        L=math.hypot(c-a,d-b); n=round(L/.105); rz=math.atan2(d-b,c-a)
        for i in range(n): t=(i+.5)/n; P['wood'].add(*box(L/n*.95,.035,h+R.uniform(-.012,.012),.004,.002),at(a+(c-a)*t,b+(d-b)*t,z+h/2,0,0,rz))
    for x in(x0,x1):
        for y in(y0,y1): P['wood'].add(*box(.085,.085,h+.05,.01),at(x,y,z+h/2))
    for y in(y0,y1): P['wood'].add(*box(x1-x0+.10,.06,.06,.01),at((x0+x1)/2,y,z+h-.09))
def gable(P,x0,x1,y0,y1,z,up,k='roof',over=.13,rows=7): # a pitched roof, its ridge along x
    m=(y0+y1)/2; dz=up*over/((y1-y0)/2); nx=max(5,round((x1-x0+.24)/.13))
    for s,e in((1,y0-over),(-1,y1+over)): slope({k:P[k]}[k],x0-.12,x1+.12,e,z-dz,m,z+up,nx,rows)
    P['wood'].add(*tube([(x0-.15,m,z+up+.02),(x1+.15,m,z+up+.02)],.032,8))
    for x in(x0,x1):
        n=7
        for i in range(n): f=(i+.5)/n*2-1; P['wood'].add(*box((y1-y0)/n*.96,.03,up*(1-abs(f))+.02,.004,.002),at(x,m+f*(y1-y0)/2,z+up*(1-abs(f))/2,0,0,math.pi/2))
def door(P,x,y,w=.28,h=.42,rz=0.):
    for i in range(4): P['wood'].add(*box(w/4*.94,.03,h,.004),at(x,y,0,0,0,rz)@at((i-1.5)*w/4,-.02,h/2))
    for z in(.10,.30): P['iron'].add(*box(w*.96,.012,.028,.002),at(x,y,0,0,0,rz)@at(0,-.042,z*h/.42))
def flag(P,x,y,z,s=1.,pole=.9):
    P['wood'].add(*tube([(x,y,z),(x,y,z+pole*s)],.018*s,7)); V=[];F=[];n=12;m=8
    for sg in(1,-1):
        o=len(V)
        for j in range(m+1):
            for i in range(n+1): u=i/n; v=j/m; V.append((x+u*.46*s*(1-.28*(1-abs(v*2-1))*(u>.99)),y+.035*s*math.sin(u*7)*u+sg*.003,z+(pole-.02-.30*v-.05*u)*s))
        F+=[(o+j*(n+1)+i,o+j*(n+1)+i+1,o+(j+1)*(n+1)+i+1,o+(j+1)*(n+1)+i)[::sg] for j in range(m) for i in range(n)]
    P['cloth'].add(V,F)
def drum(P,x,y,r,h,top,k='burlap',bands=3): # a felt tent: round wall, domed cover, ropes round it
    n=32; prof=[(r*1.0,0),(r*1.02,h*.5),(r*1.0,h)]+[(r*(1.06*math.cos(t*math.pi/2*.93)),h+(top-h)*math.sin(t*math.pi/2)) for t in(0,.16,.33,.5,.66,.82,1.)]
    V=[];F=[]
    for q,(a,z) in enumerate(prof):
        for i in range(n): w=i*math.tau/n; f=1+.012*math.sin(w*8+q)+(.010*math.sin(w*16) if 0<q<9 else 0); V.append((x+a*f*math.cos(w),y+a*f*math.sin(w),z))
    F=[(q*n+i,q*n+(i+1)%n,(q+1)*n+(i+1)%n,(q+1)*n+i) for q in range(len(prof)-1) for i in range(n)]; P[k].add(V,F)
    for b in range(bands): z=h*(.25+.62*b/max(1,bands-1)); P['rope'].add(*tube([(x+r*1.035*math.cos(i*math.tau/28),y+r*1.035*math.sin(i*math.tau/28),z) for i in range(29)],.014,5))
    for i in range(10): w=i*math.tau/10; P['rope'].add(*tube([(x+r*1.08*math.cos(w),y+r*1.08*math.sin(w),h),(x+r*.72*math.cos(w),y+r*.72*math.sin(w),h+(top-h)*.80),(x+r*.16*math.cos(w),y+r*.16*math.sin(w),top+.012)],.009,4))
    P['wood'].add(*tube([(x+r*.17*math.cos(i*math.tau/16),y+r*.17*math.sin(i*math.tau/16),top+.02) for i in range(17)],.026,6))
def pales(P,pts,h=.5,gap=.085):
    for (x0,y0),(x1,y1) in zip(pts,pts[1:]):
        L=math.hypot(x1-x0,y1-y0); n=max(1,round(L/gap))
        for i in range(n): t=(i+.5)/n; q=h+R.uniform(-.04,.05); x=x0+(x1-x0)*t; y=y0+(y1-y0)*t; P['wood'].add(*tube([(x,y,0),(x,y,q),(x+R.gauss(0,.005),y,q+.11)],lambda u:.040 if u<.9 else .003,6))
def torch(P,x,y,z=.0,h=.62): P['wood'].add(*tube([(x,y,z),(x,y,z+h)],.016,6)); P['iron'].add(*tube([(x,y,z+h),(x,y,z+h+.09)],lambda t:.022+.035*t,8)); P['ember'].add(*box(.06,.06,.03,.006),at(x,y,z+h+.10))
K=('stone','wood','roof','iron','cloth','burlap','rope','ember')
def house_iron():
    P=new(*K); wall(P,-.46,-.34,.46,-.34,.28); wall(P,-.46,.34,.46,.34,.28); wall(P,-.46,-.34,-.46,.34,.28); wall(P,.46,-.34,.46,.34,.28); timber(P,-.46,.46,-.34,.34,.30,.28); gable(P,-.46,.46,-.34,.34,.60,.40); door(P,-.14,-.41)
    for j in range(9): [P['stone'].add(*box(.15,.07,.105,.01,.002),at(.30+a,.10+b,.62+j*.11,0,0,r)) for a,b,r in((0,-.07,0),(0,.07,0),(-.07,0,1.571),(.07,0,1.571))]
    P['wood'].add(*box(.20,.03,.16,.004),at(.22,-.37,.44)); [P['wood'].add(*tube([(.56,-.20+i*.085+.04*(j%2),.05+j*.075),(.72,-.20+i*.085+.04*(j%2),.05+j*.075)],.038,7)) for j in range(3) for i in range(5-j)]; return P
def house_wolf(): P=new(*K); drum(P,0,.02,.50,.36,.74); door(P,0,-.47,.24,.34); P['cloth'].add(*box(.34,.02,.05,.003),at(0,-.51,.38)); pales(P,[(-.64,.10),(-.60,.42),(-.34,.62)],.24,.1); P['wood'].add(*tube([(.58,-.34,0),(.58,-.34,.38)],.015,6)); P['wood'].add(*tube([(.58,.12,0),(.58,.12,.38)],.015,6)); P['burlap'].add(*box(.02,.44,.24,.004),at(.58,-.11,.27)); return P
def keep_iron():
    P=new(*K); a=.98
    for x0,y0,x1,y1 in((-a,a,a,a),(-a,-a,-a,a),(a,-a,a,a),(-a,-a,-.26,-a),(.26,-a,a,-a)): wall(P,x0,y0,x1,y1,.84,0,.16)
    wall(P,-.26,-a,.26,-a,.28,.56,.16); door(P,0,-a-.02,.48,.56)
    for x0,y0,x1,y1 in((-a,a,a,a),(-a,-a,-a,a),(a,-a,a,a),(-a,-a,a,-a)): merlons(P,x0,y0,x1,y1,.84)
    for i in range(14): P['wood'].add(*box(.138,1.9,.03,.004),at(-.91+i*.14,0,.80))
    for x in(-a,a):
        for y in(-a,a): turret(P,x,y,.26,1.12)
    b=.50
    for x0,y0,x1,y1 in((-b,b,b,b),(-b,-b+.1,b,-b+.1),(-b,-b+.1,-b,b),(b,-b+.1,b,b)): wall(P,x0,y0,x1,y1,.84,.82,.13)
    timber(P,-.60,.60,-.50,.60,.30,1.66); gable(P,-.60,.60,-.50,.60,1.96,.52,rows=8); [P['iron'].add(*box(.05,.03,.20,.003),at(x,-.48,1.3)) for x in(-.26,0,.26)]; flag(P,0,.05,2.46,1.15); torch(P,-.40,-1.10); torch(P,.40,-1.10); return P
def keep_wolf():
    P=new(*K); drum(P,0,.18,.80,.56,1.26,bands=4); drum(P,-.86,-.34,.34,.30,.58); drum(P,.88,-.30,.34,.30,.58); door(P,0,-.60,.40,.52)
    P['cloth'].add(*box(.62,.02,.08,.004),at(0,-.65,.60)); [P['wood'].add(*tube([(x,-.95,0),(x,-.95,.74)],.030,8)) for x in(-.42,.42)]; P['cloth'].add(*box(.96,.40,.016,.004),at(0,-.78,.70,-.22,0,0))
    pales(P,[(-.5,-1.22),(-1.1,-.98),(-1.28,-.2),(-1.2,.6),(-.7,1.16),(0,1.28),(.7,1.16),(1.2,.6),(1.28,-.2),(1.1,-.98),(.5,-1.22)],.50,.10); flag(P,0,.18,1.26,1.25); flag(P,-.58,-1.16,0,1.1,1.25); flag(P,.58,-1.16,0,1.1,1.25); torch(P,-.34,-1.26); torch(P,.34,-1.26); return P
def castle_iron():
    P=new(*K); a=1.10
    for x0,y0,x1,y1 in((-a,a,a,a),(-a,-a,-a,a),(a,-a,a,a),(-a,-a,-.3,-a),(.3,-a,a,-a)): wall(P,x0,y0,x1,y1,.98,0,.20,w=.28)
    wall(P,-.3,-a,.3,-a,.28,.70,.20); door(P,0,-a-.04,.54,.68)
    for x0,y0,x1,y1 in((-a,a,a,a),(-a,-a,-a,a),(a,-a,a,a),(-a,-a,a,-a)): merlons(P,x0,y0,x1,y1,.98)
    for i in range(15): P['wood'].add(*box(.145,2.1,.03,.004),at(-1.03+i*.147,0,.94))
    for x in(-a,a):
        for y in(-a,a): turret(P,x,y,.32,1.40)
    turret(P,0,.18,.56,2.24); [P['iron'].add(*box(.32,.02,.42,.006),at(x,-a-.13,.60)) for x in(-.66,.66)]; flag(P,0,.18,3.50,1.2); torch(P,-.44,-1.26); torch(P,.44,-1.26); return P
def castle_wolf():
    P=new(*K)
    for i in range(12): P['wood'].add(*box(.20,2.0,.09,.01),at(-1.1+i*.2,0,.30))
    for s in(-1,1):
        P['wood'].add(*tube([(-1.2,s*.72,.25),(1.2,s*.72,.25)],.05,8))
        for x in(-.84,0,.84): P['wood'].add(*tube([(x,s*1.02,.27),(x,s*1.10,.27)],.27,18)); P['iron'].add(*tube([(x,s*1.00,.27),(x,s*1.125,.27)],.075,10)); P['iron'].add(*tube([(x+.272*math.cos(q*math.tau/20),s*1.06,.27+.272*math.sin(q*math.tau/20)) for q in range(21)],.018,5))
    T={k:Part() for k in K}; drum(T,0,.06,.84,.56,1.20,bands=4); door(T,0,-.76,.38,.50); T['cloth'].add(*box(.60,.02,.08,.004),at(0,-.82,.58))
    for k in K:
        if T[k].F: P[k].add(T[k].V,T[k].F,at(0,0,.35))
    for x in(-1.06,1.06): flag(P,x,-.86,.35,1.15,1.3)
    flag(P,0,.06,1.56,1.4); [P['wood'].add(*box(.34,.16,.04,.006),at(0,-1.06-.12*q,.28-.10*q)) for q in range(3)]; torch(P,-.44,-.92,.35,.5); torch(P,.44,-.92,.35,.5); return P
def range_():
    P=new(*K); timber(P,-.84,.84,.34,.80,.52); gable(P,-.84,.84,.34,.80,.52,.32,rows=5); door(P,0,.32)
    for x in(-.58,0,.58):
        for s in(-.13,.13): P['wood'].add(*tube([(x+s,-.52,0),(x+s*.3,-.44,.56)],.016,6))
        P['wood'].add(*tube([(x,-.30,0),(x,-.43,.52)],.016,6)); P['burlap'].add(*tube([(x,-.57,.36),(x,-.47,.40)],.20,20)); [P['rope'].add(*tube([(x+r*math.cos(q*math.tau/18),-.575,.36+r*math.sin(q*math.tau/18)) for q in range(19)],.011,5)) for r in(.19,.12,.05)]
        for dx,dz in((.04,.03),(-.06,-.05)): P['wood'].add(*tube([(x+dx,-.57,.36+dz),(x+dx,-.80,.40+dz)],.006,5))
    pales(P,[(-.98,-.5),(-.98,.5)],.26,.12); flag(P,.92,-.2,0,1.,1.2); return P
def stable():
    P=new(*K); timber(P,-.88,.88,.20,.84,.58); gable(P,-.88,.88,.20,.84,.58,.40,rows=6)
    for i in range(4): P['iron'].add(*box(.30,.02,.36,.003),at(-.64+i*.43,.17,.24))
    for z in(.20,.38): [P['wood'].add(*tube([(a,b,z),(c,d,z)],.020,6)) for a,b,c,d in((-.95,.1,-.95,-.85),(-.95,-.85,.95,-.85),(.95,-.85,.95,.1))]
    for x,y in((-.95,.1),(-.95,-.38),(-.95,-.85),(-.32,-.85),(.32,-.85),(.95,-.85),(.95,-.38),(.95,.1)): P['wood'].add(*tube([(x,y,0),(x,y,.48)],.030,7))
    P['wood'].add(*box(.62,.18,.14,.012),at(-.3,-.25,.12)); [P['burlap'].add(*box(.24,.20,.18,.03),at(.45+.1*(i%2),-.40+.24*(i//2)+.0,.09+(.17 if i==3 else 0),0,0,i*.4)) for i in range(4)]; return P
def college():
    P=new(*K)
    for j in range(3): wall(P,-.86+.08*j,-.74+.08*j,.86-.08*j,-.74+.08*j,.09,.09*j,.22,.09); 
    for x in(-.72,.72): wall(P,x,-.55,x,.72,.27,0,.16)
    wall(P,-.72,.72,.72,.72,.27,0,.16); [P['wood'].add(*box(.118,1.24,.03,.004),at(-.65+i*.118,.08,.27)) for i in range(12)]
    timber(P,-.54,.54,-.14,.62,.52,.28); [P['wood'].add(*tube([(x,-.44,.28),(x,-.44,.84)],.036,10)) for x in(-.60,-.20,.20,.60)]; P['wood'].add(*box(1.36,.07,.07,.01),at(0,-.44,.84)); gable(P,-.64,.64,-.46,.66,.84,.42,rows=8); door(P,0,-.17,.32,.46)
    P['wood'].add(*box(.7,.05,.16,.01),at(0,-.50,.74)); [P['burlap'].add(*tube([(-.40+.09*i,-.24,.32),(-.40+.09*i,-.24,.52)],.030,7)) for i in range(3)]; P['iron'].add(*tube([(.40,-.56,.30),(.40,-.56,.33),(.40,-.56,.42)],lambda t:.05+.05*t,12)); P['ember'].add(*box(.1,.1,.02,.01),at(.40,-.56,.42)); return P
tail=s2[s2.index('for name,make in'):].replace("(('tower',tower),('market',market),('foundry',foundry),('drill',drill))"," tuple((n,globals()[n if n!='range' else 'range_']) for n in ('house_iron','house_wolf','keep_iron','keep_wolf','castle_iron','castle_wolf','range','stable','college'))").replace('mark_{name}','hall_{name}'); exec(tail)
