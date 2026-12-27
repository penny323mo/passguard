"""Real heads for the menu pictures: the full base sculpt instead of the few hundred triangles a phone can draw, with skin, eyes, brows and beard hair by hair."""
import os,sys,math; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import kit
from rt import *
g_=np.random.default_rng(3); gs=lambda d,w:np.exp(-(d/w)**2); sst=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def base(bulk=0.,belly=1.):
    b=kit.Body(bulk,belly); keep=(b.V[:,2]>(1.425 if bulk else 1.36))&(np.abs(b.V[:,0])<.15); F=[f for f in b.F if all(keep[i] for i in f)]; u=np.unique([i for f in F for i in f]); m={int(k):n for n,k in enumerate(u)}; W=b.W[u]; return b.V[u],[tuple(m[i] for i in f) for f in F],W/W.sum(1,keepdims=True),[e[0]-(e[0]-kit.J['head'])*(.08 if bulk else 0) for e in b.eyes],b.V
def marks(V,E): # where the features sit
    ey=[e.mean(0) for e in E]; z0=(ey[0][2]+ey[1][2])/2; mid=V[(np.abs(V[:,0])<.006)&(V[:,1]<0)]; n=mid[(mid[:,2]<z0-.015)&(mid[:,2]>z0-.075)]; tip=n[n[:,1].argmin()]; return ey,z0,tip,mid[mid[:,2].argsort()]
# ---- skin: colour painted by place on the face, pores and fine lines in the bump, light passing through
def skin_mat(tone):
    m,t,b=new('face%.3f'%tone[0]); L=t.links.new; N=t.nodes.new; vc=N('ShaderNodeVertexColor'); vc.layer_name='tone'; tc=N('ShaderNodeTexCoord')
    n1=N('ShaderNodeTexNoise'); n1.inputs['Scale'].default_value=55; n1.inputs['Detail'].default_value=8; L(tc.outputs['Object'],n1.inputs[0]); r=N('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.30; r.color_ramp.elements[1].position=.72; r.color_ramp.elements[0].color=(.80,.72,.70,1); r.color_ramp.elements[1].color=(1.12,1.10,1.08,1); L(n1.outputs[0],r.inputs[0])
    x=N('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type='MULTIPLY'; x.inputs[0].default_value=1; L(vc.outputs[0],x.inputs[6]); L(r.outputs[0],x.inputs[7]); L(x.outputs[2],b.inputs['Base Color'])
    b.inputs['Subsurface Weight'].default_value=.22; b.inputs['Subsurface Radius'].default_value=(1.,.34,.16); b.inputs['Subsurface Scale'].default_value=.006; b.inputs['Specular IOR Level'].default_value=.42
    ro=N('ShaderNodeMapRange'); ro.inputs[3].default_value=.40; ro.inputs[4].default_value=.66; L(n1.outputs[0],ro.inputs[0]); L(ro.outputs[0],b.inputs['Roughness'])
    v=N('ShaderNodeTexVoronoi'); v.inputs['Scale'].default_value=520; L(tc.outputs['Object'],v.inputs[0]); n2=N('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=170; n2.inputs['Detail'].default_value=6; L(tc.outputs['Object'],n2.inputs[0]); ad=N('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; L(v.outputs[0],ad.inputs[0]); ad.inputs[1].default_value=.55; L(n2.outputs[0],ad.inputs[2]); bp=N('ShaderNodeBump'); bp.inputs['Strength'].default_value=.38; bp.inputs['Distance'].default_value=.0011; L(ad.outputs[0],bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal']); return m
def eye_mat():
    m,t,b=new('eyeball'); L=t.links.new; vc=t.nodes.new('ShaderNodeVertexColor'); vc.layer_name='tone'; L(vc.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.10; b.inputs['Coat Weight'].default_value=.7; b.inputs['Coat Roughness'].default_value=.03; return m
def hair_mat(c): m=bpy.data.materials.new('hair'); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); h=t.nodes.new('ShaderNodeBsdfHairPrincipled'); h.parametrization='COLOR'; h.inputs['Color'].default_value=(*c,1); h.inputs['Roughness'].default_value=.36; h.inputs['Random Roughness'].default_value=.3; o=t.nodes.new('ShaderNodeOutputMaterial'); t.links.new(h.outputs[0],o.inputs[0]); return m
def colours(ob,C): at=ob.data.color_attributes.new('tone','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.c_[C,np.ones(len(C))].astype('f4').ravel())
def strands(roots,dirs,length,mat,pose,curl=0.,drop=0.,rad=.00011,seg=9,wave=0.,part=0.):
    """One curve for each hair: leaves the skin along `dirs`, sinks by `drop`, gathers into locks by `curl`."""
    n=len(roots); P=np.zeros((n,seg,3)); P[:,0]=roots; d=dirs/np.linalg.norm(dirs,axis=1)[:,None]; st=length/(seg-1); lock=np.floor(roots*[150,150,150]); ph=np.sin(lock@[12.9,78.2,37.7])*43758.5; ph=(ph-np.floor(ph))*math.tau; q=g_.normal(size=(n,3))*.10
    for k in range(1,seg):
        t=k/(seg-1); w=np.c_[np.cos(ph+t*7),np.sin(ph*1.7+t*6),np.zeros(n)]*curl*t; e=d+q*t+w+np.array([0,0,-1])*drop*t+np.array([0,-1,0])*part*t; e/=np.linalg.norm(e,axis=1)[:,None]; P[:,k]=P[:,k-1]+e*st[:,None]
    P=pose(P.reshape(-1,3)); h=bpy.data.hair_curves.new('h'); h.add_curves([seg]*n); h.points.foreach_set('position',P.astype('f4').ravel()); r=h.attributes.get('radius') or h.attributes.new('radius','FLOAT','POINT'); tp=np.linspace(1,.25,seg); r.data.foreach_set('value',np.tile(rad*tp,n).astype('f4')); h.materials.append(mat); o=bpy.data.objects.new('h',h); col.objects.link(o); return o
def scatter(V,F,N,mask,n): # points on the skin where mask allows
    T=np.array([(f[0],f[i],f[i+1]) for f in F for i in range(1,len(f)-1)]); a,b,c=V[T[:,0]],V[T[:,1]],V[T[:,2]]; ar=np.linalg.norm(np.cross(b-a,c-a),axis=1); w=ar*np.clip(mask(V[T].mean(1)),0,1); w/=w.sum(); k=g_.choice(len(T),n,p=w); u=g_.random((n,2)); f=u.sum(1)>1; u[f]=1-u[f]; P=a[k]+(b-a)[k]*u[:,:1]+(c-a)[k]*u[:,1:]; q=N[T[k]].mean(1); return P,q/np.linalg.norm(q,axis=1)[:,None]
SKIN={'archer':(.50,.300,.205),'general':(.46,.265,.175),'giant':(.47,.265,.180),'axe':(.48,.275,.185)}
OFF={'lancer':np.array([0.00000,-0.00948,0.65501])} # the rider sits this far from where the body stands
BULK={'lancer':(.2,1.),'general':(1.05,-.4),'giant':(1.9,1.),'axe':(.8,-.35),'guard':(.35,1.)}
def head(name,M,place,hair=(.010,.0055,.0035),beard='',brow=1.,lod=1.):
    """Adds the head for a posed soldier. M: its bone matrices; place(ob) puts an object where the soldier stands. Returns the rest surface, to clear away the cheap head."""
    V,F,W,E,_=base(*BULK.get(name,(0,1.))); ey,z0,tip,mid=marks(V,E); k=(ey[0][0]-ey[1][0])/.0658; Y=tip[1]; c0=np.array([0,0,z0]); X=lambda P:(P-c0)/k # face coordinates: eyes at height 0, sizes as in the unscaled head
    def pose(P,w=None):
        P=P+OFF.get(name,0)
        if w is None: return P@M[3,:3,:3].T+M[3,:3,3]
        return np.einsum('vk,kij,vj->vi',w,M[:w.shape[1]],np.c_[P,np.ones(len(P))])
    o0=mesh('t',V,F,None); nn=np.array([v.normal for v in o0.data.vertices]); bpy.data.objects.remove(o0); f=X(V); ax=np.abs(f[:,0]); z=f[:,2]; fr=(f[:,1]<-.02-0) ; y=f[:,1]
    # expression: brows drawn down and together, corners of the mouth firm
    dv=np.zeros_like(V); dv[:,2]-=.0035*k*gs(ax-.016,.014)*gs(z-.018,.012)*(y<-.09)*brow; dv[:,0]-=np.sign(V[:,0])*.0016*k*gs(ax-.016,.012)*gs(z-.018,.012)*(y<-.09)*brow; dv[:,2]-=.0014*k*gs(ax-.032,.018)*gs(z-.008,.005)*(y<-.09)*min(brow,1.); V=V+dv
    t=np.array(SKIN.get(name,(.49,.285,.192))); C=np.tile(t,(len(V),1)); front=sst(-.03,-.09,y)
    red=(.75*gs(np.hypot(ax-0,z+.036),.017)+.55*gs(np.hypot(ax-.040,(z+.032)*1.1),.020)+.35*gs(z-.050,.02)*gs(ax,.04))*front+.8*(ax>.068)*gs(z+.01,.035)*(y>-.075); C*=1-red[:,None]*np.array([-.10,.24,.22]); lip=gs((z+.0715),.0078)*gs(ax,.021)*front; C=C*(1-lip[:,None]*.85)+np.array([.36,.135,.105])*lip[:,None]*.85
    eyeS=(gs(np.hypot(ax-.033,(z+.003)*1.25),.017))*front; C*=1-eyeS[:,None]*np.array([.32,.40,.34]); jaw=(sst(-.030,-.060,z)*sst(-.125,-.108,z)*sst(.0,-.05,y)*(1-lip)+gs(z+.052,.009)*gs(ax,.026)*front)*(0 if name=='archer' and not beard else 1); jaw=np.clip(jaw,0,1); C*=1-jaw[:,None]*np.array([.36,.30,.22]); C*=1-.35*sst(-.12,-.17,z)[:,None]
    P=pose(V,W); ob=mesh('face',P,F,skin_mat(t)); colours(ob,C); q=ob.modifiers.new('s','SUBSURF'); q.levels=q.render_levels=2; place(ob); em=eye_mat()
    for e in ey:
        r=(.0121 if name in BULK else .0113)*k; back=.0024 if name in BULK else .0042; n1,n2=40,48; a=np.linspace(0,math.pi,n1); b=np.linspace(0,math.tau,n2,endpoint=False); aa,bb=np.meshgrid(a,b,indexing='ij'); D=np.c_[(np.sin(aa)*np.cos(bb)).ravel(),(-np.cos(aa)).ravel(),(np.sin(aa)*np.sin(bb)).ravel()]; an=aa.ravel(); iris=sst(.50,.46,an); pup=sst(.20,.17,an); fib=.75+.5*np.abs(np.sin(bb.ravel()*17)*np.sin(bb.ravel()*7+1)); Cq=np.array([.44,.37,.32])*(1-iris[:,None])+np.array([.16,.080,.032])*(fib*iris*(1-.6*sst(.40,.48,an)))[:,None]; Cq*=(1-pup)[:,None]; Cq*=(1-.45*sst(.3,1.0,D[:,2]))[:,None]
        aim=np.array([-e[0]*.10,0,-.06]); D2=D+aim*np.maximum(-D[:,1],0)[:,None]; D2/=np.linalg.norm(D2,axis=1)[:,None]; Pq=e+np.array([-np.sign(e[0])*(0 if name in BULK else .0010),back*k,0])+D2*r*(1+.045*sst(.55,.2,an))[:,None]; fc=[(i*n2+j,i*n2+(j+1)%n2,(i+1)*n2+(j+1)%n2,(i+1)*n2+j) for i in range(n1-1) for j in range(n2)]; eo=mesh('eye',pose(Pq),fc,em); colours(eo,Cq); place(eo)
    hm=hair_mat(hair); at=lambda f_:(lambda P:f_(np.abs(X(P)[:,0]),X(P)[:,1],X(P)[:,2],X(P)[:,0]))
    # brows: hairs sweep outwards, thick at the inner end
    line=lambda a:.0175+.10*np.clip(a-.012,0,.03)-.35*np.clip(a-.040,0,1)-.0030*brow; S,D=scatter(V,F,nn,at(lambda a,y,z,x:((np.abs(z-line(a))<.0042*(1-.45*sst(.03,.055,a)))&(a>.010)&(a<.056)&(y<-.08))*1.),int(900*lod)); sx=np.sign(S[:,:1]); D=D*.38+np.c_[sx*.9,np.zeros(len(S)),.42-.022/k*0+ -9.*np.maximum(np.abs(S[:,0])/k-.036,0)]; place(strands(S,D,(.0075+.004*g_.random(len(S)))*k,hm,pose,rad=.00013*k,seg=6))
    # lashes
    S,D=scatter(V,F,nn,at(lambda a,y,z,x:((np.abs(z-.0052+ (a-.033)**2*9)<.0016)&(np.abs(a-.033)<.0135)&(y<-.095))*1.),int(160*lod)); place(strands(S,D*.6+np.array([0,-.7,-.1]),(.0040+.002*g_.random(len(S)))*k,hm,pose,rad=.00009*k,seg=5,drop=-.5))
    if beard:
        full=beard=='full'; reg=lambda a,y,z,x:np.clip(sst(-.046-.0,-.060,z+ .30*np.clip(a-.030,0,.03)*-1)*sst(-.128,-.112,z)*sst(-.015,-.045,y)*(1-1.*(gs(z+.0725,.0068)*(a<.026)*(y<-.08)>.35))*1.+ (gs(z+.0555,.0062)>.45)*(a<.031)*(y<-.09)*1.+ .55*(a>.058)*(a<.082)*(z>-.06)*(z<.012)*(y<-.032)*(y>-.075),0,1)
        S,D=scatter(V,F,nn,at(reg),int((26000 if full else 15000)*lod)); f=X(S); a=np.abs(f[:,0]); chin=gs(a,.040)*sst(-.075,-.10,f[:,2]); mus=(f[:,2]>-.063)&(a<.032); L_=((.013+(.020 if name=='axe' else .050)*chin) if full else (.0022+.0*chin))*(.65+.6*g_.random(len(S)))*k; L_=np.where(mus,(.013 if full else .0022)*(.7+.5*g_.random(len(S)))*k,L_); D=D*(.55 if full else 1.)+np.c_[np.sign(f[:,0])*np.where(mus,.95,.10),np.where(mus,0,-.10),np.where(mus,-.42,-.75 if full else -.3)]; place(strands(S,D,L_,hm,pose,curl=.42 if full else 0,drop=.9 if full else .2,rad=.00015*k,seg=12 if full else 4))
    return V,ey,k,pose
def scalp(name,h,place,hair=(.010,.0055,.0035),n=30000,L_=.03,down=1.,edge=.058): # hair on the head, combed back
    V,ey,k,pose=h; F=base(*BULK.get(name,(0,1.)))[1]; o=mesh('t',V,F,None); nn=np.array([v.normal for v in o.data.vertices]); bpy.data.objects.remove(o); z0=(ey[0][2]+ey[1][2])/2; X=lambda P:(P-[0,0,z0])/k
    S,D=scatter(V,F,nn,lambda P:(lambda f:sst(-.004,.004,f[:,2]-edge*sst(-.05,-.10,f[:,1])+.052*sst(-.03,.05,f[:,1])-.0)*(~((np.abs(f[:,0])>.066)&(f[:,2]<.02)&(f[:,1]<-.02)))*1.)(X(P)),n); f=X(S); back=np.c_[f[:,0]*4.,np.full(len(S),.9),.15-.9*sst(-.05,.06,f[:,1])]; place(strands(S,D*.34+back,L_*(.7+.6*g_.random(len(S)))*k,hair_mat(hair),pose,curl=.12,drop=.5*down,rad=.00014*k,seg=9))
def rest(name,lod):
    import struct; b=open(f'{U}/{name}_lod{lod}.mesh.bin','rb').read(); nv,ni=struct.unpack('<II',b[:8]); o=8+nv*80; return np.frombuffer(b,'<f4',nv*12,8).reshape(nv,12)[:,:3],np.frombuffer(b,'<i4',ni,o).reshape(-1,3)
def behead(ob,name,lod=0): # takes the few-hundred-triangle face off a soldier, and nothing else
    import bmesh; from mathutils.bvhtree import BVHTree
    P,T=rest(name,lod); P=P-OFF.get(name,0); V,F,_,E,_=base(*BULK.get(name,(0,1.))); ey,z0,tip,mid=marks(V,E); t=BVHTree.FromPolygons([Vector(v) for v in V],F); cut=1.44 if name in BULK else 1.40; d=np.array([t.find_nearest(Vector(q))[3] if q[2]>cut else 9. for q in P]); near_=d<.0065
    raw=[e+(e-kit.J['head'])*(.08/.92 if name in BULK else 0) for e in ey]; ec=np.min([np.linalg.norm(P-e,axis=1) for e in [*ey,*raw]],axis=0)<.036; bad=(near_|(ec&(P[:,1]<ey[0][1]+.02)))[T].all(1); b=bmesh.new(); b.from_mesh(ob.data); b.faces.ensure_lookup_table(); assert len(b.faces)==len(T); bmesh.ops.delete(b,geom=[b.faces[i] for i in np.flatnonzero(bad)],context='FACES'); b.to_mesh(ob.data); b.free(); print(name,'face triangles taken off',int(bad.sum()))
def bones(name,clip,fr):
    import struct; q=open(f'{U}/{name}_anim.bin','rb').read(); n,nb=struct.unpack('<II',q[:8]); return np.frombuffer(q,'<f4',-1,8).reshape(n,nb,3,4)[json.load(open(f'{U}/{name}_anim.json'))[clip]['start']+fr]
if __name__=='__main__': # a look at the bare faces
    rt_=np.tile(np.eye(3,4)[None],(20,1,1)); K=[('archer','',.55),('general','full',1.5),('giant','full',1.),('axe','short',1.2)]
    for i,(n_,bd,br) in enumerate(K):
        def place(o,x=i*.42): o.location=(x,0,0)
        h=head(n_,rt_,place,beard=bd,brow=br,lod=.6); n_!='giant' and scalp(n_,h,place,n=16000)
    def area(at,size,e,c): l=bpy.data.objects.new('a',bpy.data.lights.new('a','AREA')); l.data.size=size; l.data.energy=e; l.data.color=c; l.location=at; l.rotation_euler=(Vector(at)-Vector((.63,0,1.55))).to_track_quat('Z','Y').to_euler(); col.objects.link(l)
    area((-1.4,-2.,2.7),.6,70,(1,.90,.78)); area((2.4,1.2,2.2),.6,70,(1,.66,.40)); area((2.2,-2.2,1.4),2.,14,(.55,.68,1)); w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.20,.24,.32,1); w.node_tree.nodes['Background'].inputs[1].default_value=.5
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); col.objects.link(c); sc.camera=c; c.location=(.10,-3.4,1.60); c.rotation_euler=(Vector(c.location)-Vector((.63,0,1.55))).to_track_quat('Z','Y').to_euler(); c.data.sensor_fit='HORIZONTAL'; c.data.angle=math.radians(27.5); shoot(OUT,1500,460,100,SPP,.2)
