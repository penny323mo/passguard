"""The lie of the land in the hero story: one description for the painter (vale.py) and for the game.
Open country, 38 by 38: two keeps far apart, a few roads between them, and wild ground on all sides with hills, woods, high grass and outlaw camps.
python relief.py <out.json> [picture dir] bakes the grid the game walks on. x is across, d is away from the viewer; the field turns into itself by half a turn."""
import sys,json,base64,math
import numpy as np
L=38.; HALF=19.; LEVEL=-.40; STEP=.2; X0,D0=-20.,-1.; NX,ND=201,201; TOP=1.25; TERR=.85
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
turn=lambda l:[(-x,L-d,*q) for x,d,*q in l]
both=lambda l:[(x,d,*q) for x,d,*q in l]+turn(l)
def lane(P,k=6): # a bent road through a few places
    P=[P[0]]+list(P)+[P[-1]]; o=[]
    for a,b,c,e in zip(P,P[1:],P[2:],P[3:]):
        for t in np.linspace(0,1,k,endpoint=False): o.append(tuple(.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-e[q])*t*t+(3*b[q]-a[q]-3*c[q]+e[q])*t**3) for q in(0,1)))
    o.append(P[-1]); return list(zip(o,o[1:]))
# a hill: how high, the round lumps it is made of (x, d, radius), its ramps (from a place on top, to a place at the foot, half width). All of it is given for our half and turned for theirs; 'mid' hills turn into themselves.
MAPS=dict(
 rift=dict(river=(-1.,1.3),keep=(-13.5,4.5),mid=[],hills=[
   (TERR,[(-14,4.4,4.1),(-11.6,3.9,3.1),(-14.6,7.0,2.8)],[((-14.8,8.6),(-14.8,11.6),1.05),((-9.8,3.6),(-6.8,3.6),1.05),((-11.5,7.0),(-9.2,9.3),1.05)]),
   (TOP,[(-9.8,16.6,2.2),(-7.7,18.6,1.8),(-10.8,19.2,1.7)],[((-9.8,15.4),(-9.4,12.6),.80),((-6.9,19.6),(-5.2,21.8),.75)]),
   (TOP,[(.0,8.7,1.9),(2.5,9.1,2.0)],[((-.9,8.7),(-3.7,9.0),.75),((2.8,8.2),(2.9,5.4),.75)]),
   (1.0,[(4.4,13.0,1.3)],[((3.9,13.0),(1.6,13.4),.65)])],
  sites=[(-14.6,23.6),(5.6,3.8)],mids=[(0.,19.)],camps=[(-11.9,26.2),(-4.6,6.2)],
  bush=[(-9.6,17.0,.85),(1.4,9.0,.80),(-16.9,15.4,.90),(-3.9,17.6,.85),(9.4,5.8,.85),(-6.2,24.0,.80)],
  groves=[(-12.6,14.0,.90),(-6.0,13.9,.75),(-12.4,21.4,.85),(-7.6,22.4,.70),(-6.9,6.4,.70),(-2.6,3.0,0.),(6.2,10.4,.85),(-1.6,12.2,.75),(-17.4,20.0,.80),(1.0,5.6,.55),(8.6,2.0,.70)],spires=[(-2.6,20.9,.45),(-13.2,17.6,.40)],
  lanes=[[(-13.5,5.5),(-14.8,9.),(-15.0,15.),(-14.6,23.6),(-14.9,30.),(-12.,33.4),(-5.6,34.2)],[(-13.5,5.5),(-10.,8.5),(-5.,14.2),(0,19.)],[(-9.4,12.6),(-9.6,16.),(-7.4,18.8),(-5.2,21.8),(-2.4,23.)],[(-3.8,9.0),(0,8.8),(2.7,8.4),(2.9,5.4),(5.6,3.8)],[(-5.8,13.2),(-4.4,10.4),(-4.6,6.2),(-6.,4.)],[(-14.6,23.6),(-11.9,26.2),(-7.,25.),(-5.2,21.8)]],
  ),
 mesa=dict(river=None,keep=(0.,4.5),mid=[(TOP,[(0.,19.,4.2),(-3.3,20.5,2.6),(3.3,17.5,2.6)],[((-1.3,16.2),(-1.8,12.4),.95),((1.3,21.8),(1.8,25.6),.95),((-4.8,20.0),(-8.6,19.4),.90),((4.8,18.0),(8.6,18.6),.90)])],hills=[
   (TERR,[(0,3.6,4.3),(-3.0,4.3,2.9),(3.0,4.3,2.9)],[((0,6.8),(0,10.0),1.05),((-5.0,5.2),(-7.7,6.7),1.05),((5.0,5.2),(7.7,6.7),1.05)]),
   (TOP,[(-10.6,11.6,2.2),(-12.4,13.4,1.8)],[((-10.2,10.4),(-9.5,7.6),.80),((-12.0,14.6),(-11.0,17.3),.75)]),
   (TOP,[(8.6,10.4,1.9),(10.7,11.7,1.8)],[((7.6,10.2),(4.8,9.8),.75),((11.4,12.6),(13.2,14.8),.75)]),
   (1.0,[(-16.4,23.2,1.5)],[((-15.8,23.6),(-13.6,24.6),.65)])],
  sites=[(-14.6,8.4),(13.8,8.2)],mids=[(0.,19.)],camps=[(-5.9,14.4),(16.4,16.6)],
  bush=[(-11.6,12.6,.85),(9.6,11.0,.80),(-3.9,11.2,.85),(5.6,13.4,.85),(-15.8,16.6,.90),(16.6,11.6,.80)],
  groves=[(-7.4,10.0,.80),(3.0,12.2,.70),(-9.2,23.0,.90),(-14.0,20.0,.85),(13.4,11.2,.0),(8.0,14.6,.80),(-16.8,12.2,.75),(10.6,4.4,.85),(-10.8,3.6,.85),(17.2,4.6,.80),(-4.2,8.4,.55)],spires=[(-7.6,17.0,.45),(12.6,17.4,.40)],
  lanes=[[(0,5.5),(0,9.),(-1.7,12.4),(-1.2,16.4),(0,19.)],[(0,5.5),(-5.4,5.4),(-9.4,7.2),(-14.6,8.4),(-15.4,14.),(-13.6,19.),(-12.6,25.),(-13.8,29.8)],[(0,5.5),(5.4,5.4),(9.4,6.9),(13.8,8.2)],[(-9.5,7.6),(-10.3,10.6),(-12.,14.),(-11.,17.3),(-8.6,19.4),(-4.8,20.)],[(4.8,9.8),(8.,10.3),(11.2,12.4),(13.2,14.8),(12.,20.)],[(-1.7,12.4),(-5.9,14.4),(-8.6,19.4)],[(0,9.6),(4.8,9.8),(6.4,15.),(8.6,18.6)]]),
 crag=dict(river=None,keep=(13.5,4.5),mid=[],hills=[
   (TERR,[(14,4.4,4.1),(11.6,3.9,3.1),(14.6,7.0,2.8)],[((14.8,8.6),(14.8,11.6),1.05),((9.8,3.6),(6.8,3.6),1.05),((11.5,7.0),(9.2,9.3),1.05)]),
   (TOP,[(-5.4,13.6,2.6),(-7.8,12.0,2.3),(-3.9,15.4,1.8)],[((-4.6,12.2),(-2.4,9.8),.85),((-9.0,12.4),(-12.2,13.2),.80),((-3.9,16.2),(-4.4,19.4),.75)]),
   (TOP,[(3.6,9.0,1.8),(1.5,8.2,1.6)],[((.9,8.0),(-2.0,7.3),.75),((4.2,8.2),(5.6,5.8),.75)]),
   (TOP,[(10.7,16.0,1.8),(12.2,17.6,1.6)],[((10.5,14.9),(9.9,12.2),.75),((12.8,18.4),(14.8,20.0),.70)])],
  sites=[(-6.6,13.0),(14.8,14.6)],mids=[],camps=[(-3.4,4.2),(16.4,22.6)],
  bush=[(-4.2,15.2,.70),(2.6,8.7,.80),(11.4,16.8,.80),(6.6,15.2,.90),(-10.2,9.6,.85),(-9.6,17.4,.85)],
  groves=[(7.4,7.0,.75),(-.6,11.6,.80),(4.4,12.2,.75),(-13.0,10.0,.90),(-12.4,16.4,.80),(8.4,18.6,.80),(17.2,17.8,.80),(-8.0,7.0,.80),(1.6,4.8,.60),(-16.6,6.4,.90),(-7.4,20.6,.75)],spires=[(1.9,14.4,.45),(17.2,11.6,.40),(-13.6,4.6,.45)],
  lanes=[[(13.5,5.5),(10.,8.5),(5.,14.),(0,19.)],[(13.5,5.5),(14.8,9.),(14.8,14.6),(16.,20.),(15.,27.),(9.,33.4),(3.4,33.8)],[(-2.4,9.8),(-4.8,12.4),(-6.6,13.),(-9.4,12.5),(-12.4,13.3),(-15.4,14.6)],[(-4.4,19.4),(-3.9,16.),(-5.4,13.4)],[(-3.4,4.2),(-2.4,9.8)],[(-2.,7.3),(1.2,8.1),(4.,8.6),(5.6,5.8),(5.4,3.8)],[(9.9,12.2),(10.6,15.4),(12.6,18.2),(15.8,20.4)],[(-4.4,19.4),(-1.4,18.6)]]),
 # reeds on both banks of a winding river: patches so near one another that fire runs along a bank, but not over the water
 marsh=dict(river=(.25,3.0),keep=(0.,4.5),mid=[],hills=[
   (TERR,[(0,3.6,4.3),(-3.0,4.3,2.9),(3.0,4.3,2.9)],[((0,6.8),(0,10.0),1.05),((-5.0,5.2),(-7.7,6.7),1.05),((5.0,5.2),(7.7,6.7),1.05)]),
   (TOP,[(-7.4,11.2,2.0),(-9.2,12.4,1.7)],[((-6.4,10.8),(-3.6,10.0),.80),((-9.6,13.5),(-10.6,16.1),.75)]),
   (TOP,[(9.4,13.0,1.9),(11.2,14.2,1.7)],[((8.4,12.4),(5.8,11.2),.80),((11.8,15.2),(13.0,17.8),.75)])],
  sites=[(-14.4,7.6),(13.8,9.0)],mids=[(0.,19.)],camps=[(10.4,7.6),(-16.6,15.8)],
  bush=[(-2.6,12.2,1.20),(2.8,13.0,1.20),(2.1,16.7,1.20),(5.6,15.6,1.15),(-12.3,10.4,1.05),(-16.6,9.3,.85),(15.8,12.8,1.05),(16.3,16.5,1.0)],
  groves=[(8.0,9.6,.60),(-4.8,13.6,.55),(-17.2,5.6,.80),(12.6,11.2,.60),(16.8,6.2,.85),(-11.4,3.6,.85),(10.6,3.6,.85),(15.6,20.4,.80),(-12.6,13.0,.55)],spires=[(3.8,10.4,.40),(7.0,16.6,.35)],
  lanes=[[(0,5.5),(0,9.),(.2,13.),(-.2,16.),(0,19.)],[(0,5.5),(-5.4,5.4),(-9.4,7.4),(-14.4,7.6),(-14.6,12.),(-14.,18.),(-13.8,29.)],[(0,5.5),(5.4,5.4),(9.4,7.),(13.8,9.),(14.,14.6),(13.4,19.),(14.4,30.4)],[(-3.6,10.0),(-6.6,10.9),(-9.4,12.7),(-10.6,16.1)],[(5.8,11.2),(8.6,12.5),(11.4,14.4),(13.,17.8)]]),
 # the open valley of the first chapter: a wide middle road looked down upon from two ridges, and a longer way round on each side
 glen=dict(river=None,keep=(-4.,4.5),mid=[],hills=[
   (TERR,[(-4,3.6,4.3),(-7.0,4.3,2.9),(-1.0,4.3,2.9)],[((-4,6.8),(-4,10.0),1.05),((-9.0,5.2),(-11.7,6.7),1.05),((1.0,5.2),(3.7,6.7),1.05)]),
   (TOP,[(6.2,11.4,2.1),(8.4,12.6,1.9)],[((5.0,11.2),(2.0,10.8),.90),((8.9,13.8),(9.8,16.6),.80)]),
   (TOP,[(-6.4,14.8,1.8),(-6.9,16.7,1.6)],[((-6.3,13.6),(-6.0,10.7),.80),((-5.8,17.0),(-2.9,18.0),.75)])],
  sites=[(-11.6,16.0)],mids=[(0.,19.)],camps=[(10.2,4.6),(-16.2,11.6)],
  bush=[(-2.6,13.2,1.05),(2.6,14.6,1.05),(-13.0,11.8,1.10),(13.4,13.6,1.10),(-9.6,20.2,.90),(1.6,8.6,.85)],
  groves=[(-10.2,10.0,.70),(14.8,8.4,.85),(-15.8,15.2,.85),(9.0,6.5,.55),(-16.4,5.4,.85),(15.8,17.6,.80),(4.6,17.4,.55),(6.6,3.0,.70),(-14.6,20.4,.70)],spires=[(-9.0,13.2,.40),(11.6,16.0,.40)],
  lanes=[[(-4,5.5),(-4,9.),(-2.2,13.),(-.8,16.),(0,19.)],[(-4,5.5),(-9.4,5.4),(-12.6,8.2),(-12.8,12.),(-11.6,16.),(-12.6,21.),(-12.8,26.),(-9.6,30.8),(-3.6,31.4),(3.,32.5)],[(-4,5.5),(1.4,5.4),(5.2,7.0),(10.4,9.4),(12.4,14.),(12.,18.),(11.6,22.)],[(2.,10.8),(5.4,11.2),(8.6,13.),(9.8,16.6),(11.6,22.)],[(-6.,10.7),(-6.4,14.),(-6.4,16.9),(-2.9,18.),(0,19.)],[(-4,9.6),(2.,10.8)]]),
 # the wide river of the second chapter: it bends round a hill on either bank, whose bowmen reach over the water; four rings stand by the crossings
 bank=dict(river=(-.35,2.6),keep=(5.,4.5),mid=[],hills=[
   (TERR,[(5,3.6,4.3),(2.0,4.3,2.9),(8.0,4.3,2.9)],[((5,6.8),(5,10.0),1.05),((0.0,5.2),(-2.7,6.7),1.05),((10.0,5.2),(12.7,6.7),1.05)]),
   (TOP,[(-3.6,14.2,2.1),(-5.8,13.2,1.9)],[((-2.6,13.2),(-.4,11.0),.85),((-7.0,13.8),(-9.8,15.0),.80)]),
   (1.0,[(9.6,11.4,1.6)],[((9.0,10.6),(7.0,8.9),.70)])],
  sites=[(-11.4,13.6),(2.6,14.6)],mids=[],camps=[(-9.6,4.6),(16.0,8.4)],
  bush=[(1.8,11.4,1.05),(-7.4,17.6,1.05),(-14.6,16.6,1.10),(12.9,10.4,1.05),(-3.2,9.2,.90),(6.6,13.4,.90)],
  groves=[(-6.9,11.0,.55),(-15.8,10.6,.85),(-13.2,6.6,.85),(15.6,4.4,.85),(-5.6,4.2,.75),(15.9,16.0,.75),(-7.2,8.2,.55),(16.2,12.6,.80)],spires=[(-.6,16.6,.35)],
  lanes=[[(5,5.5),(5,9.),(3.4,12.),(2.6,14.6),(1.2,17.),(0,19.)],[(5,5.5),(-.4,5.4),(-3.6,7.2),(-8.6,9.),(-11.6,11.2),(-11.4,13.6),(-12.6,19.),(-12.4,24.),(-11.,28.)],[(5,5.5),(10.4,5.4),(13.8,8.),(14.2,12.),(12.4,17.),(11.4,24.4)],[(2.6,14.6),(-.4,11.),(-3.4,13.8),(-6.8,13.7),(-9.8,15.),(-11.4,13.6)],[(5,9.),(7.,8.9),(9.4,11.2)]]))
def use(kind):
    global HILLS,SITES,BUSH,GROVES,SPIRES,CAMPS,PATHS,RIVER,SLOPE,BEND,KEEPS,PERCH,M
    M=MAPS[kind]; RIVER=M['river'] is not None; SLOPE,BEND=M['river'] or (0.,0.); t=lambda p:(-p[0],L-p[1])
    HILLS=M['hills']+[(h,[(*t(c),c[2]) for c in l],[(t(a),t(b),w) for a,b,w in r]) for h,l,r in M['hills']]+M['mid']
    PERCH=[tuple(np.mean([c[:2] for c in l],0)) for h,l,r in HILLS if h!=TERR]
    SITES=both(M['sites'])+M['mids']; CAMPS=both(M['camps']); BUSH=both(M['bush']); GROVES=[q for q in both(M['groves']) if q[2]>0]; SPIRES=both(M['spires']); KEEPS=both([M['keep']])
    w=[q for l in M['lanes'] for q in lane(l)]; PATHS=w+[(t(a),t(b)) for a,b in w]
def _mid(X): X=np.asarray(X,float); return L/2+SLOPE*X+BEND*np.sin(X*.5)
def mid(x): return float(_mid(x))
def stream(X,D): X=np.asarray(X,float); return np.abs(np.asarray(D,float)-_mid(X)+.12*np.sin(X*1.7))/math.sqrt(1+SLOPE**2) # how far from the middle of the water
def _wob(X,D): return .10*np.sin(X*2.3+D*1.1)+.07*np.sin(D*3.7-X*1.9)+.04*np.sin(X*7.1+D*5.3)+.16*np.sin(X*.9+1.3*np.sin(D*.7))*np.cos(D*.8)
def _lump(X,D,l,k=.9): # signed distance to round lumps grown together, negative inside
    return -k*np.log(sum(np.exp(-(np.hypot(X-x,D-d)-r)/k) for x,d,r in l))
def _hills(X,D):
    h=np.zeros_like(X); k=np.zeros_like(X)
    for top,l,ramps in HILLS:
        w=_lump(X,D,l)+_wob(X,D); up=1-sm(-.12,.26,w); face=sm(-.26,-.02,w)*(1-sm(.28,.50,w)); on=np.zeros_like(X)
        for a,b,hw in ramps:
            v=np.array(b)-np.array(a); n=math.hypot(*v); u=v/n; s=(X-a[0])*u[0]+(D-a[1])*u[1]; side=np.abs((X-a[0])*u[1]-(D-a[1])*u[0]); m=(1-sm(hw*.95,hw*1.35,side))*(s>-.2)*(s<n+.05); r=1-sm(0,1,np.clip(s/n,0,1))
            up=np.where(m>0,up*(1-m)+r*m,up); on=np.maximum(on,(1-sm(hw*.90,hw*1.15,side))*(s>-.4)*(s<n+.3))
        h=np.maximum(h,up*top); k=np.maximum(k,face*(1-on))
    return h,k
def border(X,D): # how deep a place lies in the woods that close the field: above nought nobody walks there
    X=np.asarray(X,float); D=np.asarray(D,float); q=np.minimum(HALF-np.abs(X),np.minimum(D,L-D)); s=X+D*1.7; f=np.sin(X*.55+D*.31)+.6*np.sin(X*.83-D*.71)
    return .75+.55*np.abs(f)-q
def height(X,D):
    X=np.asarray(X,float); D=np.asarray(D,float); h,_=_hills(X,D); return h*(1-sm(1.,3.2,border(X,D)))-(.55*(1-sm(1.0,2.2,stream(X,D))) if RIVER else 0.)
def rock(X,D): X=np.asarray(X,float); D=np.asarray(D,float); return _hills(X,D)[1]*(1-sm(.8,1.8,border(X,D)))
def solid(X,D): return sum((np.hypot(X-x,D-d)<q).astype(float) for x,d,q in GROVES+SPIRES)>0
def water(X,D): return np.zeros_like(np.asarray(X,float)) if not RIVER else 1-sm(1.12,1.5,stream(X,D))
def bake():
    xs=X0+np.arange(NX)*STEP; ds=D0+np.arange(ND)*STEP; X,D=np.meshgrid(xs,ds); h=np.maximum(height(X,D),LEVEL-.02); g=np.hypot(*np.gradient(h,STEP)); shut=(rock(X,D)>.30)|(g>1.35)|solid(X,D)|(border(X,D)>0)
    tall=np.zeros_like(h) # what trees and spires hide of the men behind them
    for x,d,q in GROVES+SPIRES: tall=np.maximum(tall,(1.35 if (x,d,q) in GROVES else .3)*np.sqrt(np.clip(1-(np.hypot(X-x,D-d)/(q*1.15))**2,0,1)))
    e=lambda a,k=100,o=0: base64.b64encode(np.clip(np.round((a+o)*k),0,255).astype('u1').tobytes()).decode(); r2=lambda l:[[round(float(v),3) for v in q] for q in l]
    return dict(step=STEP,x0=X0,d0=D0,nx=NX,nd=ND,long=L,half=HALF,keep=r2(KEEPS),h=e(h,100,1),shut=e(shut,1),tall=e(tall),river=RIVER,slope=SLOPE,bend=BEND,sites=[dict(x=x,d=d) for x,d in SITES],camps=r2(CAMPS),bush=r2(BUSH),perch=r2(PERCH)),h,shut
if __name__=='__main__':
    out=dict(_note='baked by tools/pipeline/relief.py',lands={})
    for k in MAPS:
        use(k); out['lands'][k],h,s=bake()
        if len(sys.argv)>2: # a plan to look at
            c=np.zeros((ND,NX,3)); t=np.clip(h/1.25,0,1)[...,None]; c[:]=(.30,.42,.24); c=c*(1-t)+np.array((.78,.74,.50))*t; c[h<-.3]=(.25,.45,.62); X,D=np.meshgrid(X0+np.arange(NX)*STEP,D0+np.arange(ND)*STEP)
            for a,b in PATHS: a,b=np.array(a),np.array(b); v=b-a; q=np.clip(((X-a[0])*v[0]+(D-a[1])*v[1])/(v@v+1e-9),0,1); c[np.hypot(X-a[0]-q*v[0],D-a[1]-q*v[1])<.35]*=1.25
            c[s]=(.10,.12,.08)
            for l,q in((SITES,(1,1,1)),(CAMPS,(.9,.3,.2)),(KEEPS,(.3,.5,1))):
                for x,d in l: c[np.hypot(X-x,D-d)<.8]=q
            for x,d,q in BUSH: c[np.abs(np.hypot(X-x,D-d)-q)<.15]=(.9,.9,.2)
            i=(np.clip(c[::-1],0,1)*255).astype('u1').repeat(3,0).repeat(3,1); open(f'{sys.argv[2]}/{k}.ppm','wb').write(b'P6\n%d %d\n255\n'%(i.shape[1],i.shape[0])+i.tobytes())
    json.dump(out,open(sys.argv[1],'w'))
else: use('rift')
