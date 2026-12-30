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
def gold():
    P=NEW('stone','wood','ore','iron')
    for x,y,z,r in((-.38,.30,.16,.34),(.0,.42,.24,.40),(.40,.28,.16,.33),(-.62,.02,.07,.20),(.64,-.02,.07,.19),(.20,.62,.10,.28),(-.24,.62,.10,.26)): lump(P['stone'],x,y,z,r)
    for x in(-.20,.20): P['wood'].add(*box(.07,.07,.50,.01),at(x,-.02,.25))
    P['wood'].add(*box(.56,.085,.08,.012),at(0,-.02,.52)); P['iron'].add(*box(.34,.05,.42,.01),at(0,.03,.21))
    for _ in range(30):
        x,y,z,r=R.choice(((-.38,.30,.16,.33),(.0,.42,.24,.39),(.40,.28,.16,.32))); a=R.uniform(-2.7,-.4); b=R.uniform(.15,1.1); lump(P['ore'],x+r*math.cos(a)*math.cos(b)*.86,y+r*math.sin(a)*math.cos(b)*.86,z+r*math.sin(b)*.66,R.uniform(.022,.050),1.)
    for _ in range(26): a=R.uniform(0,math.tau); q=.15*math.sqrt(R.random()); lump(P['ore'],-.44+q*math.cos(a),-.40+q*math.sin(a),.03+.11*(1-q/.15),R.uniform(.026,.044),1.)
    for y in(-.12,-.26,-.40,-.54): P['wood'].add(*box(.34,.05,.025,.006),at(.04,y,.014))
    for x in(-.06,.14): P['iron'].add(*box(.018,.56,.022,.003),at(x,-.33,.036))
    P['wood'].add(*box(.26,.24,.17,.012),at(.04,-.42,.17)); [P['iron'].add(*tube([(x,y,.075),(x+.03,y,.075)],.05,10)) for x in(-.09,.14) for y in(-.35,-.49)]
    for _ in range(12): lump(P['ore'],.04+R.uniform(-.09,.09),-.42+R.uniform(-.08,.08),.27,R.uniform(.030,.048),1.)
    return P
tail=s0[s0.index('for name,make in'):].replace("(('tower',tower),('market',market),('foundry',foundry),('drill',drill))","(('food',food),('wood',wood),('gold',gold))").replace('mark_{name}','node_{name}'); exec(tail)
