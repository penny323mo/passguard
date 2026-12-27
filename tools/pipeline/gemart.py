"""Pictures of things: ice, drum, rocks, stone thrower. blender -b --factory-startup --python gemart.py -- <units dir> <out dir>"""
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
# ice: six-sided spears of clear, flawed ice
wipe(); m,t,b=new('ice'); L=t.links.new; b.inputs['Base Color'].default_value=(.13,.46,1.,1); b.inputs['Roughness'].default_value=.10; b.inputs['Transmission Weight'].default_value=.80; b.inputs['IOR'].default_value=1.31; b.inputs['Subsurface Weight'].default_value=.15; b.inputs['Emission Color'].default_value=(.02,.16,.75,1); b.inputs['Emission Strength'].default_value=.35
n=t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=7; n.inputs['Detail'].default_value=8; r=t.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.45; r.color_ramp.elements[1].position=.68; r.color_ramp.elements[0].color=(.05,.05,.05,1); r.color_ramp.elements[1].color=(.5,.5,.5,1); L(n.outputs[0],r.inputs[0]); L(r.outputs[0],b.inputs['Roughness']); bp=t.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.35; bp.inputs['Distance'].default_value=.05; L(n.outputs[0],bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal'])
for a,l,w,rx,ry in [(0,1.5,.20,.02,.03),(-.30,1.05,.15,-.05,-.36),(.32,1.15,.16,.06,.34),(-.50,.70,.12,.1,-.66),(.54,.75,.12,-.1,.66),(-.14,.80,.12,.34,-.14),(.16,.70,.11,.38,.20),(.02,.95,.13,-.3,-.1),(-.66,.42,.08,.2,-.95),(.70,.45,.08,.1,.95)]:
    V=[];F=[]; k=6; st=g.random()*2; J=1+g.normal(size=k)*.14
    for z,q in((0,.75),(l*.68,1.),(l*.80,.80)): V+=[(math.cos(st+i*math.tau/k)*w*q*J[i],math.sin(st+i*math.tau/k)*w*q*J[i],z+(g.normal()*.03*l if z else 0)) for i in range(k)]
    V.append((w*.2,0,l)); F=[(j*k+i,j*k+(i+1)%k,(j+1)*k+(i+1)%k,(j+1)*k+i) for j in range(2) for i in range(k)]+[(2*k+i,2*k+(i+1)%k,3*k) for i in range(k)]+[tuple(range(k-1,-1,-1))]; o=mesh('s',V,F,m,False); o.location=(a*.55,0,-.02); o.rotation_euler=(rx,ry,0); q=o.modifiers.new('b','BEVEL'); q.width=.008; q.segments=2
stage((0,-5,1.7),(0,0,.66),19.5,1.2,.25); sc.cycles.max_bounces=12; shoot(f'{OUT}/el_ice.png',512,512,100,160,-.1,True)
# drum
wipe(); oak=surface('oak','brown_leather',1.3,(1.0,.80,.60),.8); iron=surface('iron','rusty_metal_02',1.,(.20,.20,.22),.5); hide=surface('hide','cotton_jersey',1.2,(1.05,.86,.62),.5); cord=surface('cord','brown_leather',3.,(1.6,1.2,.75),1.)
def lathe(P,mat,n=64): V=[(r_*math.cos(i*math.tau/n),r_*math.sin(i*math.tau/n),z) for r_,z in P for i in range(n)]; return mesh('l',V,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(len(P)-1) for i in range(n)],mat)
lathe([(.50,0),(.57,.12),(.62,.30),(.635,.42),(.62,.56),(.57,.74),(.52,.84)],oak); lathe([(0.001,.868),(.40,.866),(.50,.858),(.535,.835),(.548,.79),(.552,.755)],hide); lathe([(.555,.70),(.585,.70),(.592,.735),(.585,.77),(.552,.77)],iron); lathe([(.52,.02),(.555,.02),(.575,.055),(.57,.10),(.55,.10)],iron)
for i in range(22):
    a=i*math.tau/22; q=(i+.5)*math.tau/22
    for a_,b_ in((a,q),(q,a+math.tau/22)): z0,z1=(.74,.08) if a_==a else (.08,.74); P=[Vector(((.60+.055*math.sin(math.pi*s))*math.cos(a_+(b_-a_)*s),(.60+.055*math.sin(math.pi*s))*math.sin(a_+(b_-a_)*s),z0+(z1-z0)*s)) for s in np.linspace(0,1,7)]; cu=bpy.data.curves.new('c','CURVE'); cu.dimensions='3D'; cu.bevel_depth=.011; s=cu.splines.new('POLY'); s.points.add(6); [setattr(s.points[k],'co',(*P[k],1)) for k in range(7)]; o=bpy.data.objects.new('c',cu); col.objects.link(o); cu.materials.append(cord)
for sd in(-1,1): # beaters laid across the skin
    d=Vector((sd*.88,.30,.10)).normalized(); o=cyl(0,0,0,.022,1.02,oak,.026); o.rotation_euler=d.to_track_quat('Z','Y').to_euler(); o.location=Vector((sd*.10,-.02,.915+.02*sd)); bpy.ops.mesh.primitive_uv_sphere_add(radius=.075,location=o.location-d*.50,segments=32,ring_count=16); q=bpy.context.object; q.data.materials.append(hide); q.data.polygons.foreach_set('use_smooth',[True]*len(q.data.polygons))
stage((-.5,-4.6,2.7),(0,0,.46),19.5,1.1); shoot(f'{OUT}/card_drum.png',512,512,100,96,.35,True)
# rocks
wipe(); ms=load(f'{S}/environments/namaqualand_boulder_02/namaqualand_boulder_02_1k.gltf')+load(f'{S}/environments/boulder_01/boulder_01_1k.gltf')
def norm(o):
    o.data=o.data.copy(); o.data.transform(o.matrix_world); o.parent=None; o.matrix_world.identity(); P=np.empty(len(o.data.vertices)*3,'f4'); o.data.vertices.foreach_get('co',P); P=P.reshape(-1,3); c=(P.max(0)+P.min(0))/2; k=float(1/(P.max(0)-P.min(0)).max()); o.data.transform(__import__('mathutils').Matrix.Scale(k,4)@__import__('mathutils').Matrix.Translation(Vector(-c))); return o
A_,B_=norm(ms[0]),norm(ms[-1]); A_.location=B_.location=(0,0,-90)
for p,rr,s in(((-.36,.05,.22),(.3,.2,.5),1.0),((.40,.10,.20),(.2,.3,2.4),1.05),((.02,-.18,.22),(.1,.2,4.1),1.1),((.0,.10,.56),(.2,-.2,1.2),.95),((-.62,-.42,.05),(.1,.1,2.),.36),((.62,-.45,.05),(.1,.1,.3),.38)): inst(B_ if len(B_.data.vertices)<len(A_.data.vertices)*40 else A_,p,rr,s)
stage((-.3,-4.6,1.7),(.06,0,.44),22.5,1.1); shoot(f'{OUT}/card_rocks.png',512,512,100,96,.55,True)
# stone thrower
wipe(); wood=surface('wood2','brown_leather',2.2,(1.0,1.05,.85),.8); st=surface('st','rock_wall_08',1.2,(1.5,1.4,1.25),1.)
P=[]
for o in load(f'{R}/game/assets/env/catapult.glb'): o.data.materials.clear(); o.data.materials.append(iron if 'iron' in o.name else st if 'stone' in o.name or 'rock' in o.name else cord if 'rope' in o.name else wood); print(o.name,[round(v,2) for v in o.dimensions],[round(v,2) for v in o.matrix_world.translation]); P+=[o.matrix_world@Vector(c) for c in o.bound_box]
lo=[min(p[i] for p in P) for i in range(3)]; hi=[max(p[i] for p in P) for i in range(3)]; c=[(a+b_)/2 for a,b_ in zip(lo,hi)]; k=max(hi[0]-lo[0],hi[1]-lo[1],hi[2]-lo[2]); stage((c[0]+3.0*k,c[1]+3.4*k,c[2]+2.3*k),c,13.6,k); [setattr(o.data,'energy',o.data.energy*1.6) for o in bpy.data.objects if o.type=='LIGHT']; shoot(f'{OUT}/card_catapult.png',512,512,100,96,.35,True)
