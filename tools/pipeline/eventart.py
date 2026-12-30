"""What is met on the road: twelve night scenes. blender -b --factory-startup --python eventart.py -- <units dir> <out dir> [scale%] [samples] [name]"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import rt
from rt import *
rt.AIR[0]=False; g=np.random.default_rng(21); only=A[4] if len(A)>4 else ''
def wipe():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
def lamp(at,e,c=(1,.46,.16),r=.10): l=bpy.data.objects.new('l',bpy.data.lights.new('l','POINT')); l.data.energy=e; l.data.color=c; l.data.shadow_soft_size=r; l.location=at; col.objects.link(l)
def area(at,to,size,e,c): l=bpy.data.objects.new('a',bpy.data.lights.new('a','AREA')); l.data.size=size; l.data.energy=e; l.data.color=c; l.location=at; l.rotation_euler=(Vector(at)-Vector(to)).to_track_quat('Z','Y').to_euler(); col.objects.link(l)
def glow(name,c,k): m,t,b=new(name); b.inputs['Emission Color'].default_value=(*c,1); b.inputs['Emission Strength'].default_value=k; b.inputs['Base Color'].default_value=(*c,1); return m
def land(x,y): return .05*np.sin(x*1.3+y*.7)+fbm(x+40,y+40,6,5,.35)*.16*np.clip((np.hypot(x,y-.4)-1.2)/2,0,1)
def z(x,y): return float(land(np.array([x*1.]),np.array([y*1.]))[0])
def lathe(P,mat,at=(0,0,0),n=64,rot=(0,0,0)): V=[(q*math.cos(i*math.tau/n),q*math.sin(i*math.tau/n),h) for q,h in P for i in range(n)]; o=mesh('l',V,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(P)-1) for i in range(n)],mat); o.location=at; o.rotation_euler=rot; return o
def man(name,clip,fr,at,turn,blue=True,k=1.): o=soldier(name,0,clip,fr,blue); o.location=(at[0],at[1],z(*at)); o.rotation_euler=(0,0,turn); o.scale=(k,)*3; return o
def clear(seed,gap=2.6): # a clearing: leaves underfoot, scanned trees, ferns and stones round it
    global g; g=np.random.default_rng(seed); wipe(); n=220; X=np.linspace(-9,9,n); Y=np.linspace(-4,14,n); gx,gy=np.meshgrid(X,Y); ii=np.arange(n*n).reshape(n,n)
    M={k:surface(*v) for k,v in dict(soil=('soil','forest_leaves_03',.42,(.95,.88,.80),1.),stone=('stone','rock_wall_08',.8,(1.0,.97,.92),1.6),wood=('wood','brown_leather',1.4,(.72,.74,.66),.9),iron=('iron','rusty_metal_02',1.,(.5,.5,.55),.5),jute=('jute','poly_wool_herringbone',1.6,(1.5,1.2,.85),1.),blue=('blue','poly_wool_herringbone',1.2,(.30,.46,.95),1.),gold=('gold','metal_plate',1.6,(1.6,1.05,.35),.4)).items()}
    mesh('soil',np.c_[gx.ravel(),gy.ravel(),land(gx,gy).ravel()],np.c_[ii[:-1,:-1].ravel(),ii[:-1,1:].ravel(),ii[1:,1:].ravel(),ii[1:,:-1].ravel()],M['soil'])
    def kit(d): ms=load(f'{S}/environments/{d}/{d}_1k.gltf'); [setattr(o,'location',(0,-90,0)) for o in ms]; return ms
    tree=kit('tree_small_02')+kit('island_tree_02'); low=kit('fern_02')+kit('shrub_02')+kit('grass_medium_01'); rock=kit('rock_moss_set_01')
    for i in range(70): x=g.uniform(-8,8); y=g.uniform(4.4,11); inst(tree[g.integers(len(tree))],(x,y,z(x,y)-.05),g.random()*6.3,g.uniform(.9,1.5))
    for i in range(170):
        x=g.uniform(-6,6); y=g.uniform(-1.2,8)
        if math.hypot(x,y-.3)<gap: continue
        s=(low if g.random()<.86 else rock); inst(s[g.integers(len(s))],(x,y,z(x,y)-.02),g.random()*6.3,g.uniform(.7,1.3))
    w=bpy.data.worlds.get('w') or bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; b=w.node_tree.nodes['Background']; b.inputs[0].default_value=(.045,.085,.19,1); b.inputs[1].default_value=.55
    area((-5,7,8),(0,1,0),2.5,1500,(.42,.58,1)); return M
def fire(at,M,k=1.):
    for i in range(7): a=i*math.tau/7; o=cyl(0,0,0,.045*k,.62*k,M['wood'],.035*k,10); o.rotation_euler=(1.15,0,a); o.location=(at[0]+math.sin(a)*.20*k,at[1]-math.cos(a)*.20*k,at[2]+.12*k)
    for i in range(12): a=i*math.tau/12; bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=.085*k,location=(at[0]+math.cos(a)*.45*k,at[1]+math.sin(a)*.45*k,at[2]+.02)); bpy.context.object.data.materials.append(M['stone'])
    for i in range(22): # tongues of flame: thin shells, hottest at the root
        a=g.random()*6.3; r=.17*k*g.random(); h=(.24+.52*g.random()*(1-r*3/k))*k; P=[(.001,0)]+[((1-u)**.8*min(1,u*6+.2)*(.06+.03*g.random())*k,u*h) for u in np.linspace(.03,1,9)]
        m,t,b=new('fl'); L=t.links.new; e=t.nodes.new('ShaderNodeEmission'); q=t.nodes.new('ShaderNodeValToRGB'); gx=t.nodes.new('ShaderNodeTexCoord'); s=t.nodes.new('ShaderNodeSeparateXYZ'); L(gx.outputs['Generated'],s.inputs[0]); L(s.outputs[2],q.inputs[0]); q.color_ramp.elements[0].color=(1,.50,.12,1); q.color_ramp.elements[1].color=(.7,.03,.0,1); L(q.outputs[0],e.inputs[0]); e.inputs[1].default_value=1.7; tr=t.nodes.new('ShaderNodeBsdfTransparent'); mx=t.nodes.new('ShaderNodeMixShader'); lw=t.nodes.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value=.55; L(lw.outputs['Facing'],mx.inputs[0]); L(e.outputs[0],mx.inputs[1]); L(tr.outputs[0],mx.inputs[2]); L(mx.outputs[0],next(n for n in t.nodes if n.type=='OUTPUT_MATERIAL').inputs[0])
        o=lathe(P,m,(at[0]+math.cos(a)*r,at[1]+math.sin(a)*r,at[2]+.08*k),14); o.visible_shadow=False
        for v in o.data.vertices: v.co.x+=.07*k*math.sin(v.co.z/k*9+i); v.co.y+=.05*k*math.cos(v.co.z/k*8+i*2)
    lamp((at[0],at[1]-.05,at[2]+.55*k),110*k*k)
def lantern(at,M,e=40): cube(*at,.16,.16,.02,M['iron']); cube(at[0],at[1],at[2]+.24,.18,.18,.03,M['iron']); [cube(at[0]+a*.07,at[1]+b*.07,at[2],.012,.012,.25,M['iron']) for a in(-1,1) for b in(-1,1)]; o=lathe([(.001,0),(.014,.012),(.018,.04),(.009,.08),(.001,.115)],glow('wick',(1,.5,.15),5),(at[0],at[1],at[2]+.04),16); o.visible_shadow=False; lamp((at[0],at[1],at[2]+.13),e,r=.04)
def view(eye,to,fov,out,ex=.4):
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); col.objects.link(c); sc.camera=c; c.location=eye; c.rotation_euler=(Vector(eye)-Vector(to)).to_track_quat('Z','Y').to_euler(); c.data.angle=math.radians(fov); c.data.dof.use_dof=True; c.data.dof.focus_distance=(Vector(eye)-Vector(to)).length; c.data.dof.aperture_fstop=2.2; sc.render.image_settings.file_format='PNG'; shoot(f'{OUT}/ev_{out}.png',1080,620,PCT,SPP,ex+.45)
want=lambda n: only in('',n)
if want('camp'):
    M=clear(3,2.9)
    for x,y,a in((-1.75,2.5,.35),(1.6,2.9,-.3)): # ridge tents of our own cloth
        V=[];F=[]; k=13
        for j,yy in enumerate(np.linspace(-1.0,1.0,k)):
            sag=.07*math.sin((j/(k-1))*math.pi); prof=[(-.95,0),(-.62,.52-sag),(-.30,1.02-sag),(0,1.45-sag),(.30,1.02-sag),(.62,.52-sag),(.95,0)]; V+=[(p+.02*math.sin(yy*9+q*2),yy,h) for q,(p,h) in enumerate(prof)]
        F=[(j*7+i,j*7+i+1,j*7+i+8,j*7+i+7) for j in range(k-1) for i in range(6)]; o=mesh('tent',V,F,M['blue']); q=o.modifiers.new('s','SUBSURF'); q.levels=q.render_levels=2; o.location=(x,y,z(x,y)); o.rotation_euler=(0,0,a)
        for yy in(-1.02,1.02): p=cyl(0,0,0,.03,1.6,M['wood']); p.location=(x-math.sin(a)*yy,y+math.cos(a)*yy,z(x,y)+.8)
    fire((0,.7,z(0,.7)),M,1.); man('guard','idle',4,(-1.15,1.0),1.9); man('archer','idle',9,(1.1,1.15),-1.9); man('light','idle',2,(.55,1.9),-.5)
    view((.15,-4.0,1.45),(0,1.1,.82),35,'camp',.7)
if want('altar'):
    M=clear(8,2.4); w=1.0
    for i,(sx,sy,h) in enumerate(((3.0,2.0,.16),(2.4,1.5,.16),(1.9,1.0,.16))): cube(0,1.1+i*.12,-.02+i*.16,sx,sy,h,M['stone'],.0,.03)
    cube(0,1.35,.46,1.25,.55,.50,M['stone'],0,.04); cube(0,1.35,.96,1.7,.75,.13,M['stone'],0,.03)
    for i in range(5): a=(i-2)*.52; x=math.sin(a)*2.5; y=1.0+math.cos(a)*1.9; o=cube(x,y,z(x,y)-.1,.42,.30,1.5+.5*g.random(),M['stone'],-a,.06); o.rotation_euler.x=.05*g.normal(); o.rotation_euler.y=.06*g.normal()
    t=1.09; lathe([(.001,0),(.07,.0),(.045,.03),(.035,.08),(.09,.14),(.115,.22),(.105,.22),(.08,.15),(.001,.11)],M['gold'],(-.52,1.3,t)); lathe([(.001,0),(.10,.01),(.15,.10),(.14,.20),(.07,.27),(.06,.31),(.085,.34),(.001,.33)],M['iron'],(.52,1.35,t))
    b=cube(0,1.30,t,.36,.22,.16,M['wood'],.15,.015); lathe([(.001,0),(.055,.03),(.075,.075),(.055,.12),(.001,.15)],glow('gem',(.06,.25,1),.9),(0,1.3,t+.16),6); lamp((0,1.0,t+.35),14,(.35,.6,1),.05)
    cd=glow('candle',(1,.55,.2),7); wax,_,q=new('wax'); q.inputs['Base Color'].default_value=(.8,.72,.55,1); q.inputs['Subsurface Weight'].default_value=.3
    for x,y,b_ in((-.76,1.12,t),(.77,1.15,t),(-.95,.62,.30),(.98,.60,.30),(-1.2,.4,.14),(1.22,.42,.14)): h=.09+.09*g.random(); cyl(x,y,b_,.032,h,wax,.03,16); o=lathe([(.001,0),(.011,.012),(.008,.03),(.001,.055)],cd,(x,y,b_+h),10); o.visible_shadow=False; lamp((x,y-.02,b_+h+.05),7,r=.02)
    view((.0,-3.7,1.75),(0,1.3,.85),33,'altar',.9)
if want('deserter'):
    M=clear(14,2.7)
    for f,x,y,a in((5,-.62,1.5,.15),(12,.05,1.75,-.05),(20,.70,1.45,-.2)): man('light','idle',f,(x,y),a,False)
    man('guard','idle',3,(-1.45,.55),1.5); man('guard','idle',8,(1.50,.60),-1.5)
    for x,y in((-1.22,1.9),(1.30,1.85)): cyl(x,y,z(x,y),.03,1.9,M['wood'],.035,10); fire((x,y,z(x,y)+1.75),dict(M),.34); lamp((x*.8,y-.5,2.3),45)
    lamp((.2,-1.6,1.5),75,r=.25); view((-.1,-3.7,1.45),(.05,1.4,.98),33,'deserter',.6)
if want('gambler'):
    M=clear(19,2.3); st=[(.30,0),(.345,.12),(.375,.30),(.385,.44),(.375,.58),(.345,.76),(.30,.88),(.27,.88),(.27,.85),(.001,.85)]; lathe(st,M['wood'],(0,.5,0),96)
    for h,q in((.10,.350),(.30,.385),(.60,.383),(.78,.350)): lathe([(q-.01,h-.03),(q+.012,h-.03),(q+.012,h+.03),(q-.01,h+.03)],M['iron'],(0,.5,0),96)
    cyl(0,.5,.87,.50,.045,M['wood'],None,64); T=.915; lathe([(.085,0),(.080,.0),(.066,.17),(.001,.175),(.001,.185),(.074,.185),(.082,.10)],M['wood'],(.10,.42,T))
    bone,_,q=new('bone'); q.inputs['Base Color'].default_value=(.82,.74,.58,1); q.inputs['Roughness'].default_value=.35; dot,_,q=new('dot'); q.inputs['Base Color'].default_value=(.05,.01,.01,1)
    for x,y,a in((-.10,.27,.4),(-.20,.36,1.1),(-.02,.22,.9)):
        cube(x,y,T,.052,.052,.052,bone,a,.008)
        for dx,dy in((-.013,-.013),(.013,.013),(0,0)): c_,s_=math.cos(a),math.sin(a); cyl(x+dx*c_-dy*s_,y+dx*s_+dy*c_,T+.0515,.0055,.001,dot,None,12); cyl(x+dx*c_+.0262*s_,y+dx*s_-.0262*c_,T+.026+dy,.005,.001,dot,None,12).rotation_euler=(math.pi/2,0,a)
    for i in range(16): cyl(-.30+.05*g.normal()*.6,.52+.05*g.normal(),T+.006*(i//4),.026,.006,M['gold'],None,24)
    lantern((.37,.30,T),M,24); man('axe','idle',6,(-.12,1.12),.1,False); lamp((.75,-.5,1.9),16,r=.2)
    for x,y,s in((-1.05,.75,1.),(1.15,1.0,1.1)): lathe([(.001,0),(.24,.0),(.34,.05),(.40,.17),(.42,.32),(.39,.47),(.30,.60),(.19,.68),(.10,.74),(.085,.765),(.12,.83),(.19,.90),(.001,.82)],M['jute'],(x,y,z(x,y)),96).scale=(s,)*3
    view((-.2,-2.3,1.62),(0,.8,1.13),35,'gambler',.6)
if want('well'):
    M=clear(27,2.3)
    for j in range(5):
        for i in range(14): a=(i+(j%2)*.5)*math.tau/14; o=cube(math.cos(a)*.78,1.2+math.sin(a)*.78,j*.155,.24,.335,.148,M['stone'],a,.025); o.location.x+=g.normal()*.008
    for i in range(14): a=i*math.tau/14; cube(math.cos(a)*.80,1.2+math.sin(a)*.80,.775,.34,.352,.075,M['stone'],a,.02)
    wt,_,q=new('water'); q.inputs['Base Color'].default_value=(.01,.05,.08,1); q.inputs['Roughness'].default_value=.03; cyl(0,1.2,.55,.68,.01,wt,None,48)
    for x in(-.92,.92): cube(x,1.2,0,.12,.12,2.0,M['wood'],0,.012)
    o=cyl(0,0,0,.055,2.05,M['wood'],None,20); o.rotation_euler=(0,math.pi/2,0); o.location=(0,1.2,1.55)
    for i in range(9): lathe([(.058,-.012),(.074,0),(.058,.012)],M['jute'],(-.12+i*.026,1.2,1.55),20,(0,math.pi/2,0))
    cyl(.0,1.13,1.12,.011,.43,M['jute'],None,8); lathe([(.001,.0),(.105,.0),(.135,.24),(.125,.24),(.098,.02),(.001,.02)],M['wood'],(0,1.13,.84),40); [lathe([(q,h-.012),(q+.008,h-.012),(q+.008,h+.012),(q,h+.012)],M['iron'],(0,1.13,.84),40) for h,q in((.05,.112),(.19,.13))]
    for s in(-1,1):
        for i in range(11): o=cube(0,0,0,.205,.92,.035,M['wood'],0,.006); o.rotation_euler=(s*.62,0,0); o.location=(-1.08+i*.216,1.2-s*.40*1.0,2.18+g.normal()*.008)
    lantern((1.0,.35,z(1.0,.35)),M,60); lantern((-.55,.42+.02,.86),M,40); man('archer','idle',7,(-1.45,1.0),1.0)
    view((.45,-3.9,1.85),(0,1.2,1.12),37,'well',.9)
def torch(x,y,M,h=2.15): cyl(x,y,z(x,y),.028,h-.15,M['wood'],.034,10); fire((x,y,z(x,y)+h-.2),dict(M),.30); lamp((x,y-.35,z(x,y)+h+.15),55)
if want('fight'): # a column comes down the forest road
    M=clear(33,2.7)
    for r_ in range(5):
        for c in range(4): man('light','walk',int(g.integers(30)),((c-1.5)*.85+g.normal()*.05,.7+r_*1.15+g.normal()*.08),g.normal()*.06,False)
    torch(-2.05,1.5,M); torch(2.1,2.1,M); lamp((.3,-1.8,1.9),70,r=.3); view((-.5,-3.5,1.35),(0,1.4,1.0),38,'fight',.85)
if want('elite'): # heavy men, shields up, and a giant among them
    M=clear(41,2.7)
    for i,x in enumerate((-1.75,-.95,.95,1.75)): man('guard','idle',i*7,(x,1.0+.18*abs(x)),-.12*x,False)
    man('giant','idle',5,(0,1.55),0,False); [man('axe','idle',i*9,(x,2.6),0,False) for i,x in enumerate((-1.5,1.5))]
    torch(-2.35,2.2,M,2.4); torch(2.35,2.2,M,2.4); lamp((-.6,-1.7,1.7),85,r=.3); view((.35,-3.9,1.1),(0,1.4,1.12),36,'elite',.8)
if want('boss'): # the warlord before his own fires
    M=clear(52,2.8); man('general','idle',6,(0,.55),.12,False)
    for i,x in enumerate((-2.0,-1.25,1.25,2.0)): man('guard','idle',i*9,(x,2.3),0,False)
    for x in(-1.35,1.35): fire((x,1.25,z(x,1.25)),M,.75)
    lamp((-.9,-1.6,2.0),75,r=.25); area((1.6,2.6,3.0),(0,.55,1.3),.6,260,(1,.50,.22)); view((.25,-2.7,1.0),(0,.7,1.27),45,'boss',.85)
if want('smith'): # an anvil by the road, and iron in the coals
    M=clear(61,2.6); fire((-.95,1.0,z(-.95,1.0)),M,.85)
    for i in range(9): a=i*math.tau/9; cube(-.95+math.cos(a)*.62,1.0+math.sin(a)*.62,0,.30,.40,.34+.05*g.random(),M['stone'],a,.04)
    lathe([(.001,0),(.27,.0),(.25,.25),(.26,.52),(.001,.52)],M['wood'],(.25,.55,0),40); cube(.25,.55,.52,.34,.22,.07,M['iron'],0,.015); cube(.25,.55,.59,.20,.14,.13,M['iron'],0,.02); cube(.25,.55,.72,.56,.19,.12,M['iron'],0,.02)
    o=lathe([(.085,0),(.075,.10),(.045,.22),(.001,.33)],M['iron'],(.52,.55,.785),24,(0,math.pi/2,0)); hot=glow('hot',(1,.24,.04),4); o=cube(.12,.52,.842,.62,.045,.018,hot,.35,.004); lamp((.15,.42,1.0),16,(1,.4,.12),.05)
    h=cyl(0,0,0,.018,.42,M['wood'],None,12); h.rotation_euler=(1.45,0,.7); h.location=(.40,.40,.87); cube(.26,.60,.845,.09,.15,.08,M['iron'],.7,.01)
    for i in range(4): x=1.05+i*.17; o=cyl(x,1.25,0,.017,1.75,M['wood'],None,10); o.rotation_euler=(-.10,.03*(i-1),0); q=lathe([(.001,0),(.030,.03),(.022,.12),(.001,.26)],M['iron'],(x+.05*(i-1)*.5,1.42,1.60),10)
    man('giant','idle',12,(.15,1.45),.05,True,.92); lamp((.7,-1.5,1.8),45,r=.3); view((.35,-4.1,1.6),(-.02,.9,.98),37,'smith',.85)
if want('ambush'): # bows behind the trees, before anybody has cried out
    M=clear(73,2.2); g=np.random.default_rng(74)
    for x,y,a,k,f in((-1.75,1.6,.5,'archer',4),(-1.05,2.7,.3,'archer',15),(1.55,1.5,-.5,'axe',6),(.95,2.8,-.25,'light',11),(2.1,2.5,-.5,'archer',21),(-2.3,2.7,.45,'light',3)): man(k,'idle',f,(x,y),a,False)
    leaf=load(f'{S}/environments/shrub_02/shrub_02_1k.gltf')+load(f'{S}/environments/fern_02/fern_02_1k.gltf'); near=load(f'{S}/environments/rock_moss_set_01/rock_moss_set_01_1k.gltf'); [setattr(o,'location',(0,-90,0)) for o in leaf+near]
    for i in range(6): x=(i-2.5)*.95+g.normal()*.1; inst(near[i%len(near)],(x,1.0+.05*abs(x),z(x,1.)-.08),g.random()*6.3,.42)
    for i in range(60): x=g.uniform(-3,3); y=.55+.7*g.random(); inst(leaf[g.integers(len(leaf))],(x,y,z(x,y)-.03),g.random()*6.3,g.uniform(.65,1.05))
    area((2.5,-2.2,3.6),(0,1.8,.9),1.2,170,(.50,.66,1)); lamp((-.1,3.9,1.2),60,(1,.42,.14),.2); view((0,-3.4,1.35),(0,1.7,1.02),38,'ambush',1.0)
if want('convoy'): # a cart that will go no further, and those who walked beside it
    M=clear(88,2.6); cx,cy=.15,1.75
    for i in range(7): cube(cx-.78+i*.26,cy,.62,.25,.95,.05,M['wood'],0,.006)
    for s_ in(-1,1):
        for h_ in(.72,.92): cube(cx,cy+s_*.48,h_,1.85,.04,.13,M['wood'],0,.008)
        for q in(-.8,0,.8): cube(cx+q,cy+s_*.50,.60,.06,.05,.50,M['wood'],0,.006)
        o=lathe([(.40,-.035),(.47,-.035),(.47,.035),(.40,.035),(.40,-.035)],M['wood'],(cx+.05,cy+s_*.60,.45),40,(math.pi/2,0,0))
        for q in range(8): a=q*math.tau/8; c_=cyl(0,0,0,.020,.42,M['wood'],None,8); c_.rotation_euler=(0,a,0); c_.location=(cx+.05+math.sin(a)*.21,cy+s_*.60,.45+math.cos(a)*.21)
    sack=[(.001,0),(.24,.0),(.34,.05),(.40,.17),(.42,.32),(.39,.47),(.30,.60),(.19,.68),(.10,.74),(.085,.765),(.12,.83),(.19,.90),(.001,.82)]
    for x,y,h_,s_ in((cx-.5,cy,.66,.75),(cx+.05,cy+.1,.66,.85),(cx+.55,cy-.05,.66,.7),(-1.35,.85,0,.8),(-1.05,.45,0,.55)): lathe(sack,M['jute'],(x,y,h_+(z(x,y) if h_==0 else 0)),64).scale=(s_,)*3
    man('light','idle',9,(-.55,.75),.35); man('archer','idle',17,(1.35,.95),-.45); man('light','idle',25,(-1.55,1.7),.6); lantern((.55,.62,z(.55,.62)),M,75); lantern((cx+.80,cy-.42,1.02),M,35)
    lamp((-.6,-1.5,1.7),30,r=.3); view((-.25,-4.3,1.6),(0,1.3,.95),38,'convoy',.85)
if want('beacon'): # an old fire tower on its hill, and nobody there to light it
    M=clear(97,2.5)
    for j in range(11):
        r_=1.02-.028*j
        for i in range(12): a=(i+(j%2)*.5)*math.tau/12; o=cube(math.cos(a)*r_,1.9+math.sin(a)*r_,j*.185-.05,.30,.53*r_,.178,M['stone'],a,.022); o.location.x+=g.normal()*.01
    lathe([(.001,1.98),(.86,1.98),(.92,2.02),(.92,2.09),(.001,2.09)],M['stone'],(0,1.9,0),48); lathe([(.10,2.09),(.08,2.25),(.34,2.42),(.40,2.56),(.37,2.56),(.30,2.44),(.001,2.38)],M['iron'],(0,1.9,0),40)
    for i in range(10): a=i*math.tau/10; o=cyl(0,0,0,.035,.62,M['wood'],.028,8); o.rotation_euler=(1.0,0,a); o.location=(math.sin(a)*.13,1.9-math.cos(a)*.13,2.62)
    for s_ in(-.17,.17): o=cube(0,0,0,.05,.05,2.3,M['wood'],0,.006); o.rotation_euler=(-.20,0,0); o.location=(.25+s_,.62,z(0,.4)+1.0)
    for i in range(8): o=cube(.25,.42+.0527*i,.20+.26*i,.36,.035,.04,M['wood'],0,.005)
    man('archer','idle',13,(-.95,.55),-.9); torch(-1.45,.45,M,1.75); lantern((.95,.62,z(.95,.62)),M,45); area((3.5,-1.5,4.),(0,1.9,1.8),1.5,240,(.5,.66,1)); view((-.25,-4.7,1.5),(-.1,1.4,1.42),44,'beacon',.95)
