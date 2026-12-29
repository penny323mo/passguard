"""The four landmarks of the strategy mode: arrow tower, market, foundry, drill yard. blender -b --factory-startup --python landmarks.py -- <units dir> <out dir>
Parts are named <thing>_<material>. x across, y towards the enemy, z up."""
import sys,os; D=os.path.dirname(os.path.abspath(__file__)); src=open(D+'/spoils.py').read(); exec(src[:src.index('def grain')].replace('segments=2','segments=1')); OUT=sys.argv[-1]
def ring(P,r,z,h,n,d=.10,k=.0): # a course of dressed stones
    for i in range(n): a=(i+k)*math.tau/n; w=math.tau*r/n*.965; P.add(*box(w,d,h*.95,min(.012,h*.2),.0022),at(r*math.cos(a),r*math.sin(a),z+h/2,R.gauss(0,.012),0,a+math.pi/2))
def tiles(P,r0,r1,z0,z1,n,rows,sq=1.): # overlapping roof tiles on a cone
    for j in range(rows):
        t=j/rows; r=r0+(r1-r0)*t; z=z0+(z1-z0)*t; s=math.atan2(z1-z0,r0-r1); L=math.hypot(z1-z0,r0-r1)/rows*1.35; m=max(5,int(n*(r/r0)+2))
        for i in range(m): a=(i+.5*(j%2))*math.tau/m; P.add(*box(math.tau*r/m*.99,L,.018,.005,.002),at(r*math.cos(a),r*math.sin(a),z+.012,0,0,a-math.pi/2)@at(0,0,0,-s+math.pi if False else s*-1.,0,0))
def slope(P,x0,x1,y0,z0,y1,z1,nx,rows): # tiles on a flat slope, from the eaves (y0,z0) up to the ridge (y1,z1)
    s=math.atan2(z1-z0,y1-y0); L=math.hypot(z1-z0,y1-y0)/rows*1.35; w=(x1-x0)/nx
    for j in range(rows):
        t=(j+.5)/rows
        for i in range(nx): P.add(*box(w*.97,L,.018,.005,.002),at(x0+(i+.5+.25*(j%2)-.12)*w,y0+(y1-y0)*t,z0+(z1-z0)*t+.012,s+R.gauss(0,.02),R.gauss(0,.02),0))
def new(*k): return {q:Part() for q in k}
def tower():
    P=new('stone','wood','roof','iron')
    for j in range(11): ring(P['stone'],.34-.004*j if j else .37,.0+j*.095,.095,15,.10,.5*(j%2))
    P['wood'].add(*tube([(0,0,1.0),(0,0,1.06)],.46,24))
    for i in range(16): a=i*math.tau/16; P['wood'].add(*box(.05,.05,.36,.008,.002),at(.36*math.cos(a),.36*math.sin(a),.93,0,0,a)@at(.03,0,-.02,0,.5,0)); P['wood'].add(*box(.150,.030,.20,.006,.002),at(.445*math.cos(a),.445*math.sin(a),1.16,0,0,a+math.pi/2))
    for i in range(8): a=(i+.5)*math.tau/8; P['wood'].add(*box(.045,.045,.46,.006),at(.42*math.cos(a),.42*math.sin(a),1.28,0,0,a))
    tiles(P['roof'],.56,.03,1.46,2.02,26,8); P['iron'].add(*tube([(0,0,1.98),(0,0,2.05),(0,0,2.22)],lambda t:.03 if t<.6 else .003,8))
    for a in(-1.9,-1.2,-.5,2.2): P['iron'].add(*box(.045,.03,.17,.004),at(.385*math.cos(a),.385*math.sin(a),.62,0,0,a+math.pi/2))
    P['wood'].add(*box(.22,.05,.36,.01),at(0,-.385,.18)); return P
def crate(P,x,y,z,s,rz): m=at(x,y,z+s/2,0,0,rz); P['wood'].add(*box(s*.94,s*.94,s*.94,.004),m); [P['wood'].add(*box(*( (s*1.02,.022,.045) if q%2==0 else (.022,s*1.02,.045)),.004),m@at(*((0,(q-1)*s*.49,h*s*.45) if q%2==0 else ((q-2)*s*.49,0,h*s*.45)))) for q in range(4) for h in(-1,1)]
def market():
    P=new('wood','cloth','iron','rope','burlap','stone')
    for i in range(6):
        for j in range(5): P['stone'].add(*box(.225,.225,.05,.012,.003),at(-.58+i*.232+.02*(j%2),-.46+j*.232,.018,R.gauss(0,.02),R.gauss(0,.02),R.gauss(0,.03)))
    for x in(-.52,.52):
        for y,h in((-.38,.78),(.34,1.06)): P['wood'].add(*tube([(x,y,0),(x,y,h)],.024,8))
    P['wood'].add(*tube([(-.60,-.38,.78),(.60,-.38,.78)],.020,8)); P['wood'].add(*tube([(-.60,.34,1.06),(.60,.34,1.06)],.020,8))
    V=[];F=[];n=40;m=14 # an awning that sags between its poles, with a scalloped edge
    for sg in(1,-1):
        o=len(V)
        for j in range(m+1):
            for i in range(n+1): u=i/n*2-1; v=j/m; edge=max(0,(v-.86)/.14); V.append((u*.64,.36-.84*v*(.90 if v<.86 else .90)+(0),1.075-.30*min(v,.86)/.86-.07*(1-u*u)*math.sin(math.pi*min(1,v/.86))-edge*(.10+.035*abs(math.sin(u*math.pi*4)))+sg*.004))
        F+=[(o+j*(n+1)+i,o+j*(n+1)+i+1,o+(j+1)*(n+1)+i+1,o+(j+1)*(n+1)+i)[::-sg] for j in range(m) for i in range(n)]
    P['cloth'].add(V,F)
    for k in range(4): P['wood'].add(*box(1.04,.105,.030,.006,.002),at(0,-.44+.108*k,.40))
    for x in(-.46,0,.46): P['wood'].add(*box(.05,.36,.38,.008),at(x,-.28,.19))
    crate(P,.62,-.52,.04,.24,.3); crate(P,.60,-.50,.28,.19,-.2); crate(P,-.70,-.10,.04,.26,.1)
    for x,y,z,s in((-.34,-.27,.415,.9),(-.12,-.30,.415,.8),(-.66,-.46,.04,1.),(.36,.20,.04,1.05)): b,c=sack(.095*s,.23*s,x*9); P['burlap'].add(*b,at(x,y,z)); P['rope'].add(*c,at(x,y,z))
    for x in(.14,.27,.40): P['wood'].add(*tube([(x,-.30,.415),(x,-.30,.45),(x,-.30,.51),(x,-.30,.55)],lambda t:.052+.012*math.sin(math.pi*t),12)); P['iron'].add(*tube([(x,-.30,.45),(x,-.30,.465)],.066,12))
    return P
def foundry():
    P=new('stone','roof','wood','iron','ember')
    def wall(x0,y0,x1,y1,h):
        L=math.hypot(x1-x0,y1-y0); a=math.atan2(y1-y0,x1-x0); n=max(2,int(L/.17))
        for j in range(int(h/.10)):
            for i in range(n): t=(i+.5)/n; P['stone'].add(*box(L/n*.965,.11,.095,.012,.0022),at(x0+(x1-x0)*t,y0+(y1-y0)*t,.05+j*.10,R.gauss(0,.01),0,a))
    wall(-.58,.36,.58,.36,.6); wall(-.58,-.34,-.58,.36,.6); wall(.58,-.34,.58,.36,.6); wall(-.58,-.34,-.22,-.34,.6); wall(.26,-.34,.58,-.34,.6)
    P['wood'].add(*box(.60,.09,.09,.012),at(.02,-.35,.60)); slope(P['roof'],-.70,.70,-.50,.56,.02,.98,12,7); slope(P['roof'],-.70,.70,.54,.56,.02,.98,12,7); P['wood'].add(*tube([(-.72,.02,1.0),(.72,.02,1.0)],.028,8))
    for j in range(16): r=.17-.003*j; [P['stone'].add(*box(.155,.10,.095,.012,.002),at(.40+dx*r*.62,.16+dy*r*.62,.05+j*.10,0,0,rz)) for dx,dy,rz in((0,-1,0),(0,1,0),(-1,0,math.pi/2),(1,0,math.pi/2))]
    P['ember'].add(*box(.42,.30,.04,.01),at(.02,-.14,.10)); P['ember'].add(*box(.20,.20,.03,.01),at(.40,.16,1.52))
    P['wood'].add(*tube([(-.30,-.60,0),(-.30,-.60,.16)],.10,12)); P['iron'].add(*box(.26,.10,.07,.012),at(-.30,-.60,.24)); P['iron'].add(*box(.12,.08,.10,.012),at(-.30,-.60,.17)); P['iron'].add(*tube([(-.17,-.60,.25),(-.06,-.60,.262)],lambda t:.036*(1-t)+.004,8))
    for i in range(9): x=.50+.10*(i%3)-.05*(i//3%2); P['stone'].add(*(tube([(x+.02,-.66+.11*(i//3),.02),(x+.02,-.66+.11*(i//3),.05),(x+.02,-.66+.11*(i//3),.09),(x+.02,-.66+.11*(i//3),.11)],lambda t:.048*math.sin(math.pi*(.18+.64*t)),10)))
    return P
def drill():
    P=new('wood','burlap','rope','iron','cloth')
    for i in range(22): # palisade behind and at the sides
        t=i/21; x=-.72+1.44*min(1,max(0,(t-.18)/.64)); y=.46 if .18<=t<=.82 else (-.10+.56*(t/.18) if t<.18 else -.10+.56*((1-t)/.18)); h=.50+R.uniform(-.03,.04); P['wood'].add(*tube([(x,y,0),(x,y,h),(x+R.gauss(0,.004),y,h+.10)],lambda q:.038 if q<.9 else .003,8))
    for x,y in((-.40,-.02),(.38,.06)): # straw men on posts
        P['wood'].add(*tube([(x,y,0),(x,y,.80)],.022,8)); P['wood'].add(*tube([(x-.24,y,.56),(x+.24,y,.56)],.018,8)); b,c=sack(.105,.40,x); P['burlap'].add(*b,at(x,y,.28)); P['burlap'].add(*tube([(x-.21,y,.56),(x,y,.57),(x+.21,y,.56)],.042,10)); hd=[(x,y,.66),(x,y,.69),(x,y,.76),(x,y,.83),(x,y,.86)]; P['burlap'].add(*tube(hd,lambda t:.012+.060*math.sin(math.pi*t),12)); [P['rope'].add(*tube([(x+r*math.cos(k*math.tau/12),y+r*math.sin(k*math.tau/12),z) for k in range(13)],.009,5)) for z,r in((.45,.105),(.655,.035))]; P['iron'].add(*box(.03,.012,.34,.003),at(x+.06,y-.10,.44,.9,.3))
    for x in(-.28,.28): P['wood'].add(*box(.05,.30,.05,.008),at(x,-.46,.025)); P['wood'].add(*box(.045,.045,.44,.008),at(x,-.46,.22))
    P['wood'].add(*tube([(-.34,-.46,.40),(.34,-.46,.40)],.018,8))
    for k in range(6): x=-.24+k*.096; P['wood'].add(*tube([(x,-.60,.02),(x+.01,-.40,.72)],.011,6)); P['iron'].add(*tube([(x+.01,-.40,.72),(x+.011,-.385,.77),(x+.013,-.365,.86)],lambda t:.012+.016*math.sin(math.pi*min(1,t*1.1+.0)) if t<.95 else .001,6))
    P['wood'].add(*tube([(.74,-.30,0),(.74,-.30,1.25)],.022,8)); V=[];F=[];n=16;m=12
    for sg in(1,-1):
        o=len(V)
        for j in range(m+1):
            for i in range(n+1): u=i/n; v=j/m; V.append((.745-u*.42*(1-.22*abs(v*2-1)),-.30+.035*math.sin(u*7)*u+sg*.003,1.23-.30*v-.04*u))
        F+=[(o+j*(n+1)+i,o+j*(n+1)+i+1,o+(j+1)*(n+1)+i+1,o+(j+1)*(n+1)+i)[::sg] for j in range(m) for i in range(n)]
    P['cloth'].add(V,F); return P
for name,make in(('tower',tower),('market',market),('foundry',foundry),('drill',drill)):
    wipe(); n=0
    for k,p in make().items():
        if not p.F: continue
        m=bpy.data.meshes.new(f'{name}_{k}'); m.from_pydata(p.V,[],p.F); m.validate(); o=bpy.data.objects.new(f'{name}_{k}',m); bpy.context.scene.collection.objects.link(o); bm=bmesh.new(); bm.from_mesh(m)
        if k!='cloth': bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        for f in bm.faces: f.smooth=True
        for e in bm.edges:
            if len(e.link_faces)==2: e.smooth=e.calc_face_angle(0)<.7
        bm.to_mesh(m); bm.free(); n+=sum(len(f)-2 for f in p.F); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{OUT}/mark_{name}.glb',use_selection=True,export_materials='NONE',export_yup=True); print('MARK',name,n)
