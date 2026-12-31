"""The valley of the strategy mode as its camera sees it: two keeps, corn, woods, gold and three rings of stones.
blender -b --factory-startup --python vale.py -- <units dir> <out dir> [scale%] [samples] <vale|ford|snow|rift|mesa|crag|marsh|steppe|glen|bank|gate> def <tall|wide> [look]
snow: four rings, pines, and winter over everything.
rift, mesa, crag: the open country of the hero story, 38 by 38, one picture for every screen, seen through a long lens (relief.py).
ford: the same two keeps with a river between them that can be waded in two places.
Same light, materials and output as field.py, whose parts it borrows; fieldpack.py packs the result."""
import sys,os; D_=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,D_)
A_=sys.argv[sys.argv.index('--')+5]; src=open(D_+'/field.py').read(); cut=lambda a,b: src[src.index(a):src.index(b)]
s_=cut('import rt','# ---- the ground'); i=s_.index("TALL=VIEW=='tall'"); j=s_.index('\n',i)
s_=s_[:i]+"TALL=VIEW=='tall'; pos=np.array([0,34.3,15.2]) if TALL else np.array([0,29.75,11.35]); vf=math.radians(38*1.03); asp=.80 if TALL else 2.25; H=2816 if TALL else 1700; Wd=int(H*asp/2)*2"+s_[j:]
s_=s_.replace('math.radians(41)','math.radians(38)').replace('p=math.radians(49); dep','p=math.radians(52); dep').replace("half=6.6 if TALL else 25.; z0,z1=(-27.,5.5) if not ATT else (-15.5,17.)","half=18. if TALL else 41.; z0,z1=-42.,7.5")
if A_ in('rift','mesa','crag','marsh','steppe','glen','bank','gate'): # a long lens from far off, so that near and far are drawn nearly alike
    s_=s_.replace("pos=np.array([0,34.3,15.2]) if TALL else np.array([0,29.75,11.35]); vf=math.radians(38*1.03); asp=.80 if TALL else 2.25; H=2816 if TALL else 1700","pos=np.array([0,72.,37.2]); vf=math.radians(23.6); asp=4096/3328; H=3328").replace("half=18. if TALL else 41.; z0,z1=-42.,7.5","half=28.; z0,z1=-52.,9.")
exec(s_.replace("KIND=='forest'","True")); KIND=A[4]; FORD=KIND=='ford'; RIFT=KIND in('rift','mesa','crag','marsh','steppe','glen','bank','gate'); SNOW=KIND in('snow','crag','gate')
if RIFT: import relief; relief.use(KIND)
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); L_=relief.L if RIFT else 28.; MID=L_/2; HF=relief.HALF if RIFT else 6.5
SITES=[(-3.9,14.),(3.9,14.)] if FORD else [(-2.4,9.),(-4.2,14.),(4.2,14.),(2.4,19.)] if SNOW else [(-4.3,15.4),(0.,14.),(4.3,12.6)]; KEEP=[(0.,.6),(0.,L_-.6)]; both=lambda l: [(x,d) for x,d in l]+[(-x,L_-d) for x,d in l]; CORN,WOOD,GOLD=both([(-3.7,3.3)]),both([(3.8,3.3)]),both([(4.6,7.6),(-4.9,9.4)])
_B=[(0.,11.6,1.1),(-5.5,11.4,.95),(2.4,8.2,.95)] if FORD else [(1.9,11.9,1.05),(-5.2,10.6,.95),(2.3,7.2,.95)] if SNOW else [(2.2,11.3,1.05),(-5.2,12.4,.95),(-2.1,7.,.95)]; BUSH=_B+[(-x,L_-d,q) for x,d,q in _B] # the high grass men lie in wait in
def seg(X,D,a,b): a,b=np.array(a),np.array(b); v=b-a; t=np.clip(((X-a[0])*v[0]+(D-a[1])*v[1])/(v@v),0,1); return np.hypot(X-a[0]-t*v[0],D-a[1]-t*v[1])
mir=lambda l: l+[((-a,L_-b),(-c,L_-d)) for (a,b),(c,d) in l]
HOME=mir([((0,3.6),(-3.7,3.6)),((0,3.6),(3.8,3.6)),((3.8,3.6),(4.6,7.6)),((-3.7,3.6),(-4.9,9.4))])
PATHS=[((0,1.3),(0,7.6)),((0,20.4),(0,26.7))]+HOME+mir([((0,7.4),(-3.9,13.)),((0,7.4),(3.9,13.)),((3.9,12.9),(3.9,15.1))]) if FORD else [((0,1.3),(0,26.7))]+HOME+mir([((0,6.6),(-2.4,9.)),((0,10.4),(4.2,14.)),((0,10.4),(-4.2,14.))]) if SNOW else [((0,1.3),(0,26.7))]+HOME+mir([((0,7.8),(4.3,12.6)),((0,8.2),(-4.3,15.4))])
if RIFT:
    SITES=relief.SITES; KEEP=relief.KEEPS; CORN=[]; WOOD=[]; GOLD=[]; BUSH=relief.BUSH; PATHS=relief.PATHS
def wade(X): return np.maximum.reduce([1-sm(.90,1.35,np.abs(X-x)) for x,_ in SITES]) # 1 where the river is shallow
def flood(X,Z): # 1 in the bed, 0 on the banks
    if RIFT: return relief.water(X,-Z)
    if not FORD: return np.zeros_like(X)
    return 1-sm(.56,.93,np.abs(-Z-MID+.10*np.sin(X*1.3)+.06*np.sin(X*3.1+1.)+fbm(X+90,Z+90,41,4,.9)*.16))
def bare(X,Z): # 1 on trodden earth, 0 in the grass
    D=-Z; wob=fbm(X+90,Z+90,21,5,.5)*.55+fbm(X+90,Z+90,22,4,1.7)*.25; b=np.zeros_like(X); fray=fbm(X+90,Z+90,51,4,3.4)*.16
    wx=fbm(X+50,Z+50,52,3,.30)*.75+fbm(X+50,Z+50,53,3,.95)*.20; wz=fbm(X+70,Z+50,54,3,.30)*.75; ease=sm(.6,2.2,np.minimum.reduce([np.hypot(X-x,D-d) for x,d in SITES+KEEP])) # feet never draw a straight line; at the rings and the gates they arrive
    for k,(a,c) in enumerate(PATHS):
        main=k==0 or FORD and k==1 or RIFT; w=.46 if main else .17+.05*np.clip(wob*2,-1,1); q=seg(X+wx*ease*(.30 if main else .85),D+wz*ease*(.0 if main else .85),a,c); b=np.maximum(b,(1-sm(w*.5,w*1.7,q+wob*.36+fray))*(1. if main else .92))
    b=np.maximum(b,sm(.02,.35,flood(X,Z)))
    if RIFT: b=np.maximum(b,relief.rock(X,D)*.95)
    for x,d in SITES: b=np.maximum(b,1-sm(.85,1.35,np.hypot(X-x,D-d)+wob*.5))
    for x,d in GOLD+WOOD: b=np.maximum(b,.86*(1-sm(.30,1.25,np.hypot((X-x)*(1+.25*math.sin(x*7)),(D-d)*(1+.25*math.cos(d*5)))+wob*1.1+fray*2)))
    for x,d in KEEP: b=np.maximum(b,1-sm(1.6,2.7,np.hypot((X-x)*.85,D-d)+wob*.7))
    return b
def ground():
    st=.05 if RIFT else .04 if TALL else .08; xs=np.arange(-half,half+st,st); zs=np.arange(z0,z1+st,st); X,Z=np.meshgrid(xs,zs); X=X.ravel(); Z=Z.ravel(); b=bare(X,Z); gr=1-sm(.25,.62,b); crown=np.exp(-((X-.10*np.sin(Z*.55))/.13)**2)*np.clip(fbm(X+20,Z+20,56,4,.8)*2.6+.15,0,1)*(np.abs(-Z-MID)<11.4)*(0. if SNOW or RIFT else .8); gr=np.maximum(gr,crown*(b>.6)); soil=sm(.12,.5,b)*(1-sm(.62,.95,b))*np.clip(.35+fbm(X+30,Z+90,55,4,1.1)*1.6,0,1); lump=fbm(X+90,Z+90,24,6,.9); foot=np.clip(-fbm(X+90,Z+90,25,3,3.2),0,1)*(1-gr); rut=sum(np.exp(-((X-.10*np.sin(Z*.55)-q)/.075)**2) for q in(-.34,.34))*np.clip(fbm(X+40,Z+40,31,4,.35)*2.2+.55,0,1)*(np.abs(-Z-MID)<12.2)*(0. if RIFT else 1.)
    plot=np.zeros_like(X)
    for x,d in CORN: q=np.maximum(np.abs(X-x)/.78,np.abs(-Z-d)/.66); plot=np.maximum(plot,1-sm(.94,1.06,q))
    rocky=relief.rock(X,-Z) if RIFT else np.zeros_like(X); furrow=np.sin((X)*2*math.pi/.16)*plot; gr=gr*(1-plot); soil=np.maximum(soil*(1-plot),plot)
    dale=1-(1-sm(.7,2.2,np.abs(-Z-MID)))*(1. if FORD else 0.)
    if RIFT and relief.RIVER: dale=sm(1.4,3.2,relief.stream(X,-Z))
    h=gr*.05*(1-flood(X,Z))+np.clip(fbm(X+11,Z+17,57,3,.42),-.6,.6)*.11*(1-flood(X,Z))*sm(.3,.0,b)+(sm(0.,2.6,relief.border(X,-Z)) if RIFT else sm(6.7,9.6,np.abs(X)))*.4*dale+lump*(.02+.10*gr)-rut*.035-foot*.02+furrow*.028-flood(X,Z)*(.30-wade(X)*(.272-.05*np.clip(fbm(X+60,Z+60,43,3,.7),-1,1)) if FORD else 0.)+fbm(X+7,Z+3,26,4,6.)*.010; h=h+(relief.height(X,-Z)+rocky*(fbm(X*1.+13,Z+h*3+7,61,5,1.6)*.16) if RIFT else 0.); n=len(xs); m=len(zs); i=(np.arange(m-1)[:,None]*n+np.arange(n-1)).ravel(); F=np.c_[i,i+n,i+n+1,i+1]
    me=bpy.data.meshes.new('g'); me.from_pydata(np.c_[X,-Z,h].tolist(),[],F.tolist()); me.polygons.foreach_set('use_smooth',[True]*len(F)); at=me.color_attributes.new('mix','FLOAT_COLOR','POINT'); wear=np.clip(.5+fbm(X+90,Z+90,27,6,.35)*.9,0,1); at.data.foreach_set('color',np.c_[soil,gr,np.clip(rut*.6+foot*.9,0,1),wear].ravel().astype('f4')); o=bpy.data.objects.new('g',me); col.objects.link(o)
    ak=me.color_attributes.new('rock','FLOAT_COLOR','POINT'); ak.data.foreach_set('color',np.c_[rocky,rocky,rocky,np.ones_like(rocky)].ravel().astype('f4'))
    return o
g_=cut('    mt,t,bs=new(\'ground\')','ground()\nH_=').replace("KIND=='forest'","True").replace("(.95,1.12,.62)","(.54,.75,.38)").replace("(.85,.80,.70)","(.66,.70,.52)"); src_g='def dress(o):\n'+g_; src_g=src_g.replace("    c=mx(s.outputs[1],mx(s.outputs[0],p,so_),gg)","""    def patch(sc_,lo,hi,at):
        n=t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=sc_; n.inputs['Detail'].default_value=6.; n.inputs['Roughness'].default_value=.62; m=t.nodes.new('ShaderNodeMapping'); m.inputs[1].default_value=at; L(tc.outputs['Object'],m.inputs[0]); L(m.outputs[0],n.inputs['Vector']); q=t.nodes.new('ShaderNodeMapRange'); q.interpolation_type='SMOOTHSTEP'; q.inputs[1].default_value=lo; q.inputs[2].default_value=hi; L(n.outputs[0],q.inputs[0]); return q.outputs[0]
    gg=mx(patch(.34,.44,.66,(3,7,0)),gg,tx_('leafy_grass',.62,(.86,.80,.44),.8)); gg=mx(patch(.52,.50,.66,(13,2,0)),gg,tx_('leafy_grass',.38,(.34,.54,.25),1.9)); gg=mx(patch(1.5,.56,.72,(5,21,0)),gg,tx_('dirt_aerial_03',.30,(.74,.70,.54)))
    c=mx(s.outputs[1],mx(s.outputs[0],p,so_),gg)"""); assert 'patch(' in src_g
if KIND=='steppe': # sun-bleached: straw where the others are green, paler earth
    for a_,b_ in(("(.86,.80,.44),.8","(.98,.90,.48),.8"),("(.34,.54,.25),1.9","(.56,.66,.30),1.9"),("(.54,.75,.38)","(.68,.78,.40)")): assert a_ in src_g; src_g=src_g.replace(a_,b_)
if RIFT: # bare stone where the ground falls away
    a_=src_g.index("c=mx(s.outputs[2],c,"); src_g=src_g[:a_]+"kv=t.nodes.new('ShaderNodeVertexColor'); kv.layer_name='rock'; c=mx(kv.outputs[0],c,tx_('rock_wall_08',.42,(1.10,1.02,.90) if not SNOW else (1.0,1.02,1.08))); "+src_g[a_:]
exec(src_g); dress(ground())
if RIFT: G=lambda x,y,z:(x,-z,y+float(relief.height(np.array([x]),np.array([-z]))[0])) # all that is set down from here on stands on the heights
wet=lambda x,z,m=1.05: FORD and abs(-z-MID)<m or RIFT and (relief.RIVER and float(relief.stream(x,-z))<m*1.35 or m>1.1 and relief.rock(np.array([x]),np.array([-z]))[0]>.2)
H_=lambda x,z: float(relief.border(x,-z)>0)*.12+.02 if RIFT else float(np.interp(abs(x),[6.7,9.6],[0,.4]))*(float(np.interp(abs(-z-MID),[.7,2.2],[0,1])) if FORD else 1.)+.02
exec(cut('# ---- scanned plants','stones=kit(')); stones=kit('rock_moss_set_01',1.)+kit('rock_moss_set_02',1.); boul=kit('namaqualand_boulder_02',1.); grass=kit('grass_medium_01',1.); fern=kit('fern_02',1.); bush=kit('shrub_02',1.)+kit('shrub_04',1.); trees=kit('tree_small_02',1.); trees2=kit('island_tree_02',1.); sears=kit('searsia_lucida',1.); dim(grass,(2.5,2.45,1.25)); dim(fern+bush,(1.05,1.2,.80)); dim(trees+trees2+sears,(1.15,1.28,.80))
if SNOW: pines=kit('pine_sapling_small',1.); dim(pines,(.80,.95,.72)); trees2=pines; sears=pines+trees
tall_=[]
for o in grass: q=o.copy(); q.data=o.data.copy(); q['k']=o['k']; ms_=[m.copy() if m else m for m in q.data.materials]; q.data.materials.clear(); [q.data.materials.append(m) for m in ms_]; [m.__delitem__('dim') for m in ms_ if m and m.get('dim')]; tall_.append(q); col.objects.link(q)
dim(tall_,(1.35,1.02,.62) if not SNOW else (1.25,.92,.66))
one=lambda x,z: float(bare(np.array([x]),np.array([z]))[0]); near=lambda x,d,l,r: any(math.hypot(x-a,d-b)<r for a,b in l)
area=(z1-z0)*2*half; TF=fbm(np.repeat(np.arange(0,2*half,.1),int((z1-z0)/.1)+1),np.tile(np.arange(int((z1-z0)/.1)+1)*.1,len(np.arange(0,2*half,.1))),58,5,.75).reshape(len(np.arange(0,2*half,.1)),-1)
def tuft(x,z): return float(TF[min(len(TF)-1,max(0,int((x+half)/.1))),min(TF.shape[1]-1,max(0,int((z-z0)/.1)))])
n_=int(area*(62 if RIFT else 95 if TALL else 45)); gx_=g.uniform(-half,half,n_); gz_=g.uniform(z0,z1,n_)
for x,z,b in zip(gx_.tolist(),gz_.tolist(),bare(gx_,gz_).tolist()): # grass, thin where men walk
    q=1.5*(1-min(1.,b*1.7))**2*max(0.,min(1.,(tuft(x,z)+.10)*2.6)) # it stands in drifts, not evenly like a lawn
    if near(x,-z,CORN,.95) or near(x,-z,KEEP,1.5) or wet(x,z,.72): continue
    if SNOW and g.random()<.72: continue
    if b<.6 and g.random()<q and seen(x,z): put(grass[g.integers(len(grass))],x,z,g.uniform(.09,.22)*(1.5 if (relief.border(x,-z)>0 if RIFT else abs(x)>6.9) else 1.))
for _ in range(int(area*(6 if TALL else 4))): x=g.uniform(-half,half); z=g.uniform(z0,z1); wet(x,z,.7) or put(stones[g.integers(len(stones))],x,z,.02+.05*g.random()**3,tilt=.8)
for z in np.arange(z0,z1,.40) if not RIFT else []: # hedge and boulders where the field ends
    for sd in(-1,1):
        x=sd*(6.95+abs(g.normal())*.35)
        if wet(x,z,.95): continue
        o=(fern if g.random()<.5 else bush); put(o[g.integers(len(o))],x,z+g.uniform(-.2,.2),g.uniform(.35,.75)); g.random()<.25 and put(boul[0] if g.random()<.5 else stones[g.integers(len(stones))],sd*(6.85+abs(g.normal())*.3),z,g.uniform(.25,.6),tilt=.3)
for _ in range((230 if SNOW else 120)*(5 if RIFT else 1)): # low plants out on the grass, so that the wide field is not a lawn
    x=g.uniform(.2-HF,HF-.2); z=-g.uniform(1.5,L_-1.5); d=-z
    if one(x,z)>.02 or any(math.hypot(x-a,d-b)<c+.3 for a,b,c in BUSH) or near(x,d,SITES+GOLD+WOOD,1.6) or near(x,d,CORN,1.5) or near(x,d,KEEP,2.6) or wet(x,z,1.2): continue
    o=fern if g.random()<.7 else bush; put(o[g.integers(len(o))],x,z,g.uniform(.16,.30))
def tree(x,z,s):
    if wet(x,z,1.25) and (RIFT or abs(x)>6.9): return
    if KIND=='steppe' and (g.random()<.80 or math.sin(x*.31+z*.17)+math.sin(z*.43-x*.21)<.2): return # copses here and there, open grass between them
    T=[trees,trees2,sears][int(g.choice([0,1,2],p=[.5,.2,.3]))]; put(T[g.integers(len(T))],x,z,s,tilt=.05)
for z in np.arange(z0-2,z1+1,1.25) if not RIFT else []:
    for sd in(-1,1):
        r=7.8; k=0
        while r<half+2.5: tree(sd*(r+g.uniform(-.25,.35)),z+g.uniform(-.5,.5)+(k%2)*.7,g.uniform(1.7,2.3)*(1.12 if k else .85)); r+=1.4; k+=1
for z in np.arange(-39.5,-29.6,1.2) if not RIFT else []: # and behind the far keep
    for x in np.arange(-7.5,7.6,1.3): tree(x+g.uniform(-.3,.3),z,g.uniform(1.7,2.2))
for x in np.arange(-7.8,7.9,1.2) if not RIFT else []: tree(x,2.9+g.uniform(-.2,.6),g.uniform(1.4,1.9)) if abs(x)>1.8 else None
if RIFT: # the woods that close the field, thick outside, thinning towards it
    for z in np.arange(z0-1,z1+1,1.2):
        for x in np.arange(-half-1,half+1,1.2):
            u=x+g.uniform(-.42,.42); v=z+g.uniform(-.42,.42); e_=float(relief.border(u,-v))
            if e_>.25: tree(u,v,g.uniform(1.6,2.3)*(.85 if e_<1. else 1.08))
            if -.1<e_<1.0: o=(fern if g.random()<.5 else bush); [put(o[g.integers(len(o))],u+g.uniform(-.6,.6),v+g.uniform(-.6,.6),g.uniform(.30,.65)) for _ in range(2)]; g.random()<.3 and put(boul[0] if g.random()<.5 else stones[g.integers(len(stones))],u,v,g.uniform(.25,.6),tilt=.3)
if RIFT: # broken stone along every cliff, water in the river, reeds where it is still
    for x,z,q in zip(*(lambda X,Z:(X.tolist(),Z.tolist(),relief.rock(X,-Z).tolist()))(g.uniform(-HF,HF,150000),g.uniform(-L_,0.,150000))):
        if q>.35 and g.random()<.55: o=boul[0] if g.random()<.22 else stones[g.integers(len(stones))]; put(o,x,z,g.uniform(.16,.42) if g.random()<.5 else g.uniform(.06,.16),y=-.04,tilt=.7)
        elif q>.12 and g.random()<.05: put((fern+bush)[g.integers(len(fern+bush))],x,z,g.uniform(.16,.34))
    for x,d,q in relief.GROVES:
        for k in range(7): a_=k*2.4; r_=q*.62*math.sqrt(k/6); tree(x+math.cos(a_)*r_,-(d+math.sin(a_)*r_),g.uniform(1.25,1.75))
        for k in range(12): a_=k*math.tau/12; o=(fern if k%2 else bush); put(o[g.integers(len(o))],x+math.cos(a_)*q,-(d+math.sin(a_)*q),g.uniform(.25,.45))
    for x,d,q in relief.SPIRES:
        for a_,r_,s2 in((0,0,1.),(1.2,.7,.6),(3.3,.8,.7),(5.,.75,.55)): put(boul[0],x+math.cos(a_)*r_*q,-(d+math.sin(a_)*r_*q),s2*.95,y=-.08,tilt=.4)
    if relief.RIVER:
        wt,t_,b_=new('water'); b_.inputs['Base Color'].default_value=(.050,.080,.060,1); b_.inputs['Roughness'].default_value=.10; b_.inputs['IOR'].default_value=1.33; b_.inputs['Transmission Weight'].default_value=.72; N=t_.nodes; nz=N.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=5.; nz.inputs['Detail'].default_value=5.; bp=N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.35; bp.inputs['Distance'].default_value=.05; t_.links.new(nz.outputs[0],bp.inputs['Height']); t_.links.new(bp.outputs[0],b_.inputs['Normal'])
        xs_=np.linspace(-half,half,61).tolist(); o=mesh('water',[(x,relief.mid(x)+e,relief.LEVEL) for x in xs_ for e in(-3.2,3.2)],[(2*k,2*k+2,2*k+3,2*k+1) for k in range(60)],wt,False)
        for _ in range(int(half*2*70)): x=g.uniform(-half,half); v=g.uniform(-2.3,2.3); put(stones[g.integers(len(stones))],x,-(relief.mid(x)+v),.03+.10*g.random()**2,y=-.03,tilt=.8)
        for _ in range(int(half*2*9)): x=g.uniform(-half,half); near(x,relief.mid(x),SITES,1.8) or one(x,-relief.mid(x)-2.6)>.9 or put(grass[g.integers(len(grass))],x,-(relief.mid(x)+g.choice([-1,1])*g.uniform(1.65,2.3)),g.uniform(.22,.40))
# ---- what the peasants work at
corn=[]
for o in grass: q=o.copy(); q.data=o.data.copy(); q.data.materials.clear(); m=plain_=bpy.data.materials.get('corn')
if not m: m,t_,b_=new('corn'); b_.inputs['Base Color'].default_value=(.62,.40,.10,1); b_.inputs['Roughness'].default_value=.8; b_.inputs['Subsurface Weight'].default_value=.15
for o in grass: q=o.copy(); q.data=o.data.copy(); q.data.materials.clear(); q.data.materials.append(m); corn.append(q); col.objects.link(q)
exec(cut('# ---- masonry','K=parts(').replace("KIND=='forest'","True"))
gold_,_,b_=new('ore'); b_.inputs['Base Color'].default_value=(.90,.56,.13,1); b_.inputs['Metallic'].default_value=1.; b_.inputs['Roughness'].default_value=.34
def box(x,y,z,a,b,c,mat,rot=0.,bev=.012): # middle of the foot, half width, height, half depth; game axes
    P=[(sx*a,sz*c,h_) for h_ in(0,b) for sx,sz in((-1,-1),(1,-1),(1,1),(-1,1))]; o=mesh('b',P,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],mat,False); o.location=G(x,y,z); o.rotation_euler=(0,0,rot); q=o.modifiers.new('b','BEVEL'); q.width=bev; q.segments=2; return o
def log(a,b,r,mat): a,b=Vector(G(*a)),Vector(G(*b)); d=b-a; n=14; V=[(math.cos(i*math.tau/n)*r,math.sin(i*math.tau/n)*r,h_) for h_ in(0,d.length) for i in range(n)]; o=mesh('log',V,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n))[::-1],tuple(range(n,2*n))],mat,False); o.location=a; o.rotation_euler=d.to_track_quat('Z','Y').to_euler(); return o
bark=surface('bark','brown_leather',1.4,(.55,.45,.36),1.2); cutw=plain('cutw',(.42,.27,.14),.8)
for x,d in CORN:
    for u in np.arange(-.70,.71,.08):
        for v in np.arange(-.58,.59,.10): put(corn[g.integers(len(corn))],x+u+g.normal()*.012,-(d+v+g.normal()*.02),g.uniform(.20,.29),y=.02,tilt=.10)
    for s1 in(-1,1):
        for v in np.arange(-.72,.73,.36): log((x+s1*.90,0,-(d+v)),(x+s1*.90,.26,-(d+v)),.022,bark)
        for h_ in(.10,.20): log((x+s1*.90,h_,-(d-.74)),(x+s1*.90,h_+g.normal()*.01,-(d+.74)),.014,bark)
for x,d in WOOD:
    for a_,r_ in((.3,.18),(1.9,.34),(3.4,.30),(4.9,.33)): T=(trees,sears)[int(g.random()<.4)]; put(T[g.integers(len(T))],x+math.cos(a_)*r_,-(d+math.sin(a_)*r_),g.uniform(1.15,1.45))
    for k in range(5): a_=k*1.26+.6; log((x+math.cos(a_)*.62,0,-(d+math.sin(a_)*.62)),(x+math.cos(a_)*.62,.07,-(d+math.sin(a_)*.62)),.055,bark); log((x+math.cos(a_)*.62,.068,-(d+math.sin(a_)*.62)),(x+math.cos(a_)*.62,.074,-(d+math.sin(a_)*.62)),.050,cutw)
    sd=1 if x>0 else -1; [log((x-sd*1.05+(k%3)*.10*sd+(k//3)*.05*sd,.05+(k//3)*.085,-(d-.25)),(x-sd*1.05+(k%3)*.10*sd+(k//3)*.05*sd,.05+(k//3)*.085,-(d+.28)),.048,bark) for k in range(5)]
for x,d in GOLD:
    for a_,r_,s2 in((0,0,.95),(1.2,.36,.6),(3.3,.38,.66),(5.,.36,.5)): put(boul[0],x+math.cos(a_)*r_,-(d+math.sin(a_)*r_),s2,y=-.05,tilt=.4)
    for _ in range(46): a_=g.random()*math.tau; r_=.12+.42*g.random(); bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=.022+.030*g.random(),location=G(x+math.cos(a_)*r_,.10+.34*(1-r_/.6)+.05*g.random(),-(d+math.sin(a_)*r_)),rotation=(g.random()*6,g.random()*6,0)); o=bpy.context.object; o.scale=(1,1.3,.8); o.data.materials.append(gold_)
if FORD: # the water, the stones it has rolled, reeds along it and gravel where it can be waded
    wt,t_,b_=new('water'); b_.inputs['Base Color'].default_value=(.055,.085,.055,1); b_.inputs['Roughness'].default_value=.10; b_.inputs['IOR'].default_value=1.33; b_.inputs['Transmission Weight'].default_value=.80; N=t_.nodes; nz=N.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=5.; nz.inputs['Detail'].default_value=5.; mp=N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(.45,1.6,1.); tc=N.new('ShaderNodeTexCoord'); bp=N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.35; bp.inputs['Distance'].default_value=.05; t_.links.new(tc.outputs['Object'],mp.inputs[0]); t_.links.new(mp.outputs[0],nz.inputs[0]); t_.links.new(nz.outputs[0],bp.inputs['Height']); t_.links.new(bp.outputs[0],b_.inputs['Normal'])
    o=mesh('water',[(-half,-1.05,0),(half,-1.05,0),(half,1.05,0),(-half,1.05,0)],[(0,1,2,3)],wt,False); o.location=G(0,-.045,-MID)
    for _ in range(int(half*2*44)):
        x=g.uniform(-half,half); sd=g.choice([-1,1]); shoal=float(wade(np.array([x]))[0])>.4; v=g.uniform(-.6,.6) if shoal else sd*g.uniform(.44,.80); put(stones[g.integers(len(stones))],x,-(MID+v),(.035+.075*g.random()) if shoal else (.05+.16*g.random()**2),y=-.05 if shoal else -.09,tilt=.8)
    for _ in range(int(half*2*9)):
        x=g.uniform(-half,half); sd=g.choice([-1,1]); float(wade(np.array([x]))[0])<.25 and put(grass[g.integers(len(grass))],x,-(MID+sd*g.uniform(.62,.84)),g.uniform(.24,.42),y=-.03)
    for x in np.arange(-half,half,1.1):
        if float(wade(np.array([x]))[0])<.1 and g.random()<.55: put(boul[0],x+g.uniform(-.4,.4),-(MID+g.choice([-1,1])*g.uniform(.5,.78)),g.uniform(.22,.48),y=-.10,tilt=.4)
for x,d in SITES: # a ring of old stones round a paved floor
    for k in range(9 if FORD else 150):
        r_=.80*math.sqrt(g.random()); a_=g.random()*math.tau; box(x+math.cos(a_)*r_,-.05,-(d+math.sin(a_)*r_),.06+.05*g.random(),.065+(.0004*k if SNOW or RIFT else 0.),.05+.05*g.random(),pave,g.random()*3,.01)
    for k in range(9): a_=k*math.tau/9+.2; o=box(x+math.cos(a_)*1.02,-.05,-(d+math.sin(a_)*1.02),.075,.22+.10*g.random(),.055,stone,a_,.022); o.rotation_euler=(g.normal()*.08,g.normal()*.08,a_)
# ---- the keeps: a low square castle, open to the field; ours in blue tiles, theirs in red
def wall(x0,d0,x1,d1,h_,w=.11):
    v=Vector((x1-x0,d1-d0)); n=v.length; a_=math.atan2(v.y,v.x); box((x0+x1)/2,-.05,-(d0+d1)/2,n/2,h_+.05,w,stone,a_); k=max(2,int(n/.17))
    for q in range(k): t_=(q+.5)/k; [box(x0+v.x*t_-math.sin(a_)*s*(w-.03),h_,-(d0+v.y*t_+math.cos(a_)*s*(w-.03)),n/k*.27,.10,.03,stone,a_,.008) for s in(-1,1)]
    box((x0+x1)/2,h_*.98,-(d0+d1)/2,n/2,.02,w*.75,pave,a_)
def tower(x,d,r_,h_,mat,roof=True):
    n=20; ring=lambda R_,z: [(math.cos(i*math.tau/n)*R_,math.sin(i*math.tau/n)*R_,z) for i in range(n)]; V=ring(r_*1.08,0)+ring(r_,.15)+ring(r_*.97,h_)+ring(r_*1.16,h_+.07)+ring(r_*1.16,h_+.15); o=mesh('t',V,[(k*n+i,k*n+(i+1)%n,(k+1)*n+(i+1)%n,(k+1)*n+i) for k in range(4) for i in range(n)]+[tuple(range(4*n,5*n))],stone,False); o.location=G(x,-.05,-d)
    for i in range(0,n,2): a_=(i+.5)*math.tau/n; box(x+math.cos(a_)*r_*1.10,h_+.08,-d-math.sin(a_)*r_*1.10,.04,.09,.05,stone,a_,.006)
    if roof:
        q=8; R_=r_*1.32; o=mesh('roof',[(math.cos(i*math.tau/q)*R_,math.sin(i*math.tau/q)*R_,0) for i in range(q)]+[(0,0,r_*1.75)],[(i,(i+1)%q,q) for i in range(q)],None,False); T_=tiles(o,.55,mat); o.hide_render=True; T_.location=G(x,h_+.17,-d); u=mesh('u',[v.co[:] for v in o.data.vertices],[p.vertices[:] for p in o.data.polygons],under_,False); u.location=G(x,h_+.155,-d); [log((x+math.cos(a_)*r_*.85,h_+.1,-d-math.sin(a_)*r_*.85),(x+math.cos(a_)*r_*.85,h_+.24,-d-math.sin(a_)*r_*.85),.02,oak) for a_ in(.6,2.2,3.7,5.3)]
KX=0.
G0=G; box0,log0,wall0,tower0=box,log,wall,tower
for k,(x,d) in enumerate(KEEP):
    KX=x; G=lambda a,b,c: G0(a+KX,b,c); f=1 if k==0 else -1; mat=BLUE if k==0 else RED; w,e=1.15,.52; q=lambda v: d+f*v
    wall(-w,q(e),-.34,q(e),.55); wall(.34,q(e),w,q(e),.55); wall(-w,q(-e),w,q(-e),.62); wall(-w,q(-e),-w,q(e),.58); wall(w,q(-e),w,q(e),.58)
    for sx in(-1,1): tower(sx*w,q(e),.26,.72,mat); tower(sx*w,q(-e),.24,.80,mat); tower(sx*.36,q(e),.17,.74,mat,False)
    box(0,.44,-q(e),.22,.24,.13,stone); [box(u,.68,-q(e),.035,.09,.13,stone) for u in(-.17,-.06,.06,.17)]; box(0,-.02,-q(e+.03),.20,.47,.05,dark); [log((u,0,-q(e+.10)),(u,.44,-q(e+.10)),.011,steel) for u in np.linspace(-.17,.17,6)]
    box(0,-.05,-q(-.12),.50,1.05,.30,stone); [box(.5*sx-.0,1.0,-q(-.12+.27*s),.05,.12,.05,stone) for sx in(-1,1) for s in(-1,1)]
    o=mesh('hall',[(-.58,-.38,0),(.58,-.38,0),(.58,.38,0),(-.58,.38,0),(-.36,0,.42),(.36,0,.42)],[(0,1,5,4),(1,2,5),(2,3,4,5),(3,0,4)],None,False); T_=tiles(o,.62,mat); o.hide_render=True; T_.location=G(0,1.02,-q(-.12)); u=mesh('u',[v.co[:] for v in o.data.vertices],[p.vertices[:] for p in o.data.polygons],under_,False); u.location=G(0,1.0,-q(-.12))
    for sx in(-1,1): m=mesh('win',[(-.045,0,0),(.045,0,0),(.045,0,.16),(0,0,.21),(-.045,0,.16)],[(0,1,2,3,4)],dark,False); m.location=Vector(G(sx*.2,.60,-q(-.12+.306)))
    pole=log((0,1.38,-q(-.12)),(0,2.0,-q(-.12)),.013,oak); V=[(0,0,0),(.42,0,-.02),(.42,0,-.26),(0,0,-.24)]; fl=mesh('fl',V,[(0,1,2,3)],None,False); flagcloth_(fl,OWN_C if k==0 else FOE_C); fl.location=G(.01,1.97,-q(-.12))
G=G0
for x,d,q in BUSH: # high grass, thickest in the middle
    for _ in range(int(210*q*q)):
        a_=g.random()*math.tau; k=q*1.06*g.random()**.55; s_=(.46-.16*(k/q)**2)*g.uniform(.8,1.2); put(tall_[g.integers(len(tall_))],x+math.cos(a_)*k,-(d+math.sin(a_)*k),s_,y=0.,tilt=.10)
if KIND=='steppe': # dry grass in long drifts that lie the way the wind blows; the ground is asked about all at once, or it takes a quarter of an hour
    px=g.uniform(-half,half,120000); pd=g.uniform(-z1,-z0,120000); w_=np.sin(px*.55+pd*1.25)+.7*np.sin(px*1.3-pd*2.1+1.)+.4*np.sin(px*3.1+pd*2.7); ok_=w_>.05
    for l,q in((SITES,1.6),(KEEP,2.4)):
        for a,b in l: ok_&=np.hypot(px-a,pd-b)>q
    px,pd=px[ok_],pd[ok_]; ok_=(bare(px,-pd)<.12)&(relief.rock(px,pd)<.1); px,pd=px[ok_],pd[ok_]; big=relief.border(px,pd)>0
    for x,d,e_ in zip(px.tolist(),pd.tolist(),big.tolist()): put(tall_[g.integers(len(tall_))] if g.random()<.6 else grass[g.integers(len(grass))],x,-d,g.uniform(.10,.24)*(1.35 if e_ else 1.),y=0.,tilt=.16)
if KIND=='marsh': # reeds along both banks, in beds with gaps between them where one can go down to the water
    for _ in range(38000):
        x=g.uniform(-half,half); v=g.uniform(1.40,3.1); up_=g.choice([-1,1]); d=relief.mid(x)+up_*v; bed=math.sin(x*1.15+up_*1.7)+.7*math.sin(x*2.9+up_*.6)+.35*math.sin(x*6.1)
        if bed<-.45+(v-1.4)*.45 or one(x,-d)>.25 or near(x,d,SITES,1.7): continue
        put(tall_[g.integers(len(tall_))] if g.random()<.75 else grass[g.integers(len(grass))],x,-d,g.uniform(.24,.42),y=0.,tilt=.10)
    for x,d,q in BUSH: # and thinner, lower stalks round every patch, so that they run into one another
        for _ in range(520):
            a_=g.random()*math.tau; k=q+(g.random()**1.6)*1.7; X_=x+math.cos(a_)*k; D__=d+math.sin(a_)*k
            if math.sin(X_*2.1+D__*1.3)+math.sin(D__*2.6-X_*1.1)<-.35 or one(X_,-D__)>.25 or near(X_,D__,SITES,1.5) or float(relief.stream(X_,D__))<1.5: continue
            put(tall_[g.integers(len(tall_))],X_,-D__,g.uniform(.13,.24),y=0.,tilt=.12)
if RIFT: # outlaw camps: hide tents round a fire, stakes towards the road
    hide_=plain('hide',(.23,.155,.085),.9); ash_=plain('ash',(.03,.028,.026),.95)
    for x,d in relief.CAMPS:
        for a_,s2 in((.6,1.),(2.3,.86),(4.0,.94)):
            u,v=x+math.cos(a_)*1.25,d+math.sin(a_)*1.1; c_,n_s=math.cos(a_+1.4),math.sin(a_+1.4); V=[]
            for e_ in(-1,1):
                for k,h_ in((-.36,0),(-.17,.36),(0,.62),(.17,.36),(.36,0)): V.append(G(u+(c_*e_*.42-n_s*k)*s2,h_*s2-.02,-(v+(n_s*e_*.42+c_*k)*s2)))
            mesh('tent',V,[(k,k+1,k+6,k+5) for k in range(4)]+[(5,6,7,8,9)],hide_,False); log((u-c_*.5*s2,.60*s2,-(v-n_s*.5*s2)),(u+c_*.5*s2,.60*s2,-(v+n_s*.5*s2)),.016,bark); log((u-c_*.46*s2,0,-(v-n_s*.46*s2)),(u-c_*.46*s2,.66*s2,-(v-n_s*.46*s2)),.016,bark)
        for k in range(9): a_=k*math.tau/9; put(stones[g.integers(len(stones))],x+math.cos(a_)*.24,-(d+math.sin(a_)*.24),.10,tilt=.4)
        for k in range(5): a_=k*1.3; log((x+math.cos(a_)*.17,.02,-(d+math.sin(a_)*.17)),(x-math.cos(a_)*.05,.16,-(d-math.sin(a_)*.05)),.022,ash_)
        for k in range(8): a_=4.6+k*.17; u,v=x+math.cos(a_)*1.75,d+math.sin(a_)*1.6; log((u,-.05,-v),(u+math.cos(a_)*.16,.42,-(v+math.sin(a_)*.16)),.026,bark)
# ---- what people leave about: flowers, straw, stumps, a camp before each gate
CL_,t_,b_=new('petal'); n_=t_.nodes.new('ShaderNodeVertexColor'); n_.layer_name='t'; t_.links.new(n_.outputs[0],b_.inputs['Base Color']); b_.inputs['Roughness'].default_value=.8
def tinted(name,V,F,C): o=mesh(name,V,F,CL_,False); at=o.data.color_attributes.new('t','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.array(C,'f4').ravel())
far=lambda x,d,e=0.: not(near(x,d,SITES+GOLD+WOOD,1.35+e) or near(x,d,CORN,1.3+e) or any(math.hypot(x-a,d-b)<c+.2+e for a,b,c in BUSH) or near(x,d,KEEP,2.3+e) or wet(x,-d,1.1) or RIFT and (relief.rock(np.array([x]),np.array([d]))[0]>.05 or relief.water(np.array([x]),np.array([d]))[0]>.05))
if not SNOW:
    V=[];F=[];C=[]
    for _ in range(900 if RIFT else 160):
        cx=g.uniform(-HF,HF); cz=-g.uniform(1.2,L_-1.2)
        if one(cx,cz)>.03 or not far(cx,-cz): continue
        c=[(.66,.63,.52),(.62,.44,.06),(.30,.20,.46),(.66,.63,.52),(.50,.10,.07)][int(g.integers(5))]
        for _ in range(int(g.integers(10,26))):
            x=cx+g.normal()*.26; z=cz+g.normal()*.24; y=H_(x,z)+g.uniform(.05,.13); rr=g.uniform(.018,.031); n=len(V); V.append(G(x,y+.006,z)); C.append((.5,.32,.04,1))
            for k in range(8): a_=k*math.tau/8; q=rr if k%2 else rr*.6; V.append(G(x+math.cos(a_)*q,y,z+math.sin(a_)*q)); C.append((*c,1))
            F+=[(n,n+1+k,n+1+(k+1)%8) for k in range(8)]
    tinted('flowers',V,F,C)
    for x,d in CORN: # the cut half: sheaves stood together
        s_=1 if x>0 else -1; f_=1 if d<MID else -1
        for u,v in((-.35,-1.15),(.15,-1.25),(.62,-1.10)):
            for k in range(26): a_=g.random()*math.tau; q=.10*math.sqrt(g.random()); put(corn[g.integers(len(corn))],x+u+math.cos(a_)*q,-(d+f_*v+math.sin(a_)*q),g.uniform(.24,.34),y=.0,tilt=.22)
for k_ in range(150 if RIFT else 34): # rocks that no plough has moved, a big one with its children
    x=g.choice([-1,1])*g.uniform(1.2,HF-.1); d=g.uniform(1.5,L_-1.5)
    if one(x,-d)>.05 or not far(x,d,.2): continue
    for q in range(int(g.integers(3,7))): put(stones[g.integers(len(stones))],x+g.normal()*.17*(q>0),-(d+g.normal()*.15*(q>0)),(.24+.14*g.random()) if q==0 else .06+.09*g.random(),y=-.02,tilt=.4)
    if not SNOW: [put(grass[g.integers(len(grass))],x+g.normal()*.22,-(d+g.normal()*.2),g.uniform(.12,.22)) for _ in range(7)]
for x,d in WOOD: # stumps where the wood has been taken
    for a_,q in((.4,1.25),(2.4,1.15),(4.1,1.30),(5.3,1.1)): u,v=x+math.cos(a_)*q,d+math.sin(a_)*q; rr=g.uniform(.05,.08); log((u,-.02,-v),(u+g.normal()*.01,.075,-v),rr,bark); log((u,.074,-v),(u,.080,-v),rr*.92,cutw)
exec(cut('def whiten(m','# ---- light\nif SNOW'))
if SNOW: winter()
exec(cut('def exr(tag,sun)','json.dump(dict(')); 
json.dump(dict(pos=pos.tolist(),fov=math.degrees(vf),asp=Wd/H,turn=False,pitch=52,**(dict(far=130.) if RIFT else {})),open(f'{OUT}/{KIND}_{SIDE}_{VIEW}.json','w'))
sc.cycles.transparent_max_bounces=24; e=sl.energy
if len(A)>7: sc.render.image_settings.file_format='PNG'; shoot(f'{OUT}/look_{KIND}_{SIDE}_{VIEW}.png',Wd,H,PCT,SPP)
else: exr('sun',e); exr('sky',0.)
