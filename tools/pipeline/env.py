"""Environment kit: leaf card atlas, trees, bushes, grass, decimated rocks, castle wall. Units: 1 = one board cell. Godot axes via glTF."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
OUT=sys.argv[sys.argv.index('--')+1]; os.makedirs(OUT,exist_ok=True); rng=np.random.default_rng(7)
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
def export(objs,name):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]; bpy.context.view_layer.objects.active=objs[0]
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/{name}.glb',use_selection=True,export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_tangents=True,export_yup=True); print('EXPORTED',name,[len(o.data.polygons) for o in objs])
# ---------- leaf atlas: 2x2 clusters rendered from modelled leaves
def atlas():
    reset(); sc=bpy.context.scene; mats=[]
    for c in((.115,.215,.035),(.16,.27,.05),(.075,.155,.03),(.23,.30,.07)):
        m=bpy.data.materials.new('l'); m.use_nodes=True; b=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=.6; mats.append(m)
    V=[];F=[];K=[]
    for q in range(4):
        cx,cy=(q%2)*2-1,(q//2)*2-1
        if q<3: # leafy sprays
            for i in range((120,95,130)[q]):
                r=.80*rng.random()**.55; a=rng.random()*2*math.pi; x=cx+r*math.cos(a)*.98; y=cy+r*math.sin(a)*.98; L=(.30,.38,.27)[q]*(.7+.6*rng.random()); w=L*(.24,.20,.30)[q]; d=a+rng.normal()*.8; R=rz(d)@ry(rng.normal()*.5)@rx(rng.normal()*.6); z=rng.random()*.5*(1-r); o=len(V)
                for p in((0,0,0),(L*.35,w,.02),(L*.75,w*.7,.0),(L,0,-.03),(L*.75,-w*.7,0),(L*.35,-w,.02),(L*.5,0,-.02)): V.append(np.array([x,y,z])+R@np.array(p))
                for a_,b_ in((0,1),(1,2),(2,3),(3,4),(4,5),(5,0)): F.append((o+a_,o+b_,o+6)); K.append(int(rng.integers(0,4)))
        else: # grass tuft
            for i in range(95):
                x=cx+rng.normal()*.22; h=.75+.85*rng.random(); b=rng.normal()*.45; w=.020+.014*rng.random(); o=len(V)
                for k in range(4): t=k/3; V+= [np.array([x+b*t*t-w*(1-t),cy-.95+h*t,i*.003]),np.array([x+b*t*t+w*(1-t),cy-.95+h*t,i*.003+.01])]
                for k in range(3): F.append((o+2*k,o+2*k+1,o+2*k+3,o+2*k+2)); K.append(i%4)
    o=to_obj(Part(V,F,'x')); [o.data.materials.append(m) for m in mats]; o.data.polygons.foreach_set('material_index',K)
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera=c; c.data.type='ORTHO'; c.data.ortho_scale=4; c.location=(0,0,5)
    l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=2.2; l.rotation_euler=(.5,-.4,0); sc.collection.objects.link(l); w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.75
    sc.render.engine='CYCLES'; sc.cycles.samples=32; sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'; sc.render.resolution_x=sc.render.resolution_y=1024; sc.render.image_settings.color_mode='RGBA'; sc.render.filepath=OUT+'/leaf_atlas.png'; bpy.ops.render.render(write_still=True); print('EXPORTED atlas')
def cards(centres,radii,n,size,tiles,flat=.0):
    """Leaf cards on blobs. Normals point away from the blob so lighting reads as one volume; colour R = occlusion, G = sway."""
    V=[];F=[];U=[];N=[];C=[]; cs=np.array(centres); mid=cs.mean(0)
    for c,r in zip(cs,radii):
        for i in range(n):
            d=nrm(rng.normal(size=3)); d[2]=abs(d[2])*.9-.25 if rng.random()<.8 else d[2]; d=nrm(d); p=c+d*r*(.72+.3*rng.random()); nn=nrm(d+rng.normal(size=3)*.35); R=frame(nn,rng.normal(size=3)); s=size*(.7+.6*rng.random()); t=tiles[rng.integers(len(tiles))]; o=len(V); on=nrm((p-mid)*[1,1,1.1]+(p-c)*.9); ao=np.clip(.12+.88*(p[2]-cs[:,2].min()+r*.4)/(np.ptp(cs[:,2])+r*1.2),.3,1)*(.8+.2*rng.random())
            for a,b in((-1,-1),(1,-1),(1,1),(-1,1)): V.append(p+R@np.array([a*s,b*s,-.18*s*(a*a+b*b-1)])); U.append(((t%2+(a+1)/2*.96+.02)/2,(t//2+(b+1)/2*.96+.02)/2)); N.append(on); C.append((ao,np.clip((p[2])/2,0,1),rng.random()*.0+.5,1))
            F.append((o,o+1,o+2,o+3))
    return V,F,U,N,C
def cardobj(name,V,F,U,N,C):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in V],[],F); uv=me.uv_layers.new(name='u'); ca=me.color_attributes.new('Col','FLOAT_COLOR','CORNER')
    vi=[l.vertex_index for l in me.loops]; uv.data.foreach_set('uv',np.array([U[i] for i in vi]).ravel()); ca.data.foreach_set('color',np.array([C[i] for i in vi],float).ravel()); me.polygons.foreach_set('use_smooth',[True]*len(F)); me.normals_split_custom_set_from_vertices([tuple(n) for n in N]); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def trees():
    reset(); obs=[]
    for k in range(3):
        h=1.5+.35*k; bl=[(0,0,h+.65)]; rd=[.72]
        for i in range(5): a=i*1.2566+k; bl.append((.62*math.cos(a),.62*math.sin(a),h+.25+.28*rng.random())); rd.append(.46+.14*rng.random())
        obs.append(cardobj(f'tree{k}_leaf',*cards(bl,rd,44,.36,(0,2)))); pth=[(0,0,-.1),(.03,.02,h*.35),(-.02,.05,h*.7),(0,0,h+.4)]; t=mod(tube(pth,[.17,.115,.10,.05],'b',8),('SUBSURF',dict(levels=1))); o=to_obj(t,f'tree{k}_bark'); 
        uv=o.data.uv_layers.new(name='u'); [setattr(uv.data[l],'uv',(math.atan2(*(o.data.vertices[o.data.loops[l].vertex_index].co.xy))/2/math.pi*2,o.data.vertices[o.data.loops[l].vertex_index].co.z*1.2)) for p in o.data.polygons for l in p.loop_indices]; o.data.polygons.foreach_set('use_smooth',[True]*len(o.data.polygons)); obs.append(o)
    for k in range(2): obs.append(cardobj(f'bush{k}',*cards([(0,0,.16),(.24,.08,.10),(-.2,.12,.08)],[.27,.20,.2],20,.21,(2,0) if k else (1,2))))
    V=[];F=[];U=[];N=[];C=[]
    for i in range(3):
        a=i*math.pi/3; o=len(V)
        for x,z in((-1,0),(1,0),(1,1),(-1,1)): V.append((x*.17*math.cos(a),x*.17*math.sin(a),z*.26)); U.append(((1+(x+1)/2*.96+.02)/2,(1+z*.96+.02)/2)); N.append((0,0,1)); C.append((.6+.4*z,z,.5,1))
        F.append((o,o+1,o+2,o+3))
    obs.append(cardobj('grass',V,F,U,N,C)); export(obs,'foliage')
def rocks():
    E=SRC+'environments/'; done=[]
    for src,n,size in(('namaqualand_boulder_02',900,1.),('boulder_01',900,1.),('rock_moss_set_01',420,.6),('dead_tree_trunk',900,1.5)):
        reset(); bpy.ops.import_scene.gltf(filepath=f'{E}{src}/{src}_1k.gltf'); obs=[]
        for i,o in enumerate([o for o in bpy.data.objects if o.type=='MESH']):
            o.data.materials.clear(); bpy.context.view_layer.objects.active=o; m=o.modifiers.new('d','DECIMATE'); m.ratio=n/sum(len(p.vertices)-2 for p in o.data.polygons); d=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(d)); V=np.array([o.matrix_world@v.co for v in me.vertices]); V-=[*((V.max(0)+V.min(0))/2)[:2],V[:,2].min()]; V*=size/np.ptp(V[:,:2],0).max(); me.vertices.foreach_set('co',V.ravel()); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.update(); q=bpy.data.objects.new(f'{src}_{i}',me); bpy.context.scene.collection.objects.link(q); obs.append(q)
        export(obs,src)
        import shutil
        for t in('diff','nor_gl'):
            f=f'{E}{src}/textures/{src}_{t}_1k.jpg'; shutil.copy(f,f'{OUT}/{src}_{t}.jpg')
def castle():
    """Gate wall at the near edge. Blender Y+ = Godot -Z; wall top seen from above. Stone colour comes from a triplanar material."""
    reset(); sc=bpy.context.scene; S=[];W=[];M=[];H=[];L=[];GS=[];GW=[];GI=[];GD=[]
    def box(c,s,l,bev=.03): 
        x=[(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]; p=Part([np.array(q)*np.array(s)/2+np.array(c) for q in x],[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],'s'); l.append(mod(p,('BEVEL',dict(width=bev,segments=2))))
    # Body, then two parapets with a paved walk between them. The outer one (towards the enemy) is the taller.
    F_=[]; yo,yi,top=-.40,-1.62,.84
    box((0,(yo+yi)/2,.30),(9,yo-yi+.22,1.02),S)
    for y,h,w in((yo,.15,.20),(yi,.12,.17)): box((0,y,top+h/2),(9,w,h),S); box((0,y+(.12 if y==yo else -.11),top-.05),(9,.07,.07),S,.02)
    for i in range(-9,10):
        x=i*.46+rng.normal()*.01
        if abs(x)<4.3: box((x,yo,top+.27),(.27,.20,.26),S,.035); box((x,yo,top+.415),(.31,.24,.045),S,.015)
    for i in range(-7,8):
        x=i*.60+rng.normal()*.012; box((x,yi,top+.195),(.34,.17,.17),S,.03); box((x,yi,top+.292),(.38,.21,.04),S,.015)
    y=yo-.13; r=0 # paving: rows of uneven slabs
    while y>yi+.16:
        d=(yo-yi-.24)/4; x=-4.4+(r%2)*.2
        while x<4.4: w=rng.uniform(.34,.58); box((x+w/2,y-d/2,top+rng.uniform(-.004,.014)),(w-.022,d-.022,.05),F_,.012); x+=w
        y-=d; r+=1
    for sx in(-1,1): # stairs down to the yard, braces, barrels, spear rack
        for k in range(6): box((sx*(1.35+k*.13),yi-.26,top-.07-k*.13),(.13,.30,.10),S,.015)
        for bx,by,bs in((2.02,-.63,.105),(1.80,-.60,.09)):
            t=rev([(.80*bs,0),(bs,.10),(bs*1.02,.16),(.80*bs,.27),(.02,.27)],'m',14); t.V+=[sx*bx,by,top+.02]; M.append(t)
        for k in range(5): # spears leaning on a rail: shaft, socket, leaf blade
            u=np.array([0,.085,.59]); u/=np.linalg.norm(u); a=np.array([sx*(.62+k*.085),-.60,top+.03]); at=lambda d: tuple(a+u*d); g=.58+.03*((k*7)%3)
            M.append(tube([at(0),at(g)],[.012,.010],'m',6)); H.append(tube([at(g-.03),at(g+.03),at(g+.05),at(g+.10),at(g+.19)],[.015,.012,.013,.030,.002],'m',6))
        box((sx*.79,-.545,top+.36),(.50,.035,.035),M,.006)
    for sx in(-1,1):
        x=sx*3.05; t=rev([(.80,-.2),(.76,.9),(.74,1.25),(.84,1.33),(.88,1.40),(.88,1.55),(.70,1.55),(.70,1.42),(.02,1.42)],'s',28,sharp=35); t.V*=[1.12,1.12,1]; t.V+=[x,-.98,0]; S.append(t)
        for i in range(10): a=2*math.pi*(i+.5)/10; q=[]; box((0,0,0),(.26,.17,.26),q,.03); q[0].mv(rz(a)); q[0].V+=[x+.885*math.cos(a+math.pi/2),-.98+.885*math.sin(a+math.pi/2),1.66]; S+=q
        r=rev([(.60,1.42),(.62,1.62),(.60,1.64),(.04,2.25),(.01,2.27)],'s',16,sharp=30); r.V+=[x,-.98,0]; W.append(r); M.append(tube([(x,-.98,2.2),(x,-.98,2.65)],[.02,.012],'m',6))
        f=Part([(x,-.98,2.62),(x,-.98,2.38),(x+.42*1,-1.02,2.56),(x+.40*1,-.96,2.40)],[(0,1,3,2)],'w'); L.append(mod(f,('SOLIDIFY',dict(thickness=.01))))
    # gatehouse on the outer face, shown only to an attacker: piers, arch, two leaves of planks with straps, studs and rings
    hw,sp,rise=.60,.80,.30; arch=lambda x: sp+rise*math.sqrt(max(0,1-(x/hw)**2))
    box((0,-.37,1.06),(1.7,.32,.52),GS)
    for sx in(-1,1):
        z=.0
        for k in range(7): h=.19; wd=.34+(.05 if k%2 else 0); box((sx*(hw+.17),-.17,z+h/2+.02),(wd,.34,h-.012),GS,.022); z+=h
        box((sx*(hw+.17),-.17,1.39),(.46,.42,.07),GS,.02); box((sx*(hw+.17),-.17,1.53),(.30,.30,.22),GS,.03)
        for bx in(.0,): GI.append(tube([(sx*.13,-.105,.62),(sx*.13,-.085,.62)],[.030,.022],'m',8)); r_=rev([(.050,-.008),(.062,0),(.050,.008)],'m',14); r_.mv(rx(math.pi/2)); r_.V+=[sx*.13,-.085,.565]; GI.append(r_)
        for zb in(.36,.62,.88):
            x1=hw*(1 if zb<sp else math.sqrt(max(0,1-((zb-sp)/rise)**2)))-.02; box((sx*(x1+.03)/2,-.115,zb),(x1-.03,.022,.055),GI,.006)
            for j in range(4): e=ell((sx*(.08+(x1-.12)*j/3),-.102,zb),(.017,.012,.017),'m',6,4); GI.append(e)
    for k in range(9): # wedge stones of the arch
        a=math.pi*(k+.5)/9; q=[]; box((0,0,0),(.20,.26,.17),q,.02); q[0].mv(ry(-(a-math.pi/2))); q[0].V+=[(hw+.05)*math.cos(a),-.13,sp+(rise+.07)*math.sin(a)]; GS+=q
    for k in range(-1,2): box((k*.34,-.30,1.45),(.22,.24,.26),GS,.03)
    box((0,-.27,1.335),(1.35,.36,.06),GS,.015)
    box((0,-.196,.55),(2*hw,.014,1.10),GD,.002) # darkness behind the planks
    for k in range(12): # planks, cut to the arch, no two quite level
        w=2*hw/12; x=-hw+w*(k+.5); t=arch(abs(x)-w*.3); box((x,-.150+rng.uniform(-.006,.006),(t+.0)/2),(w-.010,.05,t),GW,.008)
    obs=[]
    for n,l in(('stone',S),('floor',F_),('roof',W),('trim',M),('iron',H),('flag',L),('gate_stone',GS),('gate_wood',GW),('gate_iron',GI),('gate_dark',GD)):
        V=[];F=[]
        for p in l: o=len(V); V+=list(p.V); F+=[tuple(i+o for i in f) for f in p.F]
        ob=to_obj(Part(V,F,'s'),n); bm=bmesh.new(); bm.from_mesh(ob.data); 
        for e in bm.edges:
            if len(e.link_faces)==2: e.smooth=e.calc_face_angle(0)<.6
        for f in bm.faces: f.smooth=True
        bm.to_mesh(ob.data); bm.free(); obs.append(ob)
    # vertex occlusion
    sc.render.engine='CYCLES'; sc.cycles.samples=32; w=bpy.data.worlds.new('w'); sc.world=w
    for ob in obs:
        for o in obs: o.hide_render=o.name.startswith('gate') and not ob.name.startswith('gate') # a defender never sees the gatehouse, nor its shade
        ob.data.color_attributes.new('Col','FLOAT_COLOR','POINT'); ob.data.color_attributes.active_color_index=0; ob.data.materials.append(bpy.data.materials.new('x')); bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active=ob; bpy.ops.object.bake(type='AO',target='VERTEX_COLORS')
    export(obs,'castle')
def fort():
    """Side walls and houses of the stone fort. A wall module is 4 long (Y), its inner face lies at x = 0 and it goes back to x = 1.3."""
    reset(); G={}
    def box(g,c,s,bev=.03,rz_=0.):
        x=np.array([(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)])*np.array(s)/2; p=mod(Part(x,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],'s'),('BEVEL',dict(width=bev,segments=2)))
        if rz_: p.mv(rz(rz_))
        p.V+=np.array(c); G.setdefault(g,[]).append(p); return p
    def add(g,p,c): p.V+=np.array(c); G.setdefault(g,[]).append(p)
    for v in 'ab':
        s=v+'_stone'; box(s,(.68,0,.52),(1.24,4.0,1.10)); box(s,(.03,0,.12),(.16,4.0,.26),.04); box(s,(.02,0,1.02),(.14,4.0,.09),.03)
        for y in (-1.98,0): box(s,(-.10,y,.45),(.30,.34,.92),.05); box(s,(-.04,y,.98),(.22,.40,.16),.04)
        for k in range(8): y=-1.75+k*.5+rng.normal()*.012; box(s,(.12,y,1.22),(.22,.28,.32),.035); box(s,(.12,y,1.39),(.27,.32,.05),.015)
        box(s,(1.20,0,1.18),(.16,4.0,.22)); y=-2.0
        while y<1.95: w=rng.uniform(.34,.6); [box(v+'_floor',(x,y+w/2,1.08+rng.uniform(-.004,.012)),(.40,w-.02,.05),.012) for x in(.46,.88)]; y+=w
    for y in(-1.0,1.0): box('a_dark',(-.012,y,.62),(.06,.07,.40),.005); box('a_stone',(-.02,y,.38),(.10,.26,.06),.015); box('a_stone',(-.02,y,.86),(.10,.26,.06),.015)
    # variant b: a studded door under an arch, with stores beside it
    n=9
    for i in range(n): a=math.pi*i/(n-1); q=box('b_stone',(0,0,0),(.16,.17,.20),.03); q.V=(q.V@rx(a-math.pi/2).T); q.V+=[-.03,1.0-.43*math.cos(a),.50+.43*math.sin(a)]
    for yy in(.60,1.40): box('b_stone',(-.03,yy,.24),(.16,.18,.52),.03)
    box('b_dark',(-.004,1.0,.42),(.05,.72,.92),.01)
    for k in range(5): box('b_wood',(-.035,.72+k*.14,.40),(.05,.128,.80),.01)
    for z in(.20,.62): box('b_iron',(-.068,1.0,z),(.02,.68,.05),.006)
    for (x,y,h,r) in((-.30,-.55,.30,.125),(-.34,-.86,.27,.115),(-.62,-.70,.26,.11)):
        t=rev([(.80*r,0),(r,h*.3),(r*1.03,h*.5),(r,h*.7),(.80*r,h),(.02,h)],'m',14); add('b_wood',t,(x,y,0)); 
        for z in(.2,.8): add('b_iron',rev([(r*.93,-.012),(r*.98,-.012),(r*.98,.012),(r*.93,.012)],'m',14),(x,y,h*z))
    box('b_wood',(-.27,-1.32,.13),(.30,.32,.26),.015,.2); box('b_wood',(-.27,-1.32,.35),(.22,.24,.18),.012,-.3)
    for v,y in(('a',0.0),('b',-1.98)): # iron torch holders on the buttresses
        add(v+'_iron',tube([(-.24,y,.58),(-.34,y,.66),(-.36,y,.74)],[.018,.016,.016],'m',6),(0,0,0)); add(v+'_iron',rev([(.02,0),(.05,.02),(.062,.09),(.05,.09),(.03,.04)],'m',10),(-.36,y,.74)); add(v+'_wood',tube([(-.36,y,.66),(-.36,y,.86)],[.018,.024],'m',6),(0,0,0))
    for (hx,hy) in ((2.0,2.6),):
        box('h_stone',(0,0,.8),(hx,hy,1.6)); 
        P=Part([(-hx/2-.2,-hy/2-.2,1.55),(hx/2+.2,-hy/2-.2,1.55),(hx/2+.2,hy/2+.2,1.55),(-hx/2-.2,hy/2+.2,1.55),(0,-hy/2-.2,2.75),(0,hy/2+.2,2.75)],[(0,3,5,4),(1,4,5,2),(0,4,1),(3,2,5),(0,1,2,3)],'r'); G.setdefault('h_roof',[]).append(P)
        for k in range(9): y=-hy/2-.15+k*(hy+.3)/8; [G['h_roof'].append(tube([(sx*(hx/2+.22),y,1.55),(0,y,2.80)],[.045,.045],'r',5)) for sx in(-1,1)]
        box('h_stone',(.5,.6,2.6),(.34,.34,.9)); [box('h_wood',(-hx/2-.02,y,.95),(.08,.42,.5),.01) for y in(-.7,.5)]
    V=[];F=[]; nu,nv=6,9 # hanging banner, one side of the wall
    for j in range(nv):
        for i in range(nu): t=j/(nv-1); u=i/(nu-1)*2-1; V.append((-.10-.035*math.sin(u*4+t*3)*t,u*.24,.98-.78*t-(0 if j<nv-1 else .10*(1-abs(u)))))
    for j in range(nv-1):
        for i in range(nu-1): a=j*nu+i; F.append((a,a+1,a+nu+1,a+nu))
    G['banner']=[mod(Part(V,F,'c'),('SOLIDIFY',dict(thickness=.012)))]; box('a_wood',(-.10,1.0-1.0+1.0,1.0),(.03,.60,.03),.006)
    obs=[]
    for n_,l in G.items():
        V=[];F=[]
        for p in l: o=len(V); V+=list(p.V); F+=[tuple(i+o for i in f) for f in p.F]
        ob=to_obj(Part(V,F,'s'),n_); bm=bmesh.new(); bm.from_mesh(ob.data)
        for e in bm.edges:
            if len(e.link_faces)==2: e.smooth=e.calc_face_angle(0)<.6
        for f in bm.faces: f.smooth=True
        bm.to_mesh(ob.data); bm.free(); obs.append(ob); print(n_,sum(len(f)-2 for f in F))
    export(obs,'fort')
def catapult():
    """Stone thrower. 'base_*' stays on the ground, 'arm_*' turns round the axle at the origin of its own object (0, 0, .46)."""
    reset(); G={'base_wood':[],'base_iron':[],'arm_wood':[],'arm_iron':[],'arm_rope':[],'arm_stone':[]}
    def box(c,s,l,bev=.012,rx_=0):
        x=np.array([(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)])*np.array(s)/2; p=mod(Part(x,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],'s'),('BEVEL',dict(width=bev,segments=2))); p.mv(rx(rx_)); p.V+=np.array(c); G[l].append(p)
    for sx in(-1,1):
        box((sx*.27,0,.17),(.085,1.12,.095),'base_wood'); box((sx*.27,.02,.40),(.075,.085,.42),'base_wood'); box((sx*.27,-.19,.36),(.055,.42,.055),'base_wood',.01,math.radians(48)); box((sx*.27,.23,.36),(.055,.42,.055),'base_wood',.01,math.radians(-48)); box((sx*.27,.02,.56),(.10,.13,.07),'base_iron',.01)
        for y in(-.40,.40):
            w=rev([(.02,-.045),(.05,-.050),(.055,-.030),(.135,-.026),(.140,-.034),(.178,-.034),(.182,0),(.178,.034),(.140,.034),(.135,.026),(.055,.030),(.05,.050),(.02,.045)],'s',20,sharp=30); w.mv(ry(math.pi/2)); w.V+=[sx*.375,y,.182]; G['base_wood'].append(w)
            t=rev([(.176,-.037),(.190,-.037),(.190,.037),(.176,.037)],'s',20); t.mv(ry(math.pi/2)); t.V+=[sx*.375,y,.182]; G['base_iron'].append(t); h=ell((sx*.435,y,.182),(.030,.040,.040),'s',8,6); G['base_iron'].append(h)
    for y in(-.47,-.16,.18,.47): box((0,y,.19),(.56,.075,.06),'base_wood')
    box((0,-.10,.60),(.62,.085,.085),'base_wood'); box((0,-.10,.60),(.16,.11,.11),'base_iron'); G['base_wood'].append(tube([(-.33,.02,.46),(.33,.02,.46)],[.035]*2,'s',10,up=(0,0,1)))
    for k in range(7): G['arm_rope'].append(rev([(.052,-.018),(.066,0),(.052,.018)],'s',14).mv(ry(math.pi/2))); G['arm_rope'][-1].V+=[(k-3)*.042,0,0]
    a=tube([(0,-.16,0),(0,.25,0),(0,.80,0)],[.046,.042,.032],'s',8,up=(0,0,1)); G['arm_wood'].append(a)
    for y in(.18,.42,.62): t=tube([(0,y-.02,0),(0,y+.02,0)],[.049,.048],'s',8,up=(0,0,1)); G['arm_iron'].append(t)
    c=rev([(.0008,-.055),(.09,-.045),(.135,.005),(.140,.045),(.120,.045),(.105,.012),(.0008,-.02)],'s',16); c.V+=[0,.88,.02]; G['arm_wood'].append(c); st=ell((0,.88,.075),(.092,.095,.088),'s',9,7); st.V+=rng.normal(size=st.V.shape)*.006; G['arm_stone'].append(st)
    obs=[]
    for n,l in G.items():
        V=[];F=[]
        for p in l: o=len(V); V+=list(p.V); F+=[tuple(i+o for i in f) for f in p.F]
        ob=to_obj(Part(V,F,'s'),n); bm=bmesh.new(); bm.from_mesh(ob.data)
        for e in bm.edges:
            if len(e.link_faces)==2: e.smooth=e.calc_face_angle(0)<.6
        for f in bm.faces: f.smooth=True
        bm.to_mesh(ob.data); bm.free(); obs.append(ob); print(n,sum(len(f)-2 for f in F))
    export(obs,'catapult')
for f in sys.argv[sys.argv.index('--')+2:] or ['atlas','trees','rocks','castle','catapult','fort']: globals()[f]()
