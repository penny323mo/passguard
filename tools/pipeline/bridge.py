"""Long Slope bridge at dusk, behind the page of chapter three: one rider on the planks, dust rising in the wood behind him, the host that will not come on. Land, sky and host come from passgate.py.
blender -b --factory-startup --python bridge.py -- <out.png> <w> <h> <samples> <rider.blend>      (the rider first:  ... -- pose <rider.blend> [who]; the enemy's horsemen are read from <rider>_foe.blend)"""
import sys,os; D=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,D); ARG=sys.argv[sys.argv.index('--')+1:]
if ARG[0]=='pose':
    import bpy,numpy as np,riders as R,tempfile,kit
    def keep(ob,W,A,meta,picks,path,**k):
        V=np.array([v.co for v in ob.data.vertices]); Vh=np.c_[V,np.ones(len(V))]; a=A[meta['idle']['start']]; P=np.einsum('nb,bij,nj->ni',W,a,Vh); nm=ob.name; me=ob.data.copy(); me.vertices.foreach_set('co',P.ravel()); me.update(); m=bpy.data.materials.new('rider'); m.use_nodes=True; t=m.node_tree; b=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED')
        def im(s): n=t.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images[nm+'_'+s]; n.image.pack(); return n
        t.links.new(im('albedo').outputs[0],b.inputs['Base Color']); q=t.nodes.new('ShaderNodeSeparateColor'); t.links.new(im('orm').outputs[0],q.inputs[0]); t.links.new(q.outputs[1],b.inputs['Roughness']); t.links.new(q.outputs[2],b.inputs['Metallic']); q=t.nodes.new('ShaderNodeNormalMap'); t.links.new(im('normal').outputs[0],q.inputs[1]); t.links.new(q.outputs[0],b.inputs['Normal'])
        me.materials.clear(); me.materials.append(m); me.polygons.foreach_set('material_index',[0]*len(me.polygons)); o=bpy.data.objects.new('rider',me); bpy.data.libraries.write(path,{o},fake_user=True)
    R.sheet=keep; f=R.finish; R.finish=lambda *a,**k:f(*a,**dict(k,size=2048)); R.run(ARG[2] if len(ARG)>2 else 'fei',tempfile.mkdtemp(dir=os.path.dirname(ARG[1])),ARG[1]); sys.exit()
s=open(D+'/passgate.py').read().split('\n'); at=lambda k:next(i for i,l in enumerate(s) if l.startswith(k)); cut=lambda a,b:'\n'.join(s[at(a):at(b)])
spare=ARG[4]; sys.argv=sys.argv[:sys.argv.index('--')+1]+ARG[:4]; exec('\n'.join(s[1:at('def roof(')])); exec(cut('fn=bpy.data.fonts','B=WZ+1.0')[:cut('fn=bpy.data.fonts','B=WZ+1.0').index('\nword(PLACE')]); exec(cut('def banner(','for x in(-5.4'))
wood=flat('plank',(.075,.046,.026),.75); NEAR,FAR=-9.0,2.5 # the two banks
def put(V,F,m,**k): return obj('o',V,F,m,**k)
deck=.55; r2=np.random.default_rng(8)
for i in range(64): y=NEAR-.6+(FAR-NEAR+1.2)*(i+.5)/64; box((r2.uniform(-.05,.05),y,deck+r2.uniform(-.012,.012)),(1.9+r2.uniform(-.08,.08),.083,.045),wood)
for q in(-1.85,1.85):
    for y in np.linspace(NEAR-.4,FAR+.4,9): tube([(q,y,-1.2),(q,y,deck+1.05)],[.085,.075],wood,9); tube([(q,y,deck+1.05),(q,y,deck+1.16)],[.10,.03],wood,9)
    for z in(.50,.92): tube([(q,NEAR-.5,deck+z),(q,FAR+.5,deck+z)],[.045,.045],wood,7)
for y in np.linspace(NEAR+1.5,FAR-1.5,4): tube([(-2.1,y,deck-.16),(2.1,y,deck-.16)],[.11,.11],wood,8); tube([(-1.8,y,-1.2),(1.8,y,deck-.2)],[.06,.06],wood,7)
def land(y0,y1,seed,lip):
    P=[[(x,y,(.42+.16*noise([(x*.35,y*.35,seed)],1.,seed)[0])*min(1,max(0,(lip*(y-(y0 if lip>0 else y1))-.9*noise([(x*.5,0,seed)],1.,seed)[0])/1.3))**.6*1.2-.55) for x in np.linspace(-60,60,240)] for y in np.linspace(y0,y1,70)]; V,F=grid(np.array(P)); put(V,F,flat('earth%d'%seed,(.070,.058,.036),.95,bs=2.,bump=1.))
land(FAR-.6,70,4,1); land(-34,NEAR+.6,9,-1)
wt=flat('water',(.018,.026,.030),.07,bump=.10,bs=1.3); put([(-70,NEAR-3,-.42),(70,NEAR-3,-.42),(70,FAR+3,-.42),(-70,FAR+3,-.42)],[(0,1,2,3)],wt,smooth=False)
grass=flat('grass',(.115,.095,.036),.9); V=[];F=[] # reeds and long grass on both banks
for i in range(15000):
    side=r2.random()<.42; x=r2.uniform(-17,17); y=(NEAR-abs(r2.normal(0,1.6))+.5) if side else FAR+abs(r2.normal(0,4.)); 
    if abs(x)<2.1: continue
    hh=r2.uniform(.25,.85)*(1.25 if abs(y-(NEAR if side else FAR))<1 else .7); a=r2.uniform(0,6.28); lx,ly=r2.normal(0,.16,2)*hh+[.10*hh,0]; w_=.014; b=len(V); dx,dy=w_*math.cos(a),w_*math.sin(a); z=-.15; V+=[(x-dx,y-dy,z),(x+dx,y+dy,z),(x+dx*.7+lx*.4,y+dy*.7+ly*.4,z+hh*.6),(x-dx*.7+lx*.4,y-dy*.7+ly*.4,z+hh*.6),(x+lx,y+ly,z+hh)]; F+=[(b,b+1,b+2,b+3),(b+3,b+2,b+4)]
put(V,F,grass,smooth=False)
bark=flat('bark',(.045,.034,.026),.9); leaf=flat('leaf',(.085,.090,.032),.8); LV=[];LF=[]
def willow(x,y,hh,seed): # a leaning trunk, boughs that rise and fall, and hanging switches with narrow leaves
    q=np.random.default_rng(seed); ln=q.uniform(-.12,.12); top=np.array([x+ln*hh,y,hh*.55]); tube([(x,y,-.3),(x+ln*hh*.4,y+.1,hh*.28),tuple(top)],[.032*hh,.024*hh,.019*hh],bark,9)
    for k in range(13):
        a=k*2.4+q.uniform(-.3,.3); R=q.uniform(.22,.44)*hh; e=top+[R*math.cos(a),R*math.sin(a),hh*q.uniform(.12,.42)]; mid=(top+e)/2+[0,0,hh*.11]; tube([tuple(top-[0,0,.04*hh]),tuple(mid),tuple(e)],[.010*hh,.007*hh,.003*hh],bark,6)
        for j in range(26):
            u=q.uniform(.25,1.05); p=(1-u)**2*top+2*u*(1-u)*mid+u*u*e+q.normal(0,.035*hh,3); dr=q.uniform(.12,.36)*hh; n=int(dr/.085)
            for i in range(n):
                v=i/n; c=p+[.10*v*hh*.5+q.normal(0,.02),q.normal(0,.02),-dr*v]; aa=q.uniform(0,6.28); w_=.022; l=.17; b=len(LV); d=np.array([math.cos(aa)*w_,math.sin(aa)*w_,0]); t=np.array([q.normal(0,.05),q.normal(0,.05),-l]); LV.extend([tuple(c-d),tuple(c+t*.5+d*.2),tuple(c+t),tuple(c+d)]); LF.append((b,b+1,b+2,b+3))
for i,(x,y,hh) in enumerate(((-6.4,5.,7.6),(6.9,6.,8.4),(-11.5,8,8.8),(12.6,9.5,9.2),(-3.6,13,8.),(4.4,14,8.6),(-17,12,9.5),(18,13,9.),(-8.5,18,9),(9.5,19,9.5),(0.6,21,9),(-23,17,10),(24,18,10),(-14,23,9),(15,24,10))): willow(x,y,hh,40+i)
put(LV,LF,leaf,smooth=False)
with bpy.data.libraries.load(spare) as (a_,b_): b_.objects=['rider']
o=b_.objects[0]; sc.collection.objects.link(o); o.location=(0,-6.6,deck+.05); o.rotation_euler=(0,0,math.radians(17)); o.scale=(1.08,)*3; l=bpy.data.objects.new('k',bpy.data.lights.new('k','SPOT')); l.data.energy=900; l.data.color=(1,.74,.48); l.data.spot_size=.5; l.data.shadow_soft_size=.6; l.location=(-7,-13,5.5); l.rotation_euler=(l.location-Vector((0,-6.6,2.2))).to_track_quat('Z','Y').to_euler(); sc.collection.objects.link(l)
# the enemy's horsemen hold back on their own bank, seen from behind
with bpy.data.libraries.load(spare.replace('.blend','_foe.blend')) as (a_,b_): b_.objects=['rider']
foe=b_.objects[0]
for i,(x,y,a) in enumerate(((-3.5+1.1*(h>w),-13.2,170),(-5.3,-11.6,186),(-4.3,-10.1,176),(-6.6,-10.3,181),(3.2-1.7*(h>w),-12.9,192),(4.9,-11.4,175),(3.9,-10.0,186),(6.3,-10.2,179))): o=foe.copy(); sc.collection.objects.link(o); o.location=(x,y,0); o.rotation_euler=(0,0,math.radians(a)); o.scale=(1.,1.,1.+.03*(i%3))
for x,y,c in((-5.1,-9.4,'曹'),(3.55,-9.4,'曹')) if w>h else ((-3.5,-9.4,'曹'),(1.95,-9.4,'曹')): banner(x,y,0,5.0,c,(.045,.060,.12),1.0)
exec(cut('def range_(','range_(6,26').replace('smooth=False','smooth=True')); range_(62,20,1,(.13,.10,.09),8,0,.035); range_(125,44,5,(.17,.13,.12),12,0,.022)
exec(cut('# sky, sun','portrait=h>w')) if not h is None else None
w,h=int(ARG[1]),int(ARG[2]); portrait=h>w
du=bpy.data.materials.new('warm_dust'); du.use_nodes=True; t=du.node_tree; t.nodes.remove(t.nodes['Principled BSDF']); v=t.nodes.new('ShaderNodeVolumePrincipled'); v.inputs['Color'].default_value=(.78,.56,.38,1); n=t.nodes.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=.20; n.inputs['Detail'].default_value=6; tc=t.nodes.new('ShaderNodeTexCoord'); t.links.new(tc.outputs['Object'],n.inputs['Vector']); g=t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(tc.outputs['Object'],g.inputs[0]); mr=t.nodes.new('ShaderNodeMapRange'); mr.inputs[1].default_value=.42; mr.inputs[2].default_value=.72; mr.inputs[4].default_value=.16; t.links.new(n.outputs[0],mr.inputs[0]); hz=t.nodes.new('ShaderNodeMapRange'); hz.inputs[1].default_value=0; hz.inputs[2].default_value=11; hz.inputs[3].default_value=1; hz.inputs[4].default_value=0; t.links.new(g.outputs[2],hz.inputs[0]); mu=t.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY'; t.links.new(mr.outputs[0],mu.inputs[0]); t.links.new(hz.outputs[0],mu.inputs[1]); t.links.new(mu.outputs[0],v.inputs['Density']); t.links.new(v.outputs[0],t.nodes['Material Output'].inputs['Volume'])
V=[(x,y,z) for z in(0,12) for x,y in((-40,15),(40,15),(40,46),(-40,46))]; put(V,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],du,smooth=False)
tail=cut('portrait=h>w','sc.render.filepath=out').replace("L=Vector((0,-1,8.0 if portrait else 6.6)); cam.location=(0 if portrait else 3.,-33,3.0); cam.data.lens=47 if portrait else 38","L=Vector((0,-5,4.0 if portrait else 2.7)); cam.location=(-1.3,-20.2,2.95); cam.data.lens=54 if portrait else 38").replace("m.name in('lit','warm')","m.name in('lit','warm','warm_dust')"); assert '-20.2' in tail; exec(tail)
sc.cycles.volume_step_rate=3; sc.render.filepath=out; bpy.ops.render.render(write_still=True)
