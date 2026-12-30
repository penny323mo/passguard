"""What the peasants of the strategy mode gather on open country: a stand of sheaves, a timber yard, a gold working. blender -b --factory-startup --python sources.py -- <units dir> <out dir>
Same parts, names and materials as landmarks.py, from which the helpers are borrowed."""
import os,sys; D0=os.path.dirname(os.path.abspath(__file__)); s0=open(D0+'/landmarks.py').read(); exec(s0[:s0.index('def tower')].replace('os.path.abspath(__file__)',"D0+'/x'")); NEW=new
def lump(P,x,y,z,r,sq=.8): # a broken boulder: a ball pushed in by a few flat cuts
    V=[];F=[];n=14;m=9; cut=[(R.gauss(0,1),R.gauss(0,1),R.gauss(0,1),R.uniform(.62,.86)) for _ in range(9)]
    for j in range(m+1):
        for i in range(n):
            a=i*math.tau/n+.2*j; b=math.pi*j/m; v=[math.sin(b)*math.cos(a),math.sin(b)*math.sin(a),math.cos(b)]
            for cx,cy,cz,h in cut:
                l=math.sqrt(cx*cx+cy*cy+cz*cz); c=(v[0]*cx+v[1]*cy+v[2]*cz)/l
                if c>h: v=[q*h/c for q in v]
            V.append((v[0]*r,v[1]*r,v[2]*r*sq))
    for j in range(m):
        for i in range(n): F.append((j*n+i,(j+1)*n+i,(j+1)*n+(i+1)%n,j*n+(i+1)%n))
    P.add(V,F,at(x,y,z,0,0,R.uniform(0,6)))
def sheaf(P,x,y,s): # stalks tied at the waist, ears hanging outwards
    for i in range(46):
        a=R.uniform(0,math.tau); q=math.sqrt(R.random()); f=.115*q*s; t=.15*q*s; h=(.46+R.uniform(-.04,.04))*s; c,d=math.cos(a),math.sin(a)
        P['straw'].add(*tube([(x+f*c,y+f*d,0),(x+f*.45*c,y+f*.45*d,.24*s),(x+t*c,y+t*d,h),(x+(t+.05*s)*c,y+(t+.05*s)*d,h+.03*s),(x+(t+.09*s)*c,y+(t+.09*s)*d,h-.01*s)],lambda u:(.006 if u<.55 else .014 if u<.95 else .004)*s,5))
    P['rope'].add(*tube([(x,y,.21*s),(x,y,.225*s),(x,y,.25*s),(x,y,.265*s)],lambda u:(.052+.012*math.sin(math.pi*u))*s,12))
def food():
    P=NEW('straw','rope','wood','burlap')
    for x,y,s in((-.42,.20,1.),(-.10,.30,1.1),(.24,.22,1.),(-.26,-.08,.95),(.08,-.02,1.05),(.44,-.06,.9)): sheaf(P,x,y,s)
    for x in(-.75,-.25,.25,.75): P['wood'].add(*tube([(x,.56,0),(x+.01,.56,.34)],.024,7))
    for z in(.14,.27): P['wood'].add(*tube([(-.80,.555,z),(0,.57,z+.012),(.80,.555,z)],.016,6))
    for x,y,s in((-.52,-.34,1.),(-.34,-.42,.85)): b,c=sack(.10*s,.24*s,x*7); P['burlap'].add(*b,at(x,y,0)); P['rope'].add(*c,at(x,y,0))
    return P
def wood():
    P=NEW('wood','iron','rope')
    for j,n in enumerate((5,4,3,2)):
        for i in range(n): y=.02+(i-(n-1)/2)*.150; z=.075+j*.128; d=R.uniform(-.05,.05); P['wood'].add(*tube([(-.52+d,y,z),(0+d,y+R.gauss(0,.004),z),(.52+d,y,z)],.072+R.uniform(-.006,.004),11))
    for x in(-.60,.60):
        for y in(-.42,.46): P['wood'].add(*tube([(x*.62,y,0),(x*.62,y,.40)],.024,7))
    for x,y,r in((.72,-.30,.10),(-.74,-.26,.085),(-.66,.48,.09)): P['wood'].add(*tube([(x,y,0),(x,y,.05),(x,y,.15)],lambda t:r*(1.35-.35*min(1,t*2.2)),12))
    P['wood'].add(*tube([(.30,-.50,0),(.30,-.50,.20)],.105,14)); P['wood'].add(*tube([(.28,-.50,.26),(.42,-.62,.50)],.013,7)); P['iron'].add(*box(.15,.028,.065,.006,.002),at(.285,-.505,.235,0,.35,.6))
    for i in range(9): P['wood'].add(*box(.20,.05,.045,.008,.004),at(-.16+R.uniform(-.13,.13),-.52+R.uniform(-.08,.08),.03+.035*(i//4),0,0,R.uniform(0,3)))
    return P
def nugget(P,x,y,z,r): # a blocky crystal with a blunt top: it has to read as gold from the height of the camera
    n=R.choice((5,6)); t=R.uniform(0,6); V=[]; F=[]
    for k,(q,h) in enumerate(((.62,-.55),(1.,-.05),(.84,.55),(.36,.95))):
        for i in range(n): a=i*math.tau/n+.12*k; e=1+R.uniform(-.13,.13); V.append((r*q*e*math.cos(a),r*q*e*math.sin(a),r*h))
    for k in range(3):
        for i in range(n): F.append((k*n+i,k*n+(i+1)%n,(k+1)*n+(i+1)%n,(k+1)*n+i))
    F.append(tuple(range(n-1,-1,-1))); F.append(tuple(3*n+i for i in range(n))); P.add(V,F,at(x,y,z,R.uniform(-.5,.5),R.uniform(-.5,.5),t))
def gold(): # a timbered mouth in a rocky knoll, thick veins on its sunny side, a heap before it and a loaded cart on its rails
    P=NEW('stone','wood','ore','ore_heap','iron'); K=((-.46,.34,.18,.38),(.0,.52,.30,.46),(.48,.34,.18,.37),(-.76,.10,.06,.20),(.78,.06,.06,.19),(.26,.74,.12,.32),(-.30,.74,.12,.30))
    for x,y,z,r in K:
        lump(P['stone'],x,y,z,r*.86)
        for _ in range(int(5+r*14)): a=R.uniform(0,math.tau); b=R.uniform(-.1,1.25); nugget(P['stone'],x+r*.70*math.cos(a)*math.cos(b),y+r*.70*math.sin(a)*math.cos(b),z+r*.60*math.sin(b),r*R.uniform(.24,.42))
    for x in(-.25,.25): P['wood'].add(*box(.095,.095,.62,.012),at(x,-.02,.31)); P['wood'].add(*box(.06,.30,.06,.01),at(x,-.16,.03))
    P['wood'].add(*box(.74,.12,.105,.014),at(0,-.02,.655)); P['wood'].add(*box(.62,.10,.07,.012),at(0,.09,.75)); P['iron'].add(*box(.42,.05,.54,.01),at(0,.05,.27))
    for x,y,z,r in K[:3]: # veins: nuggets in a line, not scattered like flowers
        for _ in range(2):
            a=R.uniform(-2.5,-.6); b=R.uniform(.35,.7); da=R.uniform(-.16,.16)
            for i in range(5): u=a+da*i; w=b+.17*i; q=r*.90; nugget(P['ore'],x+q*math.cos(u)*math.cos(w),y+q*math.sin(u)*math.cos(w),z+q*math.sin(w)*.80,R.uniform(.050,.078))
    for _ in range(34): a=R.uniform(0,math.tau); q=.24*math.sqrt(R.random()); nugget(P['ore_heap'],-.52+q*math.cos(a),-.40+q*math.sin(a),.04+.20*(1-q/.24),R.uniform(.045,.075))
    for y in(-.12,-.28,-.44,-.60,-.76): P['wood'].add(*box(.42,.06,.03,.006),at(.10,y,.016))
    for x in(-.03,.23): P['iron'].add(*box(.022,.78,.026,.003),at(x,-.43,.044))
    P['wood'].add(*box(.34,.36,.20,.014),at(.10,-.50,.20)); [P['iron'].add(*box(.36,.03,.21,.004),at(.10,y,.20)) for y in(-.64,-.36)]; [P['iron'].add(*tube([(x,y,.085),(x+.035,y,.085)],.062,12)) for x in(-.09,.255) for y in(-.40,-.60)]
    for _ in range(20): nugget(P['ore_heap'],.10+R.uniform(-.12,.12),-.50+R.uniform(-.13,.13),.33+R.uniform(0,.05),R.uniform(.045,.068))
    return P
tail=s0[s0.index('for name,make in'):].replace("(('tower',tower),('market',market),('foundry',foundry),('drill',drill))","(('food',food),('wood',wood),('gold',gold))").replace('mark_{name}','node_{name}'); exec(tail)
