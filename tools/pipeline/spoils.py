"""Supplies left on the road (PG-REQ-167): grain, a chest of arms, a fallen standard. blender -b --factory-startup --python spoils.py -- <units dir> <out dir>
Every part is named <thing>_<material>; the game gives the material. x across, y towards the enemy, z up; one unit is one cell."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy,bmesh,math,random
from mathutils import Vector,Matrix,noise
OUT=sys.argv[sys.argv.index('--')+1]; R=random.Random(7)
def wipe(): bpy.ops.wm.read_factory_settings(use_empty=True)
class Part:
    def __init__(s): s.V=[]; s.F=[]
    def add(s,V,F,m=None): o=len(s.V); s.V+=[tuple((m@Vector(v)) if m else v) for v in V]; s.F+=[tuple(i+o for i in f) for f in F]
def at(x,y,z,rx=0,ry=0,rz=0): return Matrix.Translation((x,y,z))@Matrix.Rotation(rz,4,'Z')@Matrix.Rotation(ry,4,'Y')@Matrix.Rotation(rx,4,'X')
def box(w,d,h,b=.008,wob=.0): # planks have softened edges and are never quite straight
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); [setattr(v,'co',Vector((v.co.x*w,v.co.y*d,v.co.z*h))) for v in bm.verts]; bmesh.ops.bevel(bm,geom=bm.edges[:],offset=b,segments=2,affect='EDGES',profile=.6)
    bm.verts.index_update(); V=[tuple(v.co+Vector((R.gauss(0,wob),R.gauss(0,wob),R.gauss(0,wob)))) for v in bm.verts]; F=[tuple(v.index for v in f.verts) for f in bm.faces]; bm.free(); return V,F
def tube(P,rad,n=8): # along a line of points
    V=[];F=[]
    for j,p in enumerate(P):
        p=Vector(p); t=(Vector(P[min(j+1,len(P)-1)])-Vector(P[max(j-1,0)])).normalized(); a=t.orthogonal().normalized() if abs(t.z)>.95 else t.cross(Vector((0,0,1))).normalized(); b=t.cross(a); r=rad(j/(len(P)-1)) if callable(rad) else rad
        V+=[tuple(p+a*math.cos(i*math.tau/n)*r+b*math.sin(i*math.tau/n)*r) for i in range(n)]
    F=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(P)-1) for i in range(n)]+[tuple(range(n))[::-1],tuple((len(P)-1)*n+i for i in range(n))]; return V,F
def sack(w,h,seed,n=22,m=16): # a full sack: a slumped body, a tied neck, a frill above the cord, folds that run up to the neck
    V=[];F=[]; prof=[]
    for j in range(m+1):
        t=j/m
        if t<.80: q=t/.80; r=w*(math.sin(math.pi*(.10+.80*q))**.55)*(1-.20*q); z=h*.86*q
        elif t<.88: r=w*.20; z=h*(.86+.03*(t-.80)/.08)
        else: q=(t-.88)/.12; r=w*(.20+.20*q); z=h*(.89+.12*q)
        prof.append((r,z,t))
    for r,z,t in prof:
        for i in range(n):
            a=i*math.tau/n; f=1+.10*math.sin(7*a+seed)*max(0,t-.35)**1.2+.05*noise.noise(Vector((math.cos(a)*2,math.sin(a)*2,z*9+seed))); V.append((r*f*math.cos(a)*1.10,r*f*math.sin(a),z*(1+.03*math.sin(3*a+seed))))
    F=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m) for i in range(n)]+[tuple(range(n))[::-1],tuple(m*n+i for i in range(n))]; neck=[(w*.215*math.cos(a)*1.1,w*.215*math.sin(a),h*.875) for a in [k*math.tau/14 for k in range(15)]]; return (V,F),tube(neck,.012,6)
def grain():
    P={k:Part() for k in('burlap','rope','wood')}
    for x,y,z,w,h,rx,ry,rz in((-.17,.06,.05,.155,.34,.05,.10,.3),(.16,.09,.05,.150,.33,-.06,-.12,1.4),(.0,-.13,.05,.150,.30,.10,.05,2.2),(.02,.03,.27,.145,.31,.12,.45,.8),(-.33,-.17,.06,.140,.32,1.25,.0,.7)):
        b,c=sack(w,h,x*17+y*9); m=at(x,y,z,rx,ry,rz); P['burlap'].add(*b,m); P['rope'].add(*c,m)
    for k in range(4): P['wood'].add(*box(.70,.105,.028,.006,.0015),at(0,-.20+.135*k,.045,0,R.gauss(0,.012),R.gauss(0,.02)))
    for x in(-.26,.26): P['wood'].add(*box(.07,.56,.035,.006,.001),at(x,0,.018))
    return P
def chest():
    P={k:Part() for k in('wood','iron','rope')}; W,D,H=.50,.32,.24
    for s in(-1,1):
        for k in range(3): P['wood'].add(*box(W,.026,H/3-.004,.005,.001),at(0,s*D/2,.03+H/6+k*H/3)); P['wood'].add(*box(.026,D-.03,H/3-.004,.005,.001),at(s*W/2,0,.03+H/6+k*H/3))
    P['wood'].add(*box(W-.02,D-.02,.02,.004),at(0,0,.04)); lid=at(0,.17,.275,.95)@at(0,-.17,0) # the lid stands open away from the viewer
    for k in range(5): a=(k-2)*.36; P['wood'].add(*box(W+.02,.074,.024,.005,.001),lid@at(0,math.sin(a)*.17,math.cos(a)*.17-.12,-a))
    for x in(-.17,.17):
        for s in(-1,1): P['iron'].add(*box(.035,.012,H+.02,.003),at(x,s*(D/2+.017),.03+H/2))
        for k in range(5): a=(k-2)*.36; P['iron'].add(*box(.037,.078,.010,.002),lid@at(x,math.sin(a)*.185,math.cos(a)*.185-.12,-a))
    for x in(-1,1):
        for s in(-1,1): P['iron'].add(*box(.05,.05,.05,.006),at(x*(W/2-.005),s*(D/2-.005),.045)); P['iron'].add(*box(.045,.045,.045,.006),at(x*(W/2-.005),s*(D/2-.005),.03+H-.01))
    P['iron'].add(*box(.07,.02,.08,.004),at(0,-D/2-.018,.22))
    for k in range(17): # arrows and two swords stand in it
        x=R.uniform(-.19,.19); y=R.uniform(-.09,.10); tx=x*1.25+R.gauss(0,.05); ty=y+R.gauss(-.02,.05); h=R.uniform(.40,.52); P['wood'].add(*tube([(x,y,.06),(tx,ty,h)],.0075,6))
        d=(Vector((tx,ty,h))-Vector((x,y,.06))).normalized()
        for q in range(3): a=q*math.tau/3; n=Vector((math.cos(a),math.sin(a),0))*.026; e=Vector((tx,ty,h)); P['rope'].add([tuple(e-d*.01),tuple(e-d*.075),tuple(e-d*.085+n),tuple(e-d*.02+n)],[(0,1,2,3)])
    for x,t in((-.12,-.22),(.13,.2)): m=at(x,-.05,.10,.10,t,.3); P['iron'].add(*box(.040,.010,.44,.004),m@at(0,0,.18)); P['iron'].add(*box(.15,.026,.026,.006),m@at(0,0,.40)); P['rope'].add(*tube([(0,0,.41),(0,0,.52)],.015,8),m); P['iron'].add(*box(.04,.04,.04,.012),m@at(0,0,.535))
    return P
def flag():
    P={k:Part() for k in('wood','cloth','iron','rope')}; m=at(0,.05,0,-.05,.09)
    P['wood'].add(*tube([(0,0,-.03+1.42*t/8) for t in range(9)],lambda t:.021-.005*t,10),m); P['wood'].add(*tube([(-.30,0,1.24),(.30,0,1.24)],.015,8),m)
    P['iron'].add(*tube([(0,0,1.36),(0,0,1.42),(0,0,1.56)],lambda t:.028 if t<.6 else .002,8),m); [P['iron'].add(*box(.035,.035,.035,.01),m@at(x,0,1.24)) for x in(-.31,.31)]
    for x in(-.24,-.12,0,.12,.24): P['rope'].add(*tube([(x,.018,1.20),(x,.020,1.262),(x,-.020,1.262),(x,-.022,1.20)],.006,5),m)
    nx,nz=26,34; V=[];F=[] # hangs in folds, swallow-tailed, its foot stirred by the wind
    for sgn in(1,-1):
        o=len(V)
        for j in range(nz+1):
            v=j/nz
            for i in range(nx+1): u=i/nx*2-1; L=.80-.16*(1-abs(u))**1.0; z=1.205-L*v; V.append((u*.255*(1-.05*math.sin(v*3)),-.03-.050*v*math.sin(u*7.5+v*2.2)-.05*v*v+.012*math.sin(u*15+1)*(1-v*.4)+sgn*.003,z))
        F+=[(o+j*(nx+1)+i,o+j*(nx+1)+i+1,o+(j+1)*(nx+1)+i+1,o+(j+1)*(nx+1)+i)[::sgn] for j in range(nz) for i in range(nx)]
    P['cloth'].add(V,F,m)
    for k in range(9): a=k*math.tau/9+R.random()*.4; r=R.uniform(.07,.12); s=R.uniform(.05,.085); P['stone']=P.get('stone',Part()); P['stone'].add(*box(s*1.5,s*1.2,s,s*.28,.004),at(r*math.cos(a),.05+r*math.sin(a),s*.4,R.random(),R.random(),R.random()*3))
    return P
for name,make in(('grain',grain),('chest',chest),('flag',flag)):
    wipe(); parts=make(); n=0
    for k,p in parts.items():
        m=bpy.data.meshes.new(f'{name}_{k}'); m.from_pydata(p.V,[],p.F); m.validate(); o=bpy.data.objects.new(f'{name}_{k}',m); bpy.context.scene.collection.objects.link(o); bm=bmesh.new(); bm.from_mesh(m)
        if k!='cloth' and not(k=='rope' and name=='chest'): bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        for f in bm.faces: f.smooth=True
        for e in bm.edges:
            if len(e.link_faces)==2: e.smooth=e.calc_face_angle(0)<.7
        bm.to_mesh(m); bm.free(); n+=sum(len(f)-2 for f in p.F); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/spoil_{name}.glb',use_selection=True,export_materials='NONE',export_yup=True); print('SPOIL',name,n)
