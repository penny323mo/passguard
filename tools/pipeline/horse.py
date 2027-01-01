"""War horse (CC0 mesh, new skeleton animation) with barding and rider. One combined skeleton: 20 rider bones + 18 horse bones."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import units as U
from units import *
import kit
HS=.178; NB0=len(BONES)
HB=['body','neck','headh','fl1','fl2','fl3','fr1','fr2','fr3','rump','bl1','bl2','bl3','br1','br2','br3','tail1','tail2']
# source armature bone -> ours ; names in the file for the hind legs are swapped left/right
MAP={'Bone':'body','Bone.001':'neck','Bone.002':'headh','Bone.001_L':'headh','Bone.001_R':'headh','Bone_L':'fr1','Bone_L.001':'fr2','Bone_L.002':'fr3','Bone_R':'fl1','Bone_R.001':'fl2','Bone_R.002':'fl3','Bone_L.003':'bl1','Bone_L.004':'bl2','Bone_L.005':'bl3','Bone_R.003':'br1','Bone_R.004':'br2','Bone_R.005':'br3','Bone.003':'tail1','Bone.004':'tail2'}
def load():
    bpy.ops.wm.open_mainfile(filepath=SRC+'characters/horse_oga/riggedHorse.blend',load_ui=False,use_scripts=False)
    o=bpy.data.objects['Plane']; me=o.data; M=np.array(o.matrix_world); V=np.array([v.co for v in me.vertices])@M[:3,:3].T+M[:3,3]; F=[tuple(p.vertices) for p in me.polygons]
    g={v.index:v.name for v in o.vertex_groups}; W=np.zeros((len(V),NB0+len(HB)))
    for v in me.vertices:
        for q in v.groups:
            n=g[q.group]
            if n in MAP: W[v.index,NB0+HB.index(MAP[n])]+=q.weight
    ex=[]
    for n in('BezierCurve','BezierCurve.005'):
        x=bpy.data.objects[n]; M=np.array(x.matrix_world); ex.append((np.array([v.co for v in x.data.vertices])@M[:3,:3].T+M[:3,3],[tuple(p.vertices) for p in x.data.polygons]))
    z0=V[:,2].min(); T=lambda P:(P-[0,.2,z0])*HS
    return T(V),F,W,[(T(a),b) for a,b in ex],T
hj={}
def setj(T):
    raw=dict(body=(0,3.27,2.08),neck=(0,-2.27,1.9),headh=(0,-6.4,4.0),fl1=(.95,-2.3,.3),fl2=(1.12,-2.1,-1.75),fl3=(1.15,-1.95,-3.75),rump=(0,3.0,2.0),bl1=(.92,3.35,.9),bl2=(.95,2.95,-1.55),bl3=(1.02,3.45,-3.35),tail1=(0,4.75,2.2),tail2=(0,5.4,.0))
    for k,v in raw.items():
        hj[k]=T(np.array([v],float))[0]
        if k[1:2]=='l' and k[-1].isdigit(): hj[k[0]+'r'+k[2:]]=hj[k]*[-1,1,1]
def leg_pose(k,ph,amp):
    """Joint pitch angles (deg, + swings the limb forward) for one leg; ph 0..1, stance first."""
    st=.42 if amp>.6 else .60
    if ph<st: q=ph/st; a=(32-62*q)*amp; b=-4*(1-q)*amp; c=(6-26*q*q)*amp
    else:
        q=(ph-st)/(1-st); s=math.sin(math.pi*q); a=(-30+62*(q*q*(3-2*q)))*amp+(10*s*amp if k=='f' else 4*s*amp); b=(-82 if k=='f' else 62)*s**1.2*amp**.7*(1 if k=='f' else 1); c=(-58*s if k=='f' else -52*s)*amp**.7
    if k=='b' and ph<st: b=6*amp*math.sin(math.pi*ph/st)
    return a,b,c
def horse_world(p):
    """p: dict(z,pitch,roll,yaw,neck,head,legs{fl,fr,bl,br:(a,b,c)},tail) -> matrices for the horse bones."""
    W={}; Rb=eul(p.get('yaw',0),p.get('pitch',0),p.get('roll',0)); piv=(hj['body']+hj['neck'])/2*[1,1,0]+[0,0,1.05]; R0=lambda x:piv+Rb@(x-piv)+np.array([0,p.get('y',0),p.get('z',0)])
    def set_(n,R,pos): W[n]=(R,pos)
    set_('body',Rb,R0(hj['body'])); set_('rump',Rb,R0(hj['rump'])); Rn=Rb@rx(math.radians(p.get('neck',0))); set_('neck',Rn,R0(hj['neck'])); set_('headh',Rn@rx(math.radians(p.get('head',0))),R0(hj['neck'])+Rn@(hj['headh']-hj['neck']))
    for l in('fl','fr','bl','br'):
        a,b,c=[math.radians(-x) for x in p['legs'][l]]; R1=Rb@rx(a); p1=R0(hj[l+'1']); R2=R1@rx(b); p2=p1+R1@(hj[l+'2']-hj[l+'1']); R3=R2@rx(c); p3=p2+R2@(hj[l+'3']-hj[l+'2']); set_(l+'1',R1,p1); set_(l+'2',R2,p2); set_(l+'3',R3,p3)
    t=p.get('tail',0); Rt=Rb@rx(math.radians(t)); set_('tail1',Rt,R0(hj['tail1'])); Rt2=Rt@rx(math.radians(t*.5+p.get('tail2',0))); set_('tail2',Rt2,R0(hj['tail1'])+Rt@(hj['tail2']-hj['tail1']))
    return [mat(R,pos)@mat(np.eye(3),-hj[n]) for n,(R,pos) in ((n,W[n]) for n in HB)],Rb,R0
SEAT=None
def solve_all(c):
    H,Rb,R0=horse_world(c['h']); s=R0(SEAT)-SEAT; r=dict(c['r']); base=[m for m in solve(r)]; G=mat(Rb,s+SEAT-Rb@SEAT); return [G@m for m in base]+H
RB=dict(C.RIDE);  PITCH=float(os.environ.get('PITCH','-1'))
def gait(period,amp,offs,bounce,pitch,rider,fps=60,neck=0,seatlag=.0):
    n=int(round(period*fps)); o=[]
    for f in range(n):
        ph=f/n; w=2*math.pi*ph; legs={l:leg_pose(l[0],(ph+offs[l])%1,amp) for l in offs}
        h=dict(z=bounce*math.sin(w+.9)-bounce*.6,pitch=pitch*math.sin(w-.5),legs=legs,neck=neck-pitch*1.7*math.sin(w-.8),head=pitch*1.2*math.sin(w-.4)-neck*.5,tail=(-34 if amp>.6 else -6)+6*math.sin(w),tail2=10*math.sin(w-1))
        r=dict(rider); r['hp']=np.array(rider['hp'])+[0,0,.030*amp*max(0,math.sin(w+.2))]; r['sr']=np.array(rider['sr'])-[0,pitch*.9*math.sin(w-.6),0]; r['hd']=np.array(rider['hd'])+[0,pitch*.5*math.sin(w-.6),0]; o.append(dict(h=h,r=r))
    return o
def build_clips():
    ride=dict(RB); lance=dict(RB,sr=(6,22,0),hd=(-4,-18,0),ar=(-.27,-.02,-.20),pr=(.10,-1,.0),prx=(1,0,0),er=(-.9,.6,.1)); up=dict(RB,ar=(-.36,-.20,-.12),pr=(-.06,-.22,1))
    still={l:(0,0,0) for l in('fl','fr','bl','br')}; n=120; idle=[]
    for f in range(n): w=2*math.pi*f/n; L=dict(still); L['fr']=(max(0,math.sin(w))*16,-max(0,math.sin(w))*34,-20*max(0,math.sin(w))); idle.append(dict(h=dict(z=.004*math.sin(2*w),legs=L,neck=4*math.sin(w),head=-3*math.sin(w+.7),tail=5*math.sin(2*w),tail2=8*math.sin(2*w-1)),r=dict(up,sr=np.array(up['sr'])+[0,1.2*math.sin(2*w),0])))
    four=dict(bl=.0,fl=.25,br=.5,fr=.75); gal=dict(br=.0,bl=.12,fr=.34,fl=.48)
    d={'idle':(idle,True,{}),'walk':(gait(1.0,.42,four,.012,1.2,up),True,{'speed':1.7}),'gallop':(gait(.46,1.0,gal,.075,6.5,lance,neck=14),True,{'speed':7.}),
       }
    # attack: the horse stands its ground, gathers itself, lifts its forehand and drives in; the rider draws the couched lance back and thrusts at .35 s. First and last frame are the same guard, held between two blows.
    ready=dict(RB,sr=(4,16,0),hd=(-2,-12,0),ar=(-.29,.04,-.18),pr=(.08,-1,.02),prx=(1,0,0),er=(-.9,.6,.1)); draw=dict(ready,sr=(-8,-20,0),hd=(4,18,0),ar=(-.30,.24,-.12),pr=(.10,-1,.06)); stab=dict(ready,sr=(20,36,0),hd=(-12,-28,0),ar=(-.16,-.50,-.10),pr=(.04,-1,-.10))
    R=keyed([(0,{}),(.20,draw),(.26,draw),(.35,stab),(.46,stab),(.80,ready)],.90,ready); at=[]
    ease=lambda t,k:next((a[1]+(b[1]-a[1])*(lambda q:q*q*(3-2*q))((t-a[0])/(b[0]-a[0])) for a,b in zip(k,k[1:]) if t<=b[0]),k[-1][1])
    for f,r in enumerate(R):
        t=f/60; back=ease(t,[(0,0),(.20,1),(.35,0),(1,0)]); hit=ease(t,[(0,0),(.22,0),(.35,1),(.48,.8),(.80,0),(1,0)]); L={l:(0,0,0) for l in still}
        L['fr']=(34*back+10*hit,-62*back,-34*back); L['fl']=(12*back+14*hit,-26*back,-14*back); L['bl']=(8*back-12*hit,8*back,0); L['br']=(6*back-9*hit,6*back,0)
        at.append(dict(h=dict(y=.05*back-.10*hit,z=.02*back-.015*hit,pitch=PITCH*(7*back-3*hit),legs=L,neck=-10*back+12*hit,head=8*back-8*hit,tail=-8*hit,tail2=14*hit),r=r))
    d['attack']=(at,False,{'contact':.35})
    # death: horse folds and rolls, rider is thrown to the side
    o=[]
    for f in range(73):
        t=f/60; q=min(t/.8,1); e=q*q*(3-2*q); L={l:((30 if l[0]=='f' else -18)*e,(-95 if l[0]=='f' else 70)*e,-50*e) for l in still}
        rr=np.array([20,0,80])*e; o.append(dict(h=dict(z=-.62*e,pitch=16*math.sin(math.pi*q)*.9,roll=78*max(0,(q-.25)/.75)**1.4,legs=L,neck=26*e,head=10*e,tail=-10),r=dict(up,rr=(0,0,0),sr=(20*e,30*e,0),ar=(-.5,-.2,.1*e),hp=np.array(up['hp'])+[0,0,0])))
    d['death_a']=(o,False,{}); d['death_b']=(o,False,{}); d['death_c']=(o,False,{}); d['hit']=([dict(h=dict(legs=still,z=0),r=dict(up,sr=(10*math.sin(math.pi*f/20),-14*math.sin(math.pi*f/20),0))) for f in range(21)],False,{}); d['lift']=(gait(.8,.5,four,.01,1,up),True,{})
    return d
def steed(): # the horse with its cloths and saddle, and the seat on it
    global SEAT
    V,F,W,ex,T=load(); setj(T); bpy.ops.wm.read_factory_settings(use_empty=True); print('horse height',V.max(0),V.min(0))
    bad=W.sum(1)<1e-4; 
    if bad.any(): W[bad]=near(V[~bad],W[~bad],V[bad])
    W/=W.sum(1,keepdims=True); FW=lambda p,k=5:(setattr(p,'W',near(V,W,p.V,k)),p)[1]
    hp=Part(V,F,'coat',W,70); N=np.array([v.normal for v in to_obj(hp,'h').data.vertices]); bpy.data.objects.remove(bpy.data.objects['h']); H=[decim(hp,2300)]
    for (v,f),nn in zip(ex,(420,220)): H.append(FW(decim(Part(v,f,'mane',None,70),nn),3))
    # barding: chest and rump cloth, saddle, chanfron, straps: body shells of the horse itself
    y0,y1=hj['neck'][1],hj['bl1'][1]
    def hshell(pred,off,mat,n,smooth=4,flare=None,thick=.008):
        k=pred(V); FF=[f for f in F if all(k[i] for i in f)]; u=sorted({i for f in FF for i in f}); ix={a:i for i,a in enumerate(u)}; P=V[u]+N[u]*off
        if flare: P=P+flare(P)
        p=Part(P,[tuple(ix[i] for i in f) for f in FF],mat,None,60); q=mod(p,('SMOOTH',dict(factor=.5,iterations=smooth))); lost=((p.V-q.V)*N[u]).sum(1); q.V+=N[u]*np.clip(lost,0,None)[:,None]; q=decim(Part(q.V,p.F,mat,None,60),n); return FW(mod(q,('SOLIDIFY',dict(thickness=thick,offset=1))))
    leg=W[:,[NB0+HB.index(l) for l in HB if l[-1] in'23' and l[0] in 'fb']].sum(1); zt=V[:,2]
    fl=lambda P:np.c_[np.sign(P[:,0])*np.clip(1.12-P[:,2],0,.5)*.22,np.zeros(len(P)),np.zeros(len(P))]
    H.append(hshell(lambda v:(leg<.35)&(v[:,2]>.80)&(v[:,1]<y0+.42)&(v[:,1]>y0-.42)&(W[:,NB0+2]<.1),.030,'blue',700,6,fl))
    H.append(hshell(lambda v:(leg<.35)&(v[:,2]>.80)&(v[:,1]>y1-.55)&(W[:,NB0+HB.index('tail1')]+W[:,NB0+HB.index('tail2')]<.3),.030,'blue',700,6,fl))
    H.append(hshell(lambda v:(v[:,2]>1.18)&(v[:,1]>y0+.36)&(v[:,1]<y1-.42),.034,'dleath',260,4)); H.append(hshell(lambda v:(W[:,NB0+2]>.55)&(N[:,1]*-.75+N[:,2]*.6>.25),.012,'steel',200,2,None,.006))
    mid=(y0+.36+y1-.42)/2; col=V[(abs(V[:,1]-mid)<.12)&(abs(V[:,0])<.06)]; top=col[:,2].max(); SEAT=np.array([0,mid,top]); print('seat',SEAT,y0,y1)
    sd=[]; 
    for y,h in((mid-.21,.10),(mid+.22,.13)): sd.append(tube([(-.17,y,top-.02),(-.10,y,top+h*.6),(0,y,top+h),(.10,y,top+h*.6),(.17,y,top-.02)],[.022,.030,.032,.030,.022],'leath',8,.7))
    sd.append(ell((0,mid,top+.012),(.17,.24,.045),'leath',12,7)); H+=[FW(p,4) for p in sd]
    return H
def up_(R): # the rider's parts and his way of moving are set on the saddle
    off=SEAT-(J['hips']+[0,.03,-.135])
    for p in R: p.V=p.V+off; p.W=np.c_[p.W,np.zeros((len(p.V),len(HB)))]
    s0=solve; T1=mat(np.eye(3),off); T0=mat(np.eye(3),-off); globals()['solve']=lambda c:[T1@m@T0 for m in s0(c)]
COAT=dict(col=(.30,.17,.10),tex='brown_leather',scale=1.5,tc=.25,rough=.55,bump=.08,dirt=.35); MANE=dict(col=(.09,.065,.05),tex='poly_wool_herringbone',scale=6,rough=.75,bump=.5)
def lancer(out,sheetp=None):
    H=steed()
    # rider parts
    bd=Body(.2); R=[bd.fix(bd.shell(headp,0,'skin',300)),*eyes(bd),bd.shell(either(torso(.86,1.47,0),arm(-.3,.7)),.013,'mail',560,4),bd.shell(U.leg(.32,.96),.010,'trou',320,4),*U.boots(bd,'dleath',.36,220),bd.shell(torso(.97,1.40,.30),.028,'steel',420,10),skirt(.99,.70,.192,.255,'blue',7,.010,24,4,split=(0,1,12,23)),*belt(bd,.985,.200,'leath')]
    for s in 'rl': R+=[*pauldron(s,'steel','gold',.096),band(s,.18,.96,.060,.047,'steel'),*fist(s,'dleath'),band(s,-.02,.90,.072,.054,'steel','sh')]
    # closed helm with a visor slit and a tail of plume
    R+=[helm([(.80,-.128),(1.02,-.118),(1.16,-.07),(1.18,-.01),(1.16,.05),(1.05,.09),(.80,.122),(.42,.142),(.03,.148)],'steel',20),helm([(1.195,.002),(1.21,.010),(1.195,.018)],'dark',20),helm([(1.12,.056),(1.17,.062),(1.17,.074),(1.10,.080)],'gold',20)]
    for i in range(8): t=i/7; p=ell((0,.01+.27*t,.165+.05*math.sin(t*2.8)-.16*t*t),(.022+.014*math.sin(t*3),.045,.040-.014*t),'plume',7,5); p.V+=HC; R.append(p.bone('head'))
    lc=[tube([(0,0,-.75),(0,0,-.1),(0,0,.12),(0,0,1.75)],[.020,.022,.026,.013],'wood',8),rev([(.024,.10),(.075,.13),(.080,.15),(.026,.30)],'steel',12),plate([(-.030,1.80),(-.012,1.73),(.012,1.73),(.030,1.80),(0,2.05)],.020,'steel',.6)]
    pn=Part([(0,.012,1.62),(0,.012,1.36),(.0,.20,1.60),(0,.20,1.40),(0,.40,1.50)],[(0,1,3,2),(2,3,4)],'blue',None,60); lc.append(mod(pn,('SOLIDIFY',dict(thickness=.006,offset=0)))); R+=prop(lc,'r')
    hs=[]; n=12 # small horseman's shield on the left arm
    d=rev([(.02,.050),(.12,.042),(.20,.018),(.215,.0),(.12,.024),(.02,.032)],'blue',16); d.mv(ry(math.pi/2)); d.V+=[.05,0,0]; b0=ell((.105,0,0),(.022,.045,.045),'gold',9,5); R+=prop([d,b0],'l')
    up_(R)
    M=dict(coat=COAT,mane=MANE,blue=BLUE,dleath=DLEATH,leath=LEATH,steel=STEEL,gold=GOLD,skin=SKIN,eye=EYE,brow=U.BROW,dark=DARK,mail=MAIL,trou=TROU,plume=dict(BLUE,col=(.13,.28,.55)),wood=dict(WOOD,col=(.20,.30,.52)))
    P=H+R
    if os.environ.get('ANIM_ONLY'): write_anim('lancer',build_clips(),solve_all,out,NB0+len(HB)); print('BUILT anim lancer'); return
    print('lancer parts',sum(tris(p) for p in P)); ob,WW,st=finish('lancer',P,M,out,lod=(0,8000,2200),nb=NB0+len(HB)); cl=build_clips(); A,meta=write_anim('lancer',cl,solve_all,out,NB0+len(HB))
    if sheetp: sheet(ob,WW,A,meta,[('idle',0),('walk',0),('walk',8),('walk',16),('walk',24),('death_a',14),('death_a',36)]+[('gallop',i) for i in range(0,14,2)]+[('death_a',24)],sheetp,cols=5,sz=330,cam=(2.6,-1.3,1.2),scale=3.4,look=(0,0,1.1))
if __name__=='__main__': a=sys.argv[sys.argv.index('--')+1:]; lancer(a[1],a[2] if len(a)>2 else None)
