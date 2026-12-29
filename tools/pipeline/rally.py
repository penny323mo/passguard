"""The war horn on the medal that gathers the army. blender -b --factory-startup --python rally.py -- <units dir> <out dir>"""
import sys,os; D=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,D)
s_=open(D+'/ways.py').read(); exec(s_[s_.index('src_='):s_.index('def cam')])
wipe(); gd=gold(); lea=surface('lea','brown_leather',2.,(.75,.50,.32),.8); bone=surface('bone','brown_leather',1.1,(2.1,1.75,1.25),.35)
N=60; K=40
def at(u): a=math.radians(200+150*u); return Vector((.60*math.cos(a)*1.05,0,.52*math.sin(a)+.22+.18*u*u))
def rad(u): return .035+.05*u+.135*u**2.6
def tube(us,grow,m,cap=False):
    V=[]
    for u in us:
        d=(at(min(u+.01,1.))-at(max(u-.01,0.))).normalized(); s=Vector((0,1,0)); w=d.cross(s).normalized(); r=rad(u)+grow
        V+=[tuple(at(u)+(w*math.cos(i*math.tau/K)+s*math.sin(i*math.tau/K))*r) for i in range(K)]
    n=len(us); o=mesh('t',V,[(j*K+i,j*K+(i+1)%K,(j+1)*K+(i+1)%K,(j+1)*K+i) for j in range(n-1) for i in range(K)]+([tuple(range(K))] if cap else []),m); q=o.modifiers.new('s','SOLIDIFY'); q.thickness=.014; q.offset=-1
tube([i/N for i in range(N+1)],0,bone)
for a,b in((0,.07),(.30,.35),(.62,.67),(.93,1.)): tube([a+(b-a)*i/6 for i in range(7)],.012,gd)
for u in(.325,.645): # rings that carry the strap
    p=at(u)+Vector((0,0,rad(u)+.045)); bpy.ops.mesh.primitive_torus_add(major_radius=.045,minor_radius=.011,location=p,rotation=(math.pi/2,0,0)); bpy.context.object.data.materials.append(gd)
a=at(.325)+Vector((0,0,rad(.325)+.07)); b=at(.645)+Vector((0,0,rad(.645)+.07)); cu=bpy.data.curves.new('c','CURVE'); cu.dimensions='3D'; cu.bevel_depth=.017; q=cu.splines.new('BEZIER'); q.bezier_points.add(1)
for p,c,h in((q.bezier_points[0],a,Vector((-.18,0,.42))),(q.bezier_points[1],b,Vector((.10,0,.42)))): p.co=c; p.handle_left_type=p.handle_right_type='FREE'; p.handle_right=c+h; p.handle_left=c+h
o=bpy.data.objects.new('c',cu); col.objects.link(o); cu.materials.append(lea)
stage((-.5,-4.4,1.0),(.09,0,.06),25,1.15,1.2); shoot(f'{OUT}/rally.png',512,512,100,96,1.,True); print('DONE')
