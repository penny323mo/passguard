"""What a squad of nine may become: four pictures for medals. blender -b --factory-startup --python ways.py -- <units dir> <out dir>"""
import sys,os; D=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,D)
src_=open(D+'/soils.py').read(); exec(src_[src_.index('src_='):src_.index('def flat')])
def steel(n='steel',t=(.62,.64,.68)): m=plain(n,t,.30); m.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value=.85; return m
def gold(): m=plain('gold',(.80,.50,.16),.28); m.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value=1.; return m
def arrow(a,b,mats_,burn=False): # head at b
    a=Vector(a); b=Vector(b); d=(b-a).normalized(); s=d.cross(Vector((0,-1,0))).normalized(); u=Vector((0,-1,0)); bark,st,fe=mats_
    v,f=pole(tuple(a),tuple(b),.020,16,.01,.01); mesh('sh',v,f,bark); V=[]
    h=b+d*.24; V=[tuple(h),tuple(b+s*.085-d*.03),tuple(b+u*.035),tuple(b-s*.085-d*.03),tuple(b-u*.035),tuple(b-d*.02)]; o=mesh('hd',V,[(0,1,2),(0,2,3),(0,3,4),(0,4,1),(5,2,1),(5,3,2),(5,4,3),(5,1,4)],st,False)
    for q in(-1,1): p=[a+d*.03+s*q*.02,a+d*.0+s*q*.12,a+d*.22+s*q*.10,a+d*.32+s*q*.02]; mesh('fl',[tuple(x+u*.01) for x in p]+[tuple(x-u*.01) for x in p],[(0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3)],fe,False)
def cam(k=1.): stage((-.5,-4.4,1.0),(0,0,.0),21,1.15*k,1.2)
wipe(); bark,cut_,cord,iron=mats(); m=(cut_,steel(),plain('fe',(.10,.24,.55),.7))
for k in(-1,0,1): arrow((k*.10-.30,.04*k,-.52),(k*.34+.16,.04*k,.36-abs(k)*.10),m)
cam(); shoot(f'{OUT}/way_swift.png',512,512,100,96,1.,True)
wipe(); bark,cut_,cord,iron=mats(); m=(cut_,steel(),plain('fe',(.45,.06,.03),.7)); arrow((-.44,0,-.52),(.20,0,.26),m)
fm=plain('ember',(.5,.05,.0),.9); b_=fm.node_tree.nodes['Principled BSDF']; b_.inputs['Emission Color'].default_value=(1.,.10,.0,1); b_.inputs['Emission Strength'].default_value=.45
fy=plain('core',(.7,.28,.02),.9); b_=fy.node_tree.nodes['Principled BSDF']; b_.inputs['Emission Color'].default_value=(1.,.38,.02,1); b_.inputs['Emission Strength'].default_value=.75
def tongue(x,z,h,r,lean,mat,y): # a flame: a drop drawn up to a bent point
    n=24;V=[];F=[];K=14
    for j in range(K+1):
        t=j/K; w=r*math.sin(math.pi*min(1,t**.62))*(1-.25*t)+.001; cx=x+lean*t*t+.03*math.sin(t*7+x*9)
        for i in range(n): a=i*math.tau/n; V.append((cx+w*math.cos(a),y+w*.5*math.sin(a),z+h*t))
    for j in range(K): F+=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for i in range(n)]
    mesh('t',V,F,mat)
for x,z,h,r,l in((.10,.02,.62,.15,-.10),(.24,.06,.72,.17,.03),(.36,.08,.52,.12,.10),(.0,-.04,.40,.09,-.10)): tongue(x,z,h,r,l,fm,.10); tongue(x,z+.04,h*.62,r*.55,l*.5,fy,-.02)
cam(); shoot(f'{OUT}/way_fire.png',512,512,100,96,.6,True)
def shield(at,k,face,rim,boss,rz=0.):
    P=[(-.40,.50),(0,.56),(.40,.50),(.40,.0),(.30,-.34),(0,-.62),(-.30,-.34),(-.40,.0)]; n=26; V=[];F=[]
    def edge(z): return .40 if z>-.05 else .40*math.sqrt(max(0.,1-((z+.05)/-.57)**2)) if z>-.62 else 0
    for j in range(n+1):
        z=-.615+1.12*j/n
        for i in range(n+1): u=2*i/n-1; x=u*edge(z); V.append((x,-.16+.42*x*x*1.4,z+.05*(1-u*u)*(j/n)))
    F=[(j*(n+1)+i,j*(n+1)+i+1,(j+1)*(n+1)+i+1,(j+1)*(n+1)+i) for j in range(n) for i in range(n)]; o=mesh('sf',V,F,face); o.modifiers.new('s','SOLIDIFY').thickness=.03
    ring=[j*(n+1) for j in range(n+1)]+[n*(n+1)+i for i in range(1,n+1)]+[j*(n+1)+n for j in range(n-1,-1,-1)]; c=bpy.data.curves.new('r','CURVE'); c.dimensions='3D'; c.bevel_depth=.034; sp=c.splines.new('POLY'); sp.points.add(len(ring)-1); sp.use_cyclic_u=True
    for q,i in enumerate(ring): sp.points[q].co=(*V[i],1)
    r=bpy.data.objects.new('r',c); c.materials.append(rim); col.objects.link(r); l=[o,r]
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.12,location=(0,-.17,.05),segments=48,ring_count=24); bs=bpy.context.object; bs.data.materials.append(boss); [setattr(p,'use_smooth',True) for p in bs.data.polygons]; l.append(bs)
    for a,b in(((0,-.175,-.50),(0,-.175,.48)),((-.36,-.115,.05),(0,-.185,.05)),((0,-.185,.05),(.36,-.115,.05))): v,f=pole(a,b,.026,12,.01,.01); l.append(mesh('b',v,f,rim))
    e=bpy.data.objects.new('e',None); col.objects.link(e); e.location=at; e.scale=(k,)*3; e.rotation_euler=(0,0,rz)
    for o in l: o.parent=e
wipe(); shield((0,0,.02),1.12,plain('blue',(.03,.10,.36),.42),steel('rim',(.75,.76,.80)),gold()); cam(); shoot(f'{OUT}/way_wall.png',512,512,100,96,.9,True)
# two crossed blades
wipe(); st=steel('blade',(.85,.88,.94)); gd=gold(); lea=surface('grip','brown_leather',5.,(.5,.35,.3),1.)
for q in(-1,1):
    d=Vector((q*.62,0,.80)).normalized(); s=Vector((d.z,0,-d.x)); u=Vector((0,-1,0))*1.; c0=Vector((-q*.30,-.05*q,-.36)); L=.98
    pr=[c0+d*0,c0+d*L*.86,c0+d*L]; V=[]
    for p,w in((pr[0],.062),(pr[1],.050),(pr[2],.002)): V+=[tuple(p+s*w),tuple(p+u*.022*(w>.01)),tuple(p-s*w),tuple(p-u*.022*(w>.01))]
    mesh('bl',V,[(j*4+i,j*4+(i+1)%4,(j+1)*4+(i+1)%4,(j+1)*4+i) for j in range(2) for i in range(4)]+[(3,2,1,0)],st,False)
    v,f=pole(tuple(c0-s*.17),tuple(c0+s*.17),.034,16,.01,.01); mesh('g',v,f,gd); v,f=pole(tuple(c0),tuple(c0-d*.24),.032,16,.01,.03); mesh('h',v,f,lea)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.052,location=tuple(c0-d*.27)); o=bpy.context.object; o.data.materials.append(gd); [setattr(p,'use_smooth',True) for p in o.data.polygons]
cam(); shoot(f'{OUT}/way_blade.png',512,512,100,96,1.,True); print('DONE')
