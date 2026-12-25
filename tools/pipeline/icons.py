"""Element emblems for the cards. Usage: blender -b --python icons.py -- <outdir>"""
import bpy,sys,math,random
from mathutils import Vector
O=sys.argv[sys.argv.index('--')+1]; R=random.Random(5)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=96; s.cycles.use_denoising=True; s.render.resolution_x=s.render.resolution_y=384; s.render.film_transparent=True; s.view_settings.view_transform='Standard'
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(c); s.camera=c; c.location=(0,-6,.9); c.rotation_euler=(math.radians(82),0,0); c.data.lens=64
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.35,.42,.55,1); w.node_tree.nodes['Background'].inputs[1].default_value=.45
    for loc,e,col,sz in(((-3,-3,4),420,(1,.93,.8),2),((3.5,1.5,2.5),620,(.6,.75,1),1.5),((0,-3,-2),90,(1,1,1),2)):
        l=bpy.data.lights.new('l','AREA'); l.energy=e*.42; l.color=col; l.size=sz; o=bpy.data.objects.new('l',l); s.collection.objects.link(o); o.location=loc; o.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
def mat(col,emit=0,rough=.2,trans=0,metal=0,grad=None):
    m=bpy.data.materials.new('m'); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal; b.inputs['Transmission Weight'].default_value=trans; b.inputs['Emission Color'].default_value=(*col,1); b.inputs['Emission Strength'].default_value=emit*.38
    if grad: # colour by height
        g=t.nodes.new('ShaderNodeNewGeometry'); x=t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(g.outputs['Position'],x.inputs[0]); mr=t.nodes.new('ShaderNodeMapRange'); mr.inputs[1].default_value=grad[0]; mr.inputs[2].default_value=grad[1]; t.links.new(x.outputs[2],mr.inputs[0]); r=t.nodes.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].color=(*grad[2][0],1); e[1].color=(*grad[2][-1],1); n=len(grad[2])
        for i in range(1,n-1): q=e.new(i/(n-1)); q.color=(*grad[2][i],1)
        t.links.new(mr.outputs[0],r.inputs[0]); t.links.new(r.outputs[0],b.inputs['Emission Color']); t.links.new(r.outputs[0],b.inputs['Base Color'])
    return m
def mesh(V,F,m,smooth=False,mods=()):
    me=bpy.data.meshes.new('x'); me.from_pydata(V,[],F); me.update(); o=bpy.data.objects.new('x',me); bpy.context.scene.collection.objects.link(o); me.materials.append(m)
    for p in me.polygons: p.use_smooth=smooth
    for t,k in mods:
        q=o.modifiers.new(t,t); [setattr(q,a,b) for a,b in k.items()]
    return o
def crystal(p,d,r,L,m,n=6):
    q=Vector(d).to_track_quat('Z','Y'); V=[];F=[]
    for z,k in((0,.62),(.12*L,1),(.70*L,.86)): V+=[tuple(Vector(p)+q@Vector((r*k*math.cos(i*2*math.pi/n+.3),r*k*math.sin(i*2*math.pi/n+.3)*.85,z))) for i in range(n)]
    V.append(tuple(Vector(p)+q@Vector((r*.12,0,L))))
    for j in(0,1): F+=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for i in range(n)]
    F+=[(2*n+i,2*n+(i+1)%n,3*n) for i in range(n)]+[tuple(range(n))[::-1]]; mesh(V,F,m,False,[('BEVEL',dict(width=.012,segments=2))])
def curve(P,rad,m,res=6,cyc=False,poly=False):
    c=bpy.data.curves.new('c','CURVE'); c.dimensions='3D'; c.bevel_depth=1; c.bevel_resolution=res; s=c.splines.new('POLY' if poly else 'NURBS'); s.points.add(len(P)-1); s.use_cyclic_u=cyc
    for i,p in enumerate(P): s.points[i].co=(*p,1); s.points[i].radius=rad[i] if hasattr(rad,'__len__') else rad
    if not poly: s.order_u=4; s.use_endpoint_u=not cyc
    o=bpy.data.objects.new('c',c); bpy.context.scene.collection.objects.link(o); c.materials.append(m); return o
def ice():
    a=mat((.03,.30,.85),.55,.05,.35); b=mat((.16,.62,1),.6,.08,.25); crystal((0,0,-1.15),(.04,0,1),.40,2.5,a)
    for x,dx,L,r in((-.38,-.42,1.65,.27),(.40,.46,1.8,.28),(-.62,-.95,1.15,.20),(.66,1.0,1.2,.20),(-.12,-.2,1.3,.22),(.2,.22,1.1,.2)): crystal((x,-.15-.2*abs(dx),-1.12),(dx,-.15,1),r,L,b if L<1.5 else a)
def thunder():
    y=mat((1,.50,.02),1.6,.25); w=mat((1,.95,.7),6); o=[(.28,1.35),(-.62,-.02),(-.10,.04),(-.42,-1.35),(.66,.28),(.10,.24),(.62,1.35)]; V=[(x,-.16,z) for x,z in o]+[(x,.16,z) for x,z in o]; n=len(o); mesh(V,[tuple(range(n)),tuple(range(n,2*n))[::-1]]+[(i,n+i,n+(i+1)%n,(i+1)%n) for i in range(n)],y,False,[('BEVEL',dict(width=.055,segments=3))])
    for sx,z0 in((-1,.75),(1,-.55),(1,.95),(-1,-.75)):
        P=[(sx*.45,.1,z0)]; [P.append((P[-1][0]+sx*R.uniform(.10,.26),.1,P[-1][2]+R.uniform(-.22,.22))) for _ in range(4)]; curve(P,[.045,.038,.030,.020,.004],w,3,poly=True)
def flame(x,y,h,r,m,ph):
    n,k=28,22; V=[];F=[]
    for j in range(k):
        t=j/(k-1); q=r*(math.sin(math.pi*min(1,t*1.55+.10)*.5)**.8 if t<.33 else ((1-t)/.67)**1.25*1.0); ox=.16*h*math.sin(t*4.2+ph)*t; V+=[(x+ox+q*math.cos(a)*(1+.10*math.sin(3*a+t*5+ph)),y+q*.7*math.sin(a),-1.15+h*t) for a in [2*math.pi*i/n for i in range(n)]]
    for j in range(k-1): F+=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for i in range(n)]
    mesh(V,F+[tuple(range(n))[::-1]],m,True,[('SUBSURF',dict(levels=1,render_levels=1))])
def fire():
    a=mat((1,.3,.05),1.5,.5,grad=(-1.2,1.3,[(1,.42,.04),(1,.16,.015),(.70,.03,.01)])); b=mat((1,.7,.1),2.4,.5,grad=(-1.2,.7,[(1,.86,.35),(1,.55,.06),(1,.25,.02)])); c=mat((1,1,.7),4)
    flame(0,.25,2.7,.78,a,.4); flame(-.55,.1,1.7,.42,a,2.2); flame(.58,.1,1.9,.42,a,4.4); flame(.02,-.32,1.75,.50,b,1.2); flame(-.02,-.62,.95,.27,c,3)
def arcane():
    m=mat((.32,.05,.95),1.8,.2); g=mat((.86,.62,.25),.0,.25,0,1); w=mat((.85,.65,1),5); c=lambda r,y,q,mm: curve([(r*math.cos(i*math.pi/12),y,r*math.sin(i*math.pi/12)) for i in range(24)],q,mm,4,True)
    c(1.12,.25,.055,g); c(.88,.25,.022,m)
    for i in range(6): a=i*math.pi/3+.26; crystal((1.0*math.cos(a),.2,1.0*math.sin(a)),(math.cos(a),0,math.sin(a)),.085,.42,m,4)
    d=Vector((.72,-.28,.70)).normalized(); A=Vector((-1.0,.15,-1.0)); curve([tuple(A),tuple(A+d*2.5)],.045,w,4,poly=True); crystal(tuple(A+d*2.25),tuple(d),.17,.62,m,4)
    for k in range(3): crystal(tuple(A+d*(.05+.17*k)),(-.9,-.1,.25),.05,.36,m,4); crystal(tuple(A+d*(.05+.17*k)),(.25,-.1,-.9),.05,.36,m,4)
def tornado():
    a=mat((.12,.52,.46),.5,.35); b=mat((.55,1,.85),1.6,.4)
    for s,(m,q,ph) in enumerate(((a,.105,0),(a,.095,2.1),(b,.045,4.2),(b,.035,1.0))):
        P=[];r=[]
        for i in range(90): t=i/89; an=t*15+ph; k=.10+1.05*t**1.35; P.append((k*math.cos(an)+.16*math.sin(t*5),k*.55*math.sin(an),-1.25+2.45*t)); r.append(q*(.35+1.3*t)*min(1,(1-t)*9+.05))
        curve(P,r,m,3)
    for i in range(16): an=R.random()*6.28; q=R.uniform(.5,1.25); crystal((q*math.cos(an),.3*math.sin(an)-.2,R.uniform(-1.1,.3)),(R.random(),R.random(),1),R.uniform(.03,.07),R.uniform(.08,.16),mat((.45,.38,.3),0,.8),5)
for n in('ice','thunder','fire','arcane','tornado'): reset(); globals()[n](); bpy.context.scene.render.filepath=f'{O}/el_{n}.png'; bpy.ops.render.render(write_still=True); print('ICON',n)
