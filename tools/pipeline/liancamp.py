"""Behind the page of chapter six: night, the south-east wind, and seven hundred li of camps on fire in the woods below; Lu Xun in the saddle on the brow.
blender -b --factory-startup --python liancamp.py -- <out.png> <w> <h> <samples> <rider.blend>      (the rider first: bridge.py -- pose <rider.blend> xun)"""
import sys; K=sys.argv[sys.argv.index('--')+1:]; sys.argv=sys.argv[:sys.argv.index('--')+1]+K+['-']; import os
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'redcliff.py')).read(); exec(src[src.index('import bpy'):src.index('# the water')])
rock=mat('rock',(.105,.085,.066),.95,0,1.,1.6); gr=mat('grass',(.135,.118,.040),.9); soil=mat('soil',(.110,.095,.045),.95,0,.8,3.)
# the brow of the hill
x,y=np.meshgrid(np.linspace(-18,18,240),np.linspace(-16,16,210)); edge=1.5+1.1*fbm(x*.45,x*0,3)-.03*np.maximum(0,x+1)**2; z=3.0+.20*fbm(x*.7,y*.7,4)-np.clip(y-edge,0,99)**1.12*(1.15+.35*fbm(x*.9,y*.9,6)); V,F=grid(np.stack([x,y,z],-1)); obj('brow',V,F,soil)
H=lambda a,b:z[np.abs(y[:,0]-b).argmin(),np.abs(x[0]-a).argmin()]
V=[];F=[]
for i in range(26000):
    a,b=R.uniform(-10,10),R.uniform(-9,4); hh=H(a,b)
    if hh<1.6: continue
    l=R.uniform(.10,.36); t=R.uniform(0,6.28); d=np.array([math.cos(t),math.sin(t),0])*.009; e=np.array([.16*l+.04,R.normal(0,.05),l]); q=len(V); p=np.array([a,b,hh-.03]); V+=[p-d,p+d,p+d*.6+e*.55,p-d*.6+e*.55,p+e*[1.7,1,1]]; F+=[(q,q+1,q+2,q+3),(q+3,q+2,q+4)]
obj('blades',V,F,gr,False)
for i in range(16): # stones that have come through the turf
    a,b=R.uniform(-9,9),R.uniform(-3.5,1.5); s=R.uniform(.10,.42); u,v=np.meshgrid(np.linspace(0,2*math.pi,26),np.linspace(0,math.pi,16)); D=np.stack([np.cos(u)*np.sin(v),np.sin(u)*np.sin(v),np.cos(v)],-1); D=D*(1+.22*fbm(D[...,0]*2+i,D[...,1]*2+D[...,2]*1.7,i+40)[...,None]); V,F=grid(D*[s*1.3,s,s*.62]+[a,b,H(a,b)+s*.10]); obj('stone',V,F,rock)
# mountain after mountain
hill=[mat('m%d'%i,c,1.,0,1.,.05) for i,c in enumerate(((.060,.068,.040),(.085,.090,.062),(.10,.10,.085),(.12,.12,.11)))]
for k,(dy,base,hh,fr,s) in enumerate(((120,-34,34,.030,21),(190,-40,62,.020,22),(300,-50,104,.013,23),(460,-60,150,.008,24))):
    X,T=np.meshgrid(np.linspace(-1.1*dy,1.1*dy,520),np.linspace(0,1,70)); rid=.52+.30*fbm(X*fr*2.2,X*0,s,6); rid=rid+.42*np.exp(-((X/dy-(.34 if k<2 else -.25))/.20)**2); top=hh*np.clip(rid,.1,2); Z=base+top*T**.8+2.2*fbm(X*fr*7,T*6,s+4)*T*(1-T)*3; Y=dy+.50*hh*T+hh*.10*fbm(X*fr*5,T*3,s+2); V,F=grid(np.stack([X,Y,Z],-1)); obj('range',V,F,hill[k])
obj('vale',[(-400,20,-7.5),(400,20,-7.5),(400,500,-7.5),(-400,500,-7.5)],[(0,1,2,3)],mat('vale',(.085,.085,.045),1.),False)
# the camps below: a chain of them, every other one well alight, and the smoke leaning with the wind
tent=mat('tent',(.20,.16,.11),.9); wood=mat('tree',(.020,.026,.012),1.)
def glow(n,c,e): m=bpy.data.materials.new(n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Emission Color'].default_value=(*c,1); b.inputs['Emission Strength'].default_value=e; b.inputs['Base Color'].default_value=(0,0,0,1); return m
fl=[glow('f0',(1.,.30,.008),1.1),glow('f1',(1.,.44,.015),1.9),glow('f2',(1.,.60,.06),2.8)]; V0=-7.5
camps=[(-46+i*9.5+R.uniform(-2,2),74+22*math.sin(i*1.25)+i*2.6) for i in range(12)]+[(-70+i*21+R.uniform(-4,4),165+R.uniform(-10,10)) for i in range(8)]
for n,(a,b) in enumerate(camps):
    far=b>140
    for i in range(7): p,q=a+R.uniform(-4,4),b+R.uniform(-4,4); s=R.uniform(1.1,1.8); obj('tent',[(p-s,q-s,V0),(p+s,q-s,V0),(p+s,q+s,V0),(p-s,q+s,V0),(p,q,V0+s*1.5)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],tent,False)
    for i in range(9): # trees about them: a stem and a ragged crown
        p,q=a+R.uniform(-8,8),b+R.uniform(-7,7); hf=R.uniform(3,6.5); VV=[(p-.12,q,V0),(p+.12,q,V0),(p+.05,q,V0+hf*.8),(p-.05,q,V0+hf*.8)]; FF=[(0,1,2,3)]
        for k in range(34): o_=np.array([p,q,V0+hf*.66])+R.normal(0,1,3)*[hf*.17,hf*.17,hf*.15]; n_=len(VV); VV+=[tuple(o_+R.normal(0,hf*.085,3)) for _ in range(4)]; FF+=[(n_,n_+1,n_+2),(n_,n_+2,n_+3),(n_,n_+1,n_+3),(n_+1,n_+2,n_+3)]
        obj('tree',VV,FF,wood,False)
    for i in range(38 if not far else 16): # tongues of fire, blown to one side
        p,q=a+R.normal(0,2.8),b+R.normal(0,2.4); hf=R.uniform(1.6,5.6); wf=hf*R.uniform(.10,.20); t=np.linspace(0,1,8); lean=R.uniform(.25,.6); sw=R.uniform(0,6); X=p-lean*hf*t**1.6+.10*hf*np.sin(t*6+sw)*t; B=wf*(np.sin(np.pi*np.minimum(1,t*.9+.16))**.8)*(1-t)**.45; VV=[]
        for k in range(8): VV+=[(X[k]-B[k],q,V0+hf*t[k]),(X[k]+B[k],q,V0+hf*t[k])]
        obj('fire',VV,[(2*k,2*k+1,2*k+3,2*k+2) for k in range(7)],fl[i%3],False)
    l=bpy.data.objects.new('fl',bpy.data.lights.new('fl','POINT')); l.data.energy=9000 if not far else 22000; l.data.color=(1.,.36,.10); l.data.shadow_soft_size=3; l.location=(a,b-3,V0+6); sc.collection.objects.link(l)
em=glow('em',(1.,.30,.04),9)
for i in range(420): a,b=R.uniform(-30,30),R.uniform(20,90); z_=V0+R.uniform(3,40); s=R.uniform(.010,.034)*b/30; obj('e',[(a-s,b,z_),(a+s*2,b,z_+s),(a,b,z_+s*1.4)],[(0,1,2)],em,False)
# haze between the mountains
def haze(t,N,pv,pos): s=N('ShaderNodeSeparateXYZ'); t.links.new(pos,s.inputs[0]); r=N('ShaderNodeMapRange'); t.links.new(s.outputs[2],r.inputs[0]); r.inputs[1].default_value=-10; r.inputs[2].default_value=34; r.inputs[3].default_value=.0075; r.inputs[4].default_value=.0009; t.links.new(r.outputs[0],pv.inputs['Density']); pv.inputs['Color'].default_value=(.62,.60,.62,1); pv.inputs['Anisotropy'].default_value=.55
def volume(n,box,build):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); N=t.nodes.new; o=N('ShaderNodeOutputMaterial'); pv=N('ShaderNodeVolumePrincipled'); t.links.new(pv.outputs[0],o.inputs['Volume']); geo=N('ShaderNodeNewGeometry'); build(t,N,pv,geo.outputs['Position']); (x0,x1),(y0,y1),(z0,z1)=box; return obj(n,[(a,b,c) for c in(z0,z1) for a,b in((x0,y0),(x1,y0),(x1,y1),(x0,y1))],[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m,False)
volume('haze',((-520,520),(18,560),(-40,130)),haze)
with bpy.data.libraries.load(rider) as (a_,b_): b_.objects=['rider']
o=b_.objects[0]; sc.collection.objects.link(o); rx,ry=(-2.3,-1.5) if not tall else (-.55,-1.1); o.location=(rx,ry,H(rx,ry)-.03); o.rotation_euler=(0,0,math.radians(138)); o.scale=(1.08,)*3
su=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); su.data.energy=.34; su.data.angle=.02; su.data.color=(.50,.64,1.); su.rotation_euler=Vector((.80,.34,.40)).to_track_quat('Z','Y').to_euler(); sc.collection.objects.link(su)
l=bpy.data.objects.new('l',bpy.data.lights.new('l','AREA')); l.data.size=5; l.data.energy=170; l.data.color=(.72,.82,1.); l.location=(rx-3,ry-7,7); l.rotation_euler=(Vector(l.location)-Vector((rx,ry,4))).to_track_quat('Z','Y').to_euler(); sc.collection.objects.link(l)
wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; t=wd.node_tree; bg=t.nodes['Background']; tc=t.nodes.new('ShaderNodeTexCoord'); s=t.nodes.new('ShaderNodeSeparateXYZ'); r=t.nodes.new('ShaderNodeValToRGB'); t.links.new(tc.outputs['Generated'],s.inputs[0]); t.links.new(s.outputs[2],r.inputs[0]); r.color_ramp.elements[0].color=(.085,.045,.040,1); r.color_ramp.elements[1].color=(.008,.014,.034,1); r.color_ramp.elements[1].position=.48; t.links.new(r.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=.55
c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera=c; c.location=(0,-12,5.0); L=Vector((0,30,5.2 if not tall else 7.6)); c.rotation_euler=(c.location-L).to_track_quat('Z','Y').to_euler(); c.data.lens=30 if not tall else 34; c.data.clip_end=2000; c.data.sensor_fit='HORIZONTAL' if not tall else 'VERTICAL'
k_=bpy.data.objects.new('k',bpy.data.lights.new('k','AREA')); k_.data.size=7; k_.data.energy=1500; k_.data.color=(1.,.42,.14); k_.location=(rx+6,ry+7,3.5); k_.rotation_euler=(Vector(k_.location)-Vector((rx,ry,4.3))).to_track_quat('Z','Y').to_euler(); sc.collection.objects.link(k_)
exec(src[src.index("sc.render.engine='CYCLES'"):].replace('.exposure=.35','.exposure=.25'))
