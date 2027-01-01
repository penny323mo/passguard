"""Painted-light busts of the captains (PG-REQ-377): real strands of hair, plates laid one by one, the marks by which everybody knows each of them. All our own work on the CC0 base body.
blender -b --factory-startup --python heroes.py -- <name> <out.png> [samples] [width]"""
import bpy,sys,math,numpy as np
from mathutils import Vector,Matrix
from mathutils.bvhtree import BVHTree
SRC='/Volumes/Ext/GameProjects/PassGuard/source-assets/characters/base/human-base-meshes-bundle-v1.4.1/human_base_meshes_bundle.blend'
rng=np.random.default_rng(7); C=np.array([0,-.030,1.600]); EYE=np.array([.0329,-.1222,1.5737])
sc=None
# ------------------------------------------------------------------ small tools
def unit(v): return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def dirs(az,el): az=np.radians(az);el=np.radians(el); return np.stack([np.sin(az)*np.cos(el),-np.cos(az)*np.cos(el),np.sin(el)],-1)
def obj(name,V,F,mat,smooth=True,mods=()):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(map(float,v)) for v in V],[],[tuple(map(int,f)) for f in F]); me.update(); o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); me.materials.append(mat)
    if smooth: me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    for k,d in mods:
        m=o.modifiers.new(k,k)
        for a,b in d.items(): setattr(m,a,b)
    return o
def grid(P,close=False): # P[rows,cols,3]
    r,c=P.shape[:2]; F=[(j*c+i,j*c+(i+1)%c,(j+1)*c+(i+1)%c,(j+1)*c+i) for j in range(r-1) for i in range(c if close else c-1)]; return P.reshape(-1,3),F
def tree(V,F): return BVHTree.FromPolygons([tuple(map(float,v)) for v in V],[tuple(map(int,f)) for f in F])
def noise(p,s=1.,seed=0):
    from mathutils import noise as N
    return np.array([N.noise(Vector(q)*s+Vector((seed*7.1,seed*3.3,seed))) for q in np.atleast_2d(p)])
def tube(path,rad,mat,n=14,sub=6):
    path=np.array(path,float); t=np.linspace(0,len(path)-1,(len(path)-1)*sub+1); i=np.clip(t.astype(int),0,len(path)-2); f=(t-i)[:,None]; g=lambda k:path[np.clip(k,0,len(path)-1)]
    p0,p1,p2,p3=g(i-1),g(i),g(i+1),g(i+2); P=.5*((2*p1)+(-p0+p2)*f+(2*p0-5*p1+4*p2-p3)*f**2+(-p0+3*p1-3*p2+p3)*f**3); R=np.interp(t,range(len(rad)),rad) if len(rad)==len(path) else np.interp(t/t[-1],np.linspace(0,1,len(rad)),rad)
    T=unit(np.gradient(P,axis=0)); N=np.cross(T,[.1,.2,1.]); N=unit(N); B=np.cross(T,N); a=np.linspace(0,math.tau,n,False); Q=P[:,None]+R[:,None,None]*(np.cos(a)[None,:,None]*N[:,None]+np.sin(a)[None,:,None]*B[:,None]); V,F=grid(Q,True); F=F+[tuple(range(n)),tuple(range(len(V)-n,len(V)))]; return obj('tube',V,F,mat)
def blob(parts,mat,vox=.0016,smooth=4): # many round things melted into one: beasts' heads, knobs
    bpy.ops.object.select_all(action='DESELECT'); L=[]
    for c,r,*rot in parts:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=14,radius=1,location=c); o=bpy.context.object; o.scale=r if hasattr(r,'__len__') else (r,)*3
        if rot: o.rotation_euler=rot[0]
        L.append(o)
    for o in L: o.select_set(True)
    bpy.context.view_layer.objects.active=L[0]; bpy.ops.object.join(); o=bpy.context.object; bpy.ops.object.transform_apply(); m=o.modifiers.new('r','REMESH'); m.mode='VOXEL'; m.voxel_size=vox; m.use_smooth_shade=True; m=o.modifiers.new('s','SMOOTH'); m.iterations=smooth; m.factor=.5; o.data.materials.append(mat); return o
# ------------------------------------------------------------------ what things are made of
def mat(name,col,rough=.5,metal=0.,bump=.0,bs=60.,wear=None,sheen=0.,sss=0.,coat=0.,brocade=None,dirt=.6,stretch=(1,1,1)):
    m=bpy.data.materials.new(name); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; N=t.nodes.new; L=t.links.new
    b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal; b.inputs['Sheen Weight'].default_value=sheen; b.inputs['Coat Weight'].default_value=coat; b.inputs['Coat Roughness'].default_value=.1
    tc=N('ShaderNodeTexCoord'); mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=stretch; L(tc.outputs['Object'],mp.inputs[0]); n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=bs; n.inputs['Detail'].default_value=8; L(mp.outputs[0],n.inputs['Vector'])
    big=N('ShaderNodeTexNoise'); big.inputs['Scale'].default_value=14; big.inputs['Detail'].default_value=5; L(tc.outputs['Object'],big.inputs['Vector'])
    mx=N('ShaderNodeMix'); mx.data_type='RGBA'; mx.inputs[6].default_value=(*[c*.55 for c in col],1); mx.inputs[7].default_value=(*[min(1,c*1.25) for c in col],1); L(big.outputs[0],mx.inputs[0]); out=mx.outputs[2]
    if brocade:
        v=N('ShaderNodeTexVoronoi'); v.feature='DISTANCE_TO_EDGE'; v.inputs['Scale'].default_value=brocade[1]; L(tc.outputs['Object'],v.inputs['Vector']); w=N('ShaderNodeTexWave'); w.wave_type='RINGS'; w.inputs['Scale'].default_value=brocade[1]*.5; w.inputs['Distortion'].default_value=9; w.inputs['Detail'].default_value=1; L(tc.outputs['Object'],w.inputs['Vector'])
        r=N('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.72; r.color_ramp.elements[1].position=.80; L(w.outputs[1],r.inputs[0]); q=N('ShaderNodeMix'); q.data_type='RGBA'; L(r.outputs[0],q.inputs[0]); L(out,q.inputs[6]); q.inputs[7].default_value=(*brocade[0],1); out=q.outputs[2]
    if wear:
        g=N('ShaderNodeNewGeometry'); r=N('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.50; r.color_ramp.elements[1].position=.60; L(g.outputs['Pointiness'],r.inputs[0]); q=N('ShaderNodeMix'); q.data_type='RGBA'; L(r.outputs[0],q.inputs[0]); L(out,q.inputs[6]); q.inputs[7].default_value=(*wear,1); out=q.outputs[2]
    if dirt:
        a=N('ShaderNodeAmbientOcclusion'); a.inputs['Distance'].default_value=.012; r=N('ShaderNodeMapRange'); r.inputs[1].default_value=.25; r.inputs[2].default_value=.95; r.inputs[3].default_value=1-dirt; r.inputs[4].default_value=1; L(a.outputs['AO'],r.inputs[0]); q=N('ShaderNodeMix'); q.data_type='RGBA'; q.blend_type='MULTIPLY'; q.inputs[0].default_value=1; L(out,q.inputs[6]); L(r.outputs[0],q.inputs[7]); out=q.outputs[2]
    L(out,b.inputs['Base Color'])
    if bump: u=N('ShaderNodeBump'); u.inputs['Strength'].default_value=bump; u.inputs['Distance'].default_value=.001; L(n.outputs[0],u.inputs['Height']); L(u.outputs[0],b.inputs['Normal'])
    return m
def skinmat(col,flush):
    m=bpy.data.materials.new('skin'); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; N=t.nodes.new; L=t.links.new; at=N('ShaderNodeAttribute'); at.attribute_name='tone'; tc=N('ShaderNodeTexCoord')
    n=N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=90; n.inputs['Detail'].default_value=6; L(tc.outputs['Object'],n.inputs['Vector']); k=N('ShaderNodeMapRange'); k.inputs[3].default_value=.86; k.inputs[4].default_value=1.12; L(n.outputs[0],k.inputs[0]); q=N('ShaderNodeMix'); q.data_type='RGBA'; q.blend_type='MULTIPLY'; q.inputs[0].default_value=1; L(at.outputs[0],q.inputs[6]); L(k.outputs[0],q.inputs[7]); L(q.outputs[2],b.inputs['Base Color'])
    b.inputs['Subsurface Weight'].default_value=.22; b.inputs['Subsurface Radius'].default_value=(1,.32,.16); b.inputs['Subsurface Scale'].default_value=.006; b.inputs['Roughness'].default_value=.47; b.inputs['Specular IOR Level'].default_value=.45
    v=N('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value=900; L(tc.outputs['Object'],v.inputs['Vector']); v2=N('ShaderNodeTexNoise'); v2.inputs['Scale'].default_value=260; v2.inputs['Detail'].default_value=6; L(tc.outputs['Object'],v2.inputs['Vector']); u=N('ShaderNodeBump'); u.inputs['Strength'].default_value=.22; u.inputs['Distance'].default_value=.0005; L(v.outputs[0],u.inputs['Height']); u2=N('ShaderNodeBump'); u2.inputs['Strength'].default_value=.30; u2.inputs['Distance'].default_value=.0009; L(v2.outputs[0],u2.inputs['Height']); L(u.outputs[0],u2.inputs['Normal']); L(u2.outputs[0],b.inputs['Normal']); return m
def hairmat(col,rough=.32):
    m=bpy.data.materials.new('hair'); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); o=t.nodes.new('ShaderNodeOutputMaterial'); h=t.nodes.new('ShaderNodeBsdfHairPrincipled'); h.parametrization='COLOR'; h.inputs['Color'].default_value=(*col,1); h.inputs['Roughness'].default_value=rough; h.inputs['Radial Roughness'].default_value=.4; h.inputs['Random Roughness'].default_value=.3; t.links.new(h.outputs[0],o.inputs[0]); return m
def strands(P,rad,m,tip=.25): # P[n,k,3]
    n,k=P.shape[:2]; h=bpy.data.hair_curves.new('h'); h.add_curves([k]*n); h.attributes['position'].data.foreach_set('vector',P.astype('f4').ravel()); r=h.attributes.get('radius') or h.attributes.new('radius','FLOAT','POINT'); pr=np.linspace(1,tip,k)[None]*rng.uniform(.75,1.2,(n,1))*rad; r.data.foreach_set('value',pr.astype('f4').ravel()); h.materials.append(m); o=bpy.data.objects.new('h',h); sc.collection.objects.link(o); return o
# ------------------------------------------------------------------ the man
class Man:
    def __init__(s,skin,flush=0.,eye_tilt=0.,eye_open=0.,jaw=0.,cheek=0.,brow=0.,nose=0.,chin=0.,full=0.,neck=0.,bulk=0.,age=0.,lip=0.,iris=(.055,.026,.012)):
        with bpy.data.libraries.load(SRC) as (a,b): b.objects=['GEO-body_male_realistic']
        o=b.objects[0]; sc.collection.objects.link(o); m=next(x for x in o.modifiers if x.type=='MULTIRES'); m.levels=3; bpy.context.view_layer.update(); T=o.matrix_world.translation.copy(); e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); V=np.empty(len(e.vertices)*3); e.vertices.foreach_get('co',V); V=V.reshape(-1,3); mw=np.array(o.matrix_world); V=V@mw[:3,:3].T+mw[:3,3]-np.array(T); F=np.array([p.vertices[:] for p in e.polygons]); bpy.data.objects.remove(o)
        keep=V[:,2]>1.02; F=F[keep[F].all(1)]; ix=-np.ones(len(V),int); u=np.unique(F); ix[u]=range(len(u)); V=V[u]; F=ix[F]; s.raw=V.copy()
        x,y,z=V.T; sx=np.sign(x); ax=abs(x); g=lambda px,py,pz,rx,ry,rz:np.exp(-(((ax-px)/rx)**2+((y-py)/ry)**2+((z-pz)/rz)**2)); D=np.zeros_like(V); front=np.clip((-.05-y)/.03,0,1)
        ew=g(.033,-.118,1.574,.026,.040,.017); D[:,2]+=eye_tilt*(ax-.033)*ew*4.; D[:,2]+=(z-1.574)*ew*eye_open
        D[:,0]+=sx*(jaw*g(.058,-.055,1.492,.030,.050,.026)+cheek*g(.060,-.080,1.545,.026,.045,.022)+full*g(.050,-.080,1.510,.032,.055,.032))*.01; D[:,1]-=(full*.4*g(.035,-.110,1.505,.030,.045,.030)+cheek*.5*g(.045,-.105,1.548,.022,.040,.016))*.01
        bw=g(.028,-.130,1.597,.032,.030,.0095); D[:,1]-=brow*.006*bw; D[:,2]-=brow*.0045*bw; D[:,1]+=brow*.0025*g(0,-.140,1.598,.006,.03,.010)
        D[:,0]+=sx*nose*.004*g(.014,-.140,1.535,.012,.030,.012); D[:,1]-=nose*.003*g(0,-.150,1.545,.012,.030,.020); D[:,1]-=chin*.006*g(0,-.115,1.468,.026,.040,.018); D[:,2]-=chin*.005*g(0,-.115,1.468,.035,.050,.020); D[:,2]+=lip*.002*g(.024,-.125,1.507,.010,.03,.010)
        if neck: nk=np.exp(-((z-1.43)/.045)**2)*(ax<.13); D[:,0]+=x*nk*neck; D[:,1]+=(y+.01)*nk*neck*.6
        if bulk: b=np.clip((1.42-z)/.08,0,1); D[:,0]+=x*b*bulk; D[:,1]+=y*b*bulk*.9
        if age: # furrows: the brow, from the nose to the mouth, under the eye
            for pz in(1.625,1.637,1.649): D[:,1]+=age*.0016*np.exp(-((z-pz-.002*np.cos(ax*60))/.0016)**2)*(ax<.040)*front
            l=np.clip((1.535-z)/.040,0,1); px=.021+.016*l; D[:,1]+=age*.0024*np.exp(-((ax-px)/.0026)**2)*front*((z<1.537)&(z>1.492)); D[:,1]+=age*.0022*np.exp(-((ax-.0055)/.0018)**2)*np.exp(-((z-1.600)/.010)**2)*front; D[:,1]+=age*.0014*np.exp(-((z-1.557+.12*(ax-.033)**2*30)/.0016)**2)*(abs(ax-.034)<.016)*front
        V=V+D; s.V,s.F=V,F; col=np.array(skin); tone=np.tile(col,(len(V),1)); red=np.clip(g(.045,-.110,1.540,.022,.05,.018)*.8+g(0,-.150,1.540,.016,.03,.014)*.8+g(.085,-.02,1.55,.02,.05,.04)*.7,0,1)*(.35+flush); tone=tone*(1-red[:,None]*[.02,.34,.36]); lips=np.clip(np.exp(-((z-1.5055)/.0078)**2)*(ax<.026)*front*1.25-.18,0,1); tone=tone*(1-lips[:,None]*[.10,.42,.40]); hd=unit(s.V-C); el_=np.degrees(np.arcsin(hd[:,2])); az_=np.degrees(np.arctan2(hd[:,0],-hd[:,1])); hr=np.clip((el_-low(az_)-1)/9,0,1)*(z>1.50); tone=tone*(1-.93*hr[:,None]); dk=np.clip(g(.033,-.125,1.580,.022,.03,.012),0,1)*.30; tone*=1-dk[:,None]; s.ax=ax
        o=obj('skin',V,F,skinmat(skin,flush)); a=o.data.color_attributes.new('tone','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[tone,np.ones(len(V))].astype('f4').ravel()); s.ob=o; o.data.update(); nn=np.empty(len(V)*3); o.data.vertices.foreach_get('normal',nn); s.N=nn.reshape(-1,3); s.bvh=tree(V,F); hd=V[:,2]>1.47; hf=F[hd[F].all(1)]; s.head=tree(V,hf); s.iris=iris
    def eyes(s,at):
        for q in(-1,1):
            c=EYE*[q,1,1]+[0,.0006,0]; u=unit(np.array(at)-c); u=unit(u*.7+np.array([0,-1,0])*.3); n,k=120,90; th=np.linspace(0,math.pi,k); ph=np.linspace(0,math.tau,n,False); X=unit(np.cross(u,[0,0,1.])); Y=np.cross(X,u); P=c+.01215*(np.cos(th)[:,None,None]*u+np.sin(th)[:,None,None]*(np.cos(ph)[None,:,None]*X+np.sin(ph)[None,:,None]*Y)); P+= (u*.0009)*np.exp(-(th/.42)**4)[:,None,None]; V,F=grid(P,True); a=np.degrees(np.repeat(th,n)); pp=np.tile(ph,k); col=np.tile([.60,.55,.51],(len(a),1)); ir=np.array(s.iris)*(1+.9*np.sin(pp*37)*np.sin(pp*23+1))[:,None]*(.7+.9*np.clip((a-12)/16,0,1))[:,None]; w=np.clip((29-a)/2.5,0,1)[:,None]; col=col*(1-w)+ir*w; lim=np.exp(-((a-28)/2.2)**2)[:,None]; col=col*(1-.8*lim); col=np.where((a<11.5)[:,None],.002,col)
            m=bpy.data.materials.new('eye'); m.use_nodes=True; t=m.node_tree; b=t.nodes['Principled BSDF']; at_=t.nodes.new('ShaderNodeAttribute'); at_.attribute_name='c'; t.links.new(at_.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.12; b.inputs['Coat Weight'].default_value=1; b.inputs['Coat Roughness'].default_value=.02; o=obj('eye',V,F,m); l=o.data.color_attributes.new('c','FLOAT_COLOR','POINT'); l.data.foreach_set('color',np.c_[np.clip(col,0,1),np.ones(len(a))].astype('f4').ravel())
    def skull(s,D,out=0.):
        D=np.atleast_2d(D); R=np.empty(len(D))
        for i,d in enumerate(D): h=s.head.ray_cast(Vector(C+d*.5),Vector(-d),.5); R[i]=.5-h[3] if h[0] is not None else .095
        return C+D*(np.clip(R,.07,.125)+out)[:,None]
    def front(s,x,z,off=0.): # a point on the skin of the face seen from before
        h=s.head.ray_cast(Vector((x,-.4,z)),Vector((0,1,0)),.5); p=np.array(h[0]) if h[0] else np.array([x,-.08,z]); n=np.array(h[1]) if h[0] else np.array([0,-1,0]); return p+n*off,n
    # hair of the head, combed up to a knot
    def combed(s,m,knot=(178,62),n=15000,line=HL if 'HL' in globals() else None,wild=0.,lift=.004,rad=.00016):
        az=rng.uniform(-180,180,n*2); el=np.degrees(np.arcsin(rng.uniform(-.62,.995,n*2))); ok=el>low(az)+np.abs(rng.normal(0,2.6,n*2))*(abs(az)<75)-rng.exponential(1.1,n*2); az,el=az[ok][:n],el[ok][:n]; d0=dirs(az,el); k=dirs(np.array(knot[0]*1.),np.array(knot[1]*1.)); K=14; t=np.linspace(0,1,K); om=np.arccos(np.clip(d0@k,-1,1)); so=np.maximum(np.sin(om),1e-3); D=(np.sin((1-t)[None]*om[:,None])/so[:,None])[...,None]*d0[:,None]+(np.sin(t[None]*om[:,None])/so[:,None])[...,None]*k; D=unit(D)
        P=s.skull(D.reshape(-1,3)).reshape(len(d0),K,3); c=rng.integers(0,260,len(d0)); cl=rng.normal(0,1,(260,3))*.0016; amp=np.sin(t*math.pi)[None,:,None]; P+=D*((lift*rng.uniform(.2,1.25,len(d0)))[:,None]*np.minimum(1,t*2.2)[None])[...,None]+cl[c][:,None]*amp+rng.normal(0,1,(len(d0),1,3))*(.0006+wild*.004)*amp; strands(P,rad,m,.8); return s.skull(k)[0]
    def knot(s,at,m,r=.024,n=3500): # the coil itself
        a=rng.uniform(0,math.tau,n); K=22; t=np.linspace(0,1,K); sp=rng.uniform(1.2,2.4,n); lat=rng.normal(0,.55,n); ph=a[:,None]+t[None]*sp[:,None]*math.pi; la=np.clip(lat,-1.1,1.1)[:,None]+.35*np.sin(ph*1.0); rr=r*rng.uniform(.86,1.03,n)[:,None]; P=np.stack([rr*np.cos(ph)*np.cos(la),rr*np.sin(ph)*np.cos(la),rr*1.05*np.sin(la)],-1)+at; strands(P,.00016,m,.9)
    def brows(s,m,pts,n=620,ln=.011,rad=.00013,thick=.0034): # pts: inner to outer (x,z)
        pts=np.array(pts)
        for q in(-1,1):
            u=rng.beta(1.1,1.25,n); x=np.interp(u,np.linspace(0,1,len(pts)),pts[:,0]); z=np.interp(u,np.linspace(0,1,len(pts)),pts[:,1]); w=thick*np.interp(u,[0,.25,.7,1],[.75,1,.75,.25]); z=z+rng.normal(0,.55,n)*w; L=[]
            for i in range(n):
                p,nn=s.front(q*x[i],z[i]); du=min(1,u[i]+.02); tx=np.interp(du,np.linspace(0,1,len(pts)),pts[:,0])-np.interp(du-.04,np.linspace(0,1,len(pts)),pts[:,0]); tz=np.interp(du,np.linspace(0,1,len(pts)),pts[:,1])-np.interp(du-.04,np.linspace(0,1,len(pts)),pts[:,1]); d=unit(np.array([q*tx,0,tz+(.5-u[i])*.010*(u[i]<.5)+(pts[0,1]*0)])+rng.normal(0,.0012,3)); d=unit(d-nn*(d@nn)); l=ln*rng.uniform(.6,1.15)*(1 if u[i]>.12 else .7); t=np.linspace(0,1,6)[:,None]; L.append(p+d*l*t+nn*(.0016*np.sin(t*2.2)+.0002))
            strands(np.array(L),rad,m,.15)
        for q in(-1,1): # lashes: a dark line to the lid
            L=[]
            for i in range(130):
                a=rng.uniform(-1,1); x=EYE[0]+a*.0135; z=EYE[2]+.0052*(1-a*a)+s.tilt*a; p=np.array([q*x,-.1352+.006*a*a,z]); h=s.head.find_nearest(Vector(p)); p=np.array(h[0]); t=np.linspace(0,1,5)[:,None]; L.append(p+np.array([q*a*.003,-.0045,.0006])*t+np.array([0,0,.0016])*t*t)
            strands(np.array(L),.00011,m,.2)
    tilt=0.
    def beard(s,m,n,zone,length,flow,clumps=60,curl=.0,rad=.00017,spread=.9,chest=None,K=18,stiff=.10,taper=.75): # zone(x,z)->how thick; length(x,z); flow: how far outward at the root
        L=[];ln=[];nn=[]; tries=0
        while len(L)<n and tries<n*40:
            tries+=1; x=rng.uniform(-.075,.075); z=rng.uniform(1.452,1.560)
            if rng.random()>zone(abs(x),z): continue
            p,q=s.front(x,z)
            if z<1.478 and abs(x)<.045: h=s.head.ray_cast(Vector((x,-.10+rng.uniform(0,.055),1.38)),Vector((0,0,1)),.2); p,q=(np.array(h[0]),np.array(h[1])) if h[0] and rng.random()<.5 else (p,q)
            L.append(p); nn.append(q); ln.append(length(abs(x),z)*rng.uniform(.72,1.05))
        R=np.array(L); Q=np.array(nn); ln=np.array(ln); t=np.linspace(0,1,K); gi=rng.choice(len(R),min(clumps,len(R)),False); cid=np.argmin(((R[:,None]-R[gi][None])**2).sum(-1),1)
        def grow(R,Q,ln,j): # out from the skin, then down with its own weight
            P=np.empty((len(R),K,3)); P[:,0]=R; d=unit(Q*flow+np.array([0,-.15,-.75])+j); st=ln/(K-1)
            for k in range(1,K): d=unit(d+np.array([0,.02,-1.])*stiff*(1+2.2*(k/K))); P[:,k]=P[:,k-1]+d*st[:,None]
            return P
        G=grow(R[gi],Q[gi],ln[gi],rng.normal(0,.05,(len(gi),3))); P=grow(R,Q,ln,rng.normal(0,.07,(len(R),3))); w=(t**.8*spread)[None,:,None]; off=(R-R[gi][cid])[:,None]*(1-taper*t[None,:,None]); P=P*(1-w)+(G[cid]+off+rng.normal(0,.0012,(len(R),1,3)))*w
        if taper: P[...,0]*=1-.45*t[None]*np.clip(ln/.12,0,1)[:,None]
        ph=rng.uniform(0,6.28,len(gi))[cid]; P[...,0]+=curl*np.sin(t[None]*9+ph[:,None])*t[None]; P[...,1]+=curl*.6*np.cos(t[None]*8+ph[:,None])*t[None]
        if chest:
            for i in range(len(P)):
                for k in range(4,K,1):
                    h=chest.ray_cast(Vector((P[i,k,0],-.6,P[i,k,2])),Vector((0,1,0)),.9)
                    if h[0] and h[0][1]-.006<P[i,k,1]: P[i,k,1]=h[0][1]-.006-rng.uniform(0,.014)
            P[:,1:-1,1]=(P[:,:-2,1]+2*P[:,1:-1,1]+P[:,2:,1])/4
        strands(P,rad,m,.3)
    def tache(s,m,path,n=900,rad=.00016,thick=.0035,spread=.002): # path: from the middle outward (x,z,out)
        pa=np.array(path,float)
        for q in(-1,1):
            K=14; u0=rng.beta(1,1.7,n)*.55; u1=np.clip(u0+rng.uniform(.30,.60,n),0,1); L=[]
            for i in range(n):
                u=np.linspace(u0[i],u1[i],K); g=np.linspace(0,1,len(pa)); x=np.interp(u,g,pa[:,0]); z=np.interp(u,g,pa[:,1]); o=np.interp(u,g,pa[:,2]); w=thick*(1-.85*u); j=rng.uniform(-1,1); p,nr=s.front(q*max(x[0],.0012),z[0]+j*w[0]); P=np.empty((K,3)); P[0]=p
                for k in range(1,K):
                    f,_=s.front(q*min(x[k],.050),max(1.49,z[k]+j*w[k])); P[k]=[q*x[k],min(f[1]-.0008,f[1])-o[k]-.002*math.sin(k/K*3.1),z[k]+j*w[k]]
                P[1:]+=rng.normal(0,spread*.35,3)*np.linspace(0,1,K-1)[:,None]; L.append(P)
            strands(np.array(L),rad,m,.25)
def low(az): return np.interp(abs(az),[0,35,55,72,82,92,104,125,180],[23,28,22,10,-10,4,2,-16,-34]) # where the hair begins, by the bearing round the head
# ------------------------------------------------------------------ dress
class Dress:
    def __init__(s,man,off=.016):
        V,F=man.V,man.F; z=V[:,2]; neck=1.452-.35*np.clip(-V[:,1]-.02,0,.1); k=z<1.455; f=F[k[F].all(1)]; u=np.unique(f); ix=-np.ones(len(V),int); ix[u]=range(len(u)); P=V[u]+man.N[u]*off; f=ix[f]
        o=obj('m',P,f,mat('x',(.1,.1,.1)),mods=[('SMOOTH',dict(factor=.6,iterations=40))]); bpy.context.view_layer.update(); e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); s.V=np.array([v.co for v in e.vertices]); s.F=f; bpy.data.objects.remove(o); s.t=tree(s.V,s.F); s.man=man; s.seen=[]
    def at(s,az,z,off=0.): # the point of the dressed body at this bearing and height
        d=dirs(np.array(az*1.),np.array(0.)); c=np.array([0,-.005,z]); h=s.t.ray_cast(Vector(c+d*.6),Vector(-d),.6); 
        if h[0] is None: return c+d*(.10+off),d
        return np.array(h[0])+np.array(h[1])*off,np.array(h[1])
    def cloth(s,m,keep,off=.0,folds=.0,thick=.004,seed=1):
        k=keep(s.V); f=s.F[k[s.F].all(1)]; u=np.unique(f); ix=-np.ones(len(s.V),int); ix[u]=range(len(u)); P=s.V[u]; n=unit(P-np.array([0,0,1])*P[:,2:]-[0,.0,0]); P=P+n*(off+folds*(noise(P*[1,1,.35],26,seed)*.6+noise(P*[1,1,.5],60,seed)*.25))[:,None]; s.seen.append((P,ix[f])); return obj('cloth',P,ix[f],m,mods=[('SOLIDIFY',dict(thickness=thick,offset=1)),('SUBSURF',dict(levels=0,render_levels=1))])
    def band(s,pts,width,m,off=.006,thick=.004,trim=None,n=60): # a strip laid on the body along (x,z) seen from before
        pts=np.array(pts,float); t=np.linspace(0,len(pts)-1,n); X=np.interp(t,range(len(pts)),pts[:,0]); Z=np.interp(t,range(len(pts)),pts[:,1]); 
        for _ in range(4): X[1:-1]=(X[:-2]+2*X[1:-1]+X[2:])/4; Z[1:-1]=(Z[:-2]+2*Z[1:-1]+Z[2:])/4
        T=unit(np.c_[np.gradient(X),np.gradient(Z)]); N=np.c_[-T[:,1],T[:,0]]; rows=[]
        for w in np.linspace(-.5,.5,7):
            r=[]
            for i in range(n):
                x=X[i]+N[i,0]*w*width; z=Z[i]+N[i,1]*w*width; h=s.t.ray_cast(Vector((x,-.6,z)),Vector((0,1,0)),.9); g=s.man.bvh.ray_cast(Vector((x,-.6,z)),Vector((0,1,0)),.9); y=min([q[0][1] for q in(h,g) if q[0]]+[.06]); r.append([x,y-off-.0015*math.cos(w*3),z])
            rows.append(r)
        V,F=grid(np.array(rows)); obj('band',V,F,m,mods=[('SOLIDIFY',dict(thickness=thick,offset=0)),('SUBSURF',dict(levels=0,render_levels=2))]); s.seen.append((V,F))
        if trim:
            for j in(0,-1): tube(np.array(rows)[j][::6]+[0,-.0012,0],[.0016],trim,8,4)
    def plates(s,m,z0,z1,a0,a1,w=.021,h=.027,off=.006,kind='round',trim=None,lace=None): # lamellae laid like a roof, from below upward
        rows=np.arange(z0,z1,h*.62); V=[];F=[]; Lv=[]
        g=np.array([(-.5,.5),(-.5,-.15),(-.40,-.36),(-.2,-.49),(0,-.53),(.2,-.49),(.40,-.36),(.5,-.15),(.5,.5)]) if kind=='round' else np.array([(-.5,.5),(-.5,-.5),(0,-.5),(.5,-.5),(.5,.5)]) if kind=='box' else np.array([(-.5,.5),(-.5,-.10),(0,-.60),(.5,-.10),(.5,.5)])
        for j,z in enumerate(rows):
            aa=np.arange(a0,a1+.1,1.5); pp=np.array([s.at(a,z)[0] for a in aa]); arc=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pp,axis=0),axis=1))]; mid=np.interp(0,aa,arc); k0=np.arange(-60,61)+(.5 if j%2 else 0); al=mid+k0*w*.97; al=al[(al>0)&(al<arc[-1])]
            for a in np.interp(al,arc,aa):
                p,nr=s.at(a,z,off+.0016*(j%2)); nr=unit(nr+np.array([0,0,.10])); X=unit(np.cross([0,0,1.],nr)); Y=np.cross(nr,X); b=len(V); q=.94
                for lift,sc_ in((0,1.),(.0022,.90),(.0030,.62)): V+=[p+X*u*w*q*sc_+Y*v*h*sc_+nr*(lift+.0035*(.5-v)) for u,v in g]
                k=len(g)
                for r in range(2): F+=[(b+r*k+i,b+r*k+(i+1)%k,b+(r+1)*k+(i+1)%k,b+(r+1)*k+i) for i in range(k)]
                F.append(tuple(b+2*k+i for i in range(k)))
                if lace: Lv.append((p+Y*h*.20+nr*.0052,.0021))
        o=obj('plates',V,F,m,smooth=False); s.seen.append((np.array(V),[f for f in F]))
        if lace: 
            LV=[];LF=[]; sp=[dirs(np.array(a*1.),np.array(e*1.)) for e in(-60,0,60) for a in range(0,360,60)]
            for c,r in Lv: b=len(LV); LV+=[c+q*r for q in sp]; LF+=[(b+j*6+i,b+j*6+(i+1)%6,b+(j+1)*6+(i+1)%6,b+(j+1)*6+i) for j in range(2) for i in range(6)]
            obj('lace',LV,LF,lace)
        return o
    def chest(s): V=[];F=[]; b=0; 
    def front_tree(s):
        V=[];F=[];b=0
        for v,f in s.seen+[(s.V,s.F)]: V+=list(v); F+=[tuple(int(i)+b for i in q) for q in f]; b+=len(v)
        return tree(V,F)
def shoulder(side,m,trim,beast=None,r=(.088,.092,.098),c=(.196,.010,1.372),rows=5,kind='round',gem=None,tile=(.022,.028)): # a guard of plates under a beast that swallows the arm
    c=np.array(c)*[side,1,1]; V=[];F=[]; R=np.array(r)
    for j in range(rows):
        th=math.radians(26+j*19); z=math.cos(th); rr=math.sin(th); n=max(10,int(math.tau*rr*R[0]/tile[0]))
        for i in range(n):
            a=(i+.5*(j%2))/n*math.tau; nr=np.array([math.cos(a)*rr,math.sin(a)*rr,z]); p=c+nr*R+[side*.010*j,0,-.006*j]; nr=unit(nr/R); X=unit(np.cross([0,0,1.],nr)); Y=np.cross(nr,X); b=len(V); g=np.array([(-.5,.5),(-.5,-.15),(-.40,-.36),(-.2,-.49),(0,-.53),(.2,-.49),(.40,-.36),(.5,-.15),(.5,.5)]) if kind=='round' else np.array([(-.5,.5),(-.5,-.5),(0,-.5),(.5,-.5),(.5,.5)]); k=len(g)
            for lift,q in((0,1.),(.0024,.90),(.0034,.60)): V+=[p+X*u*tile[0]*q+Y*v*tile[1]*1.62*q+nr*(lift+.006*(.5-v)) for u,v in g]
            for s in range(2): F+=[(b+s*k+e,b+s*k+(e+1)%k,b+(s+1)*k+(e+1)%k,b+(s+1)*k+e) for e in range(k)]
            F.append(tuple(b+2*k+e for e in range(k)))
    obj('sh',V,F,m,smooth=False); a=np.linspace(0,math.tau,40,False); base=np.stack([np.cos(a)*R[0]*.985+c[0]+side*.010*rows,np.sin(a)*R[1]*.985+c[1],np.full(40,c[2]+math.cos(math.radians(26+rows*19-12))*R[2]-.006*rows-.012)],-1); tube(np.r_[base,base[:2]],[.0050],trim,10,2)
    if beast:
        o=c+np.array([side*.002,-.030,.088]); f=unit(np.array([side*.55,-.80,.18])); X=unit(np.cross(f,[0,0,1.])); U=np.cross(X,f); q=lambda u,v,w:tuple(o+X*u+U*v+f*w); S=.92
        blob([(q(0,0,0),.036),(q(0,-.012,.026),.022),(q(0,.004,.030),.012),(q(.016,.014,.024),.011),(q(-.016,.014,.024),.011),(q(.016,-.014,.030),.012),(q(-.016,-.014,.030),.012),(q(0,-.030,.020),.014),(q(.030,0,.006),.016),(q(-.030,0,.006),.016),(q(.024,.022,.012),.012),(q(-.024,.022,.012),.012),(q(0,.026,.014),.013),(q(.034,-.018,-.004),.014),(q(-.034,-.018,-.004),.014)],beast,.0014,110)
        for e in(-1,1): tube([q(e*.020,.024,.008),q(e*.034,.046,.000),q(e*.032,.064,-.016)],[.0070,.0052,.0006],beast,10); tube([q(e*.011,-.022,.036),q(e*.012,-.036,.040),q(e*.010,-.046,.034)],[.0034,.0026,.0003],mat('fang',(.75,.68,.52),.35),8); blob([(q(e*.0155,.0085,.0335),.0046)],gem or mat('beye',(.50,.02,.01),.12,coat=1.),.0008,1)
        for w in np.linspace(-1,1,11): tube([q(.034*w,.012-.03*abs(w),-.006),q(.050*w,.020-.055*abs(w),-.014),q(.060*w,.010-.075*abs(w),-.030)],[.0052,.0042,.0004],beast,8) # the mane
def cap(man,m,edge,rise,rows=26,cols=120,mods=(),name='cap',top=90): # a thing worn on the head: edge(az)->lowest elevation, rise(az,t)->distance from the scalp
    az=np.linspace(-180,180,cols,False); P=np.empty((rows,cols,3))
    for j,t in enumerate(np.linspace(0,1,rows)): el=edge(az)*(1-t)+(top-.01)*t; d=dirs(az,el); P[j]=man.skull(d)+d*rise(az,t)[:,None]
    for _ in range(3): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4; P=(np.roll(P,1,1)+2*P+np.roll(P,-1,1))/4
    V,F=grid(P,True); F=F+[tuple(range((rows-1)*cols,rows*cols))]; return obj(name,V,F,m,mods=mods),P
def ring(P,r,m,n=10): tube(np.r_[P[::3],P[:4:3]],[r],m,n,3)
def disc(c,nr,r,m,rim=None,gem=None,thick=.004):
    nr=unit(np.array(nr,float)); X=unit(np.cross(nr,[0.02,0,1.])); Y=np.cross(nr,X); a=np.linspace(0,math.tau,48,False); pr=[(1,0),(1,thick),(.90,thick*1.5),(.80,thick*1.1),(.45,thick*1.9),(0.01,thick*2.3)]; P=np.array([[np.array(c)+(X*math.cos(t)+Y*math.sin(t))*r*q+nr*h for t in a] for q,h in pr]); V,F=grid(P,True); obj('disc',V,F,m)
    if rim: ring(P[1],r*.07,rim)
    if gem: blob([(tuple(np.array(c)+nr*thick*2),r*.34)],gem,r*.03,1)
def feather(path,w,base,bar,tip): # a pheasant's tail: a quill, and barbs on either side, barred
    path=np.array(path,float); n=900; t=np.sort(rng.uniform(0,1,n)); k=np.linspace(0,1,len(path)); K=6
    p=np.stack([np.interp(t,k,path[:,i]) for i in range(3)],-1); q=np.linspace(0,1,80); Q=np.stack([np.interp(q,k,path[:,i]) for i in range(3)],-1)
    for _ in range(30): Q[1:-1]=(Q[:-2]+2*Q[1:-1]+Q[2:])/4
    p=np.stack([np.interp(t,q,Q[:,i]) for i in range(3)],-1); T=unit(np.stack([np.interp(t,q,np.gradient(Q[:,i])) for i in range(3)],-1)); view=np.array([.35,-.93,.1]); N=unit(np.cross(T,view)); tube(Q[::4],[.0016,.0004],base,8,3); wd=w*np.interp(t,[0,.06,.3,.8,1],[.1,.7,1,.6,.1])
    for m_,sel in((base,((t*26).astype(int)%2==0)&(t<.96)),(bar,((t*26).astype(int)%2==1)&(t<.96)),(tip,t>=.96)):
        for e in(-1,1):
            i=np.where(sel)[0]; i=np.repeat(i,5); j=rng.uniform(-.004,.004,(len(i),1)); u=np.linspace(0,1,K)[None,:,None]; P=p[i][:,None]+T[i][:,None]*j[:,None]+(N[i]*e)[:,None]*wd[i][:,None,None]*u+T[i][:,None]*wd[i][:,None,None]*u**1.4*1.1+rng.normal(0,.0005,(len(i),1,3))*u; strands(P,.00022,m_,.5)
def plume(at,m,n=2600,ln=.16,r=.012,lean=(0,.35,0),K=16,stiff=.16): # horsehair from the spike of a helmet
    a=rng.uniform(0,math.tau,n); rr=r*np.sqrt(rng.uniform(0,1,n)); P=np.empty((n,K,3)); P[:,0]=np.array(at)+np.c_[rr*np.cos(a),rr*np.sin(a),np.zeros(n)]; d=unit(np.c_[np.cos(a)*rng.uniform(.1,.8,n),np.sin(a)*rng.uniform(.1,.8,n),np.ones(n)]+np.array(lean)); st=ln*rng.uniform(.65,1.05,n)/(K-1)
    for k in range(1,K): d=unit(d+np.array([0,.02,-1.])*stiff+rng.normal(0,.02,(n,3))); P[:,k]=P[:,k-1]+d*st[:,None]
    strands(P,.00024,m,.5)
def fur(D,m,pts,width,n=16000,ln=.032): # a collar of fur lying along (x,y,z)
    pts=np.array(pts,float); u=rng.uniform(0,1,n); k=np.linspace(0,1,len(pts)); c=np.stack([np.interp(u,k,pts[:,i]) for i in range(3)],-1); T=unit(np.stack([np.interp(np.minimum(1,u+.02),k,pts[:,i])-np.interp(np.maximum(0,u-.02),k,pts[:,i]) for i in range(3)],-1)); A=unit(np.cross(T,[0,0,1.])); B=np.cross(A,T); a=rng.uniform(0,math.tau,n); nr=A*np.cos(a)[:,None]+B*np.sin(a)[:,None]; r=width*(.9+.25*noise(c,40,3)); P0=c+nr*r[:,None]; K=7; t=np.linspace(0,1,K)[None,:,None]; l=ln*rng.uniform(.5,1.1,n)[:,None,None]; cl=noise(c+nr*.02,120,5)[:,None]; d=unit(nr+T*.5*cl+[0,0,-.35]); P=P0[:,None]+d[:,None]*l*t+np.array([0,0,-1])*l*t**2*.55; strands(P,.00022,m,.1)
    V=[];F=[]; tube(pts,[width*.92],mat('furbase',(.05,.04,.03),.9),16,4)
# ------------------------------------------------------------------ the light and the picture
def stage(back,glow,cam_az=24,el=4,look=(0,-.03,1.528),dist=1.80,lens=100,key=(1,.90,.76),rim=(.55,.72,1),rim2=(1,.55,.30),w=768,h=960,spl=160,keyp=1.):
    sc.render.engine='CYCLES'; pr=bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type='METAL'; pr.get_devices()
    for d in pr.devices: d.use=d.type=='METAL'
    sc.cycles.device='GPU'; sc.cycles.samples=spl; sc.cycles.use_denoising=True; sc.render.resolution_x=w; sc.render.resolution_y=h; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=.0
    dist*=.84; look=(look[0],look[1],look[2]+.012); L=Vector(look); d=Vector(dirs(np.array(cam_az*1.),np.array(el*1.))); c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera=c; c.data.lens=lens; c.location=L+d*dist; c.rotation_euler=d.to_track_quat('Z','Y').to_euler(); c.data.dof.use_dof=True; c.data.dof.focus_distance=dist-.10; c.data.dof.aperture_fstop=5.6
    def area(az,e,r,size,p,col):
        l=bpy.data.objects.new('l',bpy.data.lights.new('l','AREA')); l.data.size=size; l.data.energy=p; l.data.color=col; v=Vector(dirs(np.array(az*1.),np.array(e*1.))); l.location=L+v*r; l.rotation_euler=v.to_track_quat('Z','Y').to_euler(); sc.collection.objects.link(l)
    area(cam_az-52,36,1.3,.45,21*keyp,key); area(cam_az+38,4,1.6,1.1,1.3*keyp,(.70,.82,1)); area(cam_az+145,28,1.2,.5,30,rim); area(cam_az-140,22,1.2,.5,20,rim2)
    wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; wd.node_tree.nodes['Background'].inputs[0].default_value=(.045,.055,.075,1); wd.node_tree.nodes['Background'].inputs[1].default_value=.45
    m=bpy.data.materials.new('back'); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); N=t.nodes.new; K=t.links.new; o=N('ShaderNodeOutputMaterial'); e=N('ShaderNodeEmission'); K(e.outputs[0],o.inputs[0]); tc=N('ShaderNodeTexCoord'); mp=N('ShaderNodeMapping'); mp.inputs['Location'].default_value=(-.5,-.60,0); K(tc.outputs['UV'],mp.inputs[0]); g=N('ShaderNodeTexGradient'); g.gradient_type='SPHERICAL'; mp.inputs['Scale'].default_value=(1,1,1); K(mp.outputs[0],g.inputs[0]); ns=N('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=2.6; ns.inputs['Detail'].default_value=7; ns.inputs['Distortion'].default_value=1.2; K(tc.outputs['UV'],ns.inputs['Vector']); mu=N('ShaderNodeMath'); mu.operation='MULTIPLY'; K(g.outputs[1],mu.inputs[0]); K(ns.outputs[0],mu.inputs[1]); r=N('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.16; r.color_ramp.elements[1].position=.85; r.color_ramp.elements[0].color=(*back,1); r.color_ramp.elements[1].color=(*glow,1); K(mu.outputs[0],r.inputs[0]); K(r.outputs[0],e.inputs[0])
    bpy.ops.mesh.primitive_plane_add(size=1.5,location=L-d*.75); p=bpy.context.object; p.rotation_euler=d.to_track_quat('Z','Y').to_euler(); p.data.materials.append(m); p.visible_diffuse=False; p.visible_glossy=False; return np.array(c.location)
# ------------------------------------------------------------------ who they are
GOLD=lambda:mat('gold',(.60,.36,.10),.30,1.,.25,120,wear=(1.,.78,.38)); STEEL=lambda c=(.30,.31,.33),r=.34:mat('steel',c,r,1.,.25,150,wear=(.85,.85,.85)); BLACK=(.012,.009,.008)
def yu(): # a face like dark jujubes, the eyes of a phoenix, brows like silkworms, and the beard; green and gold
    m=Man((.43,.145,.080),.25,eye_tilt=.20,eye_open=-.22,jaw=.5,cheek=.5,brow=.9,nose=.5,chin=.6,neck=.10,bulk=.10,age=.7,lip=-.5); m.tilt=.0022; g=GOLD(); hair=hairmat(BLACK); green=mat('green',(.030,.135,.060),.62,0,.5,420,sheen=.25,brocade=((.42,.30,.09),30)); deep=mat('deep',(.012,.060,.032),.70,0,.4,420,sheen=.2); scale=mat('sc',(.055,.095,.065),.36,1.,.3,130,wear=(.72,.58,.30))
    d=Dress(m); d.cloth(deep,lambda V:V[:,2]<1.445); d.band([(.085,1.470),(.050,1.415),(-.010,1.345),(-.060,1.28)],.030,mat('white',(.62,.58,.48),.8,0,.3,400),.007,trim=None); d.band([(-.085,1.470),(-.050,1.415),(.010,1.345),(.060,1.28)],.034,green,.011,trim=g); d.plates(scale,1.12,1.372,-62,62,.022,.028,.008,lace=g); d.band([(-.115,1.365),(-.06,1.352),(0,1.346),(.06,1.352),(.115,1.365)],.018,g,.017); disc((0,-.172,1.275),(0,-1,.12),.040,g,g,mat('jade',(.03,.28,.13),.10,coat=1.))
    for q in(-1,1): shoulder(q,scale,g,g)
    k=lambda V:(V[:,1]>.030)|((abs(V[:,0])>.13)&(V[:,1]>-.03)); d.cloth(green,lambda V:k(V)&(V[:,2]<1.44),.030,.030,.005)
    e=lambda az:np.interp(abs(az),[0,40,75,100,130,180],[27,25,14,6,-12,-30]); f=lambda az,t:.0075+.030*np.exp(-((t-.55)/.34)**2)*(.55+.45*-np.cos(np.radians(az)))+.0035*np.sin(np.radians(az)*9+t*7)*t*(1-t)*4; _,P=cap(m,green,e,f,mods=[('SOLIDIFY',dict(thickness=.003)),('SUBSURF',dict(levels=0,render_levels=1))]); cap(m,deep,lambda az:e(az)-2,lambda az,t:np.full_like(az,.0085)+.0015*np.sin(np.radians(az)*30)*.3,rows=6,top=40,name='under') if 0 else None
    for j,r in((1,.0042),(4,.0030)): ring(P[j]+unit(P[j]-C)*.002,r,g)
    fr=P[2,60]; disc(fr+[0,-.002,.006],(0,-1,.35),.017,g,g,mat('ruby',(.45,.012,.01),.08,coat=1.)); 
    for q in(-1,1): tube([P[8,0]+[q*.01,.004,0],P[8,0]+[q*.030,.035,-.035],P[8,0]+[q*.050,.030,-.110],P[8,0]+[q*.070,.020,-.20]],[.007,.013,.014,.010],green)
    m.combed(hair,(180,10),9000,lift=.002); m.brows(hair,[(.008,1.5925),(.020,1.5985),(.034,1.6040),(.050,1.6095),(.059,1.6075)],1000,.014,thick=.0040)
    ch=d.front_tree(); z=lambda x,z:1. if z<1.490 and x<.044 else .30 if .044<x<.068 and z<1.474+(x-.044)*1.6 else 0.; m.beard(hair,10000,z,lambda x,z:max(.07,.37-3.4*max(0,x-.018)-(z-1.452)*.4),.45,70,.005,chest=ch,K=26,stiff=.22,taper=.45); m.tache(hair,[(.002,1.5185,.001),(.014,1.5165,.002),(.027,1.506,.003),(.034,1.480,.006),(.036,1.43,.016),(.034,1.39,.026)],1500,thick=.0040)
    return m,dict(back=(.006,.014,.010),glow=(.10,.17,.07),rim=(.65,.95,.75),rim2=(1,.62,.30))
def bu(): # the crown of purple gold, two long feathers, red brocade and mail with beasts; no man could stand against him
    m=Man((.60,.37,.255),.05,eye_tilt=.16,eye_open=-.10,jaw=.55,cheek=.35,brow=1.1,nose=.25,chin=.45,neck=.10,bulk=.10,age=.25,lip=-.8,iris=(.10,.045,.015)); m.tilt=.0018; g=GOLD(); hair=hairmat(BLACK,.28); red=mat('red',(.30,.016,.014),.55,0,.5,420,sheen=.3,brocade=((.62,.40,.10),34)); dark=mat('dk',(.05,.008,.010),.7,0,.4,400); sil=mat('sil',(.34,.33,.35),.28,1.,.3,140,wear=(.95,.90,.80))
    d=Dress(m); d.cloth(dark,lambda V:V[:,2]<1.447); d.band([(.085,1.470),(.050,1.415),(-.010,1.345),(-.060,1.28)],.030,mat('w',(.58,.50,.38),.8,0,.3,400),.007); d.band([(-.085,1.470),(-.050,1.415),(.010,1.345),(.060,1.28)],.034,red,.011,trim=g); d.plates(sil,1.12,1.372,-62,62,.021,.026,.008,'point',lace=g); d.band([(-.12,1.368),(-.06,1.352),(0,1.345),(.06,1.352),(.12,1.368)],.020,g,.017)
    o=np.array([0,-.178,1.285]); q=lambda u,v,w:tuple(o+np.array([u,-w,v])); blob([(q(0,0,0),(.044,.018,.040)),(q(0,-.014,.016),.020),(q(.018,.014,.014),.012),(q(-.018,.014,.014),.012),(q(.016,-.014,.018),.012),(q(-.016,-.014,.018),.012),(q(0,.006,.020),.011),(q(.034,.004,.004),.015),(q(-.034,.004,.004),.015)],g,.0014,110)
    for s in(-1,1): tube([q(s*.022,.026,.006),q(s*.040,.050,.006),q(s*.030,.066,.008)],[.007,.005,.0006],g); tube([q(s*.010,-.022,.026),q(s*.011,-.040,.026)],[.0036,.0004],mat('fg',(.78,.70,.55),.3)); blob([(q(s*.017,.010,.026),.0048)],mat('ey',(.55,.02,.01),.1,coat=1.),.0008,1)
    for s in(-1,1): shoulder(s,sil,g,g,kind='round')
    d.cloth(red,lambda V:((V[:,1]>.030)|((abs(V[:,0])>.13)&(V[:,1]>-.03)))&(V[:,2]<1.44),.030,.032,.005); wf=hairmat((.55,.50,.44),.5); fur(d,wf,[(-.150,-.075,1.405),(-.125,-.020,1.450),(-.080,.050,1.475),(0,.080,1.485),(.080,.050,1.475),(.125,-.020,1.450),(.150,-.075,1.405)],.020,17000,.034)
    at=m.combed(hair,(180,70),17000,lift=.005); top=np.array([0,.004,1.716]); m.knot(top,hair,.022)
    # the crown: a band about the knot, three tongues before, a pin through it
    a=np.linspace(0,math.tau,72,False); base=top-[0,0,.022]; pr=[(.030,-.006),(.033,0),(.030,.010),(.032,.022),(.028,.024)]; P=np.array([[base+[math.cos(t)*r,math.sin(t)*r,z] for t in a] for r,z in pr]); V,F=grid(P,True); obj('crown',V,F,g,mods=[('SOLIDIFY',dict(thickness=.002))]); ring(P[1],.0026,g); ring(P[3],.0022,g); pg=mat('pg',(.13,.03,.16),.25,1.,.2,140,wear=(.8,.55,.5))
    for ang,h in((0,.066),(-38,.050),(38,.050),(-74,.036),(74,.036)):
        u=dirs(np.array(ang*1.),np.array(0.)); X=np.cross(u,[0,0,1.]); sh=np.array([(-.011,0),(-.013,.35),(-.007,.62),(-.0095,.74),(0,1.),(.0095,.74),(.007,.62),(.013,.35),(.011,0)]); V=[base+u*(.033+.004*t)+X*x+np.array([0,0,1])*(t*h+.016) for x,t in sh]; obj('tongue',V,[tuple(range(9))],g if ang in(0,-74,74) else pg,smooth=False,mods=[('SOLIDIFY',dict(thickness=.004,offset=0)),('BEVEL',dict(width=.0011,segments=3))])
    blob([(tuple(base+[0,-.040,.034]),.0072)],mat('ruby',(.50,.012,.01),.06,coat=1.),.0008,1); tube([base+[-.058,0,.010],base+[.058,0,.010]],[.0026],g); [blob([(tuple(base+[s*.060,0,.010]),.0052)],g,.0008,1) for s in(-1,1)]
    b1=hairmat((.42,.20,.055),.45);b2=hairmat((.030,.014,.008),.45);b3=hairmat((.55,.40,.22),.5)
    for s in(-1,1): feather([base+[s*.024,.006,.018],base+[s*.055,.030,.110],base+[s*.120,.080,.205],base+[s*.215,.140,.240],base+[s*.300,.190,.190],base+[s*.350,.215,.080]],.013,b1,b2,b3)
    az=np.linspace(-95,95,40); band=np.array([m.skull(dirs(np.array(x),np.array(np.interp(abs(x),[0,40,95],[33,30,20]))),.0062)[0] for x in az]); tube(band,[.0034],g,10,3); tube(band+[0,0,.006],[.0016],g,8,3); disc(band[20]+[0,-.002,.004],(0,-1,.45),.013,g,g,mat('ru',(.50,.012,.01),.06,coat=1.))
    for s in(-1,1): # a lock before either ear
        n=420; r=m.skull(dirs(s*rng.uniform(74,84,n),rng.uniform(6,22,n))); K=18; t=np.linspace(0,1,K); tip=np.array([s*.092,-.070,1.400]); mid=np.array([s*.094,-.072,1.50]); P=(1-t)[None,:,None]**2*r[:,None]+2*((1-t)*t)[None,:,None]*(mid+rng.normal(0,.003,(n,1,3)))+(t**2)[None,:,None]*(tip+rng.normal(0,.0035,(n,1,3))+np.array([0,0,1])*rng.uniform(-.03,.05,(n,1,1))); strands(P,.00017,hair,.3)
    m.brows(hair,[(.009,1.5905),(.022,1.5960),(.038,1.6030),(.054,1.6060)],900,.011,thick=.0036); return m,dict(back=(.016,.004,.004),glow=(.34,.075,.030),rim=(.70,.80,1.),rim2=(1,.40,.18),look=(0,-.02,1.562),dist=2.05)
def robe(d,m,inner,coat,g,white=(.60,.56,.46)): # the under-robe and the two collars that cross
    d.cloth(inner,lambda V:V[:,2]<1.447); d.band([(.085,1.470),(.050,1.415),(-.010,1.345),(-.060,1.28)],.030,mat('wh',white,.8,0,.3,400),.007); d.band([(-.085,1.470),(-.050,1.415),(.010,1.345),(.060,1.28)],.034,coat,.011,trim=g)
def mantle(d,cl): d.cloth(cl,lambda V:((V[:,1]>.030)|((abs(V[:,0])>.13)&(V[:,1]>-.03)))&(V[:,2]<1.44),.030,.032,.005)
COLLAR=[(-.150,-.075,1.405),(-.125,-.020,1.450),(-.080,.050,1.475),(0,.080,1.485),(.080,.050,1.475),(.125,-.020,1.450),(.150,-.075,1.405)]
YOKE=[(-.12,1.368),(-.06,1.352),(0,1.345),(.06,1.352),(.12,1.368)]
def crest(c,g,stone,w=.030,h=.046): # the plate on the brow: a flame about a stone
    sh=[(0,1.25),(.18,.75),(.5,.95),(.42,.45),(.85,.45),(.60,.05),(.75,-.25),(.35,-.30),(0,-.55)]; sh=sh+[(-x,y) for x,y in sh[-2:0:-1]]; V=[np.array(c)+[x*w*.62,-.002+.006*abs(x),y*h*.55] for x,y in sh]; obj('crest',V,[tuple(range(len(V)))],g,smooth=False,mods=[('SOLIDIFY',dict(thickness=.005,offset=0)),('BEVEL',dict(width=.0014,segments=3))]); blob([(tuple(np.array(c)+[0,-.006,.002]),(.0068,.005,.0088))],stone,.0007,1)
def helmet(man,bowl,g,stone,tail=None,plum=None,ribs=10,ln=.16,lean=(0,.35,0)): # a bowl in ribbed panels, a brim, guards over the neck, and horsehair
    e=lambda az:np.interp(abs(az),[0,40,70,100,180],[19,17,10,5,-6]); rise=lambda az,t:.013+.012*t+.0016*np.abs(np.sin(np.radians(az)*ribs/2))*(1-t)+.010*np.clip((t-.86)/.14,0,1); _,P=cap(man,bowl,e,rise,rows=30,cols=160,mods=[('SOLIDIFY',dict(thickness=.003))]); ring(P[0]+unit(P[0]-C)*.002,.0045,g,12); ring(P[4]+unit(P[4]-C)*.0008,.0022,g)
    for a in np.arange(0,360,360/ribs): i=int(a/360*160)%160; tube(P[4:28:3,i]+unit(P[4:28:3,i]-C)*.0006,[.0024,.0014],g,8,3)
    top=P[-1].mean(0); blob([(tuple(top),(.014,.014,.006)),(tuple(top+[0,0,.010]),.009),(tuple(top+[0,0,.022]),.006)],g,.0012,3); tube([top+[0,0,.02],top+[0,0,.052]],[.0042,.0022],g); crest(P[2,80]+[0,-.004,.010],g,stone)
    if plum: plume(top+[0,0,.046],plum,3800,ln*.80,.006,(0,.25,0),stiff=.75)
    if tail: # rows of plates from ear to ear behind
        V=[];F=[]; gk=np.array([(-.5,.5),(-.5,-.15),(-.2,-.49),(.2,-.49),(.5,-.15),(.5,.5)])
        for j in range(5):
            for a in np.arange(66+(3.5 if j%2 else 0),296,7.): 
                n=dirs(np.array(a),np.array(0.)); q=C+n*(.112+.005*j)*np.array([1,1.06,1])+[0,0,.004-.021*j-.010*(1-abs(math.cos(math.radians(a-180))))*0]; X=np.cross([0,0,1.],n); b=len(V)
                for l,u in((0,1.),(.002,.88)): V+=[q+X*x*.0145*u+np.array([0,0,1])*y*.030*u+n*(l+.004*(.5-y)) for x,y in gk]
                F+=[(b+i,b+(i+1)%6,b+6+(i+1)%6,b+6+i) for i in range(6)]+[tuple(range(b+6,b+12))]
        obj('nape',V,F,tail,smooth=False)
    return P
def guan(at,g,body,h=.040,w=.026,pin=.060): # a small crown over the knot, with a pin through it
    a=np.linspace(0,math.tau,64,False); pr=[(w*1.08,-.008),(w*1.16,0),(w*1.06,.006),(w*1.12,h*.55),(w*.98,h*.80),(w*.55,h*.98),(.001,h)]; P=np.array([[np.array(at)+[math.cos(t)*r*(1+.05*math.cos(8*t)),math.sin(t)*r*(1+.05*math.cos(8*t)),z] for t in a] for r,z in pr]); V,F=grid(P,True); obj('guan',V,F,body); ring(P[1],.0026,g); ring(P[3],.0018,g); tube([np.array(at)+[-pin,0,.014],np.array(at)+[pin,0,.014]],[.0026],g); [blob([(tuple(np.array(at)+[q*pin*1.03,0,.014]),.0050)],g,.0008,1) for q in(-1,1)]; crest(np.array(at)+[0,-w*1.16-.002,.020],g,mat('st',(.45,.012,.01),.08,coat=1.),.026,.040)
def fei(): # the head of a panther, eyes round as rings, a jaw like a swallow's, whiskers like a tiger's
    m=Man((.37,.185,.120),.35,eye_tilt=.05,eye_open=.24,jaw=1.3,cheek=.7,brow=1.2,nose=1.3,chin=.4,full=.7,neck=.24,bulk=.16,age=.9,lip=-.9); hair=hairmat(BLACK,.38); g=GOLD(); blk=mat('blk',(.020,.020,.024),.6,0,.5,420,sheen=.2,brocade=((.14,.12,.10),30)); red=mat('rd',(.26,.016,.012),.7,0,.5,420,sheen=.2); iron=mat('ir',(.085,.085,.095),.40,1.,.4,130,wear=(.62,.60,.56)); d=Dress(m,.018); robe(d,m,blk,red,g,(.20,.18,.16)); d.plates(iron,1.10,1.372,-64,64,.025,.030,.009,lace=mat('lc',(.30,.03,.02),.7)); d.band(YOKE,.022,mat('lea',(.11,.05,.022),.6,0,.5,200),.018,trim=g); disc((0,-.182,1.275),(0,-1,.12),.042,iron,g,g)
    for q in(-1,1): shoulder(q,iron,g,STEEL((.20,.20,.22)))
    mantle(d,blk); fur(d,hairmat((.09,.055,.03),.6),COLLAR,.021,15000,.036); at=m.combed(hair,(180,66),16000,lift=.007,wild=.7); top=np.array([0,.010,1.714]); m.knot(top,hair,.025)
    rl=mat('rl',(.36,.018,.012),.65,0,.5,400,sheen=.3); _,P=cap(m,rl,lambda az:np.interp(abs(az),[0,60,110,180],[27,20,8,-4]),lambda az,t:np.full_like(az,.0068)+.002*np.sin(np.radians(az)*16+t*9),rows=5,top=40,mods=[('SOLIDIFY',dict(thickness=.002))],name='bandana') if 0 else (0,0)
    az=np.linspace(-180,180,90); 
    for k in range(4): tube(np.array([m.skull(dirs(np.array(x),np.array(np.interp(abs(x),[0,60,110,180],[27,21,10,0])+k*3.0)),.0052+.0008*math.sin(x*.2+k))[0] for x in az]),[.0036],rl,8,2)
    disc(m.skull(dirs(np.array(0.),np.array(32.)),.008)[0],(0,-1,.5),.013,g,g); n=900; r=m.skull(dirs(rng.uniform(-180,180,n),rng.uniform(25,80,n))); K=8; t=np.linspace(0,1,K)[None,:,None]; o=unit(r-C); strands(r[:,None]+o[:,None]*t*.030*rng.uniform(.3,1,(n,1,1))+rng.normal(0,.010,(n,1,3))*t**2+np.array([0,.02,0])*t,.00016,hair,.3)
    z=lambda x,z:1. if z<1.492 and x<.052 else .9 if .040<x<.072 and z<1.478+(x-.040)*2.3 else 0.; m.beard(hair,12000,z,lambda x,z:.060+.020*math.sin(x*400+z*300),1.6,150,.004,K=12,stiff=.035,spread=.72,taper=-.30); m.tache(hair,[(.002,1.5195,.002),(.016,1.5190,.004),(.032,1.515,.008),(.050,1.513,.014),(.066,1.522,.018)],1700,thick=.0052,spread=.004); m.brows(hair,[(.007,1.5910),(.020,1.5985),(.036,1.6080),(.052,1.6130),(.060,1.6100)],1300,.015,thick=.0056); return m,dict(back=(.006,.006,.009),glow=(.16,.060,.030),rim=(.60,.75,1.),rim2=(1,.35,.15),look=(0,-.03,1.535),dist=1.85)
def bei(): # a face like jade, long ears, arms to the knee: mild, and not to be turned aside
    m=Man((.62,.395,.27),.10,eye_tilt=.04,eye_open=.03,jaw=.1,cheek=.0,brow=.2,nose=.3,chin=.3,full=.35,neck=.04,age=.45,lip=.4); hair=hairmat(BLACK); g=GOLD(); gr=mat('gr',(.050,.155,.085),.60,0,.5,420,sheen=.25,brocade=((.50,.36,.12),34)); iv=mat('iv',(.56,.48,.34),.7,0,.5,420,sheen=.2,brocade=((.42,.30,.11),40)); gilt=mat('gilt',(.42,.27,.095),.34,1.,.3,130,wear=(1.,.82,.45)); d=Dress(m); robe(d,m,iv,gr,g); d.plates(gilt,1.12,1.350,-58,58,.020,.026,.008,lace=mat('lg',(.05,.20,.10),.6)); d.band(YOKE,.020,g,.017); disc((0,-.172,1.272),(0,-1,.12),.036,gilt,g,mat('jade',(.05,.34,.17),.10,coat=1.))
    for q in(-1,1): shoulder(q,gilt,g,g)
    mantle(d,gr); m.combed(hair,(180,70),17000,lift=.004); top=np.array([0,.004,1.708]); m.knot(top,hair,.022); guan(top-[0,0,.012],g,mat('pu',(.26,.17,.05),.28,1.,.2,120,wear=(1.,.8,.4)))
    z=lambda x,z:1. if z<1.480 and x<.017 else 0.; m.beard(hair,1700,z,lambda x,z:.075-1.2*x,.5,14,.002,K=16,stiff=.20,taper=.6); m.tache(hair,[(.003,1.5185,.001),(.014,1.5165,.001),(.026,1.508,.002),(.032,1.494,.003)],700,thick=.0026); m.brows(hair,[(.010,1.5960),(.022,1.6000),(.038,1.6025),(.056,1.5985)],760,.010,thick=.0032); return m,dict(back=(.008,.012,.010),glow=(.26,.20,.085),rim=(.85,.92,1.),rim2=(1,.72,.40),look=(0,-.03,1.538),dist=1.82)
def xiong(): # the body of a tiger, the waist of a wolf, the head of a leopard, the arms of an ape
    m=Man((.40,.215,.135),.20,eye_tilt=.10,eye_open=-.04,jaw=1.2,cheek=1.1,brow=1.5,nose=1.0,chin=.7,full=.1,neck=.24,bulk=.15,age=1.1,lip=-1.2,iris=(.10,.06,.02)); hair=hairmat((.020,.012,.008),.4); g=GOLD(); br=mat('br',(.085,.040,.022),.7,0,.5,420,sheen=.2); iron=mat('ir',(.14,.115,.095),.42,1.,.4,130,wear=(.70,.60,.46)); d=Dress(m,.018); robe(d,m,br,mat('rd',(.20,.030,.016),.7,0,.5,420),g,(.24,.19,.14)); d.plates(iron,1.10,1.372,-64,64,.025,.030,.009,'point',lace=g); d.band(YOKE,.024,mat('lea',(.09,.045,.022),.6,0,.5,200),.018,trim=g); disc((0,-.182,1.272),(0,-1,.12),.044,g,iron,mat('am',(.45,.16,.02),.1,coat=1.))
    for q in(-1,1): shoulder(q,iron,g,g)
    mantle(d,br); fur(d,hairmat((.30,.16,.06),.6),COLLAR,.022,16000,.036); helmet(m,iron,g,mat('ru',(.5,.012,.01),.07,coat=1.),iron,hairmat((.42,.012,.010),.4),8,.19); z=lambda x,z:1. if z<1.490 and x<.046 else .7 if .042<x<.070 and z<1.478+(x-.042)*1.9 else 0.; m.beard(hair,8000,z,lambda x,z:.040+.010*math.sin(x*300),1.1,110,.003,K=12,stiff=.06,spread=.6,taper=.1); m.tache(hair,[(.002,1.5190,.002),(.016,1.5175,.003),(.030,1.509,.005),(.040,1.494,.006)],1200,thick=.0042); m.brows(hair,[(.008,1.5900),(.022,1.5970),(.040,1.6060),(.056,1.6060)],1000,.013,thick=.0048); return m,dict(back=(.010,.007,.005),glow=(.26,.10,.035),rim=(.60,.75,1.),rim2=(1,.45,.20),look=(0,-.02,1.555),dist=1.98)
def cao(): # narrow eyes and a long beard: able in peace, a villain in disorder
    m=Man((.56,.355,.245),.05,eye_tilt=.10,eye_open=-.30,jaw=.1,cheek=.8,brow=.7,nose=.5,chin=.6,full=-.5,neck=.04,age=.9,lip=.2); m.tilt=.001; hair=hairmat(BLACK); g=GOLD(); nv=mat('nv',(.022,.030,.085),.55,0,.5,420,sheen=.3,brocade=((.50,.34,.11),32)); bl=mat('bl',(.016,.015,.020),.6,0,.5,420,sheen=.2); drk=mat('drk',(.075,.070,.085),.34,1.,.3,130,wear=(.85,.66,.34)); d=Dress(m); robe(d,m,bl,nv,g,(.34,.05,.04)); d.plates(drk,1.12,1.352,-58,58,.020,.026,.008,lace=g); d.band(YOKE,.022,g,.017); disc((0,-.172,1.272),(0,-1,.12),.040,drk,g,mat('sa',(.02,.05,.35),.08,coat=1.))
    for q in(-1,1): shoulder(q,drk,g,g)
    mantle(d,mat('pr',(.090,.014,.030),.6,0,.5,420,sheen=.3)); fur(d,hairmat((.030,.022,.020),.5),COLLAR,.022,17000,.034); m.combed(hair,(180,70),17000,lift=.004); top=np.array([0,.004,1.708]); m.knot(top,hair,.022); guan(top-[0,0,.012],g,mat('bk',(.018,.017,.020),.25,.6,.1,120,wear=(.8,.6,.3)),.058,.027,.068)
    z=lambda x,z:1. if z<1.484 and x<.022 else .22 if x<.060 and z<1.470+max(0,x-.03)*1.3 else 0.; m.beard(hair,3600,z,lambda x,z:max(.025,.155-3.2*x),.45,26,.003,chest=d.front_tree(),K=20,stiff=.20,taper=.65); m.tache(hair,[(.002,1.5185,.001),(.015,1.5165,.002),(.030,1.506,.003),(.039,1.484,.005),(.040,1.462,.009)],1050,thick=.0032); m.brows(hair,[(.009,1.5920),(.022,1.5975),(.038,1.6045),(.056,1.6055)],850,.011,thick=.0034); return m,dict(back=(.006,.006,.014),glow=(.11,.075,.19),rim=(.62,.74,1.),rim2=(1,.50,.25),look=(0,-.03,1.540),dist=1.84)
def liao(): # Zhang Liao: steady, clean in the face, blue and steel
    m=Man((.50,.305,.205),.12,eye_tilt=.08,eye_open=-.06,jaw=.8,cheek=.4,brow=1.0,nose=.4,chin=.5,neck=.14,bulk=.10,age=.5,lip=-.5); hair=hairmat(BLACK); g=GOLD(); bl=mat('bl',(.022,.060,.150),.55,0,.5,420,sheen=.3,brocade=((.34,.36,.40),32)); dk=mat('dk',(.012,.022,.050),.7,0,.5,420); st=STEEL((.26,.30,.36),.30); d=Dress(m); robe(d,m,dk,bl,g); d.plates(st,1.12,1.372,-62,62,.022,.028,.008,lace=mat('lb',(.03,.08,.26),.6)); d.band(YOKE,.020,g,.017); disc((0,-.172,1.272),(0,-1,.12),.040,st,g,mat('sa',(.02,.10,.42),.08,coat=1.))
    for q in(-1,1): shoulder(q,st,g,g)
    mantle(d,bl); helmet(m,st,g,mat('sa',(.02,.10,.45),.07,coat=1.),st,hairmat((.02,.07,.28),.4),12,.18); z=lambda x,z:1. if z<1.486 and x<.030 else .25 if x<.066 and z<1.472+max(0,x-.03)*1.5 else 0.; m.beard(hair,3600,z,lambda x,z:max(.012,.060-1.0*x),.6,34,.002,K=12,stiff=.14,taper=.5); m.tache(hair,[(.002,1.5185,.001),(.016,1.5168,.002),(.030,1.508,.003),(.037,1.494,.004)],950,thick=.0034); m.brows(hair,[(.009,1.5925),(.022,1.5985),(.038,1.6055),(.055,1.6070)],900,.012,thick=.0038); return m,dict(back=(.004,.008,.016),glow=(.060,.130,.26),rim=(.60,.78,1.),rim2=(1,.62,.35),look=(0,-.02,1.555),dist=1.96)
def chu(): # Xu Chu, the tiger fool: ten spans about, he dragged an ox by the tail
    m=Man((.41,.225,.145),.30,eye_tilt=-.03,eye_open=.06,jaw=1.7,cheek=.6,brow=1.3,nose=1.5,chin=.2,full=1.7,neck=.34,bulk=.22,age=.5,lip=-.6); hair=hairmat((.018,.011,.008),.42); g=GOLD(); lea=mat('lea',(.12,.055,.024),.55,0,.6,180,wear=(.34,.20,.10)); och=mat('och',(.26,.135,.030),.7,0,.5,420,sheen=.25); iron=mat('ir',(.13,.125,.12),.45,1.,.45,130,wear=(.62,.58,.50)); d=Dress(m,.018); robe(d,m,och,lea,g,(.22,.17,.11)); d.plates(iron,1.10,1.365,-64,64,.030,.034,.009,'box',lace=lea); d.band(YOKE,.026,lea,.019,trim=iron); disc((0,-.196,1.262),(0,-1,.12),.046,iron,lea,g)
    for q in(-1,1): shoulder(q,iron,iron,STEEL((.24,.22,.19)),kind='box',tile=(.027,.030))
    mantle(d,lea); fur(d,hairmat((.36,.20,.075),.6),COLLAR,.028,20000,.044); m.combed(hair,(180,62),13000,lift=.005,wild=.45); top=np.array([0,.018,1.706]); m.knot(top,hair,.022); tube([top+[.024*math.cos(a),.024*math.sin(a),-.014] for a in np.linspace(0,math.tau,20)],[.0052],lea,10,2)
    z=lambda x,z:.8 if z<1.490 and x<.060 else .8 if .046<x<.076 and z<1.474+(x-.046)*2.0 else 0.; m.beard(hair,7000,z,lambda x,z:.026+.006*math.sin(x*300),1.2,140,.002,K=10,stiff=.05,spread=.5,taper=.0); m.tache(hair,[(.002,1.5190,.002),(.018,1.5180,.003),(.034,1.512,.005),(.046,1.500,.007)],1200,thick=.0042); m.brows(hair,[(.008,1.5935),(.022,1.5990),(.040,1.6050),(.060,1.6000)],1200,.013,thick=.0054); return m,dict(back=(.010,.007,.004),glow=(.24,.13,.040),rim=(.65,.78,1.),rim2=(1,.50,.22),look=(0,-.03,1.525),dist=1.92)
def he(): # Zhang He, pillar of the north: lean and handsome, a long spear
    m=Man((.58,.37,.255),.08,eye_tilt=.14,eye_open=-.08,jaw=.3,cheek=.7,brow=.7,nose=.2,chin=.5,full=-.3,neck=.08,bulk=.08,age=.35,lip=-.2); m.tilt=.0014; hair=hairmat(BLACK); g=GOLD(); cr=mat('cr',(.27,.060,.018),.55,0,.5,420,sheen=.3,brocade=((.56,.36,.10),34)); dk=mat('dk',(.050,.018,.012),.7,0,.5,420); brz=mat('brz',(.30,.175,.085),.34,1.,.3,130,wear=(.95,.72,.42)); d=Dress(m); robe(d,m,dk,cr,g); d.plates(brz,1.12,1.372,-62,62,.020,.027,.008,'point',lace=g); d.band(YOKE,.020,g,.017); disc((0,-.172,1.272),(0,-1,.12),.038,brz,g,mat('am',(.50,.20,.02),.08,coat=1.))
    for q in(-1,1): shoulder(q,brz,g,g)
    mantle(d,cr); helmet(m,brz,g,mat('ru',(.5,.012,.01),.07,coat=1.),brz,hairmat((.50,.030,.012),.4),12,.19); z=lambda x,z:1. if z<1.478 and x<.014 else 0.; m.beard(hair,1100,z,lambda x,z:.050-1.0*x,.5,10,.002,K=12,stiff=.18,taper=.6); m.tache(hair,[(.003,1.5185,.001),(.016,1.5172,.001),(.030,1.511,.002),(.040,1.500,.003)],650,thick=.0023); m.brows(hair,[(.010,1.5930),(.024,1.5990),(.040,1.6060),(.056,1.6085)],800,.011,thick=.0031); return m,dict(back=(.014,.006,.004),glow=(.30,.12,.040),rim=(.65,.80,1.),rim2=(1,.55,.25),look=(0,-.02,1.555),dist=1.96)
def qiong(): # Chunyu Qiong: hard, fond of wine, drunk in his tent when the fire came
    m=Man((.52,.235,.165),.75,eye_tilt=-.08,eye_open=-.20,jaw=1.0,cheek=.5,brow=.9,nose=1.5,chin=.1,full=1.4,neck=.26,bulk=.18,age=1.3,lip=.3); hair=hairmat((.16,.145,.13),.42); g=GOLD(); mr=mat('mr',(.125,.020,.018),.65,0,.5,420,sheen=.25,brocade=((.36,.24,.09),30)); dk=mat('dk',(.060,.040,.028),.75,0,.5,420); iron=mat('ir',(.145,.125,.11),.48,1.,.45,130,wear=(.58,.50,.40)); d=Dress(m,.018); robe(d,m,dk,mr,g,(.44,.38,.28)); d.plates(iron,1.10,1.345,-60,60,.026,.031,.009,lace=mat('lr',(.28,.04,.02),.7)); d.band(YOKE,.022,mr,.018,trim=g)
    for q in(-1,1): shoulder(q,iron,g,g)
    mantle(d,mr); m.combed(hair,(180,66),12000,lift=.006,wild=.9); top=np.array([0,.012,1.708]); m.knot(top,hair,.021); guan(top-[0,0,.012],g,iron,.034,.024,.052); z=lambda x,z:1. if z<1.490 and x<.046 else .8 if .042<x<.072 and z<1.476+(x-.042)*1.9 else 0.; m.beard(hair,7500,z,lambda x,z:max(.030,.095-1.1*x),.9,90,.005,K=16,stiff=.09,spread=.7,taper=.25); m.tache(hair,[(.002,1.5190,.002),(.018,1.5175,.004),(.034,1.508,.006),(.046,1.488,.008)],1300,thick=.0044,spread=.004); m.brows(hair,[(.008,1.5950),(.022,1.6000),(.040,1.6030),(.060,1.5960)],1100,.015,thick=.0052); return m,dict(back=(.012,.006,.004),glow=(.28,.11,.030),rim=(.65,.78,1.),rim2=(1,.42,.16),look=(0,-.03,1.530),dist=1.90)
def yun(): # Zhao Yun of Changshan: young, thick brows over great eyes, a broad face; white and silver
    m=Man((.66,.425,.315),-.05,eye_tilt=.10,eye_open=.14,jaw=.5,cheek=.35,brow=.6,nose=.1,chin=.45,full=.1,neck=.10,bulk=.08,age=.05,lip=.1); hair=hairmat(BLACK); g=GOLD(); wh=mat('wh',(.50,.53,.58),.55,0,.5,420,sheen=.3,brocade=((.22,.34,.52),32)); dk=mat('dk',(.040,.085,.170),.7,0,.5,420); st=STEEL((.58,.61,.66),.24); d=Dress(m); robe(d,m,dk,wh,g); d.plates(st,1.12,1.372,-62,62,.020,.026,.008,lace=mat('lb',(.06,.18,.42),.6)); d.band(YOKE,.020,g,.017); disc((0,-.172,1.272),(0,-1,.12),.040,st,g,mat('sa',(.02,.14,.50),.08,coat=1.))
    for q in(-1,1): shoulder(q,st,g,g)
    mantle(d,wh); helmet(m,st,g,mat('sa',(.02,.14,.50),.07,coat=1.),st,hairmat((.62,.64,.68),.4),12,.19); m.brows(hair,[(.009,1.5925),(.022,1.5990),(.038,1.6065),(.057,1.6090)],1300,.013,thick=.0046); return m,dict(back=(.006,.010,.018),glow=(.12,.19,.30),rim=(.70,.84,1.),rim2=(1,.72,.45),look=(0,-.02,1.555),dist=1.96)
def dao(): # Chunyu Dao, of Cao Ren's men: coarse and heavy, a great blade
    m=Man((.45,.265,.175),.25,eye_tilt=.0,eye_open=-.10,jaw=1.2,cheek=.6,brow=1.2,nose=1.1,chin=.3,full=.8,neck=.24,bulk=.16,age=.7,lip=-.5); hair=hairmat((.022,.014,.010),.42); g=GOLD(); bl=mat('bl',(.030,.050,.085),.6,0,.5,420,sheen=.25); dk=mat('dk',(.020,.022,.030),.7,0,.5,420); st=mat('ir',(.14,.14,.15),.45,1.,.45,130,wear=(.60,.58,.54)); d=Dress(m,.012); robe(d,m,dk,bl,st); d.plates(st,1.12,1.368,-62,62,.026,.031,.009,'box',lace=dk)
    for q in(-1,1): shoulder(q,st,st,st,kind='box',tile=(.027,.030))
    mantle(d,dk); helmet(m,st,st,mat('sa',(.10,.10,.11),.3,coat=1.),st,None); z=lambda x,z:1. if z<1.488 and x<.050 else .6 if .044<x<.072 and z<1.474+(x-.044)*1.9 else 0.; m.beard(hair,5200,z,lambda x,z:.030,1.0,90,.003,K=12,stiff=.06,spread=.5,taper=.1); m.tache(hair,[(.002,1.5190,.002),(.018,1.5178,.003),(.034,1.509,.005),(.044,1.494,.006)],1100,thick=.0040); m.brows(hair,[(.008,1.5930),(.022,1.5985),(.040,1.6040),(.058,1.6015)],1100,.013,thick=.0050); return m,dict(back=(.006,.008,.012),glow=(.10,.13,.19),rim=(.60,.78,1.),rim2=(1,.58,.30),look=(0,-.02,1.555),dist=1.96)
def en(): # Xiahou En, who bears the chancellor's sword: young, proud, richly dressed
    m=Man((.62,.40,.285),.02,eye_tilt=.16,eye_open=-.16,jaw=.1,cheek=.5,brow=.4,nose=.3,chin=.3,full=.2,neck=.04,bulk=.04,age=.1,lip=.2); m.tilt=.0016; hair=hairmat(BLACK); g=GOLD(); pu=mat('pu',(.150,.030,.110),.55,0,.5,420,sheen=.3,brocade=((.60,.42,.14),32)); dk=mat('dk',(.030,.014,.030),.7,0,.5,420); gi=mat('gi',(.42,.27,.085),.34,1.,.3,130,wear=(.95,.76,.44)); d=Dress(m); robe(d,m,dk,pu,g); d.plates(gi,1.12,1.372,-62,62,.020,.026,.008,lace=dk); d.band(YOKE,.020,g,.017)
    for q in(-1,1): shoulder(q,gi,g,g)
    mantle(d,pu); m.combed(hair,(180,70),17000,lift=.004); top=np.array([0,.004,1.708]); m.knot(top,hair,.022); guan(top-[0,0,.012],g,gi,.044,.026,.060); m.tache(hair,[(.003,1.5185,.001),(.016,1.5175,.001),(.030,1.513,.001)],420,thick=.0020); m.brows(hair,[(.010,1.5930),(.024,1.5995),(.040,1.6070),(.056,1.6095)],750,.010,thick=.0030); return m,dict(back=(.012,.005,.011),glow=(.22,.08,.18),rim=(.65,.80,1.),rim2=(1,.62,.32),look=(0,-.02,1.555),dist=1.96)
def zhou(): # Zhou Yu, commander of the south: handsome and quick, a lover of music; crimson and silver
    m=Man((.66,.44,.325),-.10,eye_tilt=.17,eye_open=.02,jaw=-.05,cheek=.20,brow=.3,nose=.2,chin=.35,full=-.05,neck=.02,bulk=.02,age=.05,lip=.1); m.tilt=.0018; hair=hairmat(BLACK,.26); g=GOLD(); cr=mat('cr',(.27,.018,.022),.55,0,.5,420,sheen=.3,brocade=((.66,.44,.14),34)); wh=mat('wh2',(.55,.54,.52),.6,0,.4,420,sheen=.3); st=STEEL((.52,.52,.55),.26); d=Dress(m); robe(d,m,wh,cr,g); d.plates(st,1.12,1.372,-62,62,.020,.026,.008,'point',lace=g); d.band(YOKE,.020,g,.017); disc((0,-.172,1.272),(0,-1,.12),.036,st,g,mat('ga',(.45,.012,.015),.07,coat=1.))
    for q in(-1,1): shoulder(q,st,g,g)
    mantle(d,cr); m.combed(hair,(180,70),17500,lift=.005); top=np.array([0,.004,1.712]); m.knot(top,hair,.022); guan(top-[0,0,.014],g,st,.056,.028,.064)
    for s in(-1,1): # a lock before either ear
        n=380; r=m.skull(dirs(s*rng.uniform(74,84,n),rng.uniform(6,22,n))); K=18; t=np.linspace(0,1,K); tip=np.array([s*.090,-.074,1.392]); mid=np.array([s*.093,-.072,1.50]); P=(1-t)[None,:,None]**2*r[:,None]+2*((1-t)*t)[None,:,None]*(mid+rng.normal(0,.003,(n,1,3)))+(t**2)[None,:,None]*(tip+rng.normal(0,.0035,(n,1,3))+np.array([0,0,1])*rng.uniform(-.03,.05,(n,1,1))); strands(P,.00017,hair,.3)
    m.brows(hair,[(.009,1.5925),(.022,1.5985),(.039,1.6070),(.057,1.6100)],900,.010,thick=.0034); return m,dict(back=(.016,.005,.006),glow=(.32,.09,.05),rim=(.70,.82,1.),rim2=(1,.52,.26),look=(0,-.02,1.562),dist=2.0)
def xun(): # Lu Xun, a scholar of the south with a face like jade, given the sword of command: pale jade silk, silver mail, a small crown
    m=Man((.67,.455,.345),-.14,eye_tilt=.10,eye_open=.04,jaw=-.20,cheek=.15,brow=.15,nose=.15,chin=.25,full=.0,neck=-.02,bulk=-.02,age=.0,lip=.15); m.tilt=.0010; hair=hairmat(BLACK,.26); g=GOLD(); ja=mat('jd',(.125,.270,.250),.55,0,.5,420,sheen=.35,brocade=((.34,.46,.40),32)); wh=mat('wh2',(.56,.56,.53),.6,0,.4,420,sheen=.3); st=STEEL((.50,.53,.54),.28); d=Dress(m); robe(d,m,wh,ja,g); d.plates(st,1.12,1.372,-62,62,.019,.025,.008,'point',lace=g); d.band(YOKE,.019,g,.016); disc((0,-.172,1.272),(0,-1,.12),.034,st,g,mat('jg',(.03,.34,.22),.07,coat=1.))
    for q in(-1,1): shoulder(q,st,g,g)
    mantle(d,ja); m.combed(hair,(180,66),17000,lift=.004); top=np.array([0,.004,1.712]); m.knot(top,hair,.021); guan(top-[0,0,.014],g,mat('jg2',(.05,.36,.25),.10,coat=1.),.050,.025,.050)
    for s in(-1,1): # a lock before either ear
        n=380; r=m.skull(dirs(s*rng.uniform(74,84,n),rng.uniform(6,22,n))); K=18; t=np.linspace(0,1,K); tip=np.array([s*.090,-.074,1.392]); mid=np.array([s*.093,-.072,1.50]); P=(1-t)[None,:,None]**2*r[:,None]+2*((1-t)*t)[None,:,None]*(mid+rng.normal(0,.003,(n,1,3)))+(t**2)[None,:,None]*(tip+rng.normal(0,.0035,(n,1,3))+np.array([0,0,1])*rng.uniform(-.03,.05,(n,1,1))); strands(P,.00017,hair,.3)
    m.brows(hair,[(.010,1.5935),(.023,1.5990),(.040,1.6058),(.056,1.6070)],800,.009,thick=.0030); return m,dict(back=(.005,.012,.013),glow=(.10,.24,.22),rim=(.70,.86,1.),rim2=(1,.60,.32),look=(0,-.02,1.562),dist=2.0)
def tai(): # Zhou Tai, cut a dozen times for his lord and still standing: bare iron, russet, a scar across the cheek
    m=Man((.45,.255,.165),.24,eye_tilt=.05,eye_open=-.12,jaw=1.1,cheek=.7,brow=1.1,nose=.9,chin=.6,full=.15,neck=.24,bulk=.16,age=.5,lip=-.6); hair=hairmat(BLACK,.38); g=mat('bz',(.34,.21,.09),.40,1.,.4,130,wear=(.9,.66,.36)); ru=mat('rs',(.25,.075,.030),.62,0,.5,420,sheen=.3); dk=mat('dk',(.034,.026,.022),.7,0,.5,420); ir=mat('ir',(.15,.145,.14),.44,1.,.4,130,wear=(.66,.62,.56)); d=Dress(m,.012); robe(d,m,dk,ru,g); d.plates(ir,1.10,1.370,-64,64,.026,.031,.010,'box',lace=ru); d.band(YOKE,.023,g,.018)
    for q in(-1,1): shoulder(q,ir,g,g)
    mantle(d,ru); helmet(m,ir,g,mat('ca',(.36,.07,.02),.10,coat=1.),ir,hairmat((.30,.09,.03),.45),8,.15); z=lambda x,z:1. if z<1.488 and x<.046 else .7 if .042<x<.072 and z<1.474+(x-.042)*1.9 else 0.; m.beard(hair,5200,z,lambda x,z:.022,1.1,100,.003,K=10,stiff=.06,spread=.5,taper=.0); m.tache(hair,[(.002,1.5190,.002),(.018,1.5180,.003),(.034,1.511,.004),(.046,1.500,.004)],1100,thick=.0040); m.brows(hair,[(.008,1.5905),(.022,1.5980),(.040,1.6060),(.058,1.6065)],1200,.013,thick=.0050); return m,dict(back=(.012,.007,.004),glow=(.30,.12,.05),rim=(.64,.80,1.),rim2=(1,.52,.24),look=(0,-.02,1.552),dist=1.98)
def cheng(): # Huang Chengyan, the old man of the stones: undyed linen, a plain scarf, a long thin white beard
    m=Man((.56,.37,.265),-.04,eye_tilt=.0,eye_open=-.22,jaw=-.05,cheek=.9,brow=.7,nose=.5,chin=.3,full=-.45,neck=-.02,bulk=-.04,age=1.5,lip=.1); hair=hairmat((.74,.73,.70),.45); li=mat('li',(.34,.29,.21),.75,0,.6,360,sheen=.25); br=mat('br',(.13,.095,.060),.75,0,.6,360,sheen=.2); wd=mat('wd',(.16,.08,.04),.5); d=Dress(m); robe(d,m,li,br,br,(.50,.46,.38)); d.cloth(li,lambda V:(abs(V[:,0])>.085)&(V[:,2]<1.44),.018,.022,.004); mantle(d,br)
    m.combed(hair,(180,60),12000,lift=.005,wild=.4); top=np.array([0,.004,1.708]); m.knot(top,hair,.022); tube([top+[-.055,.0,.004],top+[.055,.0,.010]],[.0034,.0026],wd,8)
    z=lambda x,z:1. if z<1.486 and x<.030 else .35 if x<.060 and z<1.474 else 0.; m.beard(hair,7000,z,lambda x,z:max(.05,.27-3.0*x),.5,60,.004,chest=d.front_tree(),K=24,stiff=.16,spread=.4,taper=.55); m.tache(hair,[(.002,1.5190,.002),(.017,1.5172,.003),(.032,1.502,.005),(.040,1.466,.008)],1100,thick=.0036,spread=.003); m.brows(hair,[(.009,1.5915),(.023,1.5990),(.041,1.6060),(.064,1.6030)],1300,.020,thick=.0044); return m,dict(back=(.010,.010,.009),glow=(.24,.22,.17),rim=(.72,.84,1.),rim2=(1,.72,.45),look=(0,-.03,1.545),dist=2.0)
def gai(): # Huang Gai, who served three lords of the south: old, hard, a white beard; iron and bronze
    m=Man((.47,.285,.195),.25,eye_tilt=.04,eye_open=-.12,jaw=.7,cheek=.7,brow=1.0,nose=.7,chin=.4,full=.1,neck=.16,bulk=.10,age=1.3,lip=-.5); hair=hairmat((.52,.50,.47),.45); g=GOLD(); br=mat('bz',(.30,.17,.075),.42,1.,.4,130,wear=(.85,.62,.34)); rd=mat('rd',(.20,.030,.022),.62,0,.5,420,sheen=.25); dk=mat('dk',(.035,.026,.022),.7,0,.5,420); d=Dress(m); robe(d,m,dk,rd,g); d.plates(br,1.12,1.370,-62,62,.024,.029,.009,'box',lace=dk)
    for q in(-1,1): shoulder(q,br,g,g)
    mantle(d,rd); helmet(m,br,g,mat('sa',(.30,.02,.015),.10,coat=1.),br,hairmat((.30,.035,.025),.5),8,.16); z=lambda x,z:1. if z<1.490 and x<.046 else .8 if .042<x<.072 and z<1.476+(x-.042)*1.9 else 0.; m.beard(hair,9000,z,lambda x,z:max(.045,.20-1.9*x),.7,80,.005,K=20,stiff=.14,spread=.6,taper=.3); m.tache(hair,[(.002,1.5190,.002),(.018,1.5175,.004),(.034,1.506,.006),(.046,1.478,.010)],1400,thick=.0046,spread=.004); m.brows(hair,[(.008,1.5935),(.022,1.5995),(.040,1.6030),(.060,1.5965)],1200,.017,thick=.0052); return m,dict(back=(.012,.006,.004),glow=(.34,.14,.05),rim=(.65,.78,1.),rim2=(1,.46,.18),look=(0,-.02,1.545),dist=1.98)
def ning(): # Gan Ning of the brocade sails: a river robber once, bells at his belt; teal and bronze, a feather at his head
    m=Man((.47,.275,.18),.15,eye_tilt=.12,eye_open=-.08,jaw=.8,cheek=.5,brow=1.0,nose=.4,chin=.5,full=.2,neck=.18,bulk=.12,age=.35,lip=-.3); m.tilt=.0016; hair=hairmat(BLACK,.34); g=GOLD(); te=mat('te',(.018,.120,.125),.55,0,.5,420,sheen=.3,brocade=((.62,.42,.12),32)); rd=mat('rd',(.34,.028,.020),.6,0,.5,420,sheen=.3); dk=mat('dk',(.030,.024,.022),.7,0,.5,420); br=mat('bz',(.34,.20,.085),.40,1.,.4,130,wear=(.9,.66,.36)); d=Dress(m); robe(d,m,dk,te,g); d.plates(br,1.12,1.368,-62,62,.023,.028,.009,lace=dk)
    for q in(-1,1): shoulder(q,br,g,g)
    mantle(d,te); m.combed(hair,(180,55),15000,lift=.007,wild=.8); az=np.linspace(-178,178,90); hb=np.array([m.skull(dirs(np.array(x),np.array(np.interp(abs(x),[0,40,95,180],[32,29,16,2]))),.0070)[0] for x in az])
    for k in range(5): tube(hb+[0,0,(k-2)*.0062],[.0044],rd,8,2)
    disc(hb[45]+[0,-.004,.0],(0,-1,.45),.014,g,g,mat('ja',(.02,.30,.22),.08,coat=1.)); b1=hairmat((.50,.50,.46),.45);b2=hairmat((.035,.12,.12),.45);b3=hairmat((.62,.60,.54),.5); o=hb[78]; feather([o,o+[.020,.030,.080],o+[.060,.070,.160],o+[.120,.110,.215]],.015,b1,b2,b3); feather([o+[0,.010,-.01],o+[.040,.050,.050],o+[.100,.100,.105],o+[.165,.140,.120]],.013,b1,b2,b3)
    for i in range(7): # the bells by which he was known from afar
        x=(i-3)*.030; c=(x,-.192-.004*(3-abs(i-3)),1.318-.020*(1-(x/.10)**2)); blob([(c,.0100),((c[0],c[1],c[2]-.006),.0085)],g,.0009,1)
    tube([((i-3)*.030,-.186-.004*(3-abs(i-3)),1.331-.020*(1-((i-3)*.030/.10)**2)) for i in range(-1,8)],[.0034],rd,8,3)
    z=lambda x,z:1. if z<1.488 and x<.040 else .4 if .040<x<.070 and z<1.474+(x-.040)*1.9 else 0.; m.beard(hair,3800,z,lambda x,z:.018,1.0,90,.003,K=10,stiff=.06,spread=.4,taper=.1); m.tache(hair,[(.002,1.5190,.002),(.018,1.5180,.003),(.034,1.512,.004),(.046,1.503,.003)],900,thick=.0034); m.brows(hair,[(.008,1.5925),(.022,1.5990),(.040,1.6065),(.058,1.6070)],1100,.013,thick=.0048); return m,dict(back=(.004,.013,.014),glow=(.06,.22,.21),rim=(.62,.85,1.),rim2=(1,.56,.26),look=(0,-.02,1.560),dist=2.0)
def zhong(): # Huang Zhong: near seventy and no man's junior, a beard like snow; gilt mail over ochre, the great bow at his back
    m=Man((.52,.315,.21),.20,eye_tilt=.10,eye_open=-.04,jaw=.5,cheek=.9,brow=1.1,nose=.5,chin=.5,full=-.15,neck=.14,bulk=.10,age=1.35,lip=-.5); hair=hairmat((.70,.69,.66),.45); g=GOLD(); gl=mat('gl',(.50,.32,.10),.34,1.,.35,130,wear=(1.,.80,.44)); oc=mat('oc',(.34,.165,.030),.58,0,.5,420,sheen=.3,brocade=((.66,.46,.15),32)); dk=mat('dk',(.060,.030,.016),.7,0,.5,420); d=Dress(m); robe(d,m,dk,oc,g); d.plates(gl,1.12,1.372,-62,62,.021,.027,.008,'point',lace=mat('lr',(.30,.03,.02),.6)); d.band(YOKE,.021,g,.017); disc((0,-.174,1.272),(0,-1,.12),.042,gl,g,mat('ru',(.5,.012,.01),.07,coat=1.))
    for q in(-1,1): shoulder(q,gl,g,g)
    w=mat('bw',(.10,.030,.014),.28,coat=.6); P=[(-.30,.10,1.02),(-.335,.115,1.20),(-.315,.120,1.36),(-.290,.115,1.46),(-.300,.105,1.60),(-.300,.085,1.76),(-.262,.070,1.88),(-.215,.072,1.925)]; tube(P,[.006,.013,.015,.017,.015,.013,.009,.005],w,12,4); tube(P[3:5],[.0185,.0185],mat('gr',(.24,.03,.02),.7),12); tube([P[-1],(-.235,.110,1.50),(-.262,.10,1.02)],[.0013],mat('st',(.7,.66,.56),.6),5)
    mantle(d,mat('rd',(.25,.028,.018),.62,0,.5,420,sheen=.25)); helmet(m,gl,g,mat('ru2',(.5,.012,.01),.07,coat=1.),gl,hairmat((.52,.030,.016),.45),12,.20); z=lambda x,z:1. if z<1.490 and x<.046 else .9 if .042<x<.074 and z<1.478+(x-.042)*1.9 else 0.; m.beard(hair,13000,z,lambda x,z:max(.060,.30-2.2*x),.6,60,.005,chest=d.front_tree(),K=24,stiff=.16,spread=.55,taper=.45); m.tache(hair,[(.002,1.5190,.002),(.018,1.5175,.004),(.034,1.504,.006),(.046,1.470,.010),(.050,1.440,.014)],1700,thick=.0048,spread=.004); m.brows(hair,[(.008,1.5910),(.022,1.5985),(.040,1.6075),(.062,1.6095)],1400,.019,thick=.0054); return m,dict(back=(.013,.008,.003),glow=(.36,.20,.05),rim=(.66,.80,1.),rim2=(1,.56,.22),look=(0,-.02,1.545),dist=2.0)
def shi(): # Chen Shi, a captain under Huang Zhong: young, eager, easily drawn; plain iron over green
    m=Man((.55,.345,.235),.05,eye_tilt=.06,eye_open=.08,jaw=.6,cheek=.3,brow=.6,nose=.7,chin=.3,full=.3,neck=.12,bulk=.08,age=.2,lip=.0); hair=hairmat(BLACK,.34); g=mat('bz',(.34,.21,.09),.40,1.,.4,130,wear=(.9,.66,.36)); gn=mat('gn',(.055,.125,.045),.62,0,.5,420,sheen=.3); dk=mat('dk',(.035,.032,.022),.7,0,.5,420); ir=mat('ir',(.20,.19,.175),.42,1.,.4,130,wear=(.70,.66,.58)); d=Dress(m); robe(d,m,dk,gn,g); d.plates(ir,1.12,1.370,-62,62,.024,.029,.009,'box',lace=dk); d.band(YOKE,.020,g,.017)
    for q in(-1,1): shoulder(q,ir,g,g)
    mantle(d,gn); helmet(m,ir,g,mat('ja',(.04,.30,.12),.08,coat=1.),ir,hairmat((.06,.20,.07),.45),8,.16); m.tache(hair,[(.003,1.5185,.001),(.015,1.5172,.001),(.027,1.511,.002)],420,thick=.0022); m.brows(hair,[(.009,1.5930),(.022,1.5990),(.039,1.6060),(.056,1.6070)],950,.012,thick=.0040); return m,dict(back=(.007,.011,.005),glow=(.14,.20,.08),rim=(.65,.80,1.),rim2=(1,.60,.30),look=(0,-.02,1.555),dist=1.98)
def zheng(): # Fa Zheng: the one who saw the hill; thin, clever, unforgiving; dark green, a black gauze cap
    m=Man((.60,.40,.29),-.12,eye_tilt=.13,eye_open=-.20,jaw=-.15,cheek=.85,brow=.5,nose=.4,chin=.5,full=-.45,neck=-.02,bulk=-.04,age=.65,lip=.0); m.tilt=.0014; hair=hairmat(BLACK,.32); g=GOLD(); gn=mat('gn',(.030,.110,.070),.60,0,.5,420,sheen=.3,brocade=((.045,.150,.095),30)); dk=mat('dk',(.018,.028,.024),.66,0,.5,420,sheen=.25); bk=mat('bk',(.020,.020,.024),.42,0,.5,300,sheen=.3); d=Dress(m); robe(d,m,gn,dk,g,(.60,.56,.46)); d.cloth(gn,lambda V:(abs(V[:,0])>.085)&(V[:,2]<1.44),.018,.022,.004); mantle(d,dk)
    m.combed(hair,(180,60),13000,lift=.003); e=lambda az:np.interp(abs(az),[0,40,75,110,180],[35,34,30,22,10]); f=lambda az,t:.007+.030*np.clip(t/.6,0,1)*(.7+.3*np.cos(np.radians(az)))+.012*np.clip((t-.5)/.5,0,1); _,P=cap(m,bk,e,f,rows=26,cols=160,mods=[('SOLIDIFY',dict(thickness=.003))],top=82); ring(P[0]+unit(P[0]-C)*.002,.0055,dk,12); ring(P[5]+unit(P[5]-C)*.002,.0028,g); disc(P[3,80]+[0,-.004,.004],(0,-1,.35),.012,g,g,mat('ja',(.04,.30,.18),.08,coat=1.))
    for s in(-1,1): tube([P[2,0]+[s*.012,.002,0],P[2,0]+[s*.050,.030,-.03],P[2,0]+[s*.085,.022,-.11],P[2,0]+[s*.095,.0,-.19]],[.005,.011,.012,.007],bk)
    z=lambda x,z:1. if z<1.484 and x<.015 else .12 if x<.05 and z<1.470 else 0.; m.beard(hair,1500,z,lambda x,z:max(.02,.085-2.*x),.4,60,.003,K=18,stiff=.18,spread=.3,taper=.6); m.tache(hair,[(.003,1.5185,.001),(.016,1.5168,.002),(.029,1.506,.003),(.034,1.484,.005)],520,thick=.0022); m.brows(hair,[(.009,1.5915),(.023,1.5985),(.040,1.6060),(.056,1.6070)],750,.010,thick=.0028); return m,dict(back=(.005,.012,.010),glow=(.09,.20,.13),rim=(.70,.85,1.),rim2=(1,.72,.45),look=(0,-.03,1.545),dist=2.0)
def miao(): # Xiahou Yuan: swift and hot of blood, he trusted his arm and not his counsel; black iron, purple, a beard like wire
    m=Man((.47,.265,.18),.30,eye_tilt=.10,eye_open=.06,jaw=1.1,cheek=.6,brow=1.5,nose=.8,chin=.5,full=.3,neck=.24,bulk=.16,age=.75,lip=-1.); hair=hairmat((.022,.014,.011),.4); g=GOLD(); pu=mat('pu',(.095,.022,.100),.6,0,.5,420,sheen=.3,brocade=((.46,.31,.12),32)); dk=mat('dk',(.026,.016,.030),.7,0,.5,420); ir=mat('ir',(.085,.080,.095),.36,1.,.4,130,wear=(.74,.62,.44)); d=Dress(m,.014); robe(d,m,dk,pu,g); d.plates(ir,1.10,1.372,-64,64,.024,.030,.009,'point',lace=g); d.band(YOKE,.024,g,.018); disc((0,-.182,1.272),(0,-1,.12),.045,ir,g,mat('am',(.36,.02,.30),.08,coat=1.))
    for q in(-1,1): shoulder(q,ir,g,g)
    mantle(d,pu); fur(d,hairmat((.060,.045,.040),.55),COLLAR,.023,17000,.036); helmet(m,ir,g,mat('am2',(.40,.02,.34),.07,coat=1.),ir,hairmat((.20,.025,.19),.42),12,.20); z=lambda x,z:1. if z<1.492 and x<.050 else .9 if .040<x<.074 and z<1.478+(x-.040)*2.1 else 0.; m.beard(hair,9500,z,lambda x,z:.046+.012*math.sin(x*340+z*200),1.3,140,.003,K=12,stiff=.05,spread=.65,taper=-.1); m.tache(hair,[(.002,1.5192,.002),(.017,1.5185,.004),(.033,1.513,.006),(.048,1.512,.010)],1500,thick=.0048); m.brows(hair,[(.007,1.5895),(.021,1.5975),(.038,1.6080),(.058,1.6120)],1300,.015,thick=.0056); return m,dict(back=(.008,.005,.012),glow=(.20,.06,.24),rim=(.62,.76,1.),rim2=(1,.46,.24),look=(0,-.02,1.550),dist=1.98)
def liang(): # Zhuge Liang, eight feet tall, a face like jade for a crown, a silk kerchief, a cloak of crane's down; the fan of feathers
    m=Man((.66,.455,.345),-.06,eye_tilt=.12,eye_open=-.06,jaw=.0,cheek=.35,brow=.3,nose=.3,chin=.35,full=-.05,neck=.0,bulk=-.02,age=.35,lip=.0); m.tilt=.0016; hair=hairmat(BLACK,.30); g=GOLD(); wh=mat('wd',(.60,.58,.53),.62,0,.5,420,sheen=.35,brocade=((.44,.47,.50),26)); dk=mat('dk',(.030,.042,.062),.66,0,.5,420,sheen=.25); cap_=mat('silk',(.11,.145,.185),.55,0,.5,420,sheen=.4); d=Dress(m); robe(d,m,wh,dk,g,(.66,.63,.56)); d.cloth(wh,lambda V:(abs(V[:,0])>.085)&(V[:,2]<1.44),.018,.022,.004); mantle(d,wh); fur(d,hairmat((.030,.028,.030),.5),COLLAR,.017,14000,.030)
    m.combed(hair,(180,60),13000,lift=.003); e=lambda az:np.interp(abs(az),[0,40,75,110,180],[30,28,20,8,0]); f=lambda az,t:.008+.060*np.clip(t/.45,0,1)**.8*(.85+.15*np.cos(np.radians(az)))+.0022*np.abs(np.sin(np.radians(az)*6))*np.sin(math.pi*min(1,t*1.4)); _,P=cap(m,cap_,e,f,rows=30,cols=160,mods=[('SOLIDIFY',dict(thickness=.003))],top=80); ring(P[0]+unit(P[0]-C)*.002,.0050,dk,12); ring(P[4]+unit(P[4]-C)*.002,.0030,g); disc(P[3,80]+[0,-.004,.004],(0,-1,.35),.011,g,g,mat('ja',(.05,.30,.20),.08,coat=1.))
    for a in np.arange(-75,76,25): i=int((a+180)/360*160)%160; tube(P[5:27:3,i]+unit(P[5:27:3,i]-C)*.0012,[.0030,.0022],dk,8,3)
    for s in(-1,1): tube([P[2,0]+[s*.014,.002,0],P[2,0]+[s*.040,.030,-.05],P[2,0]+[s*.062,.022,-.14],P[2,0]+[s*.080,.0,-.23]],[.006,.013,.015,.010],cap_)
    z=lambda x,z:1. if z<1.486 and x<.020 else 0.; m.beard(hair,2600,z,lambda x,z:.115,.35,80,.003,K=22,stiff=.16,spread=.3,taper=.5); m.tache(hair,[(.003,1.5185,.001),(.016,1.5170,.002),(.030,1.508,.003),(.037,1.482,.006)],620,thick=.0024); m.brows(hair,[(.010,1.5935),(.024,1.5995),(.040,1.6045),(.056,1.6040)],750,.010,thick=.0028)
    o=np.array([-.072,-.262,1.318]); fe=mat('fe',(.72,.70,.64),.75,0,.35,300,sheen=.4); ft=mat('ft',(.055,.050,.050),.75,0,.3,300)
    for j,a in enumerate(np.linspace(-62,62,13)): # broad white feathers, each over the next
        a=math.radians(a-14); u=np.array([math.sin(a),-.10,math.cos(a)]); X=np.array([math.cos(a),0,-math.sin(a)]); L=.150-.022*abs(j-6)/6; V=[];F=[]; K=14
        for k in range(K+1):
            t=k/K; w=.0185*math.sin(math.pi*min(1,t*.92+.06))**.55*(.55+.45*t)
            for q in(-1,-.5,0,.5,1): V.append(tuple(o+u*(L*t)+X*(q*w)+np.array([0,-.0022*j*.3-.0035*(1-q*q)-.0012*(j%2)*2,0])))
        F=[(k*5+i,k*5+i+1,k*5+i+6,k*5+i+5) for k in range(K) for i in range(4)]; obj('pinion',V,F,fe,mods=[('SOLIDIFY',dict(thickness=.0010)),('SUBSURF',dict(levels=0,render_levels=1))]); tube([o+u*.01+[0,-.006,0],o+u*(L*.95)+[0,-.0075,0]],[.0013,.0004],ft,6,3)
    blob([(tuple(o),(.022,.010,.018)),(tuple(o+[.004,0,-.016]),(.013,.009,.018))],mat('ho',(.09,.03,.015),.25,coat=1.),.0009,2); tube([o+[.006,0,-.02],o+[.022,.004,-.16]],[.0062],mat('hw',(.09,.03,.015),.25,coat=1.),10)
    return m,dict(back=(.006,.010,.014),glow=(.13,.19,.24),rim=(.72,.86,1.),rim2=(1,.76,.50),look=(0,-.03,1.545),dist=2.05)
def main(name,out,spl=160,w=768):
    global sc; bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; m,st=globals()[name](); eye=stage(w=w,h=int(w*1.25),spl=spl,**st); m.eyes(eye); sc.render.filepath=out; bpy.ops.render.render(write_still=True)
if __name__=='__main__': a=sys.argv[sys.argv.index('--')+1:]; main(a[0],a[1],int(a[2]) if len(a)>2 else 160,int(a[3]) if len(a)>3 else 768)
