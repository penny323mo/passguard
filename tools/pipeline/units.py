"""Unit definitions. Usage: blender -b --python units.py -- <unit> <outdir> [sheet.png]"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *; import clips as C
STEEL=dict(col=(.50,.51,.53),tex='metal_plate',scale=2,rough=.36,metal=.92,bump=.12,wear=(.74,.75,.76),wearw=.9,tc=.5); DSTEEL=dict(STEEL,col=(.40,.41,.44),rough=.45)
GOLD=dict(col=(.80,.60,.28),rough=.34,metal=.95,bump=.1,wear=(1,.86,.5),wearw=1); LEATH=dict(col=(.36,.23,.13),tex='brown_leather',scale=4,rough=.62,wear=(.62,.46,.30),wearw=.8); DLEATH=dict(LEATH,col=(.20,.14,.10))
WOOD=dict(col=(.42,.28,.16),tex='brown_leather',scale=6,rough=.7,wear=(.66,.5,.32),wearw=.6); MAIL=dict(col=(.55,.57,.60),rough=.45,metal=.85,bump=.8,chain=True)
SKIN=dict(col=(.78,.56,.43),rough=.55,bump=.10,dirt=.1); BLUE=dict(col=(.12,.24,.47),tex='cotton_jersey',scale=5,rough=.85,tc=.7,wear=(.42,.55,.80),wearw=.35,bump=.35); RED=dict(col=(.44,.085,.065),tex='cotton_jersey',scale=5,rough=.85,tc=.7,wear=(.72,.28,.22),wearw=.35,bump=.35)
TROU=dict(col=(.27,.24,.21),tex='poly_wool_herringbone',scale=5,rough=.9,tc=.8); CREAM=dict(col=(.80,.74,.60),tex='cotton_jersey',scale=5,rough=.88); DARK=dict(col=(.07,.06,.06),rough=.7); STR=dict(col=(.85,.82,.72),rough=.8); EYE=dict(col=(.52,.48,.43),rough=.35,bump=0,dirt=.2); BROW=dict(col=(.12,.075,.05),rough=.9); FEATHER=dict(col=(.93,.90,.84),rough=.9)
b=lambda *n:[B[x] for x in n]
torso=lambda lo,hi,sl=.0:(lambda V,W:(V[:,2]>lo)&(V[:,2]<hi)&((W[:,b('ua_r','ua_l','la_r','la_l','ha_r','ha_l')].sum(1)<sl) if sl else True)&(abs(V[:,0])<.36))
def arm(t0,t1):  # t along shoulder->wrist
    def f(V,W):
        k=np.zeros(len(V),bool)
        for s in 'rl':
            a,m,e=J['sho_'+s],J['elb_'+s],J['wri_'+s]; L1,L2=LEN['ua'],LEN['la']; q=np.where(((V-m)@nrm(e-a))[:]<0,(V-a)@nrm(m-a),L1+(V-m)@nrm(e-m))/(L1+L2); k|=(W[:,b('ua_'+s,'la_'+s,'ha_'+s)].sum(1)>.35)&(q>t0)&(q<t1)
        return k
    return f
either=lambda *p:(lambda V,W:np.any([q(V,W) for q in p],0))
leg=lambda lo,hi:(lambda V,W:(V[:,2]>lo)&(V[:,2]<hi)&(W[:,b('ha_r','ha_l','la_r','la_l')].sum(1)<.05))
# trousers are drawn in under the skirt, so that a lifted thigh does not poke through the cloth
tuck=lambda o:(lambda V:o-.055*np.clip((V[:,2]-.60)/.14,0,1))
headp=lambda V,W:(V[:,2]>1.40)&(abs(V[:,0])<.13)
def eyes(bd): # set back into the head, half covered by a lid, under a brow: bare white balls look like a doll's
    r=[]
    for e in bd.eyes:
        c=e[0].mean(0)+[0,.0035,0]; sx=1 if c[0]>0 else -1
        r+=[ell(c,(.0118,)*3,'eye',8,6),ell(c+[0,-.0088,-.0010],(.0062,.0040,.0062),'dark',6,4),
            ell(c+[0,-.0012,.0062],(.0150,.0138,.0088),'skin',8,5),ell(c+[0,.0004,-.0098],(.0140,.0122,.0050),'skin',8,4),
            ell(c+[sx*.002,-.0070,.0205],(.0190,.0060,.0044),'brow',7,4)]
    return [x.bone('head') for x in r]
def boots(bd,mat,top=.36,n=300):
    a=bd.shell(leg(-.1,top),lambda V:np.where(V[:,2]<.10,.010,.014),mat); q=mod(a,('SMOOTH',dict(factor=.5,iterations=60))); t=np.clip((.125-a.V[:,2])/.04,0,1)*np.clip((-.005-a.V[:,1])/.04,0,1); a.V=a.V+(q.V-a.V)*t[:,None]; a.V[:,2]=np.maximum(a.V[:,2],.002) # a boot shows no toes
    o=[decim(a,n)]
    for s in 'rl':
        x=SIDE[s][0]; c=ell((0,0,0),(.052,.098,.043),mat,10,7); c.mv(rz(math.radians(-x*14))); c.V+=[x*.196,-.082,.036]; c.V[:,2]=np.maximum(c.V[:,2],.002); o.append(c.bone('ft_'+s))
        o.append(band(s,.18,.27,.071,.074,mat,'sh'))
    return o
def belt(bd,z,r,mat,buckle='gold',h=.045,sy=.76,cy=.015):
    p=rev([(r-.008,z-h/2),(r+.006,z-h/2),(r+.008,z),(r+.006,z+h/2),(r-.008,z+h/2)],mat,20,1,sy); p.V[:,1]+=cy; p.bone('hips'); W=p.W; W[:,B['hips']]=.6; W[:,B['spine']]=.4
    q=plate([(-.03,-.028),(.03,-.028),(.03,.028),(-.03,.028)],.018,buckle,.25); q.V+=[0,cy-r*sy-.010,z]; q.W=np.tile(W[:1],(len(q.V),1)); return [p,q]
def band(s,t0,t1,r0,r1,mat,seg='la',n=12,th=.006): # rigid cuff around a limb
    a,e=(J['elb_'+s],J['wri_'+s]) if seg=='la' else (J['sho_'+s],J['elb_'+s]) if seg=='ua' else (J['kne_'+s],J['ank_'+s])
    p=tube([a+(e-a)*t for t in(t0,t0+.02,(t0+t1)/2,t1-.02,t1)],[r0-th,r0,(r0+r1)/2+.003,r1,r1-th],mat,n,cap=False,sharp=40); return p.bone({'la':'la_','ua':'ua_','sh':'sh_'}[seg]+s)
def pauldron(s,mat,trim=None,r=.088,layers=3):
    o=[]; c=J['sho_'+s]; sx=SIDE[s][0]
    for i in range(layers):
        pr=[(math.sin(a)*1.0,math.cos(a)*.78) for a in ([.012,.34,.68,1.06,1.45] if i==0 else np.linspace(.12,1.45,5))]; rr=r*(1-.06*i)
        p=rev(pr if i==0 else pr[2:],mat,12,rr,rr*1.05,40); p.V[:,2]*=rr; p=mod(p,('SOLIDIFY',dict(thickness=.006,offset=0)))
        p.mv(ry(sx*(.42+.26*i))); p.V+=c+np.array([sx*(.012+.022*i),0,.006-.040*i]); p.bone('ua_'+s); p.W[:,B['ua_'+s]]=.55+.15*i; p.W[:,B['chest']]=.45-.15*i; o.append(p)
        if trim and i==layers-1: t=rev([(1.0,.05),(1.05,.09),(1.0,.13)],trim,12,rr,rr*1.05); t.V[:,2]*=rr; t.mv(ry(sx*(.42+.26*i))); t.V+=c+np.array([sx*(.012+.022*i),0,.006-.040*i]); t.W=np.tile(p.W[:1],(len(t.V),1)); o.append(t)
    return o
HC=np.array([0,.013,1.575])
def seat(y,z): # the head lies further forward than the neck: set headgear over the brow, or the forehead comes through it
    global HC; HC=np.array([0,.013-y,1.575+z])
def helm(profile,mat,n=18,sx=.092,sy=.112): p=rev(profile,mat,n,sx,sy,40); p.V+=HC; return p.bone('head')
DOME=[(1.10,.02),(1.12,.35),(1.05,.62),(.86,.88),(.55,1.05),(.22,1.13),(.03,1.15)]
def dome(mat,lo=.0,k=1.0): return helm([(r*k,z*.112*k) for r,z in [(1.10,lo)]+DOME[1:]],mat)
def sword(mat='steel',L=.72,w=.026,trim='gold'):
    return [plate([(-w,.07),(-w*.92,.07+L*.8),(0,.07+L),(w*.92,.07+L*.8),(w,.07)],.012,mat,.55),tube([(-.085,0,.062),(0,0,.056),(.085,0,.062)],[.011,.013,.011],trim,6),tube([(0,0,-.075),(0,0,.055)],[.014,.014],'dleath',7),ell((0,0,-.092),(.021,.021,.021),trim,7,5)]
def prop(ps,s): return [p.at('prop_'+s) for p in ps]

def archer():
    seat(.024,.012); bd=Body(); P=[bd.fix(bd.shell(headp,0,'skin',420)),*eyes(bd),
      bd.shell(either(torso(.80,1.46,0),arm(-.3,.52)),lambda V:.014+.004*(V[:,2]<1.05),'blue',850,5,.0,.0022),
      skirt(.96,.60,.182,.285,'blue',10,.016,30,5),bd.shell(leg(.32,.92),tuck(.006),'trou',420,4),*boots(bd,'leath'),
      bd.shell(arm(.40,1.02),.008,'cream',260,3),*belt(bd,.965,.180,'dleath'),
      bd.shell(lambda V,W:torso(1.05,1.36,.35)(V,W)&(V[:,1]<.3),.024,'leath',420,8)]
    for s in 'rl': P+=[band(s,.28,.92,.053,.041,'dleath'),*fist(s,'skin' if s=='r' else 'dleath'),band(s,-.02,.07,.074,.072,'dleath','sh')]
    # hood with a mantle, brim and an open face
    hd=rev([(1.55,-1.34),(1.62,-1.22),(1.30,-1.02),(.98,-.86),(1.10,-.45),(1.22,.10),(1.18,.55),(.98,.90),(.62,1.12),(.22,1.22),(.03,1.23)],'blue2',22,.092,.112,60)
    k=[i for i,f in enumerate(hd.F) if not (abs(np.mean([hd.V[v][0] for v in f]))<.074 and np.mean([hd.V[v][1] for v in f])<-.055 and -.085<np.mean([hd.V[v][2] for v in f])*.112<.062)]; hd.F=[hd.F[i] for i in k]; hd.V[:,2]*=.112; lo=hd.V[:,2]<-.108; hd.V[lo]*=[1.22,1.05,1]; tip=hd.V[:,2]>.10; hd.V[tip,1]+=.02; hd=mod(hd,('SOLIDIFY',dict(thickness=.008,offset=1))); hd.V+=HC; z=np.clip((hd.V[:,2]-1.41)/.07,0,1); hd.bone('head'); hd.W[:,B['head']]=z; hd.W[:,B['chest']]=1-z; P.append(hd)
    # quiver
    q=[tube([(0,0,-.24),(0,0,.0),(0,0,.20)],[.042,.050,.056],'leath',10),tube([(0,0,.17),(0,0,.205)],[.060,.060],'gold',10,cap=False)]+[tube([(x,y,.16),(x*1.2,y*1.2,.30)],[.004,.004],'wood',4) for x,y in((.02,.01),(-.02,.015),(0,-.02),(.025,-.02),(-.025,-.012))]+[plate([(x-.013,.23),(x+.013,.23),(x+.010,.31),(x-.010,.31)],.006,'feather') for x in(.022,-.022,0)]
    for p in q: p.mv(ry(-.45)@rx(.10)); p.V+=[-.07,.165,1.27]; P.append(p.bone('chest'))
    st=tube([(-.15,.10,1.40),(-.10,-.075,1.37),(.02,-.135,1.20),(.13,-.10,1.06),(.15,.06,1.02)],[.015]*5,'dleath',6,.45); P.append(bd.fix(st,3))
    # recurve bow: stave bulges toward -X, string on the +X side
    z=np.linspace(-.62,.62,15); x=lambda t:-.0-.10*(1-(abs(t)/.62)**2)*0+(.17*(abs(t)/.62)**1.7)-(.075*np.clip((abs(t)-.47)/.15,0,1)**2)
    bow=tube([(x(t),0,t) for t in z],[.008+.011*(1-(abs(t)/.62)**1.5) for t in z],'wood',7,1.25,up=(0,1,0)); grip=tube([(0,0,-.06),(0,0,.06)],[.021,.021],'dleath',8); P+=prop([bow,grip],'l')
    xs=x(.6); ts=[(xs,0,.60),(xs,0,.30),(xs,0,.0),(xs,0,-.30),(xs,0,-.60)]; sg=tube(ts,.0035,'string',4,cap=False); w=np.repeat([0,.5,1,.5,0],4); sg.V+=J['hnd_l']; sg.W=np.zeros((len(sg.V),len(BONES))); sg.W[:,B['string']]=w; sg.W[:,B['prop_l']]=1-w; P.append(sg)
    ar=[tube([(xs,0,.0),(xs-.72,0,.0)],[.0055]*2,'wood',5,up=(0,0,1)),plate([(-.03,0),(0,-.013),(.05,0),(0,.013)],.010,'steel').mv(np.array([[-1.,0,0],[0,1,0],[0,0,1]])@np.eye(3))]; ar[1].V+=[xs-.73,0,0]
    f=plate([(-.0,-.018),(.09,-.018),(.09,.018),(0,.018)],.004,'feather'); f.V+=[xs-.11,0,0]; ar.append(f); f2=f.copy().mv(rx(math.pi/2)); ar.append(f2)
    for p in ar: P.append(p.at('arrow'))
    M=dict(skin=SKIN,eye=EYE,brow=BROW,dark=DARK,blue=BLUE,blue2=dict(BLUE,col=(.09,.20,.47)),trou=TROU,leath=LEATH,dleath=DLEATH,cream=CREAM,gold=GOLD,wood=WOOD,feather=FEATHER,string=STR,steel=STEEL); return P,M,C.archer(1.0),1.0
def guard():
    seat(.036,.034); bd=Body(.35); P=[bd.fix(bd.shell(headp,0,'skin',420)),*eyes(bd),bd.shell(either(torso(.82,1.47,0),arm(-.3,.60)),.013,'mail',820,4),bd.shell(leg(.32,.58),tuck(.008),'trou',360,4),*boots(bd,'dleath'), # trousers stop under the skirts, or they poke through in a stride
      bd.shell(torso(.98,1.40,.30),.030,'blue',480,10),skirt(.99,.50,.202,.300,'blue',6,.016,28,5,split=(6,7,21,20)),*belt(bd,.985,.202,'leath')]
    for s in 'rl':
        P+=[*pauldron(s,'steel','gold',.098),band(s,.18,.96,.060,.047,'steel'),band(s,.10,.20,.064,.066,'gold'),*fist(s,'dleath'),band(s,-.05,.92,.072,.054,'steel','sh'),]; k=ell(J['kne_'+s]+[0,-.045,.01],(.052,.034,.058),'steel',9,6).bone('sh_'+s); k.W[:,B['sh_'+s]]=.5; k.W[:,B['th_'+s]]=.5; P.append(k)
    P+=[dome('steel',-.02,1.04),helm([(1.16,-.012),(1.22,-.002),(1.22,.028),(1.14,.036)],'gold')]
    ch=[(1.12,-.02),(1.16,-.55),(1.20,-1.0),(1.45,-1.30)]; av=rev([(r,z*.112) for r,z in ch],'mail',20,.092,.112,60); av.F=[f for f in av.F if not(np.mean([av.V[v][1] for v in f])<-.062 and np.mean([av.V[v][2] for v in f])>-.115)]; av=mod(av,('SOLIDIFY',dict(thickness=.007,offset=1))); av.V+=HC; z=np.clip((av.V[:,2]-1.42)/.06,0,1); av.bone('head'); av.W[:,B['head']]=z; av.W[:,B['chest']]=1-z; P.append(av)
    ns=plate([(-.012,-.075),(.012,-.075),(.016,.02),(-.016,.02)],.012,'steel'); ns.V+=HC+[0,-.133,.0]; P.append(ns.bone('head'))
    pl=[]; 
    for i in range(7): t=i/6; pl.append(ell((0,.02+.20*t,.128+.055*math.sin(t*2.6)-.10*t*t),(.018+.012*math.sin(t*3),.040,.034-.010*t),'plume',7,5))
    for p in pl: p.V+=HC; P.append(p.bone('head'))
    P+=prop(sword(),'r')
    # tower shield: curved, rimmed. Local +X = front.
    nu,nv=9,11; V=[];F=[]; hw=lambda t:.27*(1-.80*np.clip((t-.62)/.38,0,1)**2.0)
    for j in range(nv):
        t=j/(nv-1)
        for i in range(nu): u=i/(nu-1)*2-1; V.append((.085-.085*u*u-.05*max(0,t-.5)**2,u*hw(t),.40-.86*t))
    for j in range(nv-1):
        for i in range(nu-1): a=j*nu+i; F.append((a,a+nu,a+nu+1,a+1))
    f=Part(V,F,'shield',None,60); sf=mod(f,('SOLIDIFY',dict(thickness=.018,offset=-1))); rim=[V[i] for i in range(nu)]+[V[j*nu+nu-1] for j in range(1,nv)]+[V[(nv-1)*nu+i] for i in range(nu-2,-1,-1)]+[V[j*nu] for j in range(nv-2,0,-1)]; rt=tube(rim+[rim[0]],.014,'steel',6,cap=False)
    boss=ell((.085,0,.06),(.030,.055,.055),'gold',12,6); 
    sh=[sf,rt,boss]
    for p in sh: p.V+=[.055,0,0]
    P+=prop(sh,'l')
    # the shield is painted in rest space: its face plane spans Y/Z at the left hand
    M=dict(skin=SKIN,eye=EYE,brow=BROW,dark=DARK,mail=MAIL,blue=BLUE,trou=TROU,dleath=DLEATH,leath=LEATH,steel=STEEL,gold=GOLD,plume=dict(BLUE,col=(.13,.28,.55)),shield=dict(BLUE,col=(.11,.22,.42),tex='rusty_metal_02',tc=.35,rough=.55,wear=(.7,.72,.75),wearw=1.4)); return P,M,C.guard(.9),1.0
def light():
    seat(.04,.056); bd=Body(); P=[bd.fix(bd.shell(headp,0,'skin',420)),*eyes(bd),bd.shell(either(torso(.80,1.47,0),arm(-.3,.80)),.015,'red',800,5,0,.002),skirt(.97,.50,.186,.305,'red',8,.022,30,6,split=(0,)),bd.shell(leg(.32,.92),tuck(.006),'trou',380,4),*boots(bd,'dleath'),*belt(bd,.965,.186,'dleath','steel'),
      bd.shell(lambda V,W:torso(1.10,1.40,.28)(V,W),.026,'leath',360,8)]
    for s in 'rl': P+=[band(s,.55,.96,.050,.042,'dleath'),*fist(s,'skin'),*pauldron(s,'dsteel',None,.084,1)]
    P+=[dome('steel',-.47,1.03),helm([(1.12,-.05),(1.30,-.055),(1.32,-.035),(1.14,-.022)],'steel'),helm([(1.13,.0),(1.17,.008),(1.17,.026),(1.12,.032)],'red')]
    tp=rev([(.02,0),(.022,.03),(.010,.06),(.002,.085)],'steel',8); tp.V+=HC+[0,0,.128]; P.append(tp.bone('head'))
    sp=[tube([(0,0,-.72),(0,0,1.10)],[.014,.013],'wood',7),plate([(-.030,1.16),(-.012,1.10),(.012,1.10),(.030,1.16),(.0,1.40)],.018,'steel',.6),tube([(0,0,1.06),(0,0,1.13)],[.019,.015],'dsteel',7)]
    for i in range(5): a=i*1.257; sp.append(tube([(.012*math.cos(a),.012*math.sin(a),1.08),(.040*math.cos(a),.040*math.sin(a),1.02),(.030*math.cos(a),.030*math.sin(a),.93)],[.012,.016,.004],'red',5))
    for p in sp: p.V+=[0,0,.0]
    P+=prop(sp,'r'); M=dict(skin=SKIN,eye=EYE,brow=BROW,dark=DARK,red=RED,trou=TROU,dleath=DLEATH,leath=dict(LEATH,col=(.27,.15,.10)),steel=STEEL,dsteel=DSTEEL,wood=WOOD); return P,M,C.light(.9),1.0
def axehead(k=1.): return [plate([(.012,-.035*k),(.06*k,-.055*k),(.135*k,-.115*k),(.165*k,-.04*k),(.17*k,.03*k),(.140*k,.10*k),(.06*k,.045*k),(.012,.035*k)],.022*k,'steel',.45),tube([(0,0,-.045*k),(0,0,.045*k)],[.022*k]*2,'dsteel',7),plate([(-.012,-.022*k),(-.012,.022*k),(-.075*k,.0)],.02*k,'dsteel')]
def axe():
    seat(.036,.034); bd=Body(.8,-.35); P=[bd.shell(headp,0,'skin',480),*eyes(bd),bd.shell(either(lambda V,W:torso(.90,1.47,0)(V,W),arm(-.3,1.0)),.0005,'skin',1250),bd.shell(leg(.32,.96),tuck(.012),'trou',480,6),*boots(bd,'leath'),skirt(.975,.60,.200,.292,'red',8,.020,30,5,split=(7,22)),*belt(bd,.98,.202,'dleath','steel',.07)]
    for s in 'rl': P+=[band(s,.42,.97,.060,.047,'dleath'),band(s,.60,.68,.060,.057,'dsteel'),*fist(s,'skin')]
    P+=pauldron('r','dsteel','leath',.108,3); st=tube([(-.17,.11,1.40),(-.12,-.10,1.38),(.02,-.165,1.20),(.15,-.13,1.03),(.17,.07,1.0)],[.024]*5,'dleath',6,.35); P.append(bd.fix(st,3))
    hd=dome('red',-.02,1.05); P+=[hd,helm([(1.13,-.022),(1.20,-.015),(1.20,.030),(1.12,.036)],'dleath')]
    for x in(-.02,.02): t=tube([(x,.125,.02),(x*2,.17,-.05),(x*3,.16,-.15)],[.018,.016,.006],'red',6,.4); t.V+=HC; P.append(t.bone('head'))
    bear=ell(np.array([0,-.062,1.457]),(.052,.045,.060),'hair',10,7); P.append(bear.bone('head'))
    for s in 'rl':
        a=[tube([(0,0,-.16),(0,0,.44)],[.015,.016],'wood',7),*[(lambda q:(setattr(q,'V',q.V+[0,0,.40]),q)[1])(q) for q in axehead(1.05)]]
        P+=prop(a,s)
    M=dict(skin=dict(SKIN,col=(.64,.43,.31),dirt=.2),eye=EYE,brow=BROW,dark=DARK,red=RED,trou=TROU,leath=dict(LEATH,col=(.38,.14,.10)),dleath=DLEATH,steel=STEEL,dsteel=DSTEEL,wood=WOOD,hair=dict(col=(.20,.11,.07),tex='poly_wool_herringbone',scale=8,rough=.9,bump=.6)); return P,M,C.axe(.95),1.0
def giant():
    bd=Body(1.9); P=[bd.shell(headp,0,'skin',700),*eyes(bd),bd.shell(either(torso(.88,1.47,0),arm(-.3,1.0)),.0005,'skin',1500),bd.shell(leg(.30,.95),tuck(.012),'trou',480,6),*boots(bd,'dleath',.33),skirt(.98,.50,.246,.345,'red',7,.026,32,6,split=(8,24),sy=.90,cy=-.01),*belt(bd,.985,.246,'dleath','dsteel',.09,.93,-.012)]
    pl=plate([(-.075,-.075),(0,-.10),(.075,-.075),(.09,0),(.06,.08),(0,.10),(-.06,.08),(-.09,0)],.03,'dsteel',.3); pl.V+=[0,-.262,.985]; pl.V=bd.out(pl.V,.008)+(pl.V-pl.V.mean(0))*[0,.4,0]; pl.bone('hips'); P.append(pl)
    for s in 'rl': P+=[band(s,.38,.98,.074,.058,'dleath'),band(s,.45,.54,.079,.074,'dsteel'),band(s,.80,.88,.068,.064,'dsteel'),*fist(s,'skin')]
    q=bd.V[(abs(bd.V[:,2]-1.465)<.02)&(abs(bd.V[:,0])<.16)]; c=(q.max(0)+q.min(0))/2; h=np.ptp(q,axis=0)/2; col=rev([(1.26,1.395),(1.44,1.418),(1.48,1.455),(1.34,1.492),(1.10,1.512),(.84,1.512),(.60,1.490),(.50,1.465)],'red',28,h[0],h[1],60,fn=lambda p,a:p*np.array([1+.05*math.sin(a*7+p[2]*30)]*2+[1])+[0,0,.010*math.sin(a*5)]); col.V[:,:2]+=c[:2]; print('collar',h,c); P.append(bd.fix(col,3))
    P+=pauldron('l','dsteel','leath',.135,3); k=np.array([(.17,.13,1.40),(.17,.02,1.47),(.13,-.12,1.40),(-.02,-.215,1.20),(-.19,-.17,1.03),(-.22,.06,1.0)]); tt=np.linspace(0,5,26); st=tube([tuple(q) for q in bd.out(np.c_[[np.interp(tt,range(6),k[:,a]) for a in range(3)]].T,.012)],[.030]*26,'dleath',6,.45); st.V=bd.out(st.V,.002); P.append(bd.fix(st,3))
    cl=[tube([(0,0,-.20),(0,0,.22)],[.020,.022],'wood',8),plate([(-.03,.20),(-.045,.80),(.02,.92),(.12,.86),(.135,.60),(.10,.34),(.04,.20)],.030,'steel',.35),tube([(-.05,0,.20),(.06,0,.20)],[.022,.022],'dsteel',7),ell((0,0,-.22),(.032,)*3,'dsteel',8,5)]; P+=prop(cl,'r')
    n=24; dsk=rev([(.02,.075),(.10,.070),(.20,.052),(.30,.020),(.325,.0),(.30,-.004),(.1,.03),(.02,.04)],'shield',n,sharp=50); rm=rev([(.300,.012),(.318,.030),(.345,.012),(.345,-.014),(.318,-.02),(.300,-.004)],'dsteel',n); bs=rev([(.088,.066),(.080,.095),(.045,.120),(.004,.128)],'dsteel',14)
    sh=[dsk,rm,bs]+[ell((.255*math.cos(a),.255*math.sin(a),.040),(.017,.017,.014),'dsteel',6,4) for a in np.linspace(0,2*math.pi,8,False)]
    for p in sh: p.mv(ry(math.pi/2)); p.V+=[.06,0,0]
    P+=prop(sh,'l'); M=dict(skin=dict(SKIN,col=(.62,.43,.32),dirt=.2),eye=EYE,brow=BROW,dark=DARK,red=RED,trou=TROU,dleath=DLEATH,leath=LEATH,steel=dict(STEEL,col=(.52,.53,.55)),dsteel=DSTEEL,wood=WOOD,shield=dict(RED,col=(.42,.10,.08),tex='brown_leather',tc=.6,rough=.6,wear=(.6,.45,.3),wearw=1.3)); return P,M,C.giant(.75),1.0
def general():
    seat(.04,.046); bd=Body(1.05,-.4); P=[bd.fix(bd.shell(headp,0,'skin',420)),*eyes(bd),bd.shell(either(torso(.82,1.47,0),arm(-.3,.70)),.014,'mail',900,4),bd.shell(leg(.32,.60),.012,'mail',420,4),*boots(bd,'dsteel',.40),
      bd.shell(torso(1.02,1.43,.30),.036,'plate',760,8),skirt(.99,.46,.232,.340,'red',7,.020,32,6,split=(8,24),sy=.84),*belt(bd,.985,.236,'dleath','gold',.075,.84)]
    for i,z in enumerate((.955,.885,.815)): # overlapping hip plates
        for sx in(-1,1):
            q=ell((sx*(.205+.022*i),-.01,z),(.030,.125,.062),'plate',10,6); q.bone('hips'); q.W[:,B['hips']]=.7-.15*i; q.W[:,B['th_l' if sx>0 else 'th_r']]=.3+.15*i; P.append(q)
    for s in 'rl': P+=[*pauldron(s,'plate','gold',.142,3),band(s,.16,.97,.070,.056,'plate'),band(s,.10,.18,.075,.075,'gold'),band(s,.88,.95,.064,.062,'gold'),*fist(s,'dleath'),band(s,-.04,.92,.080,.060,'plate','sh'),ell(J['kne_'+s]+[0,-.05,.01],(.058,.038,.066),'gold',9,6).bone('sh_'+s)]
    gor=rev([(.118,1.435),(.125,1.470),(.108,1.505),(.098,1.500)],'plate',18,1,.95); gor.V[:,1]+=.012; P.append(gor.bone('chest'))
    P+=[dome('plate',-.03,1.06),helm([(1.17,-.030),(1.27,-.020),(1.27,.026),(1.16,.036)],'gold')]
    for sx in(-1,1): # cheek plates and swept horns
        c=ell(HC+[sx*.080,-.045,-.055],(.022,.050,.062),'plate',8,6); P.append(c.bone('head')); h=tube([(sx*.095,-.02,.05),(sx*.165,-.03,.085),(sx*.205,-.04,.165),(sx*.200,-.05,.250)],[.024,.021,.014,.003],'gold',8); h.V+=HC; P.append(h.bone('head'))
    for i in range(9): t=i/8; p=ell((0,-.045+.24*t,.142+.075*math.sin(t*2.7)-.13*t*t),(.017+.012*math.sin(t*3),.036,.052-.014*t),'plume',7,5); p.V+=HC; P.append(p.bone('head'))
    em=plate([(-.062,-.05),(0,-.085),(.062,-.05),(.07,.03),(0,.075),(-.07,.03)],.026,'gold',.35); em.V+=[0,-.205,1.27]; P.append(bd.fix(em,4))
    V=[];F=[];nu,nv=11,12 # cloak
    for j in range(nv):
        t=j/(nv-1)
        for i in range(nu): u=i/(nu-1)*2-1; w=.215+.15*t; V.append((u*w,.150+.17*t**.8-.075*u*u*(1-t*.4)+.020*t*math.sin(u*8),1.435-1.04*t))
    for j in range(nv-1):
        for i in range(nu-1): a=j*nu+i; F.append((a,a+1,a+nu+1,a+nu))
    ck=mod(Part(V,F,'cape',None,70),('SOLIDIFY',dict(thickness=.012,offset=1))); t=np.clip((1.43-ck.V[:,2])/1.0,0,1); W=np.zeros((len(ck.V),len(BONES))); l=1/(1+np.exp(-ck.V[:,0]*14)); W[:,B['chest']]=np.clip(1-1.7*t,0,1); r=1-W[:,B['chest']]; W[:,B['hips']]=r*(1-.45*t); W[:,B['th_l']]=r*.45*t*l; W[:,B['th_r']]=r*.45*t*(1-l); ck.W=W; P.append(ck)
    gl=[tube([(0,0,-.62),(0,0,.80)],[.017,.017],'wood',8),tube([(0,0,-.66),(0,0,-.58)],[.012,.024],'gold',8),tube([(0,0,.74),(0,0,.84)],[.026,.030],'gold',8),plate([(-.030,.82),(-.050,.98),(-.030,1.20),(.050,1.42),(.045,1.20),(.105,1.08),(.075,.98),(.035,.92),(.030,.82)],.026,'steel',.45)]
    P+=prop(gl,'r'); M=dict(skin=dict(SKIN,col=(.70,.50,.39)),eye=EYE,brow=BROW,dark=DARK,mail=dict(MAIL,col=(.36,.36,.38)),plate=dict(STEEL,col=(.30,.29,.31),rough=.38,wear=(.85,.80,.74),wearw=1.4),gold=GOLD,red=RED,cape=dict(RED,col=(.46,.05,.06),wearw=.5),plume=dict(RED,col=(.50,.08,.06)),dsteel=DSTEEL,dleath=DLEATH,wood=dict(WOOD,col=(.24,.12,.09)),steel=STEEL); return P,M,C.general(.8),1.0
def peasant(): # a villager of the strategy mode: smock, rolled sleeves, apron, straw hat, and one mattock that serves for earth, timber and ore
    seat(.030,.030); bd=Body(.1); P=[bd.fix(bd.shell(headp,0,'skin',420)),*eyes(bd),bd.shell(either(torso(.80,1.46,0),arm(-.3,.56)),lambda V:.018+.006*(V[:,2]<1.05),'red',820,5,.0,.0026),
      skirt(.965,.66,.188,.272,'red',9,.020,30,5),bd.shell(leg(.32,.92),tuck(.010),'trou',420,4),*boots(bd,'dleath',.24),*belt(bd,.965,.190,'dleath','steel',.036),bd.shell(arm(.54,1.02),.0005,'skin',300)]
    ap=bd.shell(lambda V,W:torso(.80,1.30,.30)(V,W)&(V[:,1]<-.02)&(abs(V[:,0])<.17),.034,'leath',240,8); P.append(ap)
    for s in 'rl': P+=[band(s,.10,.20,.066,.064,'cream'),*fist(s,'skin'),band(s,.10,.62,.066,.062,'cream','sh')]
    hat=[(1.10,.02),(1.45,-.035),(2.05,-.10),(2.10,-.085),(1.50,-.005),(1.14,.055),(1.10,.35),(.98,.66),(.70,.86),(.30,.93),(.03,.94)]; P+=[helm([(r,z*.112) for r,z in hat],'straw',22),helm([(1.15,.052*.112),(1.19,.06*.112),(1.17,.24*.112),(1.12,.25*.112)],'red')]
    sc=rev([(.120,1.425),(.142,1.450),(.136,1.485),(.108,1.500)],'cream',16,1,.95); sc.V[:,1]+=.010; P.append(sc.bone('chest'))
    tl=[tube([(0,0,-.40),(0,0,.56)],[.015,.017],'wood',7),plate([(.0,-.030),(.10,-.034),(.20,-.075),(.215,-.055),(.13,.018),(.0,.030)],.034,'steel',.5),plate([(-.0,-.030),(-.12,-.045),(-.19,-.050),(-.19,.030),(-.12,.020),(.0,.030)],.026,'dsteel',.5),tube([(0,0,-.045),(0,0,.045)],[.027,.027],'dsteel',8)]
    for q in tl[1:]: q.V+=[0,0,.50]
    P+=prop(tl,'r'); M=dict(skin=dict(SKIN,col=(.68,.46,.34),dirt=.25),eye=EYE,brow=BROW,dark=DARK,red=RED,trou=TROU,dleath=DLEATH,leath=dict(LEATH,col=(.40,.27,.16)),cream=CREAM,steel=STEEL,dsteel=DSTEEL,wood=WOOD,straw=dict(col=(.72,.56,.28),tex='poly_wool_herringbone',scale=7,rough=.9,bump=.7,wear=(.88,.76,.48),wearw=.5)); return P,M,C.peasant(.85),1.0
def run(name,out,sh=None):
    bpy.ops.wm.read_factory_settings(use_empty=True); P,M,cl,_=globals()[name]()
    for p in P: assert len(p.F),(name,p.mat)
    if os.environ.get('ANIM_ONLY'): write_anim(name,cl,solve,out,len(BONES)); print('BUILT anim',name); return
    print(name,'parts',sum(tris(p) for p in P)); ob,W,st=finish(name,P,M,out); A,meta=write_anim(name,cl,solve,out,len(BONES))
    if sh:
        key='attack'; n=meta[key]['frames']; pk=[('idle',0),('walk',0),('walk',7),('walk',14)]+[(key,int(n*t)) for t in(.12,.28,.45,.62)]+[('hit',2),('lift',4),('death_a',10),('death_a',30),('death_b',14),('death_b',30),('death_c',12),('death_c',30)]; sheet(ob,W,A,meta,pk,sh)
if __name__=='__main__': a=sys.argv[sys.argv.index('--')+1:]; run(a[0],a[1],a[2] if len(a)>2 else None)
