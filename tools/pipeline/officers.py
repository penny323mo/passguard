"""The captains of the Three Kingdoms campaign, after the words of the novel (chapters 1 and 5). Usage: blender -b --python officers.py -- <name> <outdir> [sheet.png]
They stand upright, as a captain should: one way of moving for those with a long weapon (cap) and one for those with swords (lord), shared by all."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import units as U; from units import *
def cloth(col,**k): return dict(RED,col=col,wear=tuple(min(1,c*1.9+.08) for c in col),**k)
IRON=dict(STEEL,col=(.17,.17,.185),rough=.60,metal=.75,wear=(.50,.48,.45),wearw=.8); HAIR=dict(col=(.030,.022,.018),tex='poly_wool_herringbone',scale=8,rough=.72,bump=.6)
# how a captain stands: straight, the long weapon planted beside him, or the sword held low
C.GEN=dict(hp=(0,0,-.012),hr=(0,0,0),sr=(-4,-2,0),hd=(4,2,0),fr=(-.17,.06,0),fl=(.17,-.05,0),fpr=(0,-22),fpl=(0,18),ar=(-.43,-.16,-.17),al=(.27,-.13,-.36),pr=(-.04,-.10,1),prx=(0,-1,-.1),er=(-.9,.5,-.3),el=(.95,.45,-.2))
C.AXE=dict(hp=(0,0,-.012),hr=(0,0,0),sr=(4,-2,0),hd=(-4,2,0),fr=(-.17,.06,0),fl=(.17,-.05,0),fpr=(0,-20),fpl=(0,20),ar=(-.40,-.16,-.32),al=(.40,-.16,-.32),pr=(-.30,-.72,-.42),pl=(.30,-.72,-.42),prx=(0,-.5,1),plx=(0,-.5,1))
BD=[None]; RIDES=[False] # in the saddle the robe is cut short and the cloak lies over the horse
def scalp(n=300): # the hair of the head, laid on the skull itself, from the brow round behind the ears
    bd=BD[0]; ez=np.mean([e[0].mean(0)[2] for e in bd.eyes]); line=lambda V:ez+np.interp(V[:,1]-bd.eyes[0][0].mean(0)[1],[-.02,.03,.075,.11,.16],[.066,.060,.030,-.035,-.075])
    return [onhead(ell((0,.032,.092),(.056,.058,.050),'hair',10,7)),bd.shell(lambda V,W:headp(V,W)&(V[:,2]>line(V)),lambda V:.007+.007*np.clip((V[:,2]-line(V))/.05,0,1),'hair',n,4)]
def cloak(mat='cape',lo=1.04):
    V=[];F=[];nu,nv=11,12
    for j in range(nv):
        t=j/(nv-1)
        for i in range(nu): u=i/(nu-1)*2-1; w=.205+.13*t; V.append((u*w,.150+.15*t**.8-.075*u*u*(1-t*.4)+.020*t*math.sin(u*8),1.435-lo*t))
    for j in range(nv-1):
        for i in range(nu-1): a=j*nu+i; F.append((a,a+1,a+nu+1,a+nu))
    ck=mod(Part(V,F,mat,None,70),('SOLIDIFY',dict(thickness=.012,offset=1))); t=np.clip((1.43-ck.V[:,2])/1.0,0,1); W=np.zeros((len(ck.V),len(BONES))); l=1/(1+np.exp(-ck.V[:,0]*14)); W[:,B['chest']]=np.clip(1-1.7*t,0,1); r=1-W[:,B['chest']]; W[:,B['hips']]=r*(1-.45*t); W[:,B['th_l']]=r*.45*t*l; W[:,B['th_r']]=r*.45*t*(1-l)
    if RIDES[0]: W[:]=0; W[:,B['chest']]=np.clip(1-1.5*t,0,1); W[:,B['hips']]=1-W[:,B['chest']]; ck.V=ck.V+np.c_[ck.V[:,0]*.35*t,.42*t**1.3,.34*t**1.6]
    ck.W=W; return ck
def onhead(p): p.V+=U.HC; return p.bone('head')
FACE=[0.,0.] # how far the hair of the face must be moved from the seat of the headgear to lie on this body's own mouth
def feel(bd):
    ez=np.mean([e[0].mean(0)[2] for e in bd.eyes]); m=bd.V[(abs(bd.V[:,0])<.010)&(abs(bd.V[:,2]-(ez-.058))<.006)]; FACE[:]=[m[:,1].min()+.118-U.HC[1],ez-.0555+.052-U.HC[2]]; print('face',FACE,ez)
def onface(p): p.V+=[0,FACE[0],FACE[1]]; return onhead(p)
def locks(roots,drop,mat='hair',r=.011): # hair hanging from the chin in strands that reach down over the chest
    o=[]
    for (x,y,z,l) in roots: p=tube([(x,y,z),(x*1.25,y-.050,z-l*.25),(x*1.20,y-.104,z-l*.55),(x*1.0,y-.122,z-l*.80),(x*.55,y-.118,z-l)],[r*1.2,r*1.6,r*1.5,r*1.1,.002],mat,7,.8); o.append(onface(p)); q=np.clip((o[-1].V[:,2]-1.33)/.10,0,1); o[-1].W[:,B['head']]=.35+.65*q; o[-1].W[:,B['chest']]=.65-.65*q
    return o
def face(n=420): return n
def tassel(z,mat='red',n=7,l=.17,r=.045):
    return [tube([(.014*math.cos(a),.014*math.sin(a),z),(r*math.cos(a),r*math.sin(a),z-l*.35),(r*.7*math.cos(a),r*.7*math.sin(a),z-l)],[.012,.017,.004],mat,5) for a in np.linspace(0,math.tau,n,False)]
def pole(lo,hi,wood='wood',trim='gold'): return [tube([(0,0,lo),(0,0,hi)],[.0165,.0165],wood,8),tube([(0,0,lo-.05),(0,0,lo+.03)],[.010,.024],trim,8),tube([(0,0,hi-.06),(0,0,hi+.03)],[.025,.030],trim,8)]
def body(robe,skirt_to=.42,bulk=1.0,arms=True,coat='plate'):
    """Robe under lamellar armour: wide sleeves to the elbow, a breast and back of small plates, thigh guards, bound sleeves and boots."""
    if RIDES[0]: skirt_to=.72
    seat(.04,.046); bd=Body(bulk,-.4); BD[0]=bd; feel(bd); P=[bd.fix(bd.shell(headp,0,'skin',460)),*eyes(bd),bd.shell(either(torso(.82,1.47,0),arm(-.3,.74)),lambda V:.020+.010*(abs(V[:,0])>.30),'robe',950,5,0,.002),bd.shell(leg(.32,.60),.012,'trou',380,4),*boots(bd,'dleath',.38),
      bd.shell(torso(1.00,1.42,.30),.038,coat,780,8),skirt(.99,skirt_to,.232,.345,'robe',8,.022,34,7,split=(0,),sy=.84),*belt(bd,.985,.240,'dleath','gold',.070,.84)]
    tp=skirt(.975,.80 if RIDES[0] else .69,.246,.322,coat,7,.014,30,5,split=(0,15),sy=.84); P.append(tp) # skirts of small plates over the thighs, open before and behind
    for s in 'rl': P+=[band(s,.40,.97,.066,.052,'dleath'),band(s,.84,.93,.062,.060,'gold'),*fist(s,'skin')]
    sc=rev([(.122,1.425),(.140,1.452),(.130,1.490),(.106,1.505)],'robe',16,1,.95); sc.V[:,1]+=.010; P.append(sc.bone('chest')); return bd,P
def mats(robe,skin=(.68,.48,.36),**k):
    M=dict(skin=dict(SKIN,col=skin),eye=EYE,brow=HAIR,dark=DARK,robe=cloth(robe),trou=TROU,dleath=DLEATH,leath=LEATH,gold=GOLD,plate=dict(IRON,bump=.9,chain=True),steel=STEEL,dsteel=DSTEEL,wood=dict(WOOD,col=(.24,.12,.08)),hair=HAIR,red=RED,cape=cloth(robe,wearw=.4) if 0 else dict(cloth(robe),wearw=.4)); M.update(k); return M
def yu(): # nine feet tall, a beard of two feet, a face like dark jujubes, the eyes of a phoenix; the green dragon blade
    bd,P=body('g',.22,1.0); P+=pauldron('l','plate','gold',.132,3)
    P+=[dome('robe',-.06,1.07),U.helm([(1.15,-.030),(1.20,-.018),(1.20,.022),(1.14,.032)],'gold')]
    k=onhead(ell((0,.052,.120),(.046,.056,.040),'robe',9,6)); P.append(k); P+=[onhead(tube([(x,.120,.015),(x*2.2,.165,-.07),(x*3.2,.150,-.22)],[.020,.020,.006],'robe',6,.35)) for x in(-.016,.016)]
    P+=[onface(ell((0,-.088,-.098),(.046,.034,.032),'hair',9,6))]+locks([(x,-.120+abs(x)*.5,-.086,.34-abs(x)*2.2) for x in(-.046,-.031,-.016,0,.016,.031,.046)],0)+[onface(tube([(sx*.006,-.122,-.052),(sx*.034,-.112,-.064),(sx*.050,-.100,-.14)],[.007,.008,.002],'hair',5)) for sx in(-1,1)]
    bl=[(.020,.80),(.085,.88),(.175,.97),(.222,1.09),(.205,1.25),(.110,1.43),(-.050,1.56),(.010,1.38),(.020,1.24),(-.050,1.18),(-.100,1.23),(-.055,1.06),(-.022,.94),(-.022,.80)]
    P+=prop([*pole(-.98,.78),plate(bl,.026,'steel',.5),ell((.060,0,.98),(.040,.022,.060),'gold',8,5),*tassel(.80)],'r'); P.append(cloak())
    return P,mats((.060,.200,.095),(.50,.215,.150),cape=dict(cloth((.050,.170,.080)),wearw=.4)),C.general(.8),1.0
def fei(): # the head of a panther, round eyes, a tiger's whiskers; the serpent spear
    bd,P=body('k',.34,1.35); P+=[*pauldron('r','plate','leath',.140,3),*pauldron('l','plate','leath',.140,3)]
    P+=[*scalp(),U.helm([(1.05,-.030),(1.11,-.018),(1.11,.020),(1.04,.030)],'red'),onhead(ell((0,.045,.114),(.042,.042,.040),'hair',9,6)),onhead(tube([(0,.045,.084),(0,.045,.100)],[.036,.036],'red',9))]+[onhead(tube([(x,.125,.005),(x*2.4,.165,-.05),(x*3.4,.150,-.16)],[.018,.018,.005],'red',6,.35)) for x in(-.016,.016)]
    P+=[onface(ell((0,-.066,-.104),(.066,.056,.042),'hair',12,8))]
    for i in range(17): # whiskers that stand out
        a=-1.45+2.9*i/16; c=np.array([math.sin(a)*.064,-.052-math.cos(a)*.052,-.092-.018*math.cos(a)]); d=np.array([math.sin(a)*.060,-math.cos(a)*.042,-.050-.018*(i%2)]); P.append(onface(tube([c,c+d*.6,c+d],[.014,.010,.001],'hair',5)))
    P+=[onface(tube([(sx*.006,-.124,-.050),(sx*.042,-.112,-.050),(sx*.082,-.085,-.030)],[.009,.010,.001],'hair',5)) for sx in(-1,1)]
    L=[];Rr=[]
    for i in range(13): t=i/12; w=.030*(1-.55*t); x=.034*math.sin(t*math.tau*1.5)*(1-t*.3); L.append((x-w,.86+.54*t)); Rr.append((x+w,.86+.54*t))
    P+=prop([*pole(-.98,.84,'wood','dsteel'),plate([*Rr,(.004,1.46),*L[::-1]],.022,'steel',.5),*tassel(.86)],'r')
    return P,mats((.060,.052,.050),(.54,.36,.27)),C.general(.8),1.0
def bei(): # long ears, a fair face; a pair of swords
    bd,P=body('w',.20,.5,coat='gilt'); P+=[*pauldron('r','gilt','gold',.116,2),*pauldron('l','gilt','gold',.116,2)]
    P+=[*scalp(),onhead(ell((0,.030,.108),(.040,.040,.034),'hair',9,6)),onhead(rev([(.046,.090),(.052,.098),(.049,.136),(.030,.152)],'gold',10)),onhead(tube([(-.085,0,.122),(.085,0,.122)],[.006,.006],'gold',6)),U.helm([(1.06,-.022),(1.10,-.012),(1.10,.010),(1.05,.018)],'gold')]
    P+=[onface(ell((0,-.104,-.112),(.020,.018,.024),'hair',8,6))]+[onface(tube([(sx*.005,-.121,-.053),(sx*.028,-.114,-.060),(sx*.036,-.106,-.085)],[.006,.006,.001],'hair',5)) for sx in(-1,1)]
    for s in 'rl': P+=prop(sword('steel',.78,.024),s)
    P.append(cloak()); return P,mats((.50,.42,.27),(.74,.54,.42),gilt=dict(GOLD,col=(.34,.24,.11),rough=.62,metal=.7,bump=.9,chain=True),cape=dict(cloth((.34,.060,.045)),wearw=.4)),C.axe(.95),1.0
def bu(): # a golden crown that gathers the hair, a robe of red brocade, mail with beasts' heads; the painted halberd
    bd,P=body('r',.24,.9,coat='silver'); P+=[*pauldron('r','silver','gold',.140,3),*pauldron('l','silver','gold',.140,3)]
    for sx in(-1,1): h=ell((sx*.235,-.055,1.395),(.040,.034,.040),'gold',9,6); h.bone('ua_l' if sx>0 else 'ua_r'); P.append(h)
    em=plate([(-.060,-.05),(0,-.080),(.060,-.05),(.066,.03),(0,.070),(-.066,.03)],.030,'gold',.35); em.V+=[0,-.212,1.27]; P.append(bd.fix(em,4))
    P+=[*scalp(),U.helm([(1.08,-.022),(1.15,-.010),(1.15,.016),(1.07,.024)],'gold'),onhead(ell((0,.030,.112),(.036,.036,.040),'hair',9,6)),onhead(rev([(.040,.086),(.058,.098),(.062,.124),(.046,.152)],'gold',12))]
    for x in(-.050,0,.050): P.append(onhead(plate([(x-.022,.050),(x+.022,.050),(x+.014,.118),(x,.160-abs(x)*.5),(x-.014,.118)],.012,'gold',.3))); P[-1].V[:,1]+=-.108+abs(x)*.35
    for sx in(-1,1): # two long tail feathers of a pheasant, barred
        k=np.array([(.030,.010,.125),(.075,.030,.300),(.130,.095,.420),(.190,.200,.480),(.245,.320,.470),(.285,.430,.400),(.305,.510,.290)]); tt=np.linspace(0,6,25); q=np.c_[[np.interp(tt,range(7),k[:,a]) for a in range(3)]].T
        for _ in range(3): q[1:-1]=(q[:-2]+2*q[1:-1]+q[2:])/4
        q[:,0]*=sx; w=np.interp(tt,[0,1,4,6],[.007,.019,.016,.002])
        for a in range(0,24,3): P.append(onhead(tube([tuple(v) for v in q[a:a+4]],list(w[a:a+4]),'feather' if a%2 else 'feather2',6,.28)))
    cres=[(.060,.90),(.150,.86),(.225,.95),(.250,1.08),(.220,1.23),(.140,1.33),(.175,1.18),(.180,1.07),(.150,.98),(.060,1.00)]
    P+=prop([*pole(-.98,.84,'wood','gold'),plate([(-.030,.88),(-.040,1.00),(-.030,1.22),(0,1.46),(.030,1.22),(.040,1.00),(.030,.88)],.024,'steel',.55),plate(cres,.018,'steel',.45),tube([(0,0,.96),(.080,0,.955)],[.012,.012],'gold',6),tube([(0,0,1.12),(.190,0,1.12)],[.008,.008],'gold',6),*tassel(.86)],'r'); P.append(cloak())
    return P,mats((.42,.045,.040),(.72,.53,.42),silver=dict(STEEL,col=(.44,.44,.46),rough=.58,metal=.7,bump=.9,chain=True),cape=dict(cloth((.46,.050,.045)),wearw=.5),feather2=dict(col=(.30,.13,.05),rough=.8),feather=dict(col=(.72,.42,.16),rough=.8,wear=(.9,.7,.4),wearw=.6)),C.general(.8),1.0
def xiong(): # the shape of a tiger, the waist of a wolf, the head of a leopard; a broad blade
    bd,P=body('b',.34,1.5); P+=[*pauldron('r','plate','dsteel',.146,3),*pauldron('l','plate','dsteel',.146,3),dome('dsteel',-.06,1.07),U.helm([(1.16,-.036),(1.26,-.026),(1.26,.018),(1.15,.030)],'gold')]
    av=rev([(r,z*.112) for r,z in [(1.14,-.10),(1.20,-.60),(1.34,-1.05),(1.60,-1.34)]],'plate',20,.092,.112,60); av.F=[f for f in av.F if not(np.mean([av.V[v][1] for v in f])<-.050 and np.mean([av.V[v][2] for v in f])>-.140)]; av=mod(av,('SOLIDIFY',dict(thickness=.007,offset=1))); av.V+=U.HC; z=np.clip((av.V[:,2]-1.42)/.06,0,1); av.bone('head'); av.W[:,B['head']]=z; av.W[:,B['chest']]=1-z; P.append(av)
    P+=[onhead(tube([(0,0,.118),(0,0,.215)],[.014,.003],'gold',7))]+[onhead(p) for p in tassel(.205,'red',8,.12,.050)]+[onface(ell((0,-.080,-.104),(.054,.044,.034),'hair',10,7))]
    bl=[(.020,.78),(.100,.86),(.180,1.02),(.190,1.22),(.130,1.44),(.020,1.36),(-.004,1.10),(-.022,.90),(-.022,.78)]
    P+=prop([*pole(-.98,.76,'wood','dsteel'),plate(bl,.028,'steel',.5),*tassel(.78)],'r')
    return P,mats((.240,.100,.040),(.56,.39,.29)),C.general(.8),1.0
def crown(col='gold',r=1.0): # hair drawn up under a small crown with its pin
    return [*scalp(),onhead(ell((0,.030,.108),(.040,.040,.034),'hair',9,6)),onhead(rev([(.046,.088),(.054*r,.100),(.052*r,.140),(.028,.160)],col,10)),onhead(tube([(-.090,0,.124),(.090,0,.124)],[.006,.006],col,6))]
def tache(l,out,drop,r=.008): return [onface(tube([(sx*.005,-.122,-.053),(sx*out*.7,-.113,-.060),(sx*out,-.103,-.060-drop)],[r,r,.001],'hair',5)) for sx in(-1,1)]
def casque(mat,brim,plume=None,n=8): # a bowl with a brim, a spike and, for some, a plume of horsehair
    o=[dome(mat,-.06,1.07),U.helm([(1.14,-.034),(1.22,-.024),(1.22,.014),(1.13,.028)],brim),onhead(tube([(0,0,.118),(0,0,.195)],[.014,.004],brim,7))]
    if plume: o+=[onhead(p) for p in tassel(.190,plume,n,.13,.052)]
    return o
def nape(mat='plate'): # small plates that hang from the helmet over the neck
    av=rev([(r,z*.112) for r,z in [(1.14,-.10),(1.20,-.60),(1.34,-1.05),(1.56,-1.30)]],mat,20,.092,.112,60); av.F=[f for f in av.F if not(np.mean([av.V[v][1] for v in f])<-.050 and np.mean([av.V[v][2] for v in f])>-.140)]; av=mod(av,('SOLIDIFY',dict(thickness=.007,offset=1))); av.V+=U.HC; z=np.clip((av.V[:,2]-1.42)/.06,0,1); av.bone('head'); av.W[:,B['head']]=z; av.W[:,B['chest']]=1-z; return [av]
def cao(): # narrow eyes and a long beard; a red cloak over gilt mail, and the sword of the chancellor
    bd,P=body('n',.20,.6,coat='gilt'); P+=[*pauldron('r','gilt','gold',.124,2),*pauldron('l','gilt','gold',.124,2),*crown('gold',1.15)]
    P+=[onface(ell((0,-.092,-.106),(.030,.024,.030),'hair',9,6))]+locks([(x,-.118+abs(x)*.5,-.094,.21-abs(x)*2.0) for x in(-.026,-.013,0,.013,.026)],0,r=.009)+tache(0,.044,.030)
    P+=prop(sword('steel',.86,.026),'r'); P.append(cloak())
    return P,mats((.115,.050,.165),(.70,.51,.39),gilt=dict(GOLD,col=(.30,.21,.10),rough=.62,metal=.7,bump=.9,chain=True),cape=dict(cloth((.36,.055,.040)),wearw=.4)),C.axe(.95),1.0
def liao(): # Zhang Liao: blue-grey mail and a hooked moon blade
    bd,P=body('s',.28,1.0,coat='silver'); P+=[*pauldron('r','silver','dsteel',.134,3),*pauldron('l','silver','dsteel',.134,3),*casque('dsteel','gold','blue'),*nape('silver')]
    P+=[onface(ell((0,-.090,-.106),(.034,.028,.030),'hair',9,6))]+locks([(x,-.116+abs(x)*.5,-.094,.11-abs(x)) for x in(-.020,0,.020)],0,r=.010)+tache(0,.040,.012)
    bl=[(.018,.82),(.070,.90),(.130,1.02),(.145,1.18),(.095,1.36),(-.015,1.52),(.020,1.30),(.016,1.10),(-.020,.94),(-.020,.82)]
    P+=prop([*pole(-.98,.80,'wood','dsteel'),plate(bl,.024,'steel',.5),plate([(-.020,1.02),(-.085,1.10),(-.120,1.22),(-.060,1.16),(-.014,1.14)],.018,'steel',.45),*tassel(.82,'blue')],'r'); P.append(cloak())
    return P,mats((.060,.130,.270),(.64,.46,.35),silver=dict(STEEL,col=(.33,.35,.38),rough=.60,metal=.7,bump=.9,chain=True),blue=cloth((.060,.110,.230)),cape=dict(cloth((.050,.085,.160)),wearw=.4)),C.general(.8),1.0
def chu(): # Xu Chu: eight feet tall, ten spans about the waist; he fights with a blade as broad as a door
    bd,P=body('k',.38,2.0); P+=[*pauldron('r','plate','leath',.156,3),*pauldron('l','plate','leath',.156,3),*crown('leath',.8),U.helm([(1.08,-.022),(1.13,-.012),(1.13,.016),(1.07,.024)],'tawny')]
    P+=[onface(ell((0,-.078,-.104),(.060,.046,.038),'hair',11,7))]+[onface(tube([(x,-.118+abs(x)*.5,-.100),(x*1.5,-.140+abs(x)*.4,-.150)],[.014,.002],'hair',5)) for x in np.linspace(-.050,.050,9)]+tache(0,.050,.006,.010)
    bl=[(.022,.72),(.150,.80),(.215,.98),(.225,1.20),(.180,1.42),(.040,1.34),(-.010,1.12),(-.026,.90),(-.026,.72)]
    P+=prop([*pole(-.98,.70,'wood','dsteel'),plate(bl,.034,'steel',.5)],'r')
    return P,mats((.220,.130,.045),(.60,.42,.31),tawny=cloth((.30,.19,.07))),C.general(.8),1.0
def yun(): # Zhao Yun of Changshan: young, thick brows and great eyes; white cloak, silver mail, a long spear
    bd,P=body('w',.30,.5,coat='silver'); P+=[*pauldron('r','silver','gold',.126,3),*pauldron('l','silver','gold',.126,3),*casque('silver','gold','pale',10),*nape('silver')]
    for sx in(-1,1): P.append(onhead(plate([(sx*.050,-.020),(sx*.120,.030),(sx*.150,.120),(sx*.100,.080),(sx*.055,.050)],.012,'gold',.3)))
    P+=prop([*pole(-.86,.96,'pale','gold'),plate([(-.014,.96),(-.046,1.10),(0,1.46),(.046,1.10),(.014,.96)],.022,'steel',.55),*tassel(.98)],'r'); P.append(cloak())
    return P,mats((.52,.56,.62),(.76,.56,.44),silver=dict(STEEL,col=(.56,.58,.62),rough=.52,metal=.7,bump=.9,chain=True),pale=cloth((.62,.66,.72)),cape=dict(cloth((.66,.68,.72)),wearw=.3)),C.general(.8),1.0
def dao(): # Chunyu Dao: coarse and heavy, a great blade
    bd,P=body('b',.34,1.3); P+=[*pauldron('r','plate','dsteel',.140,3),*pauldron('l','plate','dsteel',.140,3),*casque('dsteel','dsteel'),*nape(),onface(ell((0,-.080,-.104),(.052,.042,.032),'hair',10,7)),*tache(0,.044,.010,.010)]
    bl=[(.020,.78),(.110,.86),(.185,1.02),(.180,1.22),(.110,1.42),(.010,1.34),(-.010,1.10),(-.022,.90),(-.022,.78)]
    P+=prop([*pole(-.70,.76,'wood','dsteel'),plate(bl,.028,'steel',.5)],'r'); return P,mats((.065,.085,.125),(.58,.40,.30)),C.general(.8),1.0
def en(): # Xiahou En, with the chancellor's sword upon his back
    bd,P=body('p',.24,.5,coat='gilt'); P+=[*pauldron('r','gilt','gold',.120,2),*pauldron('l','gilt','gold',.120,2),*crown('gold',1.1),*tache(0,.030,.002,.006)]
    for p in sword('steel',.80,.026): p.mv(ry(math.radians(150))); p.V+=[.14,.175,1.42]; P.append(p.bone('chest'))
    P+=prop([*pole(-.80,.90,'wood','gold'),plate([(-.014,.90),(-.040,1.04),(0,1.32),(.040,1.04),(.014,.90)],.022,'steel',.55),*tassel(.92)],'r'); P.append(cloak())
    return P,mats((.190,.045,.150),(.72,.52,.41),gilt=dict(GOLD,col=(.34,.24,.11),rough=.62,metal=.7,bump=.9,chain=True)),C.general(.8),1.0
def dame(): # a lady on the road: a long gown, a shawl, her hair in a knot with a pin
    seat(.04,.046); bd=Body(0,-.4); BD[0]=bd; feel(bd); P=[bd.fix(bd.shell(headp,0,'skin',460)),*eyes(bd),*scalp(),bd.shell(either(torso(.82,1.47,0),arm(-.3,.92)),lambda V:.014+.012*(abs(V[:,0])>.34),'robe',950,5,0,.002),skirt(1.02,.03,.172,.330,'robe',9,.018,34,8,sy=.88),*belt(bd,1.04,.186,'sash','sash',.085,.84)]
    for s in 'rl': P.append(fist(s,'skin')[0]) if 0 else P.extend(fist(s,'skin'))
    P+=[onhead(ell((0,.055,.118),(.050,.046,.042),'hair',10,7)),onhead(tube([(-.085,.050,.125),(.085,.050,.125)],[.005,.008],'gold',6))]; V=[];F=[]
    for j in range(6):
        for i in range(17): a=math.radians(-150+300*i/16)+math.pi; r=.150+.030*j; V.append((r*1.25*math.sin(a),.02-r*.82*math.cos(a)*-1,1.440-.055*j-.01*math.sin(i*1.3)*j*.3))
    for j in range(5):
        for i in range(16): k=j*17+i; F.append((k,k+1,k+18,k+17))
    sh=mod(Part(V,F,'sash',None,70),('SOLIDIFY',dict(thickness=.010,offset=1))); P.append(sh.bone('chest'))
    walk=dict(hp=(0,0,-.012),hr=(0,0,0),sr=(0,3,0),hd=(0,6,0),fr=(-.10,.02,0),fl=(.10,.02,0),ar=(-.09,-.24,-.20),al=(.09,-.24,-.20),pr=(0,-.2,1),pl=(0,-.2,1),er=(-.9,.3,-.6),el=(.9,.3,-.6)); c=C.common(walk,1.0,1.0,arm=.01,width=.09); c['attack']=(C.loop_idle(walk),False,{'contact':.5})
    return P,mats((.50,.25,.27),(.80,.62,.52),sash=cloth((.62,.58,.50))),c,1.0
def he(): # Zhang He: a long spear and a crested helmet
    bd,P=body('r',.28,.9); P+=[*pauldron('r','plate','gold',.130,3),*pauldron('l','plate','gold',.130,3),*casque('plate','gold','red',10),*nape()]
    P+=[onface(ell((0,-.096,-.108),(.024,.022,.026),'hair',8,6))]+tache(0,.038,.020)
    P+=prop([*pole(-.98,.96),plate([(-.014,.96),(-.040,1.10),(0,1.40),(.040,1.10),(.014,.96)],.022,'steel',.55),*tassel(.98)],'r'); P.append(cloak())
    return P,mats((.380,.130,.035),(.66,.48,.37),cape=dict(cloth((.400,.150,.045)),wearw=.4)),C.general(.8),1.0
def zhou(): # Zhou Yu, commander of the south: crimson cloak over silver mail, a crown on his hair, a long spear
    bd,P=body('n',.22,.4,coat='silver'); P+=[*pauldron('r','silver','gold',.126,3),*pauldron('l','silver','gold',.126,3),*crown('gold',1.25)]
    P+=prop([*pole(-.86,.94,'red','gold'),plate([(-.014,.94),(-.050,1.06),(-.020,1.16),(0,1.44),(.020,1.16),(.050,1.06),(.014,.94)],.022,'steel',.55),*tassel(.96)],'r'); P.append(cloak())
    return P,mats((.50,.48,.45),(.78,.58,.46),silver=dict(STEEL,col=(.54,.54,.57),rough=.52,metal=.7,bump=.9,chain=True),cape=dict(cloth((.44,.040,.045)),wearw=.35)),C.general(.8),1.0
def xun(): # Lu Xun: pale jade cloak over silver mail, a small crown, the sword of command
    bd,P=body('n',.20,.3,coat='silver'); P+=[*pauldron('r','silver','gold',.122,3),*pauldron('l','silver','gold',.122,3),*crown('gold',1.1)]
    P+=prop([*pole(-.20,.06,'dark2','gold'),plate([(-.020,.06),(-.022,.80),(0,.92),(.022,.80),(.020,.06)],.018,'steel',.5),*tassel(-.20,'jade')],'r'); P.append(cloak())
    return P,mats((.52,.52,.48),(.80,.60,.48),silver=dict(STEEL,col=(.52,.54,.56),rough=.52,metal=.7,bump=.9,chain=True),jade=cloth((.10,.40,.34)),dark2=dict(WOOD,col=(.05,.035,.035)),cape=dict(cloth((.170,.370,.335)),wearw=.35)),C.general(.8),1.0
def tai(): # Zhou Tai: bare iron and russet, a broad blade
    bd,P=body('k',.34,1.2,coat='iron'); P+=[*pauldron('l','iron','gold',.140,3),*pauldron('r','iron','gold',.140,3),*casque('iron','gold','rust',10),*nape('iron'),onface(ell((0,-.086,-.108),(.046,.034,.028),'hair',10,7)),*tache(0,.046,.0,.010)]
    bl=[(.020,.78),(.090,.86),(.150,1.02),(.160,1.24),(.110,1.46),(.040,1.34),(.0,1.10),(-.022,.90),(-.022,.78)]
    P+=prop([*pole(-.80,.76,'wood','gold'),plate(bl,.026,'steel',.5),*tassel(.78,'rust')],'r'); P.append(cloak())
    return P,mats((.050,.040,.035),(.54,.35,.25),iron=dict(STEEL,col=(.24,.235,.23),rough=.56,metal=.7,bump=.9,chain=True),rust=cloth((.42,.13,.045)),cape=dict(cloth((.34,.110,.045)),wearw=.4)),C.general(.8),1.0
def cheng(): # Huang Chengyan: undyed linen, a white beard, a staff
    P,M,c,_=dame(); P=[p for p in P if p.mat!='gold']
    P+=[*[onface(tube([(x,-.098,-.118),(x*.9,-.140,-.20),(x*.5,-.155,-.33)],[.020,.018,.004],'hair',6)) for x in(-.024,.0,.024)],*tache(0,.034,.020,.007),cloak('sash',1.10)]
    P.append(tube([(-.20,-.300,.02),(-.19,-.300,.80),(-.20,-.295,1.40),(-.16,-.300,1.56),(-.11,-.300,1.52)],[.015,.014,.016,.018,.010],'wood',8).bone('chest'))
    return P,dict(M,robe=cloth((.46,.40,.30)),sash=cloth((.20,.15,.10)),hair=dict(col=(.74,.73,.70),rough=.85),wood=WOOD,skin=dict(SKIN,col=(.64,.45,.33))),c,1.0
def ning(): # Gan Ning of the brocade sails: a red band about the brow, feathers, bells at the belt, a broad blade
    bd,P=body('k',.32,1.1,coat='bronze'); P+=[*pauldron('l','bronze','gold',.136,3),*pauldron('r','bronze','gold',.136,3),*scalp(),U.helm([(1.06,-.034),(1.12,-.020),(1.12,.020),(1.05,.034)],'red'),*tache(0,.042,.006,.009),onface(ell((0,-.092,-.108),(.030,.024,.024),'hair',9,6))]
    for a,(x,y,z) in enumerate([(.150,.120,.330),(.215,.165,.240)]): P.append(onhead(tube([(.060,.060,.050),(.060+x*.45,.060+y*.4,.050+z*.55),(.060+x,.060+y,.050+z)],[.008,.026,.003],'feather' if a else 'feather2',6,.28)))
    for i in range(7): x=(i-3)*.050; P.append(ell((x,-.222+.5*x*x,.945),(.020,.020,.022),'gold',7,5).bone('hips'))
    bl=[(.020,.78),(.090,.86),(.165,1.02),(.185,1.22),(.150,1.46),(.060,1.36),(.010,1.20),(-.010,1.00),(-.022,.88),(-.022,.78)]
    P+=prop([*pole(-.80,.76,'wood','gold'),plate(bl,.026,'steel',.5),*tassel(.78)],'r'); P.append(cloak())
    return P,mats((.045,.050,.055),(.55,.36,.26),bronze=dict(GOLD,col=(.30,.19,.09),rough=.60,metal=.7,bump=.9,chain=True),feather=dict(col=(.62,.70,.68),rough=.8),feather2=dict(col=(.10,.40,.40),rough=.8),cape=dict(cloth((.040,.230,.235)),wearw=.4)),C.general(.8),1.0
def liang(): # Zhuge Liang: a tall silk kerchief, a cloak of crane's down with a dark hem, the fan of feathers before his breast
    P,M,c,_=dame(); P=[p for p in P if p.mat!='gold']
    P+=[onhead(rev([(.098,.030),(.104,.062),(.106,.120),(.094,.172),(.040,.186),(.002,.188)],'silk',16)),onhead(rev([(.101,.026),(.108,.034),(.108,.060),(.101,.066)],'dark2',16)),*[onhead(tube([(x,.095,.055),(x*1.9,.150,-.05),(x*2.6,.150,-.20)],[.014,.020,.012],'silk',6,.3)) for x in(-.030,.030)],onface(ell((0,-.100,-.110),(.015,.014,.026),'hair',8,6)),*tache(0,.030,.018,.006),cloak('robe',1.12)]
    for j,a in enumerate(np.linspace(-62,62,11)):
        a=math.radians(a); u=np.array([math.sin(a),0,math.cos(a)]); X=np.array([math.cos(a),0,-math.sin(a)]); o=np.array([-.10,-.300-.003*(j%2),1.10]); L=.27-.03*abs(j-5)/5; V=[tuple(o+u*(L*t)+X*(q*w)) for t,w in((0,.008),(.35,.022),(.75,.036),(.94,.026),(1,.004)) for q in(-1,1)]; f=Part(V,[(k*2,k*2+1,k*2+3,k*2+2) for k in range(4)],'plume',None,70); P.append(mod(f,('SOLIDIFY',dict(thickness=.005,offset=0))).bone('chest'))
    P.append(tube([(-.10,-.300,1.12),(-.10,-.285,.98)],[.012,.010],'wood',7).bone('chest'))
    return P,dict(M,robe=cloth((.60,.59,.55)),sash=cloth((.090,.125,.175)),silk=cloth((.120,.160,.215)),dark2=cloth((.030,.040,.060)),plume=dict(col=(.78,.76,.70),rough=.85),wood=WOOD,skin=dict(SKIN,col=(.76,.56,.44))),c,1.0
def zhong(): # Huang Zhong: a beard like snow, gilt mail, a red cloak, the great bow at his back and a long blade in his hand
    bd,P=body('o',.28,.8,coat='gilt'); P+=[*pauldron('r','gilt','gold',.132,3),*pauldron('l','gilt','gold',.132,3),*casque('gilt','gold','red',12),*nape('gilt'),onface(ell((0,-.088,-.112),(.050,.036,.036),'snow',10,7)),*[onface(tube([(x,-.100-.010*(1-abs(x)/.05),-.125),(x*.9,-.150,-.22),(x*.55,-.168,-.345)],[.022,.020,.004],'snow',6)) for x in(-.040,-.014,.014,.040)]]
    for p in tache(0,.046,.020,.011): p.mat='snow'; P.append(p)
    b=[tube([(-.20,.0,.62),(-.12,.02,.50),(-.04,.0,.22),(0,-.01,0),(-.04,.0,-.22),(-.12,.02,-.50),(-.20,.0,-.62)],[.008,.014,.020,.022,.020,.014,.008],'bow',8),tube([(-.20,0,.62),(-.20,0,-.62)],[.004,.004],'pale',5)]
    for p in b: p.mv(ry(math.radians(34))); p.V+=[.05,.215,1.24]; P.append(p.bone('chest'))
    bl=[(.018,.80),(.075,.88),(.120,1.04),(.115,1.24),(.060,1.46),(.005,1.34),(-.010,1.08),(-.020,.90),(-.020,.80)]
    P+=prop([*pole(-.80,.78,'wood','gold'),plate(bl,.024,'steel',.5),*tassel(.80)],'r'); P.append(cloak())
    return P,mats((.44,.215,.050),(.60,.41,.30),gilt=dict(GOLD,col=(.46,.31,.12),rough=.58,metal=.7,bump=.9,chain=True),snow=dict(col=(.74,.73,.70),rough=.85),pale=cloth((.66,.62,.52)),bow=dict(WOOD,col=(.16,.045,.025)),cape=dict(cloth((.38,.045,.030)),wearw=.4)),C.general(.8),1.0
def zheng(): # Fa Zheng: dark green, a black gauze cap; a flag of command in his hand
    P,M,c,_=dame(); P=[p for p in P if p.mat!='gold']
    P+=[onhead(rev([(.098,.030),(.104,.060),(.100,.110),(.092,.135),(.088,.165),(.050,.178),(.002,.180)],'silk',16)),*[onhead(tube([(x,.095,.055),(x*2.2,.140,-.03),(x*3.0,.135,-.15)],[.012,.016,.008],'silk',6,.3)) for x in(-.030,.030)],onface(ell((0,-.098,-.112),(.012,.012,.020),'hair',8,6)),*tache(0,.028,.016,.005),cloak('robe',1.12)]
    P.append(tube([(-.13,-.285,.86),(-.15,-.300,1.66)],[.009,.007],'wood',7).bone('chest')); f=Part([(-.15+.30*a/6,-.300+.022*math.sin(a*1.3),z-.012*a*(z>1.5)+.010*a*(z<1.5)) for a in range(7) for z in(1.64,1.38)],[(a*2,a*2+1,a*2+3,a*2+2) for a in range(6)],'flag',None,70); P.append(mod(f,('SOLIDIFY',dict(thickness=.005,offset=0))).bone('chest'))
    return P,dict(M,robe=cloth((.050,.190,.115)),sash=cloth((.050,.060,.055)),silk=cloth((.045,.045,.055)),flag=cloth((.52,.045,.035)),wood=WOOD,skin=dict(SKIN,col=(.70,.51,.39))),c,1.0
def miao(): # Xiahou Yuan: black iron and purple, a beard like wire, a great spear
    bd,P=body('p',.32,1.2,coat='iron'); P+=[*pauldron('r','iron','gold',.140,3),*pauldron('l','iron','gold',.140,3),*casque('iron','gold','plum',12),*nape('iron'),onface(ell((0,-.084,-.106),(.054,.042,.036),'hair',10,7)),*tache(0,.050,-.004,.011)]
    P+=prop([*pole(-.90,.92,'dark2','gold'),plate([(-.016,.92),(-.060,1.06),(-.030,1.12),(0,1.44),(.030,1.12),(.060,1.06),(.016,.92)],.026,'steel',.55),*tassel(.94,'plum')],'r'); P.append(cloak())
    return P,mats((.120,.040,.130),(.58,.39,.28),iron=dict(STEEL,col=(.13,.125,.145),rough=.52,metal=.7,bump=.9,chain=True),plum=cloth((.26,.045,.24)),dark2=dict(WOOD,col=(.05,.035,.035)),cape=dict(cloth((.190,.045,.200)),wearw=.4)),C.general(.8),1.0
def qiong(): # Chunyu Qiong, hard and fond of wine: red in the face, his helmet left in the tent
    bd,P=body('r',.32,1.9,coat='gilt'); P+=[*pauldron('l','gilt','leath',.140,2),*crown('dsteel',.8)]
    P+=[onface(ell((0,-.082,-.106),(.050,.040,.034),'hair',10,7))]+tache(0,.046,.018,.010)
    gd=rev([(.004,-.10),(.050,-.085),(.066,-.045),(.050,-.005),(.026,.020),(.036,.050),(.030,.078),(.014,.096),(.010,.112)],'tawny',12); gd.V+=[-.215,-.110,.930]; P.append(gd.bone('hips'))
    P+=prop(sword('steel',.82,.032),'r')
    return P,mats((.260,.060,.040),(.70,.36,.28),gilt=dict(IRON,col=(.20,.17,.14),bump=.9,chain=True),tawny=dict(cloth((.34,.19,.06)),rough=.5)),C.axe(.95),1.0
def bigger(P):
    for p in P: # the head a little larger than life, so that it can be known from above; so too the weapon
        h=p.W[:,B['head']][:,None]; p.V=np.array(p.V)+h*(.14*(p.V-np.array([0,.01,1.47]))+[0,-.004,.012])
        for q in 'rl':
            k='prop_'+q
            if k in B: w=p.W[:,B[k]][:,None]; c=J[k] if k in J else None; p.V=p.V if c is None else p.V+w*.16*(p.V-c)*[1,1,(p.V[:,2].max()>c[2]+.5)]
def run(name,out,sh=None):
    bpy.ops.wm.read_factory_settings(use_empty=True); P,M,cl,_=globals()[name]()
    bigger(P)
    for p in P: assert len(p.F),(name,p.mat)
    M={k:v for k,v in M.items() if any(p.mat==k for p in P)}; print(name,'parts',sum(tris(p) for p in P),{p.mat for p in P}-set(M)); ob,Wt,st=finish(name,P,M,out,size=512); A,meta=write_anim(name,cl,solve,out,len(BONES))
    if os.environ.get('FACE'): bpy.context.scene.render.film_transparent=True; sheet(ob,Wt,A,meta,[('idle',0)],os.environ['FACE'],cols=1,sz=420,cam=(1.75,-2.3,1.75),scale=.72,look=(.03,-.10,1.50)); return
    if sh: n=meta['attack']['frames']; sheet(ob,Wt,A,meta,[('idle',0),('walk',7),('attack',int(n*.3)),('attack',int(n*.55))],sh,cols=4,sz=520)
if __name__=='__main__': a=sys.argv[sys.argv.index('--')+1:]; run(a[0],a[1],a[2] if len(a)>2 else None)
