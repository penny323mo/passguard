"""The riverman's four skills as pictures. blender -b --factory-startup --python armart.py -- <units dir> <out dir>"""
import sys,os; D=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,D)
w_=open(D+'/ways.py').read(); exec(w_[w_.index('src_='):w_.index("wipe(); bark,cut_,cord,iron=mats(); m=(cut_")])
def rod(P,r,mat,closed=False):
    c=bpy.data.curves.new('r','CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=6; sp=c.splines.new('NURBS' if closed else 'POLY'); sp.points.add(len(P)-1); sp.use_cyclic_u=closed
    for q,p in enumerate(P): sp.points[q].co=(*p,1)
    if closed: sp.order_u=4
    o=bpy.data.objects.new('r',c); c.materials.append(mat); col.objects.link(o); return o
def ring(at,along,flat,mat,r=.026,a=.115,b=.066):
    x=Vector(along).normalized(); y=Vector(flat).normalized(); return rod([tuple(Vector(at)+x*a*math.cos(t*math.tau/12)+y*b*math.sin(t*math.tau/12)) for t in range(12)],r,mat,True)
def glow(n,c,e): m=plain(n,c,.9); b=m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value=(*c,1); b.inputs['Emission Strength'].default_value=e; return m
def axe(at,rot,k,wood,st):
    e=bpy.data.objects.new('e',None); col.objects.link(e); l=[rod([(0,0,-.62),(0,0,.40)],.036,wood),rod([(0,0,.36),(0,0,.46)],.046,st)]
    for s in(-1,1):
        top=[(.02,.25),(.09,.255),(.17,.31),(.25,.40)]; bit=[(.25+.105*math.cos(u),.17+.25*math.sin(u)) for u in [1.15-2.3*i/12 for i in range(13)]]; low=[(.25,-.06),(.17,.03),(.09,.085),(.02,.09)]
        E=(top+bit+low)[::-1]; T=[.045-.041*min(1.,max(0.,(x-.02)/.27)) for x,z in E]; m=len(E)
        V=[(s*x,t,z) for (x,z),t in zip(E,T)]+[(s*x,-t,z) for (x,z),t in zip(E,T)]; l.append(mesh('b',V,[tuple(range(m)),tuple(range(2*m-1,m-1,-1))]+[(i,i+m,(i+1)%m+m,(i+1)%m) for i in range(m)],st,False))
    for o in l: o.parent=e
    e.location=at; e.rotation_euler=rot; e.scale=(k,)*3
def sweep(cx,cz,r,a0,a1,mat,w=.030,y=.10): n=22; rod([(cx+r*math.cos(a0+(a1-a0)*i/n),y,cz+r*math.sin(a0+(a1-a0)*i/n)) for i in range(n+1)],w,mat)
ONLY=sys.argv[-1] if sys.argv[-1].startswith('sk_') else ''
def done(n,e=1.): cam(); shoot(f'{OUT}/{n}.png',512,512,100,96,e,True)
def start(): wipe(); return mats()
if ONLY in('','sk_hook'):
    start(); st=steel('st',(.72,.75,.80)); a=Vector((-.52,0,.50)); d=Vector((.62,0,-.66)).normalized(); s=Vector((d.z,0,-d.x))
    for i in range(5): ring(a+d*(.155*i),d,(s if i%2 else Vector((0,1,0))*1.),st)
    c=a+d*.78; H=[tuple(c)]+[tuple(c+d*.20+(d*math.cos(t)*-1+s*math.sin(t)*-1)*.0) for t in(0,)]
    o=c+d*.34; H=[tuple(c-d*.02),tuple(c+d*.10)]+[tuple(o+d*.24*math.sin(t)+s*.24*-math.cos(t)*-1) for t in [q*math.pi*1.25/12-.35 for q in range(13)]]; rod(H,.046,gold()); done('sk_hook')
if ONLY in('','sk_axes'):
    bark,cut_,cord,iron=start(); axe((.05,0,.0),(0,.62,0),1.12,cut_,steel('st',(.80,.84,.90))); g=glow('g',(.12,.42,1.),.7)
    for r,w in((.66,.022),(.57,.014)): sweep(0,0,r,2.5,4.2,g,w); sweep(0,0,r,-.64,1.06,g,w)
    done('sk_axes')
if ONLY in('','sk_whirl'):
    bark,cut_,cord,iron=start(); st=steel('st',(.80,.84,.90)); axe((-.16,0,-.10),(0,-.80,0),.92,cut_,st); axe((.16,-.06,-.10),(0,.80,0),.92,cut_,st); g=glow('g',(1.,.30,.03),.7)
    for r,w in((.68,.026),(.58,.016)): sweep(0,.0,r,3.45,5.95,g,w); sweep(0,.0,r,.45,2.7,g,w*.8)
    done('sk_whirl')
if ONLY in('','sk_toss'):
    start(); import rt
    o=rt.soldier('light',0,'hit',5,False); o.scale=(.60,)*3; o.rotation_euler=(.25,1.05,-.5); o.location=(-.30,0,-.02); m_=o.modifiers.new('w','WELD'); m_.merge_threshold=.0006; m_=o.modifiers.new('s','SUBSURF'); m_.levels=m_.render_levels=1
    g=glow('g',(1.,.45,.05),.7); P=[(-.62+1.16*t,.12,-.56+1.30*t-1.05*t*t) for t in [q/20 for q in range(17)]]; rod(P,.030,g); rod([(p[0]+.10,p[1],p[2]-.12) for p in P[:15]],.016,g); done('sk_toss')
