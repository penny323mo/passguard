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
K=('stone','wood','roof','iron','cloth','burlap','rope','ember','clay')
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
def hip(P,cx,cy,hx,hy,z,up,t=1.,rows=6,k='roof'): # a roof of four sides whose eaves turn up; t: how far it closes
    for sd in range(4):
        a,b=(hx,hy) if sd%2==0 else (hy,hx); rz=sd*math.pi/2; zz=lambda f:up*(.55*f+.45*f*f)+.10*max(0,.25-f)*up
        for j in range(rows):
            f0=j/rows; f1=(j+1)/rows; f=(f0+f1)/2; run=b*t*(f1-f0); dz=zz(f1)-zz(f0); w=2*(a-b*t*f); n=max(1,round(w/.13)); L=math.hypot(run,dz)*1.3
            for i in range(n):
                u=(i+.5)/n*2-1; lift=.10*up*abs(u)**4*(1-f)
                P[k].add(*slab(w/n*.97,L,.022,.004),at(cx,cy,0,0,0,rz)@at(u*w/2,-(b-b*t*f),z+(zz(f0)+zz(f1))/2+lift,math.atan2(dz,run),0,0))
        for q in range(7): # the ridge down to each corner
            f0=q/7; f1=(q+1)/7; A=lambda f:(-(a-b*t*f),-(b-b*t*f),z+zz(f)+.10*up*(1-f)+.02); M=at(cx,cy,0,0,0,rz); V,F=tube([A(f0),A(f1)],.026,6); P['wood'].add(V,F,M)
def storey(P,cx,cy,hx,hy,z,h): # a floor of posts and planks with a rail
    timber(P,cx-hx,cx+hx,cy-hy,cy+hy,h,z); P['wood'].add(*box(hx*2.5,hy*2.5,.05,.01),at(cx,cy,z))
    for sx in(-1,1):
        for y in(-1,0,1): P['wood'].add(*tube([(cx+sx*hx*1.2,cy+y*hy*1.2,z),(cx+sx*hx*1.2,cy+y*hy*1.2,z+h)],.026,7))
    for y in(-1,1): P['wood'].add(*tube([(cx-hx*1.2,cy+y*hy*1.2,z+.17),(cx+hx*1.2,cy+y*hy*1.2,z+.17)],.016,6))
    for x in(-.5,0,.5): P['burlap'].add(*box(hx*.34,.02,h*.46,.004),at(cx+x*hx*1.2,cy-hy-.035,z+h*.56))
def stilts(P,hx,hy,h,nx=4,ny=3): [P['wood'].add(*tube([(-hx+2*hx*i/(nx-1),-hy+2*hy*j/(ny-1),0),(-hx+2*hx*i/(nx-1),-hy+2*hy*j/(ny-1),h)],.05,8)) for i in range(nx) for j in range(ny)]
def steps(P,y,z,w=.4,n=4): [P['wood'].add(*box(w,.13,.04,.006),at(0,y-.12*q,z*(1-(q+.5)/n))) for q in range(n)]
def house_jiang():
    P=new(*K); stilts(P,.44,.34,.20,3,3); storey(P,0,0,.38,.30,.20,.36); hip(P,0,0,.66,.56,.55,.46,.92,5); door(P,0,-.34,.20,.0001+.3); steps(P,-.44,.2,.26,3)
    [P['burlap'].add(*tube([(.56,-.30+i*.16,.0),(.56,-.30+i*.16,.20)],lambda t:.065-.02*abs(t-.5),10)) for i in range(3)]; return P
def keep_jiang():
    P=new(*K)
    for x0,y0,x1,y1 in((-1.1,1.0,1.1,1.0),(-1.1,-1.0,-1.1,1.0),(1.1,-1.0,1.1,1.0),(-1.1,-1.0,-.28,-1.0),(.28,-1.0,1.1,-1.0)): wall(P,x0,y0,x1,y1,.34,0,.16)
    for i in range(15): P['wood'].add(*box(.145,1.96,.04,.004),at(-1.03+i*.147,0,.34))
    steps(P,-1.0,.34,.5,4); storey(P,0,.08,.72,.56,.36,.50); hip(P,0,.08,1.14,.98,.84,.52,.52,6); storey(P,0,.08,.44,.34,1.24,.38); hip(P,0,.08,.78,.66,1.60,.58,.95,6)
    for x in(-.92,.92):
        [P['wood'].add(*tube([(x+a,-.78+b,.34),(x+a,-.78+b,.84)],.026,7)) for a in(-.13,.13) for b in(-.13,.13)]; hip(P,x,-.78,.30,.30,.82,.30,1.,4); flag(P,x,-.78,1.10,.8,1.)
    flag(P,0,.08,2.16,1.15); torch(P,-.36,-1.18); torch(P,.36,-1.18); return P
def castle_jiang():
    P=new(*K); stilts(P,1.18,1.05,.46,5,4)
    for i in range(17): P['wood'].add(*box(.146,2.3,.05,.005),at(-1.17+i*.146,0,.47))
    for y in(-1.12,1.12): P['wood'].add(*tube([(-1.24,y,.66),(1.24,y,.66)],.02,6)); [P['wood'].add(*tube([(x,y,.47),(x,y,.68)],.022,6)) for x in(-1.24,-.62,.62,1.24)]
    z=.5
    for hx,hy,h,rx,ry,up,t in((.80,.64,.46,1.16,1.00,.44,.42),(.60,.48,.40,.94,.82,.40,.44),(.40,.32,.36,.74,.64,.56,.95)):
        storey(P,0,.08,hx,hy,z,h); hip(P,0,.08,rx,ry,z+h-.03,up,t,5); z+=h+up*.72
    steps(P,-1.16,.47,.5,4); flag(P,0,.08,z+.10,1.2); flag(P,-1.18,-1.05,.47,1.05,1.2); flag(P,1.18,-1.05,.47,1.05,1.2); torch(P,-.42,-1.1,.47,.45); torch(P,.42,-1.1,.47,.45)
    for x in(-.85,.85): # bolts on the deck stand ready
        P['wood'].add(*box(.07,.50,.07,.006),at(x,-.86,.66,.2,0,0)); P['wood'].add(*tube([(x-.24,-.98,.68),(x,-1.10,.69),(x+.24,-.98,.68)],.020,6)); P['iron'].add(*tube([(x,-1.05,.72),(x,-1.28,.77)],lambda t:.018*(1-t)+.002,6))
    return P
def kiln(P,x,y,r,h,rz=0.,mouth=True): # rammed earth, fat at the foot, with a mouth of fire and an open top
    n=30; V=[];F=[]; prof=[(1.0,0),(1.03,.14),(.98,.36),(.84,.60),(.62,.82),(.46,.94),(.44,1.0),(.34,1.0),(.32,.86)]
    for q,(a,z) in enumerate(prof):
        for i in range(n): w=i*math.tau/n; f=1+.018*math.sin(w*5+q*1.7)+.010*math.sin(w*11); V.append((x+r*a*f*math.cos(w),y+r*a*f*math.sin(w),h*z))
    F=[(q*n+i,q*n+(i+1)%n,(q+1)*n+(i+1)%n,(q+1)*n+i) for q in range(len(prof)-1) for i in range(n)]; P['clay'].add(V,F)
    for z,a in((.30,1.02),(.66,.80)): P['iron'].add(*tube([(x+r*a*1.01*math.cos(i*math.tau/28),y+r*a*1.01*math.sin(i*math.tau/28),h*z) for i in range(29)],.020,6))
    P['ember'].add(*tube([(x,y,h*.84),(x,y,h*.88)],r*.31,16))
    if mouth:
        M=at(x,y,0,0,0,rz); w=r*.46
        for i in range(9): a=math.pi*i/8; P['stone'].add(*slab(.10,.13,.11,.01),M@at(w*math.cos(a)*1.02,-r*1.0,h*.14+w*math.sin(a)*1.02,0,-a+math.pi/2,0))
        P['ember'].add(*box(w*1.7,.05,w*.9+h*.10,.01),M@at(0,-r*.97,h*.06+w*.42))
def house_ember():
    P=new(*K)
    for x0,y0,x1,y1 in((-.48,-.36,.48,-.36),(-.48,.36,.48,.36),(-.48,-.36,-.48,.36),(.48,-.36,.48,.36)): wall(P,x0,y0,x1,y1,.46,0,.16,.15,.30,'clay')
    [P['wood'].add(*tube([(-.60,-.28+i*.14,.47),(.60,-.28+i*.14,.47)],.030,7)) for i in range(5)]; slope(P['roof'],-.56,.56,-.48,.48,.46,.66,8,5); door(P,-.14,-.43,.24,.36); kiln(P,.34,.20,.20,.92,mouth=False)
    P['clay'].add(*tube([(.62,-.28,0),(.62,-.28,.14),(.62,-.28,.24)],lambda t:.09-.05*t,10)); return P
def keep_ember():
    P=new(*K); a=.98
    for x0,y0,x1,y1 in((-a,a,a,a),(-a,-a,-a,a),(a,-a,a,a),(-a,-a,-.28,-a),(.28,-a,a,-a)): wall(P,x0,y0,x1,y1,.72,0,.26,.18,.36,'clay'); merlons(P,x0,y0,x1,y1,.72,.34)
    P['wood'].add(*box(.76,.26,.14,.01),at(0,-a,.70)); door(P,0,-a-.10,.50,.60); kiln(P,0,.14,.70,1.62)
    for x,y,h in((-a,-a,1.02),(a,-a,1.02),(-a,a,1.24),(a,a,1.24)): kiln(P,x,y,.28,h,mouth=False)
    for s in(-1,1): P['iron'].add(*tube([(s*.60,.14,.55),(s*.86,.30,.70),(s*.96,.80,.72)],.045,8))
    flag(P,0,.86,.72,1.35,1.35); flag(P,-.52,-1.10,.0,1.1,1.25); flag(P,.52,-1.10,.0,1.1,1.25); return P
def castle_ember():
    P=new(*K)
    for j,(a,h) in enumerate(((1.20,.50),(.92,.46))):
        z=.0 if j==0 else .50
        for x0,y0,x1,y1 in((-a,a,a,a),(-a,-a,-a,a),(a,-a,a,a),(-a,-a,a,-a)): wall(P,x0,y0,x1,y1,h,z,.22,.17,.34,'clay' if j else 'stone'); merlons(P,x0,y0,x1,y1,z+h,.32)
        for i in range(14): P['stone'].add(*slab(a*2/14*.98,a*2,.04,.002),at(-a+(i+.5)*a*2/14,0,z+h-.03))
    door(P,0,-1.32,.50,.44); M={k:Part() for k in K}; kiln(M,0,.06,.72,1.70)
    for k in K:
        if M[k].F: P[k].add(M[k].V,M[k].F,at(0,0,.94))
    for x in(-1.06,1.06):
        for y in(-1.06,1.06): kiln(P,x,y,.25,1.15,mouth=False)
    for s in(-1,1): P['iron'].add(*tube([(s*.50,.06,1.9),(s*.80,.06,1.7),(s*.90,.06,1.1)],.055,8)); flag(P,s*.84,-.84,.96,1.3,1.1)
    flag(P,0,.84,.96,1.5,1.6); return P
def flags_(P,z): # the walk along the top, laid so that one cell runs on into the next
    for i in range(4):
        for j in range(4): P['stone'].add(*slab(.245,.245,.05,.004,.001),at(-.375+i*.25,-.375+j*.25,z+R.uniform(-.004,.004)))
def wall_(): # one cell of a city wall: it joins its like on every side; its parapet is a piece of its own
    P=new(*K); a=.43
    for x0,y0,x1,y1 in((-.5,a,.5,a),(-.5,-a,.5,-a),(-a,-.5,-a,.5),(a,-.5,a,.5)): wall(P,x0,y0,x1,y1,.84,0,.14,.14,.25)
    flags_(P,.84); return P
def parapet_(): # stands on whichever side of a cell looks outward (here: toward the eye)
    P=new(*K); wall(P,-.5,-.45,.5,-.45,.12,.86,.10,.12,.25); merlons(P,-.5,-.45,.5,-.45,.98,.25); return P
def gate_(): # four stout piers, a vault between them and the bars drawn up
    P=new(*K); a=.40
    for x in(-a,a):
        for y in(-a,a):
            for j in range(7): P['stone'].add(*slab(.20,.20,.135,.012,.002),at(x,y,(j+.5)*.14,0,0,R.gauss(0,.03)))
    for s in(-1,1):
        P['wood'].add(*box(1.0,.16,.12,.01),at(0,s*a,1.03)); P['wood'].add(*box(.16,1.0,.12,.01),at(s*a,0,1.03))
        for i in range(4): P['iron'].add(*box(.022,.022,.26,.003),at(-.21+i*.14,s*a,.86)); P['iron'].add(*box(.022,.022,.26,.003),at(s*a,-.21+i*.14,.86))
        P['iron'].add(*box(.58,.018,.022,.003),at(0,s*a,.82)); P['iron'].add(*box(.018,.58,.022,.003),at(s*a,0,.82))
    flags_(P,1.11)
    flag(P,0,0,1.12,.8,1.); return P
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
# the landmarks of the free camp (PG-REQ-404): two for each people, one for war and one for its daily bread
def pride_iron_war(): # a watch tower on a stepped foot, a fire on top of it
    P=new(*K)
    for j,(a,h) in enumerate(((.96,.26),(.74,.30))):
        z=.0 if j==0 else .26
        for x0,y0,x1,y1 in((-a,a,a,a),(-a,-a,-a,a),(a,-a,a,a),(-a,-a,a,-a)): wall(P,x0,y0,x1,y1,h,z,.18)
        for i in range(12): P['stone'].add(*slab(a*2/12*.98,a*2,.04,.002),at(-a+(i+.5)*a*2/12,0,z+h-.02))
    for x0,y0,x1,y1 in((-.74,.74,.74,.74),(-.74,-.74,-.74,.74),(.74,-.74,.74,.74),(-.74,-.74,-.24,-.74),(.24,-.74,.74,-.74)): merlons(P,x0,y0,x1,y1,.56)
    T={k:Part() for k in K}; turret(T,0,.08,.44,1.70,False)
    for k in K:
        if T[k].F: P[k].add(T[k].V,T[k].F,at(0,0,.54))
    steps(P,-.98,.52,.5,4); P['iron'].add(*tube([(0,.08,2.28),(0,.08,2.34),(0,.08,2.52)],lambda t:.14+.16*t,14)); P['ember'].add(*box(.34,.34,.10,.03),at(0,.08,2.52,0,0,.4)); [P['cloth'].add(*box(.26,.02,.72,.004),at(x,-.45,1.60)) for x in(0,)]
    for x in(-.84,.84): flag(P,x,-.84,.26,1.05,1.3)
    return P
def pride_iron_folk(): # two stone barns about a yard, sacks and a crane
    P=new(*K)
    for y0,y1 in((.22,.92),):
        wall(P,-.94,y0,.94,y0,.40); wall(P,-.94,y1,.94,y1,.40); wall(P,-.94,y0,-.94,y1,.40); wall(P,.94,y0,.94,y1,.40); timber(P,-.94,.94,y0,y1,.34,.40); gable(P,-.94,.94,y0,y1,.74,.46,rows=7)
    wall(P,-.94,-.90,-.94,-.04,.34); wall(P,-.36,-.90,-.36,-.04,.34); wall(P,-.94,-.90,-.36,-.90,.34); timber(P,-.94,-.36,-.90,-.04,.26,.34)
    hip(P,-.65,-.47,.46,.60,.60,.46,.95,5); door(P,0,.18,.44,.52); door(P,-.65,-.96,.26,.34)
    for i,(x,y) in enumerate(((.20,-.30),(.40,-.34),(.30,-.50),(.56,-.16),(.50,-.54))): P['burlap'].add(*tube([(x,y,0),(x,y,.20+.03*(i%2))],lambda t:.11-.03*abs(t-.5),10))
    for x in(.74,.92): P['wood'].add(*tube([(x,-.60,0),(.83,-.60,1.05)],.03,7))
    P['wood'].add(*tube([(.83,-.60,1.02),(.40,-.60,1.22)],.03,7)); P['rope'].add(*tube([(.42,-.60,1.2),(.42,-.60,.56)],.010,5)); P['stone'].add(*box(.22,.2,.16,.01),at(.42,-.60,.48)); flag(P,-.94,-.98,0,1.,1.3); return P
def pride_wolf_war(): # a mound ringed with stakes, and the great standard with its horse tails
    P=new(*K)
    for j,(r,z) in enumerate(((.96,.0),(.70,.16),(.46,.32))): P['clay'].add(*tube([(0,0,z),(0,0,z+.10),(0,0,z+.17)],lambda t,r=r:r*(1.0-.07*t),30))
    pales(P,[(.98*math.cos(a),.98*math.sin(a)) for a in[-math.pi/2+.34+i*(math.tau-.68)/14 for i in range(15)]],.34,.11)
    P['wood'].add(*tube([(0,0,.45),(0,0,2.55)],lambda t:.065-.025*t,10)); P['wood'].add(*tube([(-.46,0,2.10),(.46,0,2.10)],.032,8)); P['iron'].add(*tube([(0,0,2.52),(0,0,2.62),(0,0,2.92)],lambda t:.085*(1-t)+.004,8)); P['iron'].add(*tube([(.20*math.cos(i*math.tau/22),0,2.34+.20*math.sin(i*math.tau/22)) for i in range(23)],.022,6))
    P['cloth'].add(*box(.74,.02,.86,.004),at(0,-.03,1.64))
    for x in(-.44,-.30,.30,.44): P['rope'].add(*tube([(x,-.02,2.08),(x*1.05,-.04,1.72),(x*1.02,-.03,1.30)],lambda t:.030+.030*math.sin(t*3.1),7))
    for s in(-1,1):
        torch(P,s*.36,-.40,.30,.60); flag(P,s*.74,.34,.1,1.05,1.3); drum(P,s*.56,-.30,.17,.20,.24,'hide' if 'hide' in P else 'burlap',2)
    steps(P,-.66,.42,.42,4); return P
def pride_wolf_folk(): # the great pasture: a broad felt hall, a pen, racks where hides and meat dry
    P=new(*K); drum(P,-.28,.34,.58,.44,.96,bands=4); door(P,-.28,-.24,.28,.38); drum(P,.62,.58,.32,.28,.56)
    pales(P,[(.16,-.20),(.94,-.20),(.94,-.94),(.10,-.94),(.10,-.36)],.26,.13)
    for z in(.14,): [P['wood'].add(*tube([(a,b,z),(c,d,z)],.018,6)) for a,b,c,d in((.16,-.20,.94,-.20),(.94,-.20,.94,-.94),(.94,-.94,.10,-.94))]
    P['burlap'].add(*box(.34,.24,.20,.04),at(.66,-.44,.10,0,0,.3)); P['burlap'].add(*box(.28,.22,.18,.04),at(.34,-.72,.09,0,0,1.1))
    for y in(-.48,-.82): 
        for x in(-.90,-.34): P['wood'].add(*tube([(x,y,0),(x,y,.50)],.020,6))
        P['wood'].add(*tube([(-.94,y,.48),(-.30,y,.48)],.016,6)); [P['burlap' if i%2 else 'clay'].add(*box(.14,.016,.26,.003),at(-.80+i*.18,y,.34)) for i in range(3)]
    flag(P,-.28,.34,.94,1.2,1.1); return P
def pride_jiang_war(): # a slender tower of four storeys from which the whole river is seen
    P=new(*K); a=.82
    for x0,y0,x1,y1 in((-a,a,a,a),(-a,-a,-a,a),(a,-a,a,a),(-a,-a,a,-a)): wall(P,x0,y0,x1,y1,.30,0,.16)
    for i in range(11): P['wood'].add(*box(.146,1.60,.04,.004),at(-.73+i*.146,0,.30))
    steps(P,-.86,.30,.42,3); z=.32
    for h_,h,r_,up,t in((.50,.44,.80,.32,.40),(.41,.38,.68,.30,.40),(.32,.34,.57,.28,.40),(.24,.30,.47,.52,.96)): storey(P,0,.05,h_,h_*.9,z,h); hip(P,0,.05,r_,r_*.92,z+h-.03,up,t,4); z+=h+up*.70
    P['iron'].add(*tube([(0,.05,z+.08),(0,.05,z+.20),(0,.05,z+.50)],lambda t:.05*(1-t)+.006,8))
    for s in(-1,1): flag(P,s*.76,-.76,.30,1.0,1.2); torch(P,s*.30,-.84,.30,.44)
    return P
def pride_jiang_folk(): # the market hall on its piles, goods under the eaves
    P=new(*K); stilts(P,.90,.72,.28,5,4)
    for i in range(13): P['wood'].add(*box(.146,1.64,.05,.005),at(-.88+i*.146,0,.29))
    storey(P,0,.20,.66,.42,.32,.48); hip(P,0,.20,1.02,.78,.78,.34,.44,5); storey(P,0,.20,.34,.24,1.02,.30); hip(P,0,.20,.60,.48,1.30,.42,.95,5); steps(P,-.84,.3,.5,3)
    for s in(-1,1): hip(P,s*.64,-.58,.30,.26,.74,.24,1.,3); [P['wood'].add(*tube([(s*.64+a,-.58+b,.3),(s*.64+a,-.58+b,.76)],.022,6)) for a in(-.2,.2) for b in(-.16,.16)]
    for i,(x,y) in enumerate(((-.70,-.60),(-.56,-.52),(.58,-.62),(.74,-.54),(.66,-.48))): P['burlap'].add(*tube([(x,y,.32),(x,y,.50)],lambda t:.085-.03*abs(t-.5),9))
    [P['ember'].add(*box(.07,.07,.10,.02),at(x,-.40,.70)) for x in(-.34,0,.34)]; flag(P,0,.20,1.72,.9,1.1); return P
def pride_ember_war(): # a smelter: one great furnace fed by two lesser, pipes of iron between them
    P=new(*K); a=.92
    for x0,y0,x1,y1 in((-a,a,a,a),(-a,-a,-a,a),(a,-a,a,a),(-a,-a,-.34,-a),(.34,-a,a,-a)): wall(P,x0,y0,x1,y1,.34,0,.22,.17,.32,'clay')
    kiln(P,0,.20,.58,2.05); kiln(P,-.64,-.34,.30,1.10); kiln(P,.64,-.34,.30,1.10)
    for s in(-1,1): P['iron'].add(*tube([(s*.58,-.28,.80),(s*.56,-.02,1.02),(s*.34,.12,1.16)],.055,8)); flag(P,s*.84,.80,.34,1.2,1.35)
    P['iron'].add(*tube([(.60*math.cos(i*math.tau/28),.20+.60*math.sin(i*math.tau/28),.30) for i in range(29)],.035,6)); return P
def pride_ember_folk(): # the charcoal yard: a long shed, smouldering heaps and stacked logs
    P=new(*K)
    for x0,y0,x1,y1 in((-.92,.24,.92,.24),(-.92,.90,.92,.90),(-.92,.24,-.92,.90),(.92,.24,.92,.90)): wall(P,x0,y0,x1,y1,.52,0,.16,.15,.30,'clay')
    gable(P,-.92,.92,.24,.90,.52,.40,rows=6); door(P,0,.15,.40,.44); kiln(P,.62,.58,.20,1.35,mouth=False)
    for x,y,r in((-.58,-.34,.34),(.10,-.52,.28)): P['clay'].add(*tube([(x,y,0),(x,y,r*.5),(x,y,r*.95)],lambda t,r=r:r*math.sqrt(max(.02,1-t*t*.96)),20)); P['ember'].add(*tube([(x,y,r*.90),(x,y,r*.98)],r*.20,10)); P['ember'].add(*box(.10,.05,.07,.01),at(x,y-r*.97,.06))
    for j in range(4):
        for i in range(6-j): P['wood'].add(*tube([(.52+.0,-.84+i*.12+.06*j,.06+j*.105),(.94,-.84+i*.12+.06*j,.06+j*.105)],.054,7))
    flag(P,-.86,-.84,0,1.1,1.3); return P
def prop_bridge(): # planks on trestles over the water, four men broad; y runs along the road
    P=new(*K); L=8.4; n=44
    for i in range(n): P['wood'].add(*box(4.0+R.uniform(-.12,.12),L/n*.90,.07,.010,.004),at(R.gauss(0,.02),-L/2+(i+.5)*L/n,-.035,0,0,R.gauss(0,.012)))
    for x in(-1.94,1.94):
        for j in range(8): y=-L/2+.2+j*(L-.4)/7; P['wood'].add(*tube([(x,y,-.45),(x,y,.56)],.060,8))
        for z,r in((.30,.032),(.52,.040)): P['wood'].add(*tube([(x,-L/2+.1,z),(x,L/2-.1,z)],r,7))
        for s in(-1,1): P['stone'].add(*box(.30,.34,.62,.03,.006),at(x,s*(L/2+.05),.22))
    for y in(-2.4,0,2.4): P['wood'].add(*tube([(-2.05,y,-.16),(2.05,y,-.16)],.075,8))
    return P
def prop_ruin(): # a house the fire has been through: broken walls of earth, charred posts
    P=new(*K)
    for x0,y0,x1,y1,hs in((-1.2,1.,1.2,1.,(.9,.7,.3,.5,.95)),(-1.2,-1.,-1.2,1.,(.35,.6,.9)),(1.2,-.2,1.2,1.,(.4,.8))):
        m=len(hs); [wall(P,x0+(x1-x0)*i/m,y0+(y1-y0)*i/m,x0+(x1-x0)*(i+1)/m,y0+(y1-y0)*(i+1)/m,h,0,.18,.15,.26,'clay') for i,h in enumerate(hs)]
    for x,y,h,a in((-1.05,.85,1.35,.05),(1.05,.85,.9,-.1),(-1.05,-.85,.7,.12),(0,.9,1.2,0)): P['iron'].add(*tube([(x,y,0),(x+a,y,h)],.055,7))
    for a,b in(((-1.0,.8,1.25),(.5,-.5,.1)),((.9,.8,.85),(.1,-.7,.06)),((-.2,.9,1.1),(-.7,-.6,.1))): P['iron'].add(*tube([a,b],.045,7))
    for i in range(26): P['clay'].add(*slab(R.uniform(.10,.24),R.uniform(.08,.16),R.uniform(.06,.14)),at(R.uniform(-1.1,1.1),R.uniform(-.9,1.2),.05,R.gauss(0,.3),R.gauss(0,.3),R.uniform(0,3)))
    return P
def prop_well(): # a dry well with a mended post over it
    P=new(*K)
    for j in range(4): ring(P['stone'],.46,j*.13,.13,13,.15,.5*(j%2))
    P['iron'].add(*tube([(0,0,.02),(0,0,.06)],.40,16))
    for x in(-.58,.58): P['wood'].add(*tube([(x,0,0),(x*.98,0,1.15)],.045,7))
    P['wood'].add(*tube([(-.70,0,1.10),(.70,0,1.13)],.045,7)); P['rope'].add(*tube([(.06,0,1.10),(.08,.02,.62)],.014,5)); return P
def prop_wreck(): # a cart of the people who fled, on its side, with what was on it
    P=new(*K); M=at(0,0,.40,0,1.15,0)
    for i in range(7): P['wood'].add(*box(.13,1.1,.03,.004),M@at(-.42+i*.14,0,0))
    for y in(-.55,.55): P['wood'].add(*box(1.0,.05,.16,.006),M@at(0,y,.08))
    for s in(-1,1):
        c=(.55 if s>0 else -.75,.9*s*.4-(.5 if s<0 else 0)); T=at(c[0],c[1],.06 if s<0 else .38,0 if s<0 else .9,0,.4); P['wood'].add(*tube([(.36*math.cos(i*math.tau/18),.36*math.sin(i*math.tau/18),0) for i in range(19)],.035,6),T)
        for i in range(6): a=i*math.tau/6; P['wood'].add(*tube([(0,0,0),(.35*math.cos(a),.35*math.sin(a),0)],.016,5),T)
    for i in range(6): P['burlap'].add(*box(R.uniform(.22,.34),R.uniform(.18,.26),.17,.05),at(R.uniform(-.2,1.0),R.uniform(-.9,.9),.08,0,0,R.uniform(0,3)))
    P['cloth'].add(*box(.5,.34,.02,.004),at(.7,-.6,.03,0,0,.5)); P['straw' if 'straw' in P else 'rope'].add(*box(.30,.20,.16,.02),at(-.2,.95,.08,0,0,.3)); return P
# ------------------------------------------------------------------ the great river (PG-REQ-387): boats lie along x, the prow at +x, the water at z=.20
def hull(P,L,B,z0,z1,rise=.22,n=14,k='wood',stern=.55): # planks laid on a hull with a raised prow and a broad stern
    hb=lambda t:B/2*(stern+(1-stern)*min(1,t/.28)) if t<.28 else B/2*(1 if t<.55 else max(.10,1-((t-.55)/.45)**2.0*.90)); top=lambda t:z1+rise*(abs(t-.45)/.55)**2.4; m=5; V=[];F=[]
    for i in range(n+1):
        t=i/n; x=-L/2+L*t
        for sg in(-1,1):
            for j in range(m+1): f=j/m; V.append((x+.10*f*(t-.5),sg*hb(t)*(.52+.48*f**.55),z0+(top(t)-z0)*f))
    w=(m+1)*2
    for i in range(n):
        for j in range(m): a=i*w+j; b=a+m+1; F+=[(a,a+w,a+w+1,a+1),(b,b+1,b+w+1,b+w)]
    for e in(0,n): F+=[tuple((e*w+j,e*w+j+1,e*w+m+1+j+1,e*w+m+1+j)[::1 if e==0 else -1]) for j in range(m)]
    P[k].add(V,F); dz=z0+(z1-z0)*.62; V=[];F=[]
    for i in range(n+1): t=i/n; x=-L/2+L*t; V+=[(x,-hb(t)*.90,dz),(x,hb(t)*.90,dz)]
    F=[(i*2,i*2+2,i*2+3,i*2+1) for i in range(n)]; P[k].add(V,F)
    for sg in(-1,1): P[k].add(*tube([(-L/2+L*i/n+.10*(i/n-.5),sg*(hb(i/n)+.012),top(i/n)+.012) for i in range(n+1)],.030,6))
    return dz,hb,top
def doll(P,x,y,z,k='cloth',h=.80,rz=0.,hat='iron',way=0): # a man of the crew, or a man of straw: legs, a belted coat, arms held out to the side `way`, a head under a helmet
    M=at(x,y,z,0,0,rz); u=h; straw=k=='straw'; skin='straw' if straw else 'clay'
    for s in(-1,1):
        if not straw: P['wood'].add(*tube([(0,s*.045*u,0),(0,s*.055*u,.40*u)],.050*u,5),M)
        a=[(0,s*.125*u,.76*u),(.13*u,s*.17*u,.62*u),(.24*u,s*.07*u,.62*u)] if way==0 else [(0,s*.125*u,.76*u),(.03*s*u,way*.14*u+s*.05*u,.64*u),(.06*s*u,way*.27*u,.66*u)]; P[k].add(*tube(a,lambda t:(.048-.014*t)*u,5),M)
    P[k].add(*tube([(0,0,(.0 if straw else .30)*u),(0,0,.52*u),(0,0,.70*u),(0,0,.82*u)],lambda t:(.135 if t<.1 else .092 if t<.45 else .125 if t<.8 else .060)*u,8),M); P['rope'].add(*tube([(0,0,.50*u),(0,0,.545*u)],.104*u,8),M)
    P[skin].add(*tube([(0,0,.81*u),(0,0,.86*u),(0,0,.94*u),(0,0,1.0*u)],lambda t:(.040 if t<.1 else .068 if t<.5 else .070 if t<.8 else .030)*u,8),M)
    P[hat].add(*tube([(0,0,.93*u),(0,0,.955*u),(0,0,1.03*u),(0,0,1.11*u)],lambda t:(.098 if t<.1 else .078 if t<.45 else .052 if t<.8 else .006)*u,8),M)
def oars(P,L,B,z,n,k='wood'):
    for sg in(-1,1):
        for i in range(n): x=-L*.28+L*.56*i/max(1,n-1); P[k].add(*tube([(x,sg*B*.30,z+.20),(x-.10,sg*(B*.5+.55),z-.16)],.016,5)); P[k].add(*box(.06,.24,.012,.003),at(x-.10,sg*(B*.5+.58),z-.17,-.35*sg,0,0))
def prop_strawboat(): # a long boat with a cloth house, and along either side men of straw in rows
    P=new(*K,'straw'); L,B=3.35,.98; dz,hb,top=hull(P,L,B,.04,.46)
    for s in(-1,1):
        for i in range(11): x=-L*.40+L*.72*i/10; doll(P,x,s*(hb((x+L/2)/L)*.86),dz+.02,'straw',.80+.04*(i%2),0,'straw',s)
        for z in(.34,.56): P['rope'].add(*tube([(-L*.40,s*.40,dz+z),(L*.10,s*.43,dz+z),(L*.33,s*.34,dz+z)],.014,5))
    for x in(-.62,0,.62):
        for s in(-1,1): P['wood'].add(*tube([(x,s*.24,dz),(x,s*.24,dz+.56)],.020,6))
    V=[(-.72+1.44*i/8,.33*math.sin(a),dz+.52+.24*math.cos(a)) for i in range(9) for a in [-1.5+.375*q for q in range(9)]]; P['burlap'].add(V,[(i*9+j,i*9+j+1,i*9+j+10,i*9+j+9) for i in range(8) for j in range(8)]); flag(P,-1.20,0,dz,1.0,1.25); oars(P,L,B,dz,0) ; doll(P,-1.42,0,dz+.02,'burlap',.80); P['wood'].add(*tube([(-1.38,.05,dz+.45),(-1.98,.05,.02)],.022,6)); return P
def prop_quills(): # the arrows that stick in one side of her (+y)
    P=new(*K)
    for i in range(80):
        x=R.uniform(-1.30,1.02); z=R.uniform(.44,1.02); y=.44+R.uniform(-.05,.05); a=R.gauss(0,.16); b=R.uniform(.05,.38); l=R.uniform(.24,.34); e=(x+l*a,y+l,z+l*b); P['wood'].add(*tube([(x,y,z),e],.0085,3)); q=at(e[0],e[1]-.03,e[2],b,0,-a); P['burlap'].add(*box(.045,.080,.006,.001),q); P['burlap'].add(*box(.006,.080,.045,.001),q)
    return P
def prop_fireboat(): # twenty like this, stuffed with reeds and dry wood, under green oilcloth, a dragon flag at the stern
    P=new(*K,'straw'); L,B=2.9,.86; dz,hb,top=hull(P,L,B,.04,.42,.26)
    for i in range(64):
        x=R.uniform(-.62,.98); y=R.uniform(-.26,.26)*(1-max(0,x-.4)*.7); a=R.gauss(0,.35); l=R.uniform(.34,.62); z=dz+.06+R.uniform(0,.34)*(1-abs(y)*1.8); P['straw'].add(*tube([(x-l/2*math.cos(a),y-l/2*math.sin(a),z),(x+l/2*math.cos(a),y+l/2*math.sin(a),z+R.uniform(-.03,.05))],lambda t:.034,4))
    for x in(-.35,.15,.60): P['rope'].add(*tube([(x,-.34,dz+.05),(x,-.22,dz+.36),(x,0,dz+.47),(x,.22,dz+.36),(x,.34,dz+.05)],.016,5))
    for s in(-.10,.10): P['iron'].add(*tube([(1.28,s,.50),(1.62,s*1.5,.58)],lambda t:.022*(1-t)+.003,6)) # the great nails at the prow
    flag(P,-1.18,0,dz,1.05,1.30); doll(P,-1.02,.16,dz+.02); doll(P,-1.02,-.16,dz+.02); oars(P,L*.8,B,dz,3); return P
def prop_guardboat(): # light and quick: shields along the rail, oars, four men with bows
    P=new(*K); L,B=2.7,.80; dz,hb,top=hull(P,L,B,.04,.44,.24)
    for s in(-1,1):
        for i in range(6): x=-.85+.34*i; P['cloth' if i%2 else 'burlap'].add(*box(.27,.035,.28,.01),at(x,s*(hb((x+L/2)/L)+.04),.50,.10*s,0,0))
    for x,y in((-.75,.12),(-.20,-.12),(.30,.10),(.78,0)): doll(P,x,y,dz+.02)
    flag(P,-1.05,0,dz,1.,1.15); oars(P,L,B,dz,5); return P
def prop_raft(): # a landing boat, full of men
    P=new(*K); L,B=3.0,1.05; dz,hb,top=hull(P,L,B,.04,.42,.18)
    for i in range(6):
        for s in(-1,1): doll(P,-.95+.36*i,s*.20,dz+.02,'cloth',.78+.03*((i+s)%2)); P['wood'].add(*tube([(-.95+.36*i,s*.32,dz+.1),(-.92+.36*i,s*.34,dz+1.0)],.012,4))
    flag(P,-1.22,0,dz,1.,1.2); oars(P,L,B,dz,5); return P
def prop_warship(): # a tower ship: two storeys behind shields, one chained to the next with planks laid over the chains (beam along y; 4 cells to her neighbour)
    P=new(*K); L,B=5.6,2.05; dz,hb,top=hull(P,L,B,.02,.74,.30,16,stern=.72)
    for z,hx,hy,h in((dz,1.35,.74,.62),(dz+.66,.92,.54,.50)):
        timber(P,-.35-hx,-.35+hx,-hy,hy,h,z); P['wood'].add(*box(hx*2.30,hy*2.45,.05,.01),at(-.35,0,z+h+.02))
        for s in(-1,1):
            for i in range(7): P['cloth' if i%2 else 'burlap'].add(*box(hx*.27,.03,.22,.006),at(-.35-hx+hx*2*(i+.5)/7,s*hy*1.20,z+h+.15))
    hip(P,-.35,0,.62,.46,dz+1.52,.34,.92,4); [P['wood'].add(*tube([(-.35+x,y,dz+1.20),(-.35+x,y,dz+1.54)],.026,6)) for x in(-.44,.44) for y in(-.32,.32)]
    for s in(-1,1):
        for i in range(8): x=-2.15+.56*i; P['cloth' if i%2==0 else 'burlap'].add(*box(.44,.04,.32,.01),at(x,s*(hb((x+L/2)/L)+.05),.80,.06*s,0,0))
        doll(P,1.45,s*.34,dz+.02); doll(P,1.95,s*.18,dz+.02); doll(P,-.85,s*.50,dz+.70)
    P['wood'].add(*tube([(1.05,0,dz),(1.05,0,3.05)],[.055,.030],8)) if 0 else P['wood'].add(*tube([(1.05,0,dz),(1.05,0,3.05)],lambda t:.055-.025*t,8))
    for j in range(9): P['burlap'].add(*box(.05,1.44-.05*j,.085,.02),at(1.10+.05*(j%2),0,1.72+.075*j,0,0,R.gauss(0,.02))) # the sail of matting, let down in folds
    P['wood'].add(*tube([(1.10,-.84,2.46),(1.10,.84,2.46)],.028,6)); flag(P,1.05,0,2.45,1.1,.95); flag(P,-2.35,0,dz+.1,1.5,1.45); torch(P,2.25,0,dz+.1,.5)
    for x in(-1.55,1.35): # chains and the planks over them
        for i in range(12): y=1.0+i*.172; P['iron'].add(*box(.10 if i%2 else .035,.15,.035 if i%2 else .10,.01),at(x,y,.60-.10*math.sin(math.pi*i/11)))
    for i in range(13): P['wood'].add(*box(.86,.145,.045,.008),at(-.10+R.gauss(0,.02),1.02+i*.162,.70-.05*math.sin(math.pi*i/12),0,0,R.gauss(0,.02)))
    return P
def prop_altar(): # the altar of the seven stars: three steps of earth, flags of the quarters, a table with incense
    P=new(*K)
    for i,(r,h) in enumerate(((1.62,.20),(1.20,.20),(.80,.20))):
        z=.20*i; P['clay'].add(*box(r*2,r*2,h,.02),at(0,0,z+h/2))
        for a,b,c,d in((-r,-r,r,-r),(-r,r,r,r),(-r,-r,-r,r),(r,-r,r,r)): wall(P,a,b,c,d,h,z,.10,.10,.22)
    for i in range(7): a=(i+.5)*math.tau/7; flag(P,1.38*math.cos(a),1.38*math.sin(a),.20,.9,1.1)
    for x in(-.62,.62):
        for y in(-.62,.62): flag(P,x,y,.60,.95,1.2)
    P['wood'].add(*box(.62,.30,.05,.008),at(0,.20,.90)); [P['wood'].add(*box(.04,.04,.30,.004),at(x,y,.75)) for x in(-.27,.27) for y in(.09,.31)]; P['iron'].add(*tube([(0,.20,.92),(0,.20,.99),(0,.20,1.05)],lambda t:.05+.03*t,10)); P['ember'].add(*box(.07,.07,.03,.006),at(0,.20,1.06)); P['cloth'].add(*box(.64,.012,.24,.004),at(0,.045,.78)); torch(P,-.95,-1.0,.40,.6); torch(P,.95,-1.0,.40,.6)
    for i in range(3): P['stone'].add(*slab(.62,.18,.20*(3-i)-.02,.01),at(0,-1.72-.17*i,(.20*(3-i)-.02)/2)); 
    return P
def prop_store(): # what two neighbours quarrel about (PG-REQ-424): sacks and jars under a mat roof, a low fence, one tall flag
    P=new(*K); ring(P['stone'],1.18,0,.07,26,.16,0)
    for x in(-.62,.50):
        for y in(-.10,.66): P['wood'].add(*tube([(x,y,0),(x,y,.92 if y<0 else .74)],.034,7))
    for i in range(9): P['straw' if 'straw' in P else 'burlap'].add(*box(.15,1.06,.045,.01,.006),at(-.66+i*.15,.28,.86+R.gauss(0,.006),-.21,0,R.gauss(0,.02)))
    for x,y,z in((-.42,.48,0),(-.12,.52,0),(.20,.48,0),(-.28,.50,.21),(.05,.50,.21),(-.44,.16,0),(-.14,.18,0),(-.28,.18,.20)): P['burlap'].add(*tube([(x,y,z),(x+R.gauss(0,.01),y,z+.10),(x,y,z+.23)],lambda t:.145-.075*abs(t-.42)*1.6,10))
    for x,y in((.28,.14),(.42,.34)): P['clay'].add(*tube([(x,y,0),(x,y,.16),(x,y,.30),(x,y,.35)],lambda t:.06+.075*math.sin(math.pi*min(1,t*1.1)),12))
    pales(P,[(-1.0,-.30),(-1.02,.62),(-.55,1.02),(.50,1.02),(1.0,.60),(1.02,-.20)],.34,.11); flag(P,.74,-.52,0,1.75,1.55); torch(P,-.72,-.62); return P
def prop_fire(): # the beacon in the middle of the land: a stone stand, an iron basket of fire, flags at the corners
    P=new(*K)
    for j,(r,h) in enumerate(((.98,.16),(.74,.16))): 
        for a,b,c,d in((-r,-r,r,-r),(-r,r,r,r),(-r,-r,-r,r),(r,-r,r,r)): wall(P,a,b,c,d,h,.16*j,.13,.08,.22)
        m=round(r*2/.27)
        for u in range(m):
            for v in range(m): P['stone'].add(*slab(r*2/m*.97,r*2/m*.97,.05),at(-r+(u+.5)*r*2/m,-r+(v+.5)*r*2/m,.16*j+h-.02+R.gauss(0,.004),0,0,R.gauss(0,.012))) # flagstones
    for j in range(5): ring(P['stone'],.36-.03*j,.32+j*.13,.13,10,.13,.5*(j%2))
    P['iron'].add(*tube([(0,0,.97),(0,0,1.03),(0,0,1.20)],lambda t:.18+.14*t,14))
    for i in range(8): a=i*math.tau/8; P['iron'].add(*tube([(.20*math.cos(a),.20*math.sin(a),1.0),(.34*math.cos(a),.34*math.sin(a),1.34)],.018,5))
    for i in range(9): a=i*2.1; P['iron'].add(*tube([(.20*math.cos(a),.20*math.sin(a),1.20),(-.16*math.cos(a+.4),-.16*math.sin(a+.4),1.32+.02*(i%3))],.034,6)) # charred logs
    for i in range(3): a=i*2.4; P['ember'].add(*box(.07,.07,.05,.015),at(.10*math.cos(a),.10*math.sin(a),1.25,.3,.2,a))
    for s in(-1,1): flag(P,s*.82,-.82,.16,1.45,1.5); flag(P,s*.82,.82,.16,1.45,1.5)
    return P
def prop_tent(): # a soldiers' tent: hemp cloth that sags between ridge and eaves, ropes and pegs, an open mouth, a banner
    P=new(*K); n,m=9,7; l,w,h,e=.62,.56,.84,.20 # half of its length and breadth, the ridge, the eaves
    for s in(-1,1):
        V=[];F=[]
        for i in range(n+1):
            u=-1+2*i/n; dip=.055*(1-u*u)
            for j in range(m+1): t=j/m; V.append((s*w*t,l*u*(1+.05*t),h-dip*(1-t)-(h-e)*t-.075*math.sin(math.pi*t)+.008*math.sin(i*2.1+j)))
        for i in range(n):
            for j in range(m): a=i*(m+1)+j; q=(a,a+1,a+m+2,a+m+1); F+=[q if s<0 else q[::-1]]
        P['burlap'].add(V,F); P['burlap'].add([(x,y,z-.012) for x,y,z in V],[f[::-1] for f in F]) # its inside
        V=[];F=[]
        for i in range(n+1): u=-1+2*i/n; o=.014*math.sin(i*2.6); V+=[(s*(w-.02+o),l*u*1.05,e+.01),(s*(w+.03+o),l*u*1.05,0)]
        for i in range(n): q=(2*i,2*i+1,2*i+3,2*i+2); F+=[q if s<0 else q[::-1],q if s>0 else q[::-1]]
        P['burlap'].add(V,F)
        for i in range(4): y=l*(-1+2*i/3)*1.05; P['wood'].add(*tube([(s*w,y,e+.01),(s*(w+.30),y*1.06,.02)],.008,4)); P['wood'].add(*box(.03,.03,.10,.003),at(s*(w+.30),y*1.06,.03))
        P['cloth'].add(*box(.05,2*l*1.06,.014,.003),at(s*w*.98,0,e+.03)) # a band of their own colour along the eaves
        V=[(0,-l*1.01,h-.03),(s*w*.98,-l*1.05,e),(s*w*.98,-l*1.05,0),(s*.20,-l*1.10,0)]; P['burlap'].add(V,[(0,1,2,3),(3,2,1,0)])
    P['burlap'].add([(0,l*1.01,h-.03),(-w*.98,l*1.05,e),(-w*.98,l*1.05,0),(w*.98,l*1.05,0),(w*.98,l*1.05,e)],[(0,1,2,3,4),(4,3,2,1,0)])
    for y in(-l*1.04,l*1.04): P['wood'].add(*tube([(0,y,0),(0,y,h+.10)],.022,7))
    P['wood'].add(*tube([(0,-l*1.10,h-.005),(0,l*1.10,h-.005)],.018,6)); flag(P,.42,-l*1.35,0,1.5,1.15); torch(P,-.44,-l*1.40)
    for i,(x,y) in enumerate(((.84,.18),(.90,.42),(.80,.36))): P['burlap'].add(*tube([(x,y,0),(x,y,.17+.03*i)],lambda t:.10-.03*abs(t-.5),9))
    return P
def plain(f): # seen only from afar and many at a time: blocks without rounded edges
    def g():
        b=globals()['box']; globals()['box']=lambda w,d,h,*_:slab(w,d,h)
        try: return f()
        finally: globals()['box']=b
    return g
prop_warship,prop_strawboat,prop_quills,prop_fireboat,prop_guardboat,prop_raft=map(plain,(prop_warship,prop_strawboat,prop_quills,prop_fireboat,prop_guardboat,prop_raft))
tail=s2[s2.index('for name,make in'):].replace("(('tower',tower),('market',market),('foundry',foundry),('drill',drill))"," tuple((n,globals()[n if n not in('range','wall','gate','parapet') else n+'_']) for n in ('prop_store','prop_fire','prop_tent','house_iron','house_wolf','keep_iron','keep_wolf','castle_iron','castle_wolf','house_jiang','keep_jiang','castle_jiang','house_ember','keep_ember','castle_ember','range','stable','college','wall','gate','parapet','prop_bridge','prop_ruin','prop_well','prop_wreck','prop_strawboat','prop_quills','prop_fireboat','prop_guardboat','prop_raft','prop_warship','prop_altar')+tuple(f'pride_{f}_{w}' for f in('iron','wolf','jiang','ember') for w in('war','folk')) if not os.environ.get('ONLY') or any(x in n for x in os.environ['ONLY'].split(',')))").replace('mark_{name}','hall_{name}'); exec(tail)
