"""The lie of the land in the hero story: one description for the painter (vale.py) and for the game.
Three lanes; a river aslant in a hollow; four heights between the lanes, climbed only by their ramps; a terrace under each keep.
python relief.py <out.json> bakes the grid the game walks on. x is across, d is away from our keep; the field turns into itself by half a turn."""
import sys,json,base64,math
import numpy as np
L=28.; HALF=6.5; LEVEL=-.40; STEP=.125; X0,D0=-7.,-1.; NX,ND=113,241
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
both=lambda l:[(x,d,*q) for x,d,*q in l]+[(-x,L-d,*q) for x,d,*q in l]
TOP=1.25; TERR=.85; FRONT=4.1; GATES=(-4.7,0.,4.7)
_turn={'n':'s','s':'n','e':'w','w':'e'}
def lane(P,k=6): # a bent road through a few places
    P=[P[0]]+list(P)+[P[-1]]; o=[]
    for a,b,c,e in zip(P,P[1:],P[2:],P[3:]):
        for t in np.linspace(0,1,k,endpoint=False): o.append(tuple(.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-e[q])*t*t+(3*b[q]-a[q]-3*c[q]+e[q])*t**3) for q in(0,1)))
    o.append(P[-1]); return list(zip(o,o[1:]))
SIDES=[[(0,2.0),(-3.1,2.7),(-4.7,4.4),(-4.9,7.2),(-4.7,10.4),(-4.95,14.)],[(0,2.0),(3.1,2.7),(4.7,4.4),(4.85,7.4),(5.0,10.6),(4.95,14.)],[(0,1.3),(0,2.0),(0,4.4)]]
# heights: middle, half width, half length, then the ramps: (side, where along it, half width); side n/s/e/w seen from our keep. All of it is given for our half and turned for theirs.
MAPS=dict(
 rift=dict(slope=-.45,river=True,heights=[(-2.45,9.3,1.02,2.35,[('n',-2.45,.62),('e',10.3,.66)]),(2.45,8.1,1.02,1.65,[('s',2.45,.62),('w',9.0,.58)])],
  sites=[(-4.9,9.2),(4.9,8.4)],bush=[(-2.5,9.0,.70),(2.5,7.7,.62),(-5.9,14.0,.72)],groves=[(-2.7,5.75,.55),(6.05,5.9,.60),(-6.1,11.7,.62)],spires=[(2.5,12.85,.42)],
  lanes=[[(0,4.4),(.1,9.),(0,14.)],[(-2.45,13.4),(-2.45,9.3)],[(-.1,10.5),(-2.45,10.2)],[(2.45,4.6),(2.45,8.)],[(.1,9.2),(2.45,9.)]]),
 mesa=dict(slope=0.,river=False,mid=(0.,14.,2.25,2.05,[('s',-1.05,.66),('n',1.05,.66),('e',13.0,.60),('w',15.0,.60)]),heights=[(-2.35,8.5,.95,1.45,[('s',-2.35,.62),('w',8.8,.55)]),(5.75,12.3,.80,1.75,[('s',5.75,.52)])],
  sites=[(-4.75,8.9),(2.6,8.2)],bush=[(-2.4,8.3,.62),(4.1,10.6,.70),(-3.4,12.0,.72)],groves=[(1.1,10.6,.50),(-6.0,11.6,.62),(5.9,6.6,.58)],spires=[],
  lanes=[[(0,4.4),(-.3,7.4),(-1.05,9.8),(-1.05,14.)],[(0,5.4),(1.6,7.4),(2.6,8.2),(3.3,10.4),(3.3,14.)],[(4.8,13.),(0,13.)],[(-2.35,5.0),(-2.35,8.2)],[(-4.8,8.8),(-2.4,8.8)],[(4.85,7.4),(5.75,9.4),(5.75,12.)]]),
 crag=dict(slope=0.,river=False,heights=[(-3.05,14.,1.55,2.3,[('s',-3.6,.62),('e',12.9,.58),('n',-2.5,.62)]),(2.3,8.3,.95,1.5,[('s',2.3,.60),('w',8.8,.55)])],
  sites=[(-3.05,14.),(4.8,8.8)],bush=[(2.35,8.1,.62),(0.,11.0,.75),(-5.95,10.6,.70)],groves=[(-2.4,7.6,.62),(5.95,11.9,.60),(-6.0,6.2,.55)],spires=[(-.95,9.4,.38)],
  lanes=[[(0,4.4),(.15,8.),(0,14.)],[(-3.6,9.4),(-3.6,14.)],[(0,12.9),(-3.,12.9)],[(2.3,4.9),(2.3,8.2)],[(0,8.8),(2.3,8.8)],[(-4.7,10.4),(-3.6,10.2)]]))
def use(kind):
    global HEIGHTS,SITES,BUSH,GROVES,SPIRES,PATHS,RIVER,SLOPE,M
    M=MAPS[kind]; RIVER=M['river']; SLOPE=M['slope']; HEIGHTS=list(M['heights']); HEIGHTS+=[(-x,L-d,a,b,[(_turn[s],-q if s in 'ns' else L-q,w) for s,q,w in r]) for x,d,a,b,r in M['heights']]
    if kind=='crag': HEIGHTS=[h for k,h in enumerate(HEIGHTS)]
    if 'mid' in M: HEIGHTS.append(M['mid'])
    SITES=both(M['sites'])+([(0.,14.)] if kind!='crag' else []); BUSH=both(M['bush']); GROVES=both(M['groves']); SPIRES=both(M['spires'])
    w=[q for l in SIDES+M['lanes'] for q in lane(l)]; PATHS=w+[((-a[0],L-a[1]),(-b[0],L-b[1])) for a,b in w]
def mid(x): return 14.+SLOPE*min(8.,max(-8.,x))
def _mid(X): return 14.+SLOPE*np.clip(X,-8,8)
def _wob(X,D): return .10*np.sin(X*2.3+D*1.1)+.07*np.sin(D*3.7-X*1.9)+.04*np.sin(X*7.1+D*5.3)
def _box(X,D,x,d,a,b,r=.55): # signed distance to a rounded block, negative inside
    u=np.abs(X-x)-(a-r); v=np.abs(D-d)-(b-r); return np.hypot(np.maximum(u,0),np.maximum(v,0))+np.minimum(np.maximum(u,v),0)-r
def _heights(X,D):
    h=np.zeros_like(X); k=np.zeros_like(X)
    for x,d,a,b,ramps in HEIGHTS:
        q=_box(X,D,x,d,a,b); w=q+_wob(X,D)*.8; up=1-sm(-.10,.22,w); face=sm(-.22,-.02,w)*(1-sm(.24,.44,w)); on=np.zeros_like(X)
        for s,p,hw in ramps:
            if s in'ns': f=1 if s=='n' else -1; t=(D-(d+f*(b-.55)))*f; side=np.abs(X-p); run=1.95
            else: f=1 if s=='e' else -1; t=(X-(x+f*(a-.55)))*f; side=np.abs(D-p); run=1.65
            m=(1-sm(hw*.95,hw*1.25,side))*(t>-.4)*(t<run+.05); r=np.clip(1-t/run,0,1); up=np.where(m>0,up*(1-m)+r*m,up); on=np.maximum(on,(1-sm(hw*.85,hw*1.10,side))*(t>-.5)*(t<run+.3))
        h=np.maximum(h,up*TOP); k=np.maximum(k,face*(1-on))
    return h,k
def _terrace(X,D): # the ground each keep stands on: a stone step, broken by three ramps
    h=np.zeros_like(X); k=np.zeros_like(X)
    for E,Y in((D,X),(L-D,-X)):
        w=E-FRONT+_wob(X,D)*1.4-.35*np.exp(-((np.abs(Y)-2.35)/.9)**2); up=1-sm(-.10,.22,w); face=sm(-.22,-.02,w)*(1-sm(.24,.44,w)); on=np.zeros_like(X)
        for p in GATES: side=np.abs(Y-p); m=(1-sm(.80,1.10,side))*(E>FRONT-.7)*(E<FRONT+1.55); r=np.clip(1-(E-FRONT+.5)/1.95,0,1); r=r*r*(3-2*r); up=np.where(m>0,up*(1-m)+r*m,up); on=np.maximum(on,(1-sm(.72,.98,side))*(E>FRONT-1.)*(E<FRONT+1.8))
        h=np.maximum(h,up*TERR); k=np.maximum(k,face*(1-on))
    return h,k
def height(X,D):
    X=np.asarray(X,float); D=np.asarray(D,float); h,_=_heights(X,D); t,_=_terrace(X,D); v=np.abs(D-_mid(X)+.10*np.sin(X*1.7)); return np.maximum(h,t*(1-sm(7.2,9.5,np.abs(X))))-(.55*(1-sm(.55,1.75,v)) if RIVER else 0.)
def rock(X,D): X=np.asarray(X,float); D=np.asarray(D,float); return np.maximum(_heights(X,D)[1],_terrace(X,D)[1]*(1-sm(6.9,8.,np.abs(X))))
def solid(X,D): return sum((np.hypot(X-x,D-d)<q).astype(float) for x,d,q in GROVES+SPIRES)>0
def water(X,D): X=np.asarray(X,float); return np.zeros_like(X) if not RIVER else 1-sm(.72,1.0,np.abs(np.asarray(D,float)-_mid(X)+.10*np.sin(X*1.7)))
def bake():
    xs=X0+np.arange(NX)*STEP; ds=D0+np.arange(ND)*STEP; X,D=np.meshgrid(xs,ds); h=np.maximum(height(X,D),LEVEL-.02); g=np.hypot(*np.gradient(h,STEP)); shut=(rock(X,D)>.30)|(g>1.35)|solid(X,D)
    tall=np.zeros_like(h) # what trees and spires hide of the men behind them
    for x,d,q in GROVES+SPIRES: tall=np.maximum(tall,(1.35 if (x,d,q) in GROVES else .3)*np.sqrt(np.clip(1-(np.hypot(X-x,D-d)/(q*1.15))**2,0,1)))
    e=lambda a,k=100,o=0: base64.b64encode(np.clip(np.round((a+o)*k),0,255).astype('u1').tobytes()).decode()
    return dict(h=e(h,100,1),shut=e(shut,1),tall=e(tall),river=RIVER,slope=SLOPE,sites=[dict(x=x,d=d) for x,d in SITES],bush=[list(b) for b in BUSH],perch=[[h[0],h[1]] for h in HEIGHTS]),h,shut
if __name__=='__main__':
    out=dict(_note='baked by tools/pipeline/relief.py',step=STEP,x0=X0,d0=D0,nx=NX,nd=ND,lands={})
    for k in MAPS:
        use(k); out['lands'][k],h,s=bake(); print(k)
        for j in range(ND-1,-1,-5): print('%5.1f '%(D0+j*STEP)+''.join('#' if s[j,i] else ('^' if h[j,i]>.7 else '/' if h[j,i]>.2 else '~' if h[j,i]<-.3 else '.') for i in range(0,NX,3)))
    json.dump(out,open(sys.argv[1],'w'))
else: use('rift')
