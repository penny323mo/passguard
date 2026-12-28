"""Works on the road: the stakes model for the battle and three pictures. blender -b --factory-startup --python works.py -- <units dir> <out dir>"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import rt
from rt import *
src=open(os.path.dirname(os.path.abspath(__file__))+'/storeart.py').read(); exec(src[src.index('rt.AIR'):src.index('wipe();')]); exec(src[src.index('def lathe'):src.index('def tied')])
g=np.random.default_rng(21)
def pole(a,b,r,n=10,tip=.13,rough=.06,seg=6): # a hewn trunk with a sharpened end at b
    a=Vector(a); b=Vector(b); d=(b-a); L=d.length; d.normalize(); s=d.orthogonal().normalized(); u=d.cross(s); V=[]; ph=g.random()*6.28; R=[]
    for j in range(seg+1): R.append((L-tip)*j/seg)
    prof=[(0,.93)]+[(t,1-.14*t/L+g.normal()*rough*.4) for t in R]+[(L,.08)]
    for t,k in prof:
        for i in range(n): q=i*math.tau/n+ph; f=r*k*(1+rough*math.sin(3*q+t*9+ph)+g.normal()*rough*.25); V.append(tuple(a+d*t+s*math.cos(q)*f+u*math.sin(q)*f))
    m=len(prof); F=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m-1) for i in range(n)]+[tuple(range(n))[::-1],tuple((m-1)*n+i for i in range(n))]
    return V,F
def join(l):
    V=[];F=[]
    for v,f in l: o=len(V); V+=v; F+=[tuple(i+o for i in q) for q in f]
    return V,F
def coil(at,r,w): # rope round the beam (the beam runs along x)
    V=[];F=[];n=12
    for t in range(4):
        x=at[0]+(t-1.5)*w; o=len(V)
        for i in range(n):
            q=i*math.tau/n
            for dr,dx in((0,-w*.5),(w*.55,0),(0,w*.5)): V.append((x+dx,at[1]+math.cos(q)*(r+dr),at[2]+math.sin(q)*(r+dr)))
        for i in range(n):
            for k in range(2): F.append((o+i*3+k,o+((i+1)%n)*3+k,o+((i+1)%n)*3+k+1,o+i*3+k+1))
    return V,F
def stakes(n): # y > 0 is where the enemy comes from
    wood=[pole((-.47,0,.21),(.47,.0,.22),.036,n,.02)]; rope=[]
    for k in range(5):
        x=-.38+.19*k+g.normal()*.012; h=.46+g.random()*.07
        wood.append(pole((x-.03,-.20,-.02),(x+.02,.27+g.normal()*.02,h),.030,n)); wood.append(pole((x+.05,.19,-.02),(x+.01,-.17+g.normal()*.02,h*.82),.027,n)); rope.append(coil((x+.02,.0,.215),.042,.017))
    return join(wood),join(rope)
OUTG=os.path.dirname(OUT.rstrip('/'))+'/env' if not os.environ.get('GLB') else os.environ['GLB']
wipe(); (wv,wf),(rv,rf)=stakes(8); obs=[]
for nm,V,F in(('stakes_wood',wv,wf),('stakes_rope',rv,rf)):
    m=bpy.data.meshes.new(nm); m.from_pydata(V,[],F); m.validate(); o=bpy.data.objects.new(nm,m); bpy.context.scene.collection.objects.link(o); [setattr(p,'use_smooth',True) for p in m.polygons]; obs.append(o); print(nm,sum(len(f)-2 for f in F))
    import bmesh; bm=bmesh.new(); bm.from_mesh(m); bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    for e in bm.edges:
        if len(e.link_faces)==2: e.smooth=e.calc_face_angle(0)<.6
    bm.to_mesh(m); bm.free()
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active=obs[0]
bpy.ops.export_scene.gltf(filepath=OUTG+'/stakes.glb',use_selection=True,export_materials='NONE',export_yup=True)
def mats(): return surface('bark','brown_leather',2.2,(.80,.98,.92),1.),surface('cut','brown_leather',4.,(1.25,1.65,1.45),.6),surface('cord','brown_leather',3.,(1.4,1.75,1.4),1.),surface('iron','rusty_metal_02',1.,(.24,.24,.26),.5)
def plain(name,c,rough,sub=0.):
    m,t,b=new(name); b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=rough; b.inputs['Subsurface Weight'].default_value=sub; return m
g=np.random.default_rng(21); wipe(); bark,cut_,cord,iron=mats(); (wv,wf),(rv,rf)=stakes(20); mesh('w',wv,wf,bark); mesh('r',rv,rf,cord)
stage((-1.15,2.6,1.35),(0,.02,.22),20,.55); shoot(f'{OUT}/work_stakes.png',512,512,100,96,1.3,True)
# a barrel on its side, its oil running out
wipe(); bark,cut_,cord,iron=mats(); oil=plain('oil',(.012,.009,.006),.07); staves=[(.001,.05),(.25,.05),(.27,.0),(.30,0),(.345,.12),(.375,.30),(.385,.44),(.375,.58),(.345,.76),(.30,.88),(.27,.88),(.27,.82),(.001,.82)]
l=[lathe(staves,bark,120)]+[lathe([(q-.01,z-.035),(q+.012,z-.035),(q2+.012,z+.035),(q2-.01,z+.035)],iron) for z,q,q2 in((.10,.332,.352),(.29,.372,.380),(.59,.381,.370),(.78,.350,.326))]
e=bpy.data.objects.new('e',None); col.objects.link(e); e.location=(-.30,.42,.37); e.rotation_euler=(math.radians(80),0,math.radians(32))
for o in l: o.parent=e
n=140; V=[(.12,-.32,.030)]; 
for q in range(1,8):
    for i in range(n): a=i*math.tau/n; r=(.66+.10*math.sin(2*a+.6)+.07*math.sin(3*a+2)+.05*math.sin(5*a+1))*q/7; V.append((.12+r*math.cos(a)*1.12,-.32+r*math.sin(a)*.82,.030*(1-(q/7)**6)))
mesh('p',V,[(0,1+i,1+(i+1)%n) for i in range(n)]+[(1+q*n+i,1+(q+1)*n+i,1+(q+1)*n+(i+1)%n,1+q*n+(i+1)%n) for q in range(6) for i in range(n)],oil)
def flat(name,wide,sun): # orthographic, 55 degrees down; on the ground the quad is stretched by 1/sin(55)
    c=sc.camera; c.data.type='ORTHO'; c.data.ortho_scale=wide; a=math.radians(55); c.location=(0,-6*math.cos(a),6*math.sin(a)); c.rotation_euler=(math.radians(35),0,0); shoot(f'{OUTG}/{name}.png',384,384,100,96,sun,True)
stage((-.35,-4.2,2.7),(.16,-.05,.24),23,1.05,1.4); shoot(f'{OUT}/work_oil.png',512,512,100,96,.6,True); flat('oil',2.0,1.1)
# a pit: a broken rim of earth, darkness, and points in it
wipe(); bark,cut_,cord,iron=mats(); earth=surface('earth','rock_wall_08',1.6,(1.0,.76,.52),1.) if 'rock_wall_08' in os.environ.get('TEX','rock_wall_08') else bark; n=160; P=[(.40,-.75),(.46,-.35),(.50,-.06),(.55,.055),(.64,.10),(.76,.06),(.90,.0)]; V=[]
for q,(r,z) in enumerate(P):
    for i in range(n): a=i*math.tau/n; f=1+.05*math.sin(3*a+1)+.04*math.sin(7*a+q*.3)+.025*math.sin(17*a+q); V.append((r*f*math.cos(a),r*f*math.sin(a),z*(1+.5*math.sin(5*a+q)*(z>0))+(.02*g.normal() if 1<q<6 else 0)))
mesh('e',V,[(q*n+i,q*n+(i+1)%n,(q+1)*n+(i+1)%n,(q+1)*n+i) for q in range(len(P)-1) for i in range(n)],earth); mesh('f',[(-.6,-.6,-.75),(.6,-.6,-.75),(.6,.6,-.75),(-.6,.6,-.75)],[(0,1,2,3)],plain('dark',(.01,.008,.006),1.))
for x_,y_ in((-.20,.10),(.02,.22),(.22,.06),(-.06,-.10),(.15,-.20),(-.24,-.16),(.0,.04)): v,f=pole((x_*1.1,y_*1.1,-.75),(x_+g.normal()*.03,y_+g.normal()*.03,.02+g.random()*.13),.036,16,.20); mesh('s',v,f,cut_)
for k in range(4): a=.5+k*1.7; v,f=pole((.50*math.cos(a)-.25*math.sin(a),.50*math.sin(a)+.25*math.cos(a),.13),(.62*math.cos(a)+.30*math.sin(a),.62*math.sin(a)-.30*math.cos(a),.16),.020,12,.03,.12); mesh('b',v,f,bark)
h=mesh('h',[(r*math.cos(i*math.tau/n),r*math.sin(i*math.tau/n),-.004) for r in(.70,6.) for i in range(n)],[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],None); h.is_holdout=True
stage((-.4,-3.6,3.1),(0,.0,-.02),23,.9); shoot(f'{OUT}/work_pit.png',512,512,100,96,.6,True); flat('pit',1.9,.3)
