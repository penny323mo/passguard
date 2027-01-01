"""The fleet burning below the Red Cliff, behind the page of chapter four: Zhou Yu in the saddle on the southern bank, the chained ships alight over the water.
blender -b --factory-startup --python redcliff.py -- <out.png> <w> <h> <samples> <rider.blend> <dir of hall_prop_*.glb>      (the rider first: bridge.py -- pose <rider.blend> zhou)"""
import bpy,sys,math,numpy as np; from mathutils import Vector
out,w,h,spl,rider,D=sys.argv[sys.argv.index('--')+1:]; w,h=int(w),int(h); tall=h>w; R=np.random.default_rng(5)
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
def mat(n,c,r=.8,metal=0,bump=0,bs=8.,em=None,k=0.):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*c,1); b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=metal
    if em: b.inputs['Emission Color'].default_value=(*em,1); b.inputs['Emission Strength'].default_value=k
    if bump: z=t.nodes.new('ShaderNodeTexNoise'); z.inputs['Scale'].default_value=bs; z.inputs['Detail'].default_value=6; q=t.nodes.new('ShaderNodeBump'); q.inputs['Strength'].default_value=bump; tc=t.nodes.new('ShaderNodeTexCoord'); t.links.new(tc.outputs['Object'],z.inputs[0]); t.links.new(z.outputs[0],q.inputs['Height']); t.links.new(q.outputs[0],b.inputs['Normal'])
    return m
def obj(n,V,F,m,smooth=True): me=bpy.data.meshes.new(n); me.from_pydata([tuple(map(float,v)) for v in V],[],F); me.materials.append(m); me.polygons.foreach_set('use_smooth',[smooth]*len(F)); o=bpy.data.objects.new(n,me); sc.collection.objects.link(o); return o
def grid(P): a,b=P.shape[:2]; return P.reshape(-1,3),[(i*b+j,i*b+j+1,(i+1)*b+j+1,(i+1)*b+j) for i in range(a-1) for j in range(b-1)]
def fbm(x,y,s,o=5): 
    r=np.random.default_rng(s); v=0*x; a=1.
    for k in range(o):
        for _ in range(3): d=r.uniform(0,6.28); f=2**k*r.uniform(.7,1.3); v=v+a*np.sin((x*math.cos(d)+y*math.sin(d))*f+r.uniform(0,6.28))/3
        a*=.52
    return v
# the water
wm=mat('water',(.008,.012,.018),.09,0,.35,1.1); obj('water',[(-300,-4,0),(300,-4,0),(300,400,0),(-300,400,0)],[(0,1,2,3)],wm,False)
# the cliff on which he stands, and the red one over the far shore
rock=mat('rock',(.052,.036,.030),.95,0,1.,2.2); gr=mat('grass',(.060,.052,.024),.9)
x,y=np.meshgrid(np.linspace(-16,16,220),np.linspace(-16,5,150)); edge=1.8+.9*fbm(x*.5,x*0,3)-.022*np.maximum(0,x+1)**2.2-.05*np.maximum(0,-x-7)**1.5; z=2.1+.16*fbm(x*.8,y*.8,4)-np.clip(y-edge,0,9)**.7*(2.6+.5*fbm(x*1.6,y*1.6,6)); z=np.maximum(z,-1.5); V,F=grid(np.stack([x,y,z],-1)); obj('bank',V,F,rock)
H=lambda a,b:z[np.abs(y[:,0]-b).argmin(),np.abs(x[0]-a).argmin()]
V=[];F=[]
for i in range(16000):
    a,b=R.uniform(-9,9),R.uniform(-9,2.5); hh=H(a,b)
    if hh<1.7: continue
    l=R.uniform(.12,.42); t=R.uniform(0,6.28); d=np.array([math.cos(t),math.sin(t),0])*.010; e=np.array([-.13*l-.05,R.normal(0,.05),l]); q=len(V); p=np.array([a,b,hh-.03]); V+=[p-d,p+d,p+d*.6+e*.55,p-d*.6+e*.55,p+e*[1.7,1,1]]; F+=[(q,q+1,q+2,q+3),(q+3,q+2,q+4)]
obj('blades',V,F,gr,False)
red=mat('cliff',(.16,.060,.035),.95,0,1.,.35)
for cx,wd,hh,dy,s in((-58,34,30,128,11),(66,44,38,140,12),(4,60,15,172,13)):
    u,v=np.meshgrid(np.linspace(-1,1,240),np.linspace(0,1,90)); top=hh*(1-np.abs(u)**2.6)*(.80+.16*fbm(u*5,u*0,s)); X=cx+u*wd; Y=dy+9*v+3.2*fbm(u*7,v*1.5,s+1)-5*np.cos(u*1.5); Z=top*v; V,F=grid(np.stack([X,Y,Z],-1)); obj('cliff',V,F,red if cx else rock)
# the chained ships
C={"stone":(.36,.33,.28),"wood":(.12,.075,.045),"iron":(.1,.1,.105),"roof":(.10,.11,.13),"burlap":(.42,.34,.24),"cloth":(.36,.035,.025),"rope":(.34,.25,.13),"straw":(.52,.34,.09),"ember":(1,.4,.1),"clay":(.34,.185,.115)}; M={k:mat(k,c,.85) for k,c in C.items()}
def ship(n):
    b=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=D+'/hall_prop_%s.glb'%n); l=[o for o in set(bpy.data.objects)-b]; P=[]
    for o in l:
        if o.type!='MESH': continue
        k=next((q for q in reversed(o.name.split('.')[0].split('_')) if q in C),'wood'); me=o.data; me.materials.clear(); me.materials.append(M[k]); me.transform(o.matrix_world); P.append(me)
    for o in l: bpy.data.objects.remove(o)
    return P
def put(P,x,y,s,a,z=0.):
    for me in P: o=bpy.data.objects.new('s',me); o.location=(x,y,z-.20*s); o.scale=(s,)*3; o.rotation_euler=(0,0,a); sc.collection.objects.link(o)
WS=ship('warship'); FB=ship('fireboat'); ships=[]
for row,(y0,n) in enumerate(((58,13),(76,13))):
    for i in range(n): a=(i-(n-1)/2)*13.0+(row*5); put(WS,a,y0+R.uniform(-.6,.6),3.2,-math.pi/2+R.normal(0,.03)); ships.append((a,y0))
for x0,y0,a in(((5.5,24,1.35),(10.5,31,1.5),(0.8,35,1.62)) if not tall else ((3.4,24,1.4),(-.6,33,1.6),(6.6,38,1.5))): put(FB,x0,y0,1.5,a); ships.append((x0,y0))
# fire: light that rises from every deck, and the smoke it drives to the north-west
def volume(n,box,build):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); N=t.nodes.new; o=N('ShaderNodeOutputMaterial'); pv=N('ShaderNodeVolumePrincipled'); t.links.new(pv.outputs[0],o.inputs['Volume']); geo=N('ShaderNodeNewGeometry'); build(t,N,pv,geo.outputs['Position']); (x0,x1),(y0,y1),(z0,z1)=box; ob=obj(n,[(x,y,z) for z in(z0,z1) for x,y in((x0,y0),(x1,y0),(x1,y1),(x0,y1))],[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m,False); return ob
def math_(t,N,op,a,b): n=N('ShaderNodeMath'); n.operation=op; [t.links.new(v,n.inputs[i]) if hasattr(v,'links') else setattr(n.inputs[i],'default_value',v) for i,v in enumerate((a,b))]; return n.outputs[0]
def flames(scale,base,high,force):
    def f(t,N,pv,pos):
        mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(scale,scale,scale*.34); mp.inputs['Rotation'].default_value=(0,-.22,0); t.links.new(pos,mp.inputs[0]); n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=1.; n.inputs['Detail'].default_value=5; n.inputs['Distortion'].default_value=.9; t.links.new(mp.outputs[0],n.inputs['Vector']); s=N('ShaderNodeSeparateXYZ'); t.links.new(pos,s.inputs[0]); u=math_(t,N,'DIVIDE',math_(t,N,'SUBTRACT',s.outputs[2],base),high); v=math_(t,N,'SUBTRACT',n.outputs[0],math_(t,N,'ADD',math_(t,N,'MULTIPLY',u,.30),.455)); k=math_(t,N,'MAXIMUM',math_(t,N,'MULTIPLY',v,9.),0.); k=math_(t,N,'MINIMUM',k,1.)
        r=N('ShaderNodeValToRGB'); r.color_ramp.elements[0].color=(.80,.035,.002,1); r.color_ramp.elements[1].color=(1,.27,.035,1); r.color_ramp.elements[1].position=.8; t.links.new(k,r.inputs[0]); t.links.new(r.outputs[0],pv.inputs['Emission Color']); t.links.new(math_(t,N,'MULTIPLY',k,force),pv.inputs['Emission Strength']); pv.inputs['Density'].default_value=.0
    return f
for y0 in(58,76): volume('fire%d'%y0,((-84,88),(y0-5,y0+5),(1.,15)),flames(.34,2.0,10.5,.34))
for a,b in ships[26:]: volume('fb',((a-1.5,a+1.1),(b-2.4,b+1.9),(.5,5.2)),flames(1.05,.6,3.6,1.5))
def smoke(t,N,pv,pos):
    mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(.045,.05,.055); mp.inputs['Rotation'].default_value=(0,.5,0); t.links.new(pos,mp.inputs[0]); n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=1.; n.inputs['Detail'].default_value=7; n.inputs['Distortion'].default_value=.7; t.links.new(mp.outputs[0],n.inputs['Vector']); pv.inputs['Color'].default_value=(.20,.15,.13,1); t.links.new(math_(t,N,'MULTIPLY',math_(t,N,'MAXIMUM',math_(t,N,'SUBTRACT',n.outputs[0],.47),0.),.42),pv.inputs['Density'])
volume('smoke',((-120,120),(66,124),(7,62)),smoke)
em=mat('spark',(0,0,0),1,0,0,8,(1,.30,.05),14.); V=[];F=[]
for i in range(420): a=R.uniform(-50,50); b=R.uniform(18,70); c=abs(R.normal(0,9))+1; s=(.008+.0007*b)*R.uniform(.5,1.2); q=len(V); l=s*R.uniform(1.5,6); V+=[(a-s,b,c),(a+l*.4,b,c-l),(a+s,b,c),(a-l*.4,b,c+l)]; F.append((q,q+1,q+2,q+3))
obj('sparks',V,F,em,False)
def area(loc,to,size,p,col): l=bpy.data.objects.new('l',bpy.data.lights.new('l','AREA')); l.data.size=size; l.data.energy=p; l.data.color=col; l.location=loc; l.rotation_euler=(Vector(loc)-Vector(to)).to_track_quat('Z','Y').to_euler(); l.visible_glossy=False; l.visible_camera=False; sc.collection.objects.link(l)
for a in(-52,-26,0,26,52): area((a,52,7),(a*.3,0,0),14,11000,(1,.36,.10)); area((a,70,9),(a,120,14),16,20000,(1,.34,.10))
with bpy.data.libraries.load(rider) as (a_,b_): b_.objects=['rider']
o=b_.objects[0]; sc.collection.objects.link(o); rx,ry=(-3.1,-1.9) if not tall else (-.55,-1.3); o.location=(rx,ry,H(rx,ry)-.03); o.rotation_euler=(0,0,math.radians(118)); o.scale=(1.08,)*3
area((rx+5,ry+4,5.5),(rx,ry,3.4),1.6,620,(1,.48,.20)); area((rx-5,ry-4,6.5),(rx,ry,3.2),2.2,130,(.46,.60,1.))
# night above
wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; t=wd.node_tree; bg=t.nodes['Background']; tc=t.nodes.new('ShaderNodeTexCoord'); s=t.nodes.new('ShaderNodeSeparateXYZ'); r=t.nodes.new('ShaderNodeValToRGB'); t.links.new(tc.outputs['Generated'],s.inputs[0]); t.links.new(s.outputs[2],r.inputs[0]); r.color_ramp.elements[0].color=(.17,.052,.022,1); r.color_ramp.elements[1].color=(.008,.013,.030,1); r.color_ramp.elements[1].position=.42; t.links.new(r.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=.75
c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera=c; c.location=(0,-11.5,4.4); L=Vector((0,30,5.0 if not tall else 7.5)); c.rotation_euler=(c.location-L).to_track_quat('Z','Y').to_euler(); c.data.lens=30 if not tall else 34; c.data.sensor_fit='HORIZONTAL' if not tall else 'VERTICAL'
sc.render.engine='CYCLES'; pr=bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type='METAL'; pr.get_devices()
for d in pr.devices: d.use=d.type=='METAL'
sc.cycles.device='GPU'; sc.cycles.samples=int(spl); sc.cycles.use_denoising=True; sc.cycles.volume_step_rate=2; sc.cycles.volume_max_steps=160; sc.cycles.max_bounces=5; sc.render.resolution_x=w; sc.render.resolution_y=h; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=.35; sc.render.filepath=out; bpy.ops.render.render(write_still=True)
