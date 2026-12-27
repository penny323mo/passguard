"""The home picture. blender -b --factory-startup --python keyart.py -- <built soldiers dir> <out.png> [scale%] [samples]"""
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from rt import *
# ---- the valley
def ridge(x,y,seed): return 1-np.abs(fbm(x,y,seed,7,.0085))*2.1
def ground(x,y):
    mid=10*np.sin(y*.012+.6); w=np.abs(x-mid); side=np.clip((w-16)/(70+y*.10),0,1.6); far=np.clip((y-260)/330,0,1); h=-30+side**1.5*(34+ridge(x,y,3)*30)+far**1.4*(20+ridge(x,y,8)*105)*(.45+.55*np.clip(w/140,0,1)); return h+fbm(x,y,4,6,.05)*(1.2+side*5)
nx,ny=420,620; X=np.linspace(-1,1,nx); X=np.sign(X)*np.abs(X)**1.5*520; Y=6+(np.linspace(0,1,ny)**1.9)*950; gx,gy=np.meshgrid(X,Y); Z=ground(gx,gy); V=np.c_[gx.ravel(),gy.ravel(),Z.ravel()]; ii=np.arange(nx*ny).reshape(ny,nx); F=np.c_[ii[:-1,:-1].ravel(),ii[:-1,1:].ravel(),ii[1:,1:].ravel(),ii[1:,:-1].ravel()]
m,t,b=new('land'); L=t.links.new; tc=t.nodes.new('ShaderNodeTexCoord'); mp=t.nodes.new('ShaderNodeMapping'); mp.inputs[3].default_value=(.07,)*3; L(tc.outputs['Object'],mp.inputs[0]); g=img(t,f'{S}/textures/aerial_grass_rock/aerial_grass_rock_diff_1k.jpg',box=1,vec=mp.outputs[0]); k=img(t,f'{S}/textures/rock_wall_08/rock_wall_08_diff_1k.jpg',box=1,vec=mp.outputs[0]); ge=t.nodes.new('ShaderNodeNewGeometry'); sp=t.nodes.new('ShaderNodeSeparateXYZ'); L(ge.outputs['Normal'],sp.inputs[0]); cr=t.nodes.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].position=.62; cr.color_ramp.elements[1].position=.86; L(sp.outputs[2],cr.inputs[0]); mx=t.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; L(cr.outputs[0],mx.inputs[0]); L(k.outputs[0],mx.inputs[6]); tn=t.nodes.new('ShaderNodeMix'); tn.data_type='RGBA'; tn.blend_type='MULTIPLY'; tn.inputs[0].default_value=1; tn.inputs[7].default_value=(.62,.70,.40,1); L(g.outputs[0],tn.inputs[6]); L(tn.outputs[2],mx.inputs[7]); L(mx.outputs[2],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.95; bp=t.nodes.new('ShaderNodeBump'); bp.inputs['Distance'].default_value=.6; L(k.outputs[0],bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal']); haze(m); mesh('land',V,F,m)

pm,t,b=new('pine'); b.inputs['Base Color'].default_value=(.030,.050,.022,1); b.inputs['Roughness'].default_value=.9; haze(pm); P=[mesh(f'pine{i}',*pine(i),pm,False) for i in range(5)]
for p in P: p.location=(0,-900,0)
n=0
while n<6500:
    y=14+rng.random()**1.6*430; x=rng.normal()*(38+y*.45); mid=10*math.sin(y*.012+.6)
    if abs(x-mid)<11+y*.03+4*rng.random(): continue
    z=float(ground(np.array([x]),np.array([y]))[0]); 
    if z>26 and rng.random()<.8: continue
    inst(P[rng.integers(5)],(x,y,z-.2),rng.random()*6.3,4.5+rng.random()*4.5); n+=1
# ---- the enemy column, its banners and torches
red=[soldier('light',2,'walk',f,False) for f in(3,14,26)]+[soldier('guard',2,'walk',f,False) for f in(5,20)]; [setattr(o,'location',(0,-900,0)) for o in red]
bm,t,b=new('ban'); b.inputs['Base Color'].default_value=(.42,.02,.015,1); haze(bm); fl,t,b=new('fire'); b.inputs['Emission Color'].default_value=(1,.30,.04,1); b.inputs['Emission Strength'].default_value=7; haze(fl); pl,t,b=new('pole'); b.inputs['Base Color'].default_value=(.10,.06,.04,1); haze(pl)
bpy.ops.mesh.primitive_uv_sphere_add(radius=.17,segments=10,ring_count=6,location=(0,-900,0)); torch=bpy.context.object; torch.data.materials.append(fl)
for blk in range(15):
    y0=46+blk*13.5+blk**1.5
    for r in range(7):
        for c in range(9):
            y=y0+r*1.55; x=10*math.sin(y*.012+.6)+(c-4)*1.5+rng.normal()*.12; z=float(ground(np.array([x]),np.array([y]))[0]); inst(red[(blk%2)*3+rng.integers(2) if blk%3==2 else rng.integers(3)],(x,y+rng.normal()*.15,z),rng.normal()*.1,1.75)
            if (r+c*2)%11==0: inst(torch,(x+.5,y,z+4.0),0,1.)
    for c in(-1,1):
        x=10*math.sin(y0*.012+.6)+c*5.6; z=float(ground(np.array([x]),np.array([y0]))[0]); mesh('b',[(x,y0,z+3.2),(x+1.3,y0+.2,z+3.0),(x+1.25,y0,z+6.),(x,y0,z+6.2)],[(0,1,2,3)],bm); mesh('p',[(x-.05,y0,z),(x+.05,y0,z),(x+.05,y0,z+6.6),(x-.05,y0,z+6.6)],[(0,1,2,3)],pl)
# ---- a stronghold on the left ridge
st=surface('stone','castle_brick_07',.12,(.95,.88,.80),1.); rf=surface('roof','rock_wall_08',.5,(.42,.34,.40),.6)
win,t,b=new('win'); b.inputs['Emission Color'].default_value=(1,.42,.09,1); b.inputs['Emission Strength'].default_value=5; haze(win)
cx,cy=-31.,96.; cz=float(ground(np.array([cx]),np.array([cy]))[0])-3
def tower(x,y,r,h,roof=1.5):
    cyl(x,y,cz,r*1.12,h*.12,st,r); cyl(x,y,cz,r,h,st); cyl(x,y,cz+h,r*1.22,r*.55,st)
    for i in range(12): a=i*math.tau/12; cube(x+math.cos(a)*r*1.13,y+math.sin(a)*r*1.13,cz+h+r*.55,r*.32,r*.24,r*.4,st,a)
    if roof: cyl(x,y,cz+h+r*.6,r*.98,r*2.5*roof/1.5,rf,.02)
    for i in range(3): cube(x+(i-1)*r*.4,y-r*(1.0 if i==1 else .92),cz+h*(.55+.13*i),r*.10,.3,r*.34,win)
for a in[(-11,2,2.6,21),(-2,-4,3.0,25),(9,-2,2.6,19),(2,8,4.2,37),(-7,9,2.4,29),(11,9,2.2,24)]: tower(cx+a[0],cy+a[1],a[2],a[3])
cube(cx-6,cy-1,cz,11,1.8,15,st,-.55); cube(cx+3.6,cy-3,cz,11,1.8,14,st,.18); cube(cx+2,cy+5,cz,14,10,20,st); 
for i in range(9): cube(cx-1+i*1.2,cy-3.4+i*.21,cz+14,.7,.7,1.1,st)
# ---- the rampart on which he stands
wl=surface('rampart','rock_wall_08',.62,(1.0,.97,.95),2.2); fr=surface('paving','rock_wall_08',.6,(.95,.92,.90),2.0)
for j in range(7):
    for i in range(9): w=.62; cube((i-4)*w+(j%2)*.31,-1.9+j*.46,-.20+rng.normal()*.008,w-.02,.44,.2,fr,rng.normal()*.006,.018)
cube(0,1.42,-6,14,.55,6.0,wl); cube(0,1.42,0,14,.55,.34,wl,0,.03); cube(0,1.40,.34,14,.66,.09,fr,0,.025)
for x in(-3.75,-2.05,2.05,3.75): cube(x,1.42,.43,1.0,.52,.72,wl,0,.035); cube(x,1.42,1.15,1.12,.64,.10,fr,0,.03)
# brazier with real light
ir,t,b=new('iron'); b.inputs['Base Color'].default_value=(.05,.045,.045,1); b.inputs['Metallic'].default_value=1; b.inputs['Roughness'].default_value=.5
bx,by=-1.02,.60; cyl(bx,by,.62,.10,.26,ir,.27,20); [setattr(cyl(bx+.13*math.cos(a),by+.13*math.sin(a),0,.018,.72,ir,None,8),'rotation_euler',(.14*math.sin(a),-.14*math.cos(a),0)) for a in(0,2.1,4.2)]
fm,t,b=new('flame'); L=t.links.new; em=t.nodes.new('ShaderNodeEmission'); tr=t.nodes.new('ShaderNodeBsdfTransparent'); ms=t.nodes.new('ShaderNodeMixShader'); lw=t.nodes.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value=.62; fc=t.nodes.new('ShaderNodeTexCoord'); fs=t.nodes.new('ShaderNodeSeparateXYZ'); L(fc.outputs['Generated'],fs.inputs[0]); fr_=t.nodes.new('ShaderNodeValToRGB'); fe=fr_.color_ramp.elements; fe[0].color=(1,.50,.10,1); fe[1].color=(.75,.05,.004,1); q=fe.new(.45); q.color=(1,.24,.02,1); L(fs.outputs[2],fr_.inputs[0]); L(fr_.outputs[0],em.inputs[0]); em.inputs[1].default_value=2.1; L(lw.outputs['Facing'],ms.inputs[0]); L(em.outputs[0],ms.inputs[1]); L(tr.outputs[0],ms.inputs[2]); L(ms.outputs[0],next(n for n in t.nodes if n.type=='OUTPUT_MATERIAL').inputs[0])
for i in range(17):
    a=rng.random()*6.3; r=.19*rng.random(); h=.14+.34*rng.random()*(1-r*3.4); bpy.ops.mesh.primitive_uv_sphere_add(radius=1,segments=16,ring_count=14,location=(bx+math.cos(a)*r,by+math.sin(a)*r,.86+h*.55)); o=bpy.context.object
    for v in o.data.vertices: z=v.co.z*.5+.5; w=(1-z)**.75*1.5*min(1,z*5+.25); v.co.x=v.co.x*w+.25*math.sin(z*5+i)*z; v.co.y*=w
    o.scale=(.045+.02*rng.random(),.05,h*.62); o.data.materials.append(fm); bpy.ops.object.shade_smooth(); o.visible_camera=False # the game draws a living flame here; this one only lights the scene
pt=bpy.data.objects.new('fl',bpy.data.lights.new('fl','POINT')); pt.data.energy=45; pt.data.color=(1,.42,.13); pt.data.shadow_soft_size=.12; pt.location=(bx,by-.05,1.12); col.objects.link(pt)
sm,t,b=new('spark'); b.inputs['Emission Color'].default_value=(1,.22,.02,1); b.inputs['Emission Strength'].default_value=9
for i in range(34): u=rng.random()**1.6*.62; bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=.002+.0025*rng.random(),location=(bx+rng.normal()*.12+u*.7,by+rng.normal()*.2,1.2+u*2.3)); bpy.context.object.data.materials.append(sm)
# war banner
def cloth(n,m,f): V=[f(i/(n-1),j/(m-1)) for j in range(m) for i in range(n)]; return V,[(j*n+i,j*n+i+1,(j+1)*n+i+1,(j+1)*n+i) for j in range(m-1) for i in range(n-1)]
px,py=.80,.66; cyl(px,py,0,.024,3.24,ir,.020,12); cyl(px,py,3.24,.05,.26,ir,.002,8)
NU,NV=260,340
bn=mesh('banner',*cloth(NU,NV,lambda u,v:(px+.03+u*.76,py+.17*math.sin(u*7.5+v*1.7)*u**.7+.05*math.sin(u*17+v*5)*u,3.10-v*(1.22-.22*abs(math.sin(u*math.pi*1.5)))-.10*u*u-.03*math.sin(u*9))),None); ga=bn.data.attributes.new('gold','FLOAT','POINT'); u,v=np.meshgrid(np.linspace(0,1,NU),np.linspace(0,1,NV)); edge=np.minimum.reduce([u*.76,(1-u)*.76,v*1.22,(1-v)*1.22]); sx=np.abs(u-.52)*.76*1.18; sy=(v-.44)*1.22*1.18; half=np.where(sy<0,.25,.25*np.sqrt(np.clip(1-(sy/.36)**2,0,1))); inside=(sx<half)&(sy>-.24); hi=np.where(sy<0,.205,.205*np.sqrt(np.clip(1-(sy/.30)**2,0,1))); inner=(sx<hi)&(sy>-.195); tw=((sx<.115)&(sy>-.04)&(sy<.14))|((sx<.135)&(sy>-.09)&(sy<=-.04)&((sx<.03)|((sx>.06)&(sx<.135)))); gate=(sx<.042)&(sy>.04)&(sy<.14); g_=((edge>.035)&(edge<.062))|(inside&~inner)|(tw&~gate); ga.data.foreach_set('value',g_.astype('f4').ravel()); bn.modifiers.new('s','SOLIDIFY').thickness=.006
m,t,b=new('bannercloth'); L=t.links.new; g=img(t,f'{S}/textures/poly_wool_herringbone/'+next(f for f in os.listdir(f'{S}/textures/poly_wool_herringbone') if 'diff' in f),box=1); tc=t.nodes.new('ShaderNodeTexCoord'); mp=t.nodes.new('ShaderNodeMapping'); mp.inputs[3].default_value=(3,)*3; L(tc.outputs['Object'],mp.inputs[0]); L(mp.outputs[0],g.inputs[0]); mx=t.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; mx.inputs[7].default_value=(.055,.12,.36,1); L(g.outputs[0],mx.inputs[6]); at=t.nodes.new('ShaderNodeAttribute'); at.attribute_name='gold'; gm=t.nodes.new('ShaderNodeMix'); gm.data_type='RGBA'; L(at.outputs['Fac'],gm.inputs[0]); L(mx.outputs[2],gm.inputs[6]); gm.inputs[7].default_value=(.72,.42,.10,1); L(gm.outputs[2],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.85; tl=t.nodes.new('ShaderNodeBsdfTranslucent'); L(gm.outputs[2],tl.inputs[0]); ms=t.nodes.new('ShaderNodeMixShader'); ms.inputs[0].default_value=.62; L(b.outputs[0],ms.inputs[1]); L(tl.outputs[0],ms.inputs[2]); L(ms.outputs[0],next(n for n in t.nodes if n.type=='OUTPUT_MATERIAL').inputs[0]); bn.data.materials.append(m)
# the commander, with his cloak taken by the wind
o=soldier('general',0,'idle',8); o.rotation_euler=(0,0,math.pi-.22); o.location=(-.06,.35,0); vv=np.array([q.co for q in o.data.vertices]); tt=np.clip((1.40-vv[:,2])/1.05,0,1); back=vv[:,1]>(.10+.13*tt**.8); vv[:,1]+=back*(.30*tt**1.7+.035*tt*np.sin(vv[:,0]*17+tt*5)); vv[:,0]-=back*(.24*tt**1.8); vv[:,2]+=back*.10*tt**2; o.data.vertices.foreach_set('co',vv.ravel()); w=o.modifiers.new('w','WELD'); w.merge_threshold=.0008; q=o.modifiers.new('ss','SUBSURF'); q.levels=q.render_levels=1; o.scale=(1.06,)*3
# ---- light, sky, camera
l=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); l.data.energy=9.; l.data.color=(1,.70,.42); l.data.angle=.02; l.rotation_euler=Vector((-.62,.74,.40)).to_track_quat('Z','Y').to_euler(); col.objects.link(l)
f=bpy.data.objects.new('fill',bpy.data.lights.new('fill','AREA')); f.data.energy=130; f.data.size=5; f.data.color=(.55,.68,1); f.location=(3,-5,4.5); f.rotation_euler=(Vector((3,-5,4.5))-Vector((0,0,1))).to_track_quat('Z','Y').to_euler(); col.objects.link(f)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; t=w.node_tree; L=t.links.new; n=t.nodes; tc=n.new('ShaderNodeTexCoord'); sp=n.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Generated'],sp.inputs[0]); cr=n.new('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.0; e[0].color=(1.0,.60,.30,1); e[1].position=.62; e[1].color=(.055,.11,.25,1)
for p,c in((.07,(.95,.55,.32,1)),(.17,(.62,.45,.42,1)),(.32,(.24,.29,.42,1))): q=e.new(p); q.color=c
L(sp.outputs[2],cr.inputs[0])
def wm(op,a,b=None):
    x=n.new('ShaderNodeMath'); x.operation=op
    for k,v in enumerate((a,b)):
        if v is None: continue
        if isinstance(v,(int,float)): x.inputs[k].default_value=v
        else: L(v,x.inputs[k])
    return x.outputs[0]
z=wm('MAXIMUM',wm('ADD',sp.outputs[2],.10),.02); cv=n.new('ShaderNodeCombineXYZ'); L(wm('DIVIDE',sp.outputs[0],z),cv.inputs[0]); L(wm('MULTIPLY',wm('DIVIDE',sp.outputs[1],z),1.0),cv.inputs[1]); no=n.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=.85; no.inputs['Detail'].default_value=11; no.inputs['Roughness'].default_value=.60; no.inputs['Distortion'].default_value=.35; L(cv.outputs[0],no.inputs[0]); cl=n.new('ShaderNodeValToRGB'); cl.color_ramp.elements[0].position=.50; cl.color_ramp.elements[1].position=.72; L(no.outputs[0],cl.inputs[0])
d=n.new('ShaderNodeVectorMath'); d.operation='DOT_PRODUCT'; L(tc.outputs['Generated'],d.inputs[0]); d.inputs[1].default_value=SUN; dt=wm('MAXIMUM',d.outputs['Value'],0.)
lit=n.new('ShaderNodeMix'); lit.data_type='RGBA'; L(wm('POWER',dt,5.),lit.inputs[0]); lit.inputs[6].default_value=(.30,.27,.36,1); lit.inputs[7].default_value=(1.9,.92,.42,1); mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; L(wm('MULTIPLY',cl.outputs[0],.82),mx.inputs[0]); L(cr.outputs[0],mx.inputs[6]); L(lit.outputs[2],mx.inputs[7])
gl=n.new('ShaderNodeMix'); gl.data_type='RGBA'; gl.blend_type='ADD'; gl.inputs[0].default_value=1; L(mx.outputs[2],gl.inputs[6]); sg=n.new('ShaderNodeCombineColor'); g1=wm('ADD',wm('MULTIPLY',wm('POWER',dt,28.),.85),wm('MULTIPLY',wm('POWER',dt,900.),7.)); L(g1,sg.inputs[0]); L(wm('MULTIPLY',g1,.58),sg.inputs[1]); L(wm('MULTIPLY',g1,.24),sg.inputs[2]); L(sg.outputs[0],gl.inputs[7]); L(gl.outputs[2],n['Background'].inputs[0]); n['Background'].inputs[1].default_value=.95
c=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); col.objects.link(c); sc.camera=c; c.location=(.62,-5.2,2.05); tgt=Vector((-.02,.6,1.50)); c.rotation_euler=(c.location-tgt).to_track_quat('Z','Y').to_euler(); c.data.sensor_fit='VERTICAL'; c.data.sensor_height=36; c.data.lens=33; c.data.clip_end=3000; c.data.dof.use_dof=True; c.data.dof.focus_distance=(c.location-Vector((0,.35,1.4))).length; c.data.dof.aperture_fstop=5.6
shoot(OUT,1800,2622,PCT,SPP,.15)
