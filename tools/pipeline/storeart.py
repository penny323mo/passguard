"""Picture of the army stores: grain sacks and a barrel. blender -b --factory-startup --python storeart.py -- <units dir> <out dir>"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import rt
from rt import *
rt.AIR[0]=False; g=np.random.default_rng(8)
def stage(eye,tg,fov,k=1.,warm=1.):
    def area(at,size,e,c): l=bpy.data.objects.new('a',bpy.data.lights.new('a','AREA')); l.data.size=size*k; l.data.energy=e*k*k; l.data.color=c; l.location=[q*k for q in at]; l.rotation_euler=(Vector(l.location)-Vector(tg)).to_track_quat('Z','Y').to_euler(); col.objects.link(l)
    area((-1.9,-2.3,2.5),.8,150,(1,.88,.72)); area((1.7,1.9,1.9),.6,190*warm,(1,.62,.34)); area((-1.9,1.8,1.5),.8,120,(.42,.62,1)); area((2.6,-2.4,.8),2.5,30,(.55,.68,1))
    w=bpy.data.worlds.get('w') or bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; b=w.node_tree.nodes['Background']; b.inputs[0].default_value=(.5,.6,.8,1); b.inputs[1].default_value=.35
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); col.objects.link(c); sc.camera=c; c.location=eye; c.rotation_euler=(Vector(eye)-Vector(tg)).to_track_quat('Z','Y').to_euler(); c.data.angle=math.radians(fov)
def wipe():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
wipe(); jute=surface('jute','poly_wool_herringbone',2.6,(1.55,1.18,.74),1.); oak=surface('oak','brown_leather',1.3,(1.0,.80,.60),.8); iron=surface('iron','rusty_metal_02',1.,(.24,.24,.26),.5); cord=surface('cord','brown_leather',3.,(1.5,1.1,.7),1.)
corn,t,b=new('corn'); b.inputs['Base Color'].default_value=(.72,.42,.12,1); b.inputs['Roughness'].default_value=.5; b.inputs['Subsurface Weight'].default_value=.15
def lathe(P,mat,n=96,fold=0.,seed=0):
    h=np.random.default_rng(seed); ph=h.random(5)*6.28; V=[]
    for j,(q,z) in enumerate(P):
        for i in range(n):
            a=i*math.tau/n; f=1+fold*(.035*math.sin(3*a+ph[0]+z*3)+.03*math.sin(5*a+ph[1]-z*4)+(.10 if len(P[j])and q<.17 else .012)*math.sin(13*a+ph[2])+.015*math.sin(8*a+ph[3]+z*9)); V.append((q*f*math.cos(a),q*f*math.sin(a),z))
    return mesh('l',V,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(P)-1) for i in range(n)],mat)
def put(os_,at,rot=(0,0,0),k=1.):
    e=bpy.data.objects.new('e',None); col.objects.link(e); e.location=at; e.rotation_euler=rot; e.scale=(k,)*3
    for o in os_: o.parent=e
def tied(seed): # belly, gathered neck, cord, flared mouth
    return [lathe([(.001,0),(.24,.0),(.34,.05),(.40,.17),(.42,.32),(.39,.47),(.30,.60),(.19,.68),(.11,.73),(.085,.765),(.10,.80),(.17,.87),(.20,.91),(.18,.90),(.09,.82),(.001,.80)],jute,96,1.,seed),lathe([(.10,.735),(.125,.75),(.128,.772),(.10,.79)],cord),lathe([(.10,.765),(.120,.78),(.118,.80),(.095,.81)],cord)]
def grain(k,rad,z,hump):
    V=[];F=[]
    for q in range(k):
        r_=rad*math.sqrt(g.random()); a=g.random()*6.283; at=Vector((r_*math.cos(a),r_*math.sin(a),z+hump*(1-(r_/rad)**2)+g.random()*.012)); d=Vector((g.normal(),g.normal(),g.normal()*.35)).normalized(); s=d.orthogonal().normalized(); u=d.cross(s); o=len(V)
        V+=[tuple(at-d*.030)]+[tuple(at+(s*math.cos(i*math.tau/6)+u*math.sin(i*math.tau/6))*.0135) for i in range(6)]+[tuple(at+d*.030)]
        for i in range(6): F+=[(o,o+1+(i+1)%6,o+1+i),(o+7,o+1+i,o+1+(i+1)%6)]
    return mesh('g',V,F,corn)
put(tied(3),(-.40,.16,0),(0,.05,.4),1.12); put(tied(9),(.05,.44,.0),(0,0,2.),1.18)
put([lathe([(.001,0),(.25,0),(.35,.05),(.40,.17),(.41,.32),(.39,.45),(.365,.53),(.40,.555),(.43,.53),(.435,.47),(.42,.44)],jute,96,.8,5),lathe([(.001,.56),(.20,.53),(.36,.47)],corn),grain(2600,.365,.475,.09)],(.08,-.34,0),(0,0,.5))
staves=[(.30,0),(.345,.12),(.375,.30),(.385,.44),(.375,.58),(.345,.76),(.30,.88),(.27,.88),(.27,.84),(.001,.84)]
o=lathe(staves,oak,144); P=o.data.vertices
for v in P:
    a=math.atan2(v.co.y,v.co.x); f=1-.03*(abs(((a/math.tau*18)%1)-.5)>.44); v.co.x*=f; v.co.y*=f
put([o]+[lathe([(q-.01,z-.035),(q+.012,z-.035),(q2+.012,z+.035),(q2-.01,z+.035)],iron) for z,q,q2 in((.10,.332,.352),(.29,.372,.380),(.59,.381,.370),(.78,.350,.326))],(.60,.20,0),(0,0,.2),1.06)
put([grain(330,.20,.006,.035)],(-.36,-.56,0),(0,0,0))
stage((-.35,-4.6,2.15),(.08,0,.44),22.5,1.1); shoot(f'{OUT}/card_stores.png',512,512,100,96,.55,True)
