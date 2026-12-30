"""The merchant's wagon of the strategy mode: a covered cart, its four wheels apart so that they can turn, and a horse in twelve steps of a walk.
blender -b --factory-startup --python caravan.py -- <units dir> <out.glb>     Forward is -y. Node names: part_material."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
OUTF=os.path.abspath(sys.argv[-1])
import horse as H
from horse import *
import bpy,bmesh,math,numpy as np
from mathutils import Vector,Matrix
bpy.ops.wm.read_factory_settings(use_empty=True)
hv,hf,hw,ex,T=H.load(); H.setj(T); J=H.hj
bpy.ops.wm.read_factory_settings(use_empty=True); obs=[]; g=np.random.default_rng(5)
def put(name,V,F,at=(0,0,0),smooth=True,sharp=.7):
    m=bpy.data.meshes.new(name); m.from_pydata([tuple(map(float,v)) for v in V],[],[tuple(map(int,f)) for f in F]); m.validate(); o=bpy.data.objects.new(name,m); bpy.context.scene.collection.objects.link(o); o.location=at
    bm=bmesh.new(); bm.from_mesh(m); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    for f in bm.faces: f.smooth=smooth
    for e in bm.edges:
        if len(e.link_faces)==2: e.smooth=e.calc_face_angle(0)<sharp
    bm.to_mesh(m); bm.free(); obs.append(o); return o
class Heap:
    def __init__(s): s.V=[];s.F=[]
    def add(s,V,F): o=len(s.V); s.V+=[tuple(v) for v in V]; s.F+=[tuple(i+o for i in f) for f in F]
    def box(s,c,h,r=(0,0,0),b=.012):
        R=Matrix.Rotation(r[2],3,'Z')@Matrix.Rotation(r[1],3,'Y')@Matrix.Rotation(r[0],3,'X'); bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); 
        for v in bm.verts: v.co=Vector((v.co.x*h[0]*2,v.co.y*h[1]*2,v.co.z*h[2]*2))
        bmesh.ops.bevel(bm,geom=bm.edges[:],offset=min(b,min(h)*.6),segments=1,affect='EDGES'); s.add([tuple(R@v.co+Vector(c)) for v in bm.verts],[[v.index for v in f.verts] for f in bm.faces]); bm.free()
    def rod(s,a,b,r,n=8,r2=None):
        a=Vector(a);b=Vector(b);d=(b-a).normalized();u=d.orthogonal().normalized();w=d.cross(u);r2=r if r2 is None else r2
        s.add([tuple(p+(u*math.cos(i*math.tau/n)+w*math.sin(i*math.tau/n))*q) for p,q in((a,r),(b,r2)) for i in range(n)],[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n))[::-1],tuple(range(n,2*n))])
    def ring(s,c,R,w,t,n=24): # a rim about the x axis: outer radius R, w wide, t deep
        V=[];F=[]
        for i in range(n):
            a=i*math.tau/n
            for r,x in((R,-w),(R,w),(R-t,w),(R-t,-w)): V.append((c[0]+x,c[1]+r*math.cos(a),c[2]+r*math.sin(a)))
            for k in range(4): F.append((i*4+k,i*4+(k+1)%4,((i+1)%n)*4+(k+1)%4,((i+1)%n)*4+k))
        s.add(V,F)
    def sack(s,c,r,sq):
        V=[];F=[];n=12;m=7
        for j in range(m+1):
            t=j/m*math.pi
            for i in range(n): a=i*math.tau/n; k=1+.06*math.sin(3*a+c[0]*9)+.05*math.sin(5*a+j); V.append((c[0]+r[0]*k*math.sin(t)**.7*math.cos(a),c[1]+r[1]*k*math.sin(t)**.7*math.sin(a),c[2]+r[2]*math.copysign(abs(math.cos(t))**sq,math.cos(t))))
        for j in range(m):
            for i in range(n): F.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
        s.add(V,F)
tall=max(v[2] for v in hv); print('HORSE tall',tall,'y',hv[:,1].min(),hv[:,1].max(),'faces',len(hf))
wood=Heap();iron=Heap();rope=Heap();bur=Heap(); Z=.80; L=1.25; B=.62
for i in range(7): wood.box((-B+.09+i*.177,0,Z+g.normal()*.004),(.083,L,.022)) # the floor
for y in(-L+.1,-.4,.4,L-.1): wood.box((0,y,Z-.06),(B,.045,.04))
for s in(-1,1):
    wood.box((s*.34,0,Z-.13),(.05,L+.05,.055))
    for k in range(3): wood.box((s*(B+.03+k*.035),0,Z+.13+k*.155),(.020,L+.02,.070),(0,s*.22,0))
    for y in(-L+.12,-.42,.42,L-.12): wood.box((s*(B+.075),y,Z+.26),(.020,.040,.29),(0,s*.22,0)); iron.box((s*(B+.105),y,Z+.12),(.012,.022,.10),(0,s*.22,0),.004)
for k in range(3): wood.box((0,-L-.01,Z+.13+k*.155),(B+.02+k*.03,.020,.070)); wood.box((0,L+.01,Z+.10+k*.13),(B+.02+k*.03,.020,.055)) if k<2 else None
wood.box((0,-L-.20,Z+.30),(.50,.16,.028)); wood.box((0,-L-.22,Z+.08),(.44,.02,.20),(.35,0,0)) # the driver's bench
for y,r in((-.80,.44),(.80,.52)): wood.rod((-.86,y,r),(.86,y,r),.045); wood.box((0,y,(r+Z-.16)/2),(.16,.09,max(.03,(Z-.16-r)/2+.05)))
for s in(-1,1): wood.rod((s*.40,-L+.2,.62),(s*.40,-L-2.25,.98),.040,8,.028); rope.rod((s*.40,-L-1.95,.97),(s*.24,-L-1.9,1.12),.030,6)
hoops=5; ys=np.linspace(-L+.04,L-.04,hoops); N=16; CV=[];CF=[]; rows=[]
for y in np.linspace(-L-.10,L+.10,25): sag=min(abs(y-q) for q in ys)/.31; rows.append((y,1-.050*math.sin(min(1,sag*2)*math.pi/2)))
def arch(a,k): return(B+.17)*k*math.copysign(abs(math.cos(a))**.72,math.cos(a)),Z+.42+.98*k*math.sin(a)**.80
for off in(0,-.022):
    for y,k in rows:
        for i in range(N+1): a=math.pi*i/N; x,z=arch(a,k); x+=.010*math.sin(y*17+i*1.7); CV.append((x*(1+off),y,z+off+.006*math.sin(y*23+i)))
m=len(rows); q=N+1
for f,o in((0,0),(1,m*q)):
    for j in range(m-1):
        for i in range(N): CF.append((o+j*q+i,o+j*q+i+1,o+(j+1)*q+i+1,o+(j+1)*q+i))
for j in(0,m-1):
    for i in range(N): CF.append((j*q+i,j*q+i+1,m*q+j*q+i+1,m*q+j*q+i))
for y in ys[[0,-1]]:
    for i in range(12): a,b=math.pi*i/12,math.pi*(i+1)/12; p,r=arch(a,.955),arch(b,.955); wood.rod((p[0],y,p[1]),(r[0],y,r[1]),.022,6)
for c,r in(((-.30,.95,1.06),(.27,.24,.27)),((.28,1.0,1.02),(.25,.22,.23)),((-.02,.72,1.24),(.28,.23,.24)),((.30,.55,1.12),(.24,.25,.30)),((-.33,.45,1.10),(.25,.24,.29))): bur.sack(c,r,.8); rope.rod((c[0],c[1],c[2]+r[2]*.86),(c[0]+.02,c[1],c[2]+r[2]*1.18),.035,7,.055)
wood.box((.0,L+.22,Z+.16),(.26,.17,.15)); iron.box((-.15,L+.22,Z+.16),(.020,.178,.158),(0,0,0),.004); iron.box((.15,L+.22,Z+.16),(.020,.178,.158),(0,0,0),.004); wood.box((0,L+.18,Z-.03),(.42,.24,.022))
put('body_wood',wood.V,wood.F); put('body_iron',iron.V,iron.F); put('body_rope',rope.V,rope.F); put('load_burlap',bur.V,bur.F); put('roof_cloth',CV,CF,sharp=1.2)
for i,(x,y,r) in enumerate(((-.80,-.80,.44),(.80,-.80,.44),(-.80,.80,.52),(.80,.80,.52))):
    w=Heap();t=Heap(); w.ring((0,0,0),r-.018,.036,.075); t.ring((0,0,0),r,.040,.020); w.rod((-.085,0,0),(.085,0,0),.082,12); t.rod((-.10,0,0),(-.075,0,0),.060,12); t.rod((.075,0,0),(.10,0,0),.060,12)
    for k in range(10): a=k*math.tau/10; w.rod((0,.06*math.cos(a),.06*math.sin(a)),(0,(r-.07)*math.cos(a),(r-.07)*math.sin(a)),.024,6,.019)
    put(f'wheel{i}_wood',w.V,w.F,(x,y,r)); put(f'wheel{i}_iron',t.V,t.F,(x,y,r))
Y0=-L-.55-hv[:,1].max()+.25; HB=H.HB; W=hw[:,H.NB0:]; W=W/np.maximum(W.sum(1,keepdims=True),1e-6); P=np.c_[hv,np.ones(len(hv))]; offs=dict(fl=.0,bl=.75,fr=.5,br=.25)
for f in range(12):
    ph=f/12; w=math.tau*ph; h=dict(z=.012*math.sin(2*w),pitch=.8*math.sin(2*w),legs={l:H.leg_pose(l[0],(ph+offs[l])%1,.55) for l in offs},neck=8+3*math.sin(2*w),head=-4,tail=-6,tail2=6*math.sin(w))
    M=H.horse_world(h)[0]; M=np.array([np.array(x) for x in M]); M=M if M.shape[1:]==(4,4) else M.reshape(-1,4,4); V=np.einsum('vb,bij,vj->vi',W,M,P)[:,:3]; put(f'step{f:02d}_hide',V+[0,Y0,0],hf,sharp=3)
    if f==0: print('FEET',V[:,2].min(),V[:,2].max())
h=Heap(); n=18 # the collar and the straps
yc=J['neck'][1]+Y0+.10; zc=J['neck'][2]-.02
for i in range(n): a,b=i*math.tau/n,(i+1)*math.tau/n; h.rod((.27*math.sin(a),yc-.10*math.cos(a),zc+.36*math.cos(a)),(.27*math.sin(b),yc-.10*math.cos(b),zc+.36*math.cos(b)),.048,7)
put('collar_rope',h.V,h.F)
for o in obs: o.select_set(True)
bpy.context.view_layer.objects.active=obs[0]; print('TRIS',sum(len(p.vertices)-2 for o in obs for p in o.data.polygons))
bpy.ops.export_scene.gltf(filepath=OUTF,use_selection=True,export_materials='NONE',export_yup=True); print('DONE')
