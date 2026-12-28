"""Shared parts of the path-traced menu pictures (Blender Cycles): surfaces, posed soldiers, simple masonry, the final render."""
import bpy,sys,math,struct,json,os
import numpy as np
from mathutils import Vector
A=sys.argv[sys.argv.index('--')+1:]; U,OUT=A[0],A[1]; PCT=int(A[2]) if len(A)>2 else 30; SPP=int(A[3]) if len(A)>3 else 48; AIR=[True]
R=os.path.abspath(os.path.dirname(__file__)+'/../..'); S=R+'/../source-assets'; rng=np.random.default_rng(5)
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; col=sc.collection
SUN=Vector((-.34,.90,.135)).normalized(); HAZE=(.93,.60,.36)
# ---- materials: every surface fades into the morning haze with distance, more so near the valley floor
def haze_group():
    g=bpy.data.node_groups.new('haze','ShaderNodeTree'); g.interface.new_socket('S',in_out='INPUT',socket_type='NodeSocketShader'); g.interface.new_socket('S',in_out='OUTPUT',socket_type='NodeSocketShader')
    n=g.nodes; L=g.links.new; i=n.new('NodeGroupInput'); o=n.new('NodeGroupOutput'); cam=n.new('ShaderNodeCameraData'); geo=n.new('ShaderNodeNewGeometry'); sep=n.new('ShaderNodeSeparateXYZ'); L(geo.outputs['Position'],sep.inputs[0])
    def m(op,a,b=None,c=None):
        x=n.new('ShaderNodeMath'); x.operation=op
        for k,v in enumerate((a,b,c)):
            if v is None: continue
            if isinstance(v,(int,float)): x.inputs[k].default_value=v
            else: L(v,x.inputs[k])
        return x.outputs[0]
    low=m('EXPONENT',m('MULTIPLY',m('MAXIMUM',m('ADD',sep.outputs[2],30.),0.),-.045)); dens=m('ADD',m('MULTIPLY',low,.0058),.0012); d=m('MAXIMUM',m('SUBTRACT',cam.outputs['View Distance'],9.),0.); f=m('SUBTRACT',1.,m('EXPONENT',m('MULTIPLY',m('MULTIPLY',d,dens),-1.)))
    dot=n.new('ShaderNodeVectorMath'); dot.operation='DOT_PRODUCT'; L(geo.outputs['Incoming'],dot.inputs[0]); dot.inputs[1].default_value=-SUN; sun=m('POWER',m('MAXIMUM',dot.outputs['Value'],0.),6.)
    mix=n.new('ShaderNodeMix'); mix.data_type='RGBA'; L(sun,mix.inputs[0]); mix.inputs[6].default_value=(.36,.40,.50,1); mix.inputs[7].default_value=(1.25,.78,.42,1); em=n.new('ShaderNodeEmission'); L(mix.outputs[2],em.inputs[0]); em.inputs[1].default_value=.62
    ms=n.new('ShaderNodeMixShader'); lp=n.new('ShaderNodeLightPath'); L(m('MULTIPLY',m('MINIMUM',f,.96),lp.outputs['Is Camera Ray']),ms.inputs[0]); L(i.outputs[0],ms.inputs[1]); L(em.outputs[0],ms.inputs[2]); L(ms.outputs[0],o.inputs[0]); return g
HZ=haze_group()
def haze(m):
    if not AIR[0]: return m
    t=m.node_tree; o=next(n for n in t.nodes if n.type=='OUTPUT_MATERIAL'); l=o.inputs[0].links[0]; s=l.from_socket; t.links.remove(l); g=t.nodes.new('ShaderNodeGroup'); g.node_tree=HZ; t.links.new(s,g.inputs[0]); t.links.new(g.outputs[0],o.inputs[0]); return m
def new(name): m=bpy.data.materials.new(name); m.use_nodes=True; return m,m.node_tree,next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
def tex_file(d,kind):
    return f'{S}/textures/{d}/'+next(f for f in sorted(os.listdir(f'{S}/textures/{d}')) if (kind in f or kind=='diff' and 'albedo' in f) and f.endswith('.jpg'))
def img(t,p,data=False,box=None,vec=None):
    n=t.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load(p,check_existing=True); n.image.colorspace_settings.name='Non-Color' if data else 'sRGB'
    if box: n.projection='BOX'; n.projection_blend=.25
    if vec: t.links.new(vec,n.inputs[0])
    return n
def surface(name,tex,scale=.5,tint=(1,1,1),bump=1.,rough=None,disp=0.):
    m,t,b=new(name); L=t.links.new; tc=t.nodes.new('ShaderNodeTexCoord'); mp=t.nodes.new('ShaderNodeMapping'); mp.inputs[3].default_value=(scale,)*3; L(tc.outputs['Object'],mp.inputs[0]); 
    d=img(t,tex_file(tex,'diff'),box=1,vec=mp.outputs[0]); no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=.7; no.inputs['Detail'].default_value=6; L(tc.outputs['Object'],no.inputs[0]); cr=t.nodes.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].position=.3; cr.color_ramp.elements[1].position=.75; cr.color_ramp.elements[0].color=(.45,.47,.52,1); cr.color_ramp.elements[1].color=(1.15,1.08,1.0,1); L(no.outputs[0],cr.inputs[0])
    def mul(a,bb):
        x=t.nodes.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs[0].default_value=1; L(a,x.inputs[6])
        if isinstance(bb,tuple): x.inputs[7].default_value=(*bb,1)
        else: L(bb,x.inputs[7])
        return x.outputs[2]
    L(mul(mul(d.outputs[0],cr.outputs[0]),tint),b.inputs['Base Color']); r=img(t,tex_file(tex,'rough'),1,1,mp.outputs[0]); L(r.outputs[0],b.inputs['Roughness']); bp=t.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.04; L(d.outputs[0],bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal']); return haze(m)
def mesh(name,V,F,mat,smooth=True):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(map(float,v)) for v in V],[],[tuple(map(int,f)) for f in F]); me.polygons.foreach_set('use_smooth',[smooth]*len(F)); o=bpy.data.objects.new(name,me); col.objects.link(o); 
    if mat: me.materials.append(mat)
    return o
# ---- cloth in the other side's colour: the same rule as `swap` in crowd.gdshader
def dye(name,blue):
    p=f'{U}/{name}_albedo.png'
    if (name in('archer','guard','lancer'))==bool(blue): return p
    q=f'/Volumes/Ext/GameProjects/PassGuard/source-assets/characters/swap/{name}_swap.png' # only for drawing pictures: never shipped with the game
    if os.path.exists(q) and os.path.getmtime(q)>os.path.getmtime(p): return q
    im=bpy.data.images.load(p); w,h=im.size; a=np.empty(w*h*4,'f4'); im.pixels.foreach_get(a); a=a.reshape(-1,4); om=bpy.data.images.load(f'{U}/{name}_orm.png'); o=np.empty(om.size[0]*om.size[1]*4,'f4'); om.pixels.foreach_get(o); o=o.reshape(om.size[1],om.size[0],4)[(np.arange(h)*om.size[1]//h)[:,None],np.arange(w)*om.size[0]//w].reshape(-1,4)
    c=np.where(a[:,:3]<=.04045,a[:,:3]/12.92,((a[:,:3]+.055)/1.055)**2.4); r,g,b=c.T; mx=c.max(1); sat=(mx-c.min(1))/(mx+.001); gr=g/(mx+.001); bg=b/(g+.001); cl=lambda x:np.clip(x,0,1); sm=lambda e,f,x:(lambda t:t*t*(3-2*t))(cl((x-e)/(f-e)))
    pink=cl((bg-.8)*9); skin=cl((r-.18)*9)*cl((gr-.30)*10)*cl((bg-.28)*7.5)*(1-pink)*(1-o[:,2])*(g<=r*.85); red=r>b; L=lambda x,y:x+(y-x)*pink
    hue=np.where(red,(1-skin)*sm(L(.30,.12),L(.50,.30),sat)*(1-sm(L(.30,.50),L(.42,.85),gr))*sm(.02,.05,r),(1-skin)*sm(.30,.50,sat)*(1-sm(.35,.75,gr)))[:,None]
    new=np.where(red[:,None],np.c_[r*.30,r*.50,r*.92],np.c_[b*.95,b*.16,b*.12]); c=c+(new-c)*hue; a[:,:3]=np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-6)**(1/2.4)-.055); n=bpy.data.images.new('s',w,h); n.pixels.foreach_set(a.ravel()); n.filepath_raw=q; n.file_format='PNG'; n.save(); return q
# ---- soldiers, posed from the game's own animation
def soldier(name,lod,clip,fr,blue=True):
    b=open(f'{U}/{name}_lod{lod}.mesh.bin','rb').read(); nv,ni=struct.unpack('<II',b[:8]); o=8; a=np.frombuffer(b,'<f4',nv*12,o).reshape(nv,12); o+=nv*48; bi=np.frombuffer(b,'<f4',nv*4,o).reshape(nv,4).astype(int); o+=nv*16; bw=np.frombuffer(b,'<f4',nv*4,o).reshape(nv,4); o+=nv*16; ix=np.frombuffer(b,'<i4',ni,o).reshape(-1,3)
    q=open(f'{U}/{name}_anim.bin','rb').read(); n,nb=struct.unpack('<II',q[:8]); M=np.frombuffer(q,'<f4',-1,8).reshape(n,nb,3,4); meta=json.load(open(f'{U}/{name}_anim.json')); m=M[meta[clip]['start']+fr]
    P=np.einsum('vk,vkij,vj->vi',bw,m[bi],np.c_[a[:,:3],np.ones(nv)]); ob=mesh(name,P,ix,None); uv=ob.data.uv_layers.new(name='UV'); uv.data.foreach_set('uv',np.c_[a[ix.ravel(),10],1-a[ix.ravel(),11]].ravel())
    ra=ob.data.attributes.new('rest','FLOAT','POINT'); len(ob.data.vertices)==nv and ra.data.foreach_set('value',a[:,2].tolist()); k=name+('b' if blue else 'r'); mt=bpy.data.materials.get(k)
    if not mt:
        mt,t,bs=new(k); L=t.links.new; d=img(t,dye(name,blue)); c=d.outputs[0]
        # as in crowd.gdshader: dull blue, brick red, and an undyed hood on the archer
        def node(ty,**k): n=t.nodes.new(ty); [setattr(n,a,b) for a,b in k.items()]; return n
        sp=node('ShaderNodeSeparateColor'); L(c,sp.inputs[0])
        def m(op,a,b,cl=False):
            n=node('ShaderNodeMath',operation=op,use_clamp=cl); [L(v,n.inputs[i]) if hasattr(v,'links') else setattr(n.inputs[i],'default_value',v) for i,v in enumerate((a,b))]; return n.outputs[0]
        bl=m('MULTIPLY',m('SUBTRACT',sp.outputs[2],m('MAXIMUM',sp.outputs[0],sp.outputs[1])),16,True); hs=node('ShaderNodeHueSaturation'); hs.inputs['Saturation'].default_value=.84; L(c,hs.inputs['Color']); L(m('SUBTRACT',1,m('MULTIPLY',bl,.30)),hs.inputs['Value'])
        def lay(f,a,b): n=node('ShaderNodeMix',data_type='RGBA'); L(f,n.inputs[0]); L(a,n.inputs[6]); L(b,n.inputs[7]) if hasattr(b,'links') else setattr(n.inputs[7],'default_value',(*b,1)); return n.outputs[2]
        plain=c; c=lay(bl,c,hs.outputs[0]); rd=m('MULTIPLY',m('SUBTRACT',m('SUBTRACT',sp.outputs[0],m('MULTIPLY',sp.outputs[1],3.)),.02),12,True); h2=node('ShaderNodeHueSaturation'); h2.inputs['Saturation'].default_value=.80; h2.inputs['Value'].default_value=.80; L(c,h2.inputs['Color']); c=lay(rd,c,h2.outputs[0])
        if name=='archer':
            at=node('ShaderNodeAttribute',attribute_name='rest',attribute_type='GEOMETRY'); hood=m('MULTIPLY',m('SUBTRACT',at.outputs[2],1.42),25,True); any_=m('MAXIMUM',bl,rd); wl=node('ShaderNodeMix',data_type='RGBA',blend_type='MULTIPLY'); wl.inputs[0].default_value=1; g=node('ShaderNodeCombineColor'); v=m('ADD',.35,m('MULTIPLY',m('MAXIMUM',sp.outputs[2],sp.outputs[0]),3.6)); [L(v,g.inputs[i]) for i in range(3)]; L(g.outputs[0],wl.inputs[6]); wl.inputs[7].default_value=(.078,.063,.046,1); c=lay(m('MULTIPLY',hood,any_),c,wl.outputs[2])
        L(c,bs.inputs['Base Color']); om=img(t,f'{U}/{name}_orm.png',1); s=t.nodes.new('ShaderNodeSeparateColor'); L(om.outputs[0],s.inputs[0]); L(s.outputs[1],bs.inputs['Roughness']); L(s.outputs[2],bs.inputs['Metallic']); nm=img(t,f'{U}/{name}_normal.png',1); nn=t.nodes.new('ShaderNodeNormalMap'); nn.inputs[0].default_value=.6 if name in('axe','giant') else 1.; L(nm.outputs[0],nn.inputs[1]); L(nn.outputs[0],bs.inputs['Normal']); haze(mt)
    ob.data.materials.append(mt); return ob
def fbm(x,y,seed,oct=7,f=.01):
    g=np.random.default_rng(seed); o=np.zeros_like(x); a=1.
    for k in range(oct):
        n=g.random((257,257)); u=(x*f+g.random()*50)%256; v=(y*f+g.random()*50)%256; i=u.astype(int); j=v.astype(int); s=u-i; t=v-j; s=s*s*(3-2*s); t=t*t*(3-2*t); i1=(i+1)%256; j1=(j+1)%256
        o+=a*((n[i,j]*(1-s)+n[i1,j]*s)*(1-t)+(n[i,j1]*(1-s)+n[i1,j1]*s)*t-.5); a*=.5; f*=2.03
    return o
# conifers: layered drooping branches, seen only from far away
def pine(seed):
    g=np.random.default_rng(seed); V=[];F=[]
    for l in range(13):
        z=.12+.86*l/13; r=.24*(1-l/13)**.85+.012; n=11
        for i in range(n):
            a=(i+g.random()*.7)*math.tau/n; rr=r*(.7+.5*g.random()); w=.33*rr+.01; d=np.array([math.cos(a),math.sin(a),0]); q=np.array([-d[1],d[0],0]); o=len(V); V+=[np.array([0,0,z+.055]),d*rr*.55+q*w+[0,0,z-.01],d*rr+[0,0,z-.075*(1-l/16)],d*rr*.55-q*w+[0,0,z-.01]]; F+=[(o,o+1,o+2),(o,o+2,o+3)]
    return V,F
def cyl(x,y,z,r,h,mat,r2=None,n=28):
    bpy.ops.mesh.primitive_cone_add(vertices=n,radius1=r,radius2=r if r2 is None else r2,depth=h,location=(x,y,z+h/2)); o=bpy.context.object; o.data.materials.append(mat); return o
def cube(x,y,z,sx,sy,sz,mat,rot=0,bev=.0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z+sz/2),rotation=(0,0,rot)); o=bpy.context.object; o.scale=(sx,sy,sz); bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(mat)
    if bev: q=o.modifiers.new('b','BEVEL'); q.width=bev; q.segments=3; q=o.modifiers.new('n','WEIGHTED_NORMAL'); o.data.polygons.foreach_set('use_smooth',[True]*6)
    return o
def shoot(out,w,h,pct,spp,exposure=0.,clear=False,look='AgX - Medium High Contrast'):
    sc.render.engine='CYCLES'; p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='METAL'; p.get_devices(); [setattr(q,'use',True) for q in p.devices]; sc.cycles.device='GPU'; sc.cycles.samples=spp; sc.cycles.use_denoising=True; sc.cycles.denoiser='OPENIMAGEDENOISE'; sc.cycles.max_bounces=5; sc.cycles.sample_clamp_indirect=4
    sc.render.film_transparent=clear; sc.render.image_settings.color_mode='RGBA' if clear else 'RGB'; sc.view_settings.view_transform='AgX'; sc.view_settings.look=look; sc.view_settings.exposure=exposure; sc.render.resolution_x=w; sc.render.resolution_y=h; sc.render.resolution_percentage=pct; sc.render.filepath=out; bpy.ops.render.render(write_still=True); print('DONE',out,flush=True)
def load(p):
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=p); new_=[o for o in bpy.data.objects if o not in old]; ms=[o for o in new_ if o.type=='MESH']
    for o in ms:
        for q in o.data.materials:
            if q and q.node_tree and not q.get('hz'): haze(q); q['hz']=1
    return ms
def inst(o,loc,rot,s): c=o.copy(); c.location=loc; c.rotation_euler=(0,0,rot) if not isinstance(rot,tuple) else rot; c.scale=(s,)*3; col.objects.link(c); return c
