"""Mesh kit for building units: body shells, lathes, sweeps, baking and export. Runs inside Blender."""
import bpy,bmesh,math,os,struct,json
import numpy as np
from mathutils import Vector,kdtree
from rig import *
SRC='/Volumes/Ext/GameProjects/PassGuard/source-assets/'
class Part:
    def __init__(s,V,F,mat,W=None,sharp=35): s.V=np.asarray(V,float); s.F=[tuple(int(i) for i in f) for f in F]; s.mat=mat; s.W=W; s.sharp=sharp
    def mv(s,M):
        M=np.asarray(M); s.V=(s.V@M[:3,:3].T+M[:3,3]) if M.shape==(4,4) else s.V@M.T
        if np.linalg.det(M[:3,:3])<0: s.F=[f[::-1] for f in s.F]
        return s
    def bone(s,b): s.W=np.zeros((len(s.V),len(BONES))); s.W[:,B[b]]=1; return s
    def at(s,b,off=(0,0,0)): s.V=s.V+J[HEAD[b]]+np.asarray(off); return s.bone(b)   # props are modelled around their grip
    def copy(s): return Part(s.V.copy(),list(s.F),s.mat,None if s.W is None else s.W.copy(),s.sharp)
MIR=np.diag([-1.,1,1])
def swapW(W):
    P=list(range(len(BONES)))
    for n,i in B.items():
        if n.endswith('_r'): j=B[n[:-1]+'l']; P[i],P[j]=j,i
    return W[:,P]
def mirror(p): q=p.copy(); q.mv(MIR); q.W=swapW(q.W) if q.W is not None else None; return q
def to_obj(p,name='t'):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in p.V],[],p.F); me.update(); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def from_obj(o,mat,sharp=35):
    d=bpy.context.evaluated_depsgraph_get(); e=o.evaluated_get(d); me=e.to_mesh()
    V=np.array([v.co for v in me.vertices]); F=[tuple(f.vertices) for f in me.polygons]; e.to_mesh_clear(); return Part(V,F,mat,None,sharp)
def mod(p,*ms):
    o=to_obj(p)
    for t,kw in ms:
        m=o.modifiers.new(t,t)
        for k,v in kw.items(): setattr(m,k,v)
    q=from_obj(o,p.mat,p.sharp); bpy.data.objects.remove(o); return q
def tris(p): return sum(len(f)-2 for f in p.F)
def decim(p,n):
    r=n/max(tris(p),1); 
    if r>=1: return p
    W=p.W; q=mod(p,('DECIMATE',dict(ratio=r))); 
    if W is not None: q.W=near(p.V,W,q.V)
    return q
def near(V,W,Q,k=4):
    t=kdtree.KDTree(len(V)); [t.insert(Vector(v),i) for i,v in enumerate(V)]; t.balance(); o=np.zeros((len(Q),W.shape[1]))
    for i,q in enumerate(Q):
        r=t.find_n(Vector(q),k); w=np.array([1/(d+1e-4) for _,_,d in r]); o[i]=(W[[j for _,j,_ in r]]*w[:,None]).sum(0)/w.sum()
    return o
def carried(d,nb):
    o=np.zeros((len(d.vertices),nb))
    for v in d.vertices:
        for g in v.groups: o[v.index,g.group]=g.weight
    t=o.sum(1); assert (t>.2).all(),('points without a bone',int((t<=.2).sum())); return o/t[:,None]
def rev(profile,mat,n=20,sx=1,sy=1,sharp=35,cap=False,fn=None):
    """Lathe around Z: profile = [(r,z)]."""
    V=[];F=[]
    for r,z in profile:
        for i in range(n):
            a=2*math.pi*i/n; p=np.array([r*sx*math.sin(a),-r*sy*math.cos(a),z]); V.append(fn(p,a) if fn else p)
    for j in range(len(profile)-1):
        for i in range(n): F.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    if cap: F.append(tuple(range(n))[::-1]); F.append(tuple((len(profile)-1)*n+i for i in range(n)))
    return Part(V,F,mat,None,sharp)
def tube(path,rad,mat,n=8,sy=1,cap=True,sharp=50,up=(0,1,0)):
    P=np.asarray(path,float); rad=np.broadcast_to(rad,(len(P),)); V=[];F=[]
    for i,p in enumerate(P):
        d=P[min(i+1,len(P)-1)]-P[max(i-1,0)]; R=frame(d,up)
        for k in range(n): a=2*math.pi*k/n; V.append(p+R@np.array([rad[i]*math.cos(a),rad[i]*sy*math.sin(a),0]))
    for j in range(len(P)-1):
        for i in range(n): F.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    if cap: F.append(tuple(range(n))[::-1]); F.append(tuple((len(P)-1)*n+i for i in range(n)))
    return Part(V,F,mat,None,sharp)
def plate(outline,th,mat,bevel=.3,sharp=30):
    """Blade-like solid in the local XZ plane, thinner at the rim."""
    O=np.asarray(outline,float); n=len(O); c=O.mean(0); I=c+(O-c)*(1-bevel); V=[(x,0,z) for x,z in O]+[(x,-th/2,z) for x,z in I]+[(x,th/2,z) for x,z in I]
    F=[]
    for i in range(n): j=(i+1)%n; F+=[(i,j,n+j,n+i),(j,i,2*n+i,2*n+j)]
    F+=[tuple(range(n,2*n)),tuple(range(2*n,3*n))[::-1]]; p=Part(V,F,mat,None,sharp); 
    a=sum(O[i][0]*O[(i+1)%n][1]-O[(i+1)%n][0]*O[i][1] for i in range(n))
    if a<0: p.F=[f[::-1] for f in p.F]
    return p
def ell(c,r,mat,seg=10,ring=7):
    pr=[(math.sin(math.pi*k/ring),-math.cos(math.pi*k/ring)) for k in range(ring+1)]; pr[0]=(.02,-1); pr[-1]=(.02,1)
    p=rev(pr,mat,seg,sharp=80); p.V=p.V*np.asarray(r)+np.asarray(c); return p

class Body:
    def __init__(s,bulk=0,belly=1.):
        if not hasattr(Body,'c'):
            f=SRC+'characters/base/human-base-meshes-bundle-v1.4.1/human_base_meshes_bundle.blend'; ns=['GEO-body_male_realistic','GEO-body_male_realistic.eye.L','GEO-body_male_realistic.eye.R']
            with bpy.data.libraries.load(f) as (a,b): b.objects=list(ns)
            o=[bpy.data.objects[n] for n in ns]; sc=bpy.context.scene
            for x in o: sc.collection.objects.link(x)
            bpy.context.view_layer.update(); T=o[0].matrix_world.translation.copy()
            V=np.array([o[0].matrix_world@v.co-T for v in o[0].data.vertices]); F=[tuple(p.vertices) for p in o[0].data.polygons]
            he=o[0].evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); hv=np.empty(len(he.vertices)*3); he.vertices.foreach_get('co',hv); mw=np.array(o[0].matrix_world); Body.hi=(hv.reshape(-1,3)@mw[:3,:3].T+mw[:3,3]-np.array(T),[tuple(p.vertices) for p in he.polygons]); print('sculpt',len(Body.hi[0])) # the sculpted muscles, for the bake
            eyes=[(np.array([x.matrix_world@v.co-T for v in x.data.vertices]),) for x in o[1:]]
            for x in o: bpy.data.objects.remove(x)
            am=bpy.data.armatures.new('a'); ao=bpy.data.objects.new('a',am); sc.collection.objects.link(ao); bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='EDIT')
            for b in DEFORM:
                e=am.edit_bones.new(b); e.head=J[HEAD[b]]; e.tail=J[TAIL[b]]
                if b[:2]=='ha': e.tail=Vector(J[TAIL[b]])+(Vector(J[TAIL[b]])-Vector(J[HEAD[b]]))*.7
            bpy.ops.object.mode_set(mode='OBJECT'); m=to_obj(Part(V,F,'skin'),'body'); m.select_set(True); ao.select_set(True); bpy.ops.object.parent_set(type='ARMATURE_AUTO')
            W=np.zeros((len(V),len(BONES))); g={v.index:v.name for v in m.vertex_groups}
            for v in m.data.vertices:
                for q in v.groups: W[v.index,B[g[q.group]]]=q.weight
            bad=W.sum(1)<1e-4; print('unweighted',bad.sum()); 
            if bad.any(): W[bad]=near(V[~bad],W[~bad],V[bad])
            W/=W.sum(1,keepdims=True); N=np.array([v.normal for v in m.data.vertices]); bpy.data.objects.remove(m); bpy.data.objects.remove(ao); Body.c=(V,F,W,N,eyes)
        s.V,s.F,s.W,s.N,s.eyes=Body.c; s.V=s.V.copy()
        if bulk:
            arm=s.W[:,[B['ua_r'],B['la_r'],B['ua_l'],B['la_l']]].sum(1); tor=s.W[:,[B['spine'],B['chest']]].sum(1); hip=s.W[:,[B['hips'],B['th_r'],B['th_l']]].sum(1); hd=s.W[:,B['head']]
            bel=np.exp(-((s.V[:,2]-1.02)/.13)**2)*(s.N[:,1]<0)*(arm<.3); leg=s.W[:,[B['sh_r'],B['sh_l']]].sum(1)
            neck=np.exp(-((s.V[:,2]-1.44)/.05)**2)*(abs(s.V[:,0])<.12)
            s.V=s.V+s.N*(bulk*(.030*arm+.034*tor+.030*hip+.018*leg+.030*neck+.055*bel*belly))[:,None]; h=J['head']; s.V=s.V-(s.V-h)*(hd*.08)[:,None]
        Body.move=s.V-Body.c[0]
    def out(s,P,gap):
        """Lift points that lie inside the body until they clear its surface by `gap`."""
        P=np.array(P,float)
        for _ in range(4):
            for i,p in enumerate(P):
                q=((s.V-p)**2).sum(1).argsort()[:4]; n=s.N[q].mean(0); n/=np.linalg.norm(n)+1e-9; d=((p-s.V[q])@n).max(); 
                if ((p-s.V[q])@n).min()<gap: P[i]=p+n*(gap-((p-s.V[q])@n).min())
        return P
    def shell(s,pred,off,mat,n=None,smooth=0,thick=0,fold=0,sharp=50):
        """Duplicate the body faces where pred(V,W) holds, push them out and optionally smooth."""
        k=pred(s.V,s.W); F=[f for f in s.F if all(k[i] for i in f)]; u=sorted({i for f in F for i in f}); ix={v:i for i,v in enumerate(u)}
        V=s.V[u]; N=s.N[u]; o=off(V) if callable(off) else off; p=Part(V+N*np.reshape(o,(-1,1)) if np.ndim(o) else V+N*o,[tuple(ix[i] for i in f) for f in F],mat,None,sharp)
        if smooth:
            q=mod(p,('SMOOTH',dict(factor=.5,iterations=smooth))); lost=((p.V-q.V)*N).sum(1); q.V=q.V+N*np.clip(lost,0,None)[:,None]; p=Part(q.V,p.F,mat,None,sharp)
        if fold: p.V=p.V+N*(fold*np.sin(V[:,2]*95+V[:,0]*30+np.sin(V[:,1]*40)*1.5))[:,None]
        W0=s.W[u]; p.W=W0; 
        if n: p=decim(p,n)
        if thick: 
            q=mod(p,('SOLIDIFY',dict(thickness=thick,offset=1,use_rim=True))); q.W=near(p.V,p.W,q.V,1); p=q
        return p
    def fix(s,p,k=6): p.W=near(s.V,s.W,p.V,k); return p

def skirt(top,bot,rt,rb,mat,folds=9,amp=.02,n=36,rows=6,split=0,sy=.74,thick=.008,cy=.015):
    """Cloth skirt that follows hips and both thighs."""
    V=[];F=[]
    for j in range(rows):
        t=j/(rows-1); z=top+(bot-top)*t
        for i in range(n):
            a=2*math.pi*i/n; r=rt+(rb-rt)*t**.8; r+=amp*t*math.sin(a*folds+.7*math.sin(a*2)); V.append((r*math.sin(a),-r*sy*math.cos(a)*(1+.12*t)+cy,z+ (.02*t*math.sin(a*5+1))))
    for j in range(rows-1):
        for i in range(n):
            if split and i in split and j>0: continue
            F.append((j*n+i,(j+1)*n+i,(j+1)*n+(i+1)%n,j*n+(i+1)%n))
    p=Part(V,F,mat,None,60); W=np.zeros((len(V),len(BONES))); V=np.array(V); t=np.clip((top-V[:,2])/(top-bot)*1.5,0,1)**.9*.93; l=1/(1+np.exp(-V[:,0]*28))
    W[:,B['hips']]=1-t; W[:,B['th_l']]=t*l; W[:,B['th_r']]=t*(1-l); p.W=W; q=mod(p,('SOLIDIFY',dict(thickness=thick,offset=0))); q.W=near(p.V,p.W,q.V,1); return q
def fist(s,mat):
    """Closed hand around the prop grip axis (prop +Z = rest Z)."""
    ps=[ell((0,.0,0),(.034,.046,.048),mat,10,6)]; g=J['hnd_'+s]; w=J['wri_'+s]; d=(w-g)
    ps.append(tube([d*.15,d*.62,d*1.12],[.034,.031,.036],mat,8,.85))
    for i in range(4): ps.append(ell((SIDE[s][0]*-.004,-.036,.033-.021*i),(.027,.020,.0125),mat,7,5))
    ps.append(tube([(-SIDE[s][0]*.03,.0,.03),(-SIDE[s][0]*.034,-.03,.036),(-SIDE[s][0]*.012,-.052,.03)],[.013,.013,.010],mat,6))
    for p in ps: p.V=p.V+g; p.bone('ha_'+s)
    return ps

# ------------------------------------------------ materials (Cycles, baked to one atlas per unit)
def material(name,col,tex=None,scale=3,rough=.7,metal=0,bump=.25,wear=None,wearw=.0,tc=.6,chain=False,dirt=.25,emblem=None):
    m=bpy.data.materials.new(name); m.use_nodes=True; T=m.node_tree; T.nodes.clear(); N=T.nodes.new; L=T.links.new
    def nd(t,**k):
        n=N(t)
        for a,b in k.items(): setattr(n,a,b)
        return n
    def mth(op,a,b=None,cl=False):
        n=nd('ShaderNodeMath',operation=op,use_clamp=cl)
        for i,x in enumerate((a,b)):
            if x is None: continue
            if isinstance(x,(int,float)): n.inputs[i].default_value=x
            else: L(x,n.inputs[i])
        return n.outputs[0]
    def mix(f,a,b,mode='MIX'):
        n=nd('ShaderNodeMix',data_type='RGBA',blend_type=mode)
        for i,x in ((0,f),(6,a),(7,b)):
            if isinstance(x,(int,float)): n.inputs[i].default_value=x
            elif isinstance(x,(tuple,list)): n.inputs[i].default_value=(*x[:3],1)
            else: L(x,n.inputs[i])
        return n.outputs[2]
    tcn=nd('ShaderNodeTexCoord').outputs['Object']; sep=nd('ShaderNodeSeparateXYZ'); L(tcn,sep.inputs[0]); X,Y,Z=sep.outputs
    lin=[c**2.2 for c in col]; h=None; C=tuple(lin)
    noi=nd('ShaderNodeTexNoise'); noi.inputs['Scale'].default_value=9; noi.inputs['Detail'].default_value=6; L(tcn,noi.inputs['Vector']); nz=noi.outputs[0]
    if tex:
        import glob
        f=[x for x in glob.glob(SRC+f'textures/{tex}/*') if any(q in os.path.basename(x).lower() for q in('_diff_','diffuse','_albedo_','_col_','_coll'))][0]; im=nd('ShaderNodeTexImage',projection='BOX',projection_blend=.3); im.image=bpy.data.images.load(f,check_existing=True)
        mp=nd('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(scale,)*3; L(tcn,mp.inputs[0]); L(mp.outputs[0],im.inputs[0]); bw=nd('ShaderNodeRGBToBW'); L(im.outputs[0],bw.inputs[0])
        px=np.empty(len(im.image.pixels),np.float32); im.image.pixels.foreach_get(px); px=px.reshape(-1,4)[:,:3]; mean=float(((px**2.2)@np.array([.2126,.7152,.0722])).mean())
        k=mth('DIVIDE',bw.outputs[0],mean); k=mth('ADD',mth('MULTIPLY',k,tc),1-tc); h=k; cc=nd('ShaderNodeCombineColor'); [L(k,cc.inputs[i]) for i in range(3)]; C=mix(1.0,C,cc.outputs[0],'MULTIPLY')
    # what makes a surface read as cloth, hide or old steel from a few metres: folds, creases, stains and scratches
    cloth=tex in('cotton_jersey','poly_wool_herringbone') and scale<7; hide=tex=='brown_leather' and scale<5; steel=metal>.6 and not chain; relief=None
    def noise(sc,det=3,dist=0.,rough_=.5,off=0.):
        q=nd('ShaderNodeMapping'); q.inputs['Scale'].default_value=sc; q.inputs['Location'].default_value=(off,)*3; L(tcn,q.inputs[0]); n=nd('ShaderNodeTexNoise'); n.inputs['Scale'].default_value=1; n.inputs['Detail'].default_value=det; n.inputs['Distortion'].default_value=dist; n.inputs['Roughness'].default_value=rough_; L(q.outputs[0],n.inputs['Vector']); return n.outputs[0]
    ramp=lambda v,a,b:mth('DIVIDE',mth('SUBTRACT',v,a),b-a,True)
    grey=lambda v:(lambda c:([L(v,c.inputs[i]) for i in range(3)],c.outputs[0])[1])(nd('ShaderNodeCombineColor'))
    if cloth: # long folds that hang, crossed by a few slack creases
        ridge=lambda v:mth('SUBTRACT',1,mth('MULTIPLY',mth('ABSOLUTE',mth('SUBTRACT',v,.5)),4.5),True)
        f1=ridge(noise((13,13,2.0),2,.9)); f2=ridge(noise((7,7,11),2,1.4,off=3.)); relief=mth('ADD',mth('MULTIPLY',f1,.72),mth('MULTIPLY',f2,.38)); C=mix(1.0,C,grey(mth('ADD',mth('MULTIPLY',relief,.78),.50)),'MULTIPLY')
        C=mix(mth('MULTIPLY',ramp(relief,.62,1.),.22),C,tuple(.55*x+.10 for x in lin)); C=mix(mth('MULTIPLY',ramp(noise((5,5,4),5,.4,off=9.),.52,.72),.42),C,tuple(.45*x+y for x,y in zip(lin,(.020,.013,.007))))
    if hide: relief=mth('SUBTRACT',1,mth('MULTIPLY',mth('ABSOLUTE',mth('SUBTRACT',noise((38,38,30),4,.8),.5)),6.),True); C=mix(mth('MULTIPLY',relief,.45),C,tuple(x*.30 for x in lin)); C=mix(mth('MULTIPLY',ramp(noise((11,11,11),4,off=5.),.52,.72),.40),C,tuple(min(1,x*1.9+.01) for x in lin))
    if steel: # hammer marks, long scratches, brown in the hollows
        dent=ramp(noise((15,15,15),1,.2,off=12.),.56,.70); relief=mth('SUBTRACT',mth('ADD',mth('MULTIPLY',noise((34,34,34),2),.55),.45),mth('MULTIPLY',dent,.75)); scr=mth('MAXIMUM',ramp(noise((14,210,60),2,.3,off=2.),.60,.68),ramp(noise((190,18,70),2,.4,off=15.),.63,.70)); C=mix(1.0,C,grey(mth('ADD',mth('MULTIPLY',ramp(noise((8,8,8),6,.6,off=7.),.30,.72),.75),.38)),'MULTIPLY'); C=mix(mth('MULTIPLY',scr,.60),C,tuple(min(1,x*1.6+.14) for x in lin)); C=mix(mth('MULTIPLY',dent,.45),C,tuple(x*.35 for x in lin)); C=mix(mth('MULTIPLY',ramp(noise((13,13,13),6,.6,.62,off=4.),.50,.68),.68),C,(.060,.031,.016)) # dents hold dirt, cuts shine, rust creeps in between
    if name=='skin': # blood under it, sun, dust and old marks
        C=mix(mth('MULTIPLY',ramp(noise((9,9,9),4,.6,off=2.),.42,.70),.50),C,tuple(x*y for x,y in zip(lin,(.86,.62,.55)))); C=mix(mth('MULTIPLY',ramp(noise((6,6,4),6,.8,.62,off=11.),.46,.62),.75),C,tuple(x*y for x,y in zip(lin,(.50,.42,.36)))); C=mix(mth('MULTIPLY',ramp(noise((16,16,90),2,.4,off=6.),.68,.73),.35),C,tuple(x*y for x,y in zip(lin,(.80,.45,.40))))
    if name=='shield': # painted boards that have been hit: grain, cuts to the wood, flaked patches, grime
        grain=noise((70,70,5),4,.5); cuts=ramp(noise((9,9,95),2,.5,off=1.),.63,.69); flake=ramp(noise((15,15,15),6,.7,.68,off=8.),.60,.64); relief=mth('ADD',mth('MULTIPLY',grain,.5),mth('MULTIPLY',mth('SUBTRACT',1,mth('MAXIMUM',cuts,flake)),.8))
        C=mix(1.0,C,grey(mth('ADD',mth('MULTIPLY',grain,.7),.55)),'MULTIPLY'); C=mix(mth('MULTIPLY',ramp(noise((6,6,6),5,.4,off=6.),.42,.72),.60),C,tuple(.35*x+y for x,y in zip(lin,(.018,.013,.008)))); C=mix(mth('MULTIPLY',mth('MAXIMUM',cuts,flake),.85),C,(.150,.092,.050))
    if chain:
        s=310.; a=mth('SINE',mth('MULTIPLY',mth('ADD',X,Y),s)); b=mth('SINE',mth('MULTIPLY',Z,s*1.1)); h=mth('ADD',mth('MULTIPLY',mth('ABSOLUTE',mth('MULTIPLY',a,b)),.9),.35); cc=nd('ShaderNodeCombineColor'); [L(h,cc.inputs[i]) for i in range(3)]; C=mix(.85,C,cc.outputs[0],'MULTIPLY')
    C=mix(mth('MULTIPLY',nz,.55),C,tuple(x*.55 for x in lin)) if not isinstance(C,tuple) else mix(mth('MULTIPLY',nz,.55),tuple(C),tuple(x*.55 for x in lin))
    if emblem: # simple original mark: a gate arch with a chevron, painted by object coordinates
        ex,ez,es,ecol=emblem; x=mth('ABSOLUTE',mth('DIVIDE',mth('SUBTRACT',X,ex),es)); z=mth('DIVIDE',mth('SUBTRACT',Z,ez),es)
        chev=mth('COMPARE',mth('ADD',z,x),.25); chev.node.inputs[2].default_value=.16; e1=mth('MULTIPLY',chev,mth('LESS_THAN',x,.85)); chev2=mth('COMPARE',mth('ADD',z,x),-.35); chev2.node.inputs[2].default_value=.10; e=mth('MAXIMUM',e1,mth('MULTIPLY',chev2,mth('LESS_THAN',x,.85))); C=mix(mth('MULTIPLY',e,.9),C,[c**2.2 for c in ecol])
    ed=nd('ShaderNodeAmbientOcclusion',inside=True,samples=16); ed.inputs['Distance'].default_value=.012; edge=mth('MULTIPLY',mth('SUBTRACT',1,ed.outputs['AO']),mth('ADD',mth('MULTIPLY',nz,1.6),-.15),True)
    if cloth: C=mix(mth('MULTIPLY',ramp(edge,.25,.7),.75),C,tuple(x*.22+.012 for x in lin)); edge=mth('MULTIPLY',edge,.25) # a sewn, dirty hem instead of a bright outline
    if wear: C=mix(mth('MULTIPLY',edge,wearw,True),C,[c**2.2 for c in wear])
    ao=nd('ShaderNodeAmbientOcclusion',samples=16); ao.inputs['Distance'].default_value=.22; A=ao.outputs['AO']; near_=nd('ShaderNodeAmbientOcclusion',samples=16); near_.inputs['Distance'].default_value=.035; A=mth('MULTIPLY',A,mth('ADD',mth('MULTIPLY',near_.outputs['AO'],.55),.45)); Ac=nd('ShaderNodeCombineColor'); aa=mth('ADD',mth('MULTIPLY',A,.74),.26); [L(aa,Ac.inputs[i]) for i in range(3)]; C=mix(1.0,C,Ac.outputs[0],'MULTIPLY')
    dz=mth('MULTIPLY',mth('SUBTRACT',1,mth('DIVIDE',Z,.42),True),mth('MULTIPLY',mth('ADD',nz,.25),dirt*2),True); C=mix(dz,C,(.10,.066,.038))
    out=nd('ShaderNodeOutputMaterial'); e1=nd('ShaderNodeEmission'); L(C,e1.inputs[0])
    r=mth('ADD',mth('MULTIPLY',mth('SUBTRACT',nz,.5),.45),rough,True); r=mth('SUBTRACT',r,mth('MULTIPLY',edge,.12),True); o=nd('ShaderNodeCombineColor'); L(A,o.inputs[0]); L(r,o.inputs[1]); mv=mth('MULTIPLY',mth('SUBTRACT',1,dz),metal); L(mv,o.inputs[2]); e2=nd('ShaderNodeEmission'); L(o.outputs[0],e2.inputs[0])
    bs=nd('ShaderNodeBsdfPrincipled'); bp=nd('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.004; hh=mth('ADD',h,mth('MULTIPLY',nz,.4)) if h is not None else nz; L(hh,bp.inputs['Height'])
    if relief is not None: b2=nd('ShaderNodeBump'); b2.inputs['Strength'].default_value=.95 if cloth else (.85 if steel else .5); b2.inputs['Distance'].default_value=.016 if cloth else (.009 if steel else .003); L(relief,b2.inputs['Height']); L(b2.outputs[0],bp.inputs['Normal'])
    bs.inputs['Roughness'].default_value=.5; L(bp.outputs[0],bs.inputs['Normal'])
    m['k']=1; return m,dict(albedo=e1,orm=e2,normal=bs),out
MUSCLE=1.6 # how much more than life a muscle stands out: it is looked at from thirty metres
def sculpt():
    """The full sculpt, put on the same bulk as the soldier, with its hollows as emission."""
    from mathutils import kdtree
    H,F=Body.hi; Fq=np.array([f if len(f)==4 else (*f,f[0]) for f in F]); E=np.concatenate([Fq[:,[i,(i+1)%4]] for i in range(4)]); E=E[E[:,0]!=E[:,1]]; E=np.concatenate([E,E[:,::-1]]); n=len(H); deg=np.bincount(E[:,0],minlength=n)[:,None]; S=H.copy()
    for _ in range(260): S=S*.4+.6*np.stack([np.bincount(E[:,0],S[E[:,1],a],n) for a in range(3)],1)/deg
    d1=H[Fq[:,2]]-H[Fq[:,0]]; d2=H[Fq[:,3]]-H[Fq[:,1]]; fn=np.cross(d1,d2); N=np.stack([sum(np.bincount(Fq[:,j],fn[:,a],n) for j in range(4)) for a in range(3)],1); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12
    V0=Body.c[0]; W0=Body.c[2]; kd=kdtree.KDTree(len(V0)); [kd.insert(v,i) for i,v in enumerate(V0)]; kd.balance(); D=np.zeros_like(H); fine=np.zeros(n); keep=1-np.clip(W0[:,[B['head'],B['ha_r'],B['ha_l']]].sum(1)*1.5,0,1)
    for i,v in enumerate(H):
        q=kd.find_n(v,4); w=np.array([1/(d+1e-4) for _,_,d in q]); w/=w.sum(); j=[j for _,j,_ in q]; D[i]=w@Body.move[j]; fine[i]=w@keep[j]
    up=((H-S)*N).sum(1)*fine; up-=np.median(up[fine>.9]); print('muscle mm',np.percentile(up*1000,(2,20,80,98)).round(2)); D+=N*(np.clip(up,-.008,.008)*MUSCLE)[:,None]
    me=bpy.data.meshes.new('sculpt'); me.from_pydata((H+D).tolist(),[],F); me.polygons.foreach_set('use_smooth',[True]*len(F)); o=bpy.data.objects.new('sculpt',me); bpy.context.scene.collection.objects.link(o)
    m=bpy.data.materials.new('sculpt'); m.use_nodes=True; T=m.node_tree; T.nodes.clear(); out=T.nodes.new('ShaderNodeOutputMaterial'); e=T.nodes.new('ShaderNodeEmission'); c=T.nodes.new('ShaderNodeCombineColor'); at=me.color_attributes.new('up','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.repeat(np.clip(up/.008*.5+.5,0,1),4)); u=T.nodes.new('ShaderNodeAttribute'); u.attribute_name='up'; T.links.new(u.outputs[2],c.inputs[2])
    for i,(d,ins) in enumerate(((.05,False),(.014,False))): a=T.nodes.new('ShaderNodeAmbientOcclusion'); a.samples=32; a.inside=ins; a.only_local=True; a.inputs['Distance'].default_value=d; T.links.new(a.outputs['AO'],c.inputs[i])
    T.links.new(c.outputs[0],e.inputs[0]); T.links.new(e.outputs[0],out.inputs[0]); me.materials.append(m); return o
def flesh(ob,built,mn,out,name,size,hand):
    """Muscles from the sculpt over every texel of bare skin: relief in the normal map, blood and grime in the colour."""
    sc=bpy.context.scene; at=ob.data.color_attributes.new('hand','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.repeat(hand,4)); hi=sculpt(); R={}
    def go(key,kind,s2a):
        im=bpy.data.images.new(key,size,size,alpha=True,float_buffer=True); im.colorspace_settings.name='Non-Color'
        for k in mn: t=built[k][0].node_tree; t.nodes['BK'].image=im; t.nodes.active=t.nodes['BK']
        bpy.ops.object.select_all(action='DESELECT'); hi.select_set(s2a); ob.select_set(True); bpy.context.view_layer.objects.active=ob; hi.hide_render=not s2a
        bpy.ops.object.bake(type=kind,use_selected_to_active=s2a,cage_extrusion=.018 if s2a else 0.,max_ray_distance=.05 if s2a else 0.); R[key]=np.array(im.pixels[:],np.float32).reshape(size,size,4)
    for k in mn: # white where there is skin of the body itself, not the modelled fists
        m,s,o=built[k]; t=m.node_tree; e=t.nodes.new('ShaderNodeEmission'); [t.links.remove(l) for l in list(o.inputs[0].links)]; t.links.new(e.outputs[0],o.inputs[0]); e.inputs[0].default_value=(0,0,0,1)
        if k=='skin': a=t.nodes.new('ShaderNodeAttribute'); a.attribute_name='hand'; t.links.new(a.outputs[0],e.inputs[0])
    go('mask','EMIT',False); go('hollow','EMIT',True); go('relief','NORMAL',True); bpy.data.objects.remove(hi)
    k=(R['mask'][...,0]>.5)&(R['relief'][...,2]>.72); K=k.astype(np.float32)[...,None]; print('flesh texels',round(float(k.mean()),3))
    im=bpy.data.images[name+'_normal']; p=np.array(im.pixels[:],np.float32).reshape(size,size,4); n=R['relief'][...,:3]*2-1; n[...,:2]*=1.35; n/=np.linalg.norm(n,axis=2,keepdims=True)+1e-6; b=p[...,:3]*2-1; n=n+b*[1,1,0]; n/=np.linalg.norm(n,axis=2,keepdims=True)+1e-6; p[...,:3]=p[...,:3]*(1-K)+(n*.5+.5)*K; im.pixels=p.ravel().tolist(); im.save()
    im=bpy.data.images[name+'_albedo']; p=np.array(im.pixels[:],np.float32).reshape(size,size,4); a,f,r=[R['hollow'][...,i] for i in range(3)]; g=lambda v,lo,hi_:np.clip((v-lo)/(hi_-lo),0,1)
    dark=(1-g(a,.45,.96))*.55+(1-g(f,.60,.98))*.45; dark=np.clip(dark,0,1)[...,None]; c=p[...,:3]*(1-dark*np.array([.42,.56,.62])); u=r[...,None]*2-1; c*=1+np.where(u>0,.30*np.clip(u,0,.6),1.15*np.clip(u,-.5,0)*np.array([.85,1.05,1.12])); p[...,:3]=p[...,:3]*(1-K)+np.clip(c,0,1)*K; im.pixels=p.ravel().tolist(); im.save()
def finish(name,parts,mats,out,size=1024,lod=(0,4200,1100),rows=None,nb=None):
    """Join parts, unwrap, bake, and write name.mesh (binary), textures and stats."""
    draft=os.environ.get('DRAFT'); size=size//2 if draft else size; nb=nb or len(BONES); V=[];F=[];M=[];W=[];SH=[]; mn=list(mats)
    for p in parts:
        assert p.W is not None,p.mat; o=len(V); V+=list(p.V); F+=[tuple(i+o for i in f) for f in p.F]; M+=[mn.index(p.mat)]*len(p.F); W.append(p.W); SH+=[p.sharp]*len(p.F)
    W=np.concatenate(W); me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in V],[],F); ob=bpy.data.objects.new(name,me); sc=bpy.context.scene; sc.collection.objects.link(ob)
    built={k:material(k,**v) for k,v in mats.items()}
    for k in mn: me.materials.append(built[k][0])
    me.polygons.foreach_set('material_index',M); me.polygons.foreach_set('use_smooth',[True]*len(F))
    bm=bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
    for e in bm.edges:
        if len(e.link_faces)==2: e.smooth=e.calc_face_angle(0)<math.radians(min(SH[f.index] for f in e.link_faces))
    bmesh.ops.triangulate(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active=ob; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.003,area_weight=.3); bpy.ops.object.mode_set(mode='OBJECT')
    sc.render.engine='CYCLES'; sc.cycles.samples=2 if draft else 8; sc.cycles.use_denoising=False; sc.render.bake.margin=48; sc.render.bake.margin_type="EXTEND"; sc.render.bake.use_clear=True
    try: p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='METAL'; p.get_devices(); [setattr(d,'use',True) for d in p.devices]; sc.cycles.device='GPU'
    except Exception as x: print('cpu bake',x)
    os.makedirs(out,exist_ok=True)
    for ps in('albedo','orm','normal'):
        im=bpy.data.images.new(name+'_'+ps,size,size,alpha=False); im.colorspace_settings.name='sRGB' if ps=='albedo' else 'Non-Color'
        for k in mn:
            m,s,o=built[k]; t=m.node_tree; [t.links.remove(l) for l in list(o.inputs[0].links)]; t.links.new(s[ps].outputs[0],o.inputs[0]); n=t.nodes.get('BK') or t.nodes.new('ShaderNodeTexImage'); n.name='BK'; n.image=im; t.nodes.active=n
        bpy.ops.object.bake(type='NORMAL' if ps=='normal' else 'EMIT'); im.filepath_raw=f'{out}/{name}_{ps}.png'; im.file_format='PNG'; im.save()
    if 'skin' in mats and hasattr(Body,'hi') and nb==len(BONES): flesh(ob,built,mn,out,name,size,1.-np.clip(W[:,[B['ha_r'],B['ha_l']]].sum(1)*2,0,1))
    st={}
    # weights travel with the mesh through the simplifier. Taking them from the nearest point instead gave skirts the bone of an arrow lying beside them
    for b in range(W.shape[1]):
        g=ob.vertex_groups.new(name=f'b{b}'); [g.add([int(i)],float(W[i,b]),'REPLACE') for i in np.nonzero(W[:,b]>1e-5)[0]]
    for li,target in enumerate((None,)+tuple(lod[1:])):
        o2=ob
        if target:
            o2=ob.copy(); o2.data=ob.data.copy(); sc.collection.objects.link(o2); m=o2.modifiers.new('d','DECIMATE'); m.ratio=min(1,target/len(me.polygons)); d=bpy.context.evaluated_depsgraph_get(); tmp=o2; o2=bpy.data.objects.new('l',bpy.data.meshes.new_from_object(tmp.evaluated_get(d))); bpy.data.objects.remove(tmp)
        d=o2.data; d.calc_tangents(); P=np.array([v.co for v in d.vertices]); Wv=W if li==0 else carried(d,W.shape[1]); key={}; idx=[]; rec=[]; uv=d.uv_layers.active.data
        for pl in d.polygons:
            for li2 in pl.loop_indices:
                l=d.loops[li2]; r=(l.vertex_index,*np.round(l.normal,3),*np.round(uv[li2].uv,5),round(l.bitangent_sign)); 
                if r not in key: key[r]=len(rec); rec.append((*P[l.vertex_index],*l.normal,*l.tangent,l.bitangent_sign,uv[li2].uv[0],1-uv[li2].uv[1],l.vertex_index))
                idx.append(key[r])
        rec=np.array(rec); w=Wv[rec[:,12].astype(int)]; top=np.argsort(-w,1)[:,:4]; tw=np.take_along_axis(w,top,1); tw/=tw.sum(1,keepdims=True)
        with open(f'{out}/{name}_lod{li}.mesh.bin','wb') as fh: fh.write(struct.pack('<II',len(rec),len(idx))); fh.write(rec[:,:12].astype('<f4').tobytes()); fh.write(top.astype('<f4').tobytes()); fh.write(tw.astype('<f4').tobytes()); fh.write(np.array(idx,'<i4').tobytes())
        st[f'lod{li}']=dict(tris=len(idx)//3,verts=len(rec))
    print('BUILT',name,st); return ob,W,st
def calm(fr,loop,lim=11.,names=('ua_r','la_r','ha_r','ua_l','la_l','ha_l','prop_r','prop_l')):
    """Limit twist about each limb's own axis to lim degrees per 60 fps frame, so that near-straight arms do not flip."""
    for n in names:
        b=B[n]; R=[f[b][:3,:3]@REST[n][:3,:3] for f in fr]
        def go(prev,rng_):
            for i in rng_:
                r=R[i]; z0,z1=prev[:,2],r[:,2]; c=float(np.clip(z0@z1,-1,1)); ax=np.cross(z0,z1); s=np.linalg.norm(ax)
                if s>1e-6: ax=ax/s; K_=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); T=np.eye(3)+s*K_+(1-c)*K_@K_
                else: T=np.eye(3)
                x=T@prev[:,0]; x=nrm(x-(x@z1)*z1); y=np.cross(z1,x); tw=math.degrees(math.atan2(r[:,0]@y,r[:,0]@x)); t=math.radians(max(-lim,min(lim,tw))); X=x*math.cos(t)+y*math.sin(t); q=np.stack([X,np.cross(z1,X),z1],1)
                f=fr[i][b]; p=f[:3,:3]@J[HEAD[n]]+f[:3,3]; M=q@REST[n][:3,:3].T; f[:3,:3]=M; f[:3,3]=p-M@J[HEAD[n]]; prev=q
            return prev
        e=go(R[0],range(1,len(fr)))
        if loop: go(e,range(len(fr)))
    return fr
def write_anim(name,clips,solver,out,nb,step=2):
    """60 fps authored frames -> 30 fps bone matrices, as rows of 3 texels per bone."""
    rows=[];meta={}
    for k,(fr,loop,ev) in clips.items():
        full=calm([[np.array(m) for m in solver(c)] for c in fr],loop); f=full[::step] if loop else full[::step]+([full[-1]] if (len(fr)-1)%step else []); s=len(rows)
        for c in f: rows.append(np.stack([m[:3,:4] for m in c]))
        if loop: rows.append(rows[s])
        meta[k]=dict(start=s,frames=len(rows)-s,fps=60/step,loop=loop,dur=(len(fr) if loop else len(fr)-1)/60,events=ev)
    A=np.array(rows,'<f4'); open(f'{out}/{name}_anim.bin','wb').write(struct.pack('<II',A.shape[0],nb)+A.tobytes()); json.dump(meta,open(f'{out}/{name}_anim.json','w')); return A,meta
def sheet(ob,W,A,meta,picks,path,cols=8,sz=230,cam=(1.4,-2.2,1.6),scale=2.3,look=(0,-.05,.85)):
    """Contact sheet of posed frames, lit by a sun, with the baked atlas."""
    sc=bpy.context.scene; V=np.array([v.co for v in ob.data.vertices]); Vh=np.c_[V,np.ones(len(V))]
    nm=ob.name; m=bpy.data.materials.new('s'); m.use_nodes=True; t=m.node_tree; b=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED')
    for s,i in(('albedo','Base Color'),):
        n=t.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images[nm+'_'+s]; t.links.new(n.outputs[0],b.inputs[i])
    n=t.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images[nm+'_orm']; q=t.nodes.new('ShaderNodeSeparateColor'); t.links.new(n.outputs[0],q.inputs[0]); t.links.new(q.outputs[1],b.inputs['Roughness']); t.links.new(q.outputs[2],b.inputs['Metallic'])
    n=t.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images[nm+'_normal']; q=t.nodes.new('ShaderNodeNormalMap'); t.links.new(n.outputs[0],q.inputs[1]); t.links.new(q.outputs[0],b.inputs['Normal'])
    ob.hide_render=True; ob.location=(0,0,-500); R=frame(np.array(cam)-np.array(look),(1,0,0)) if 0 else None; rows=math.ceil(len(picks)/cols); d=Vector(cam)-Vector(look); rot=d.to_track_quat('Z','Y'); X=rot@Vector((1,0,0)); Y=rot@Vector((0,1,0)); obs=[]
    for i,(c,f) in enumerate(picks):
        a=A[meta[c]['start']+min(f,meta[c]['frames']-1)]; P=np.einsum('nb,bij,nj->ni',W,a,Vh); me=ob.data.copy(); me.vertices.foreach_set('co',P.ravel()); me.update(); me.materials.clear(); me.materials.append(m); me.polygons.foreach_set('material_index',[0]*len(me.polygons)); o=bpy.data.objects.new('p',me); o.location=X*((i%cols-(cols-1)/2)*scale*.8)-Y*((i//cols-(rows-1)/2)*scale); sc.collection.objects.link(o); obs.append(o)
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera=c; c.data.type='ORTHO'; c.data.ortho_scale=max(cols*scale*.8,rows*scale); c.rotation_euler=rot.to_euler(); c.location=Vector(look)+d.normalized()*40; c.data.clip_end=200
    l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=3.6; l.rotation_euler=(.7,-.5,0); sc.collection.objects.link(l); w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.45,.5,.55,1); w.node_tree.nodes['Background'].inputs[1].default_value=.9
    sc.render.engine='BLENDER_EEVEE'; sc.view_settings.view_transform='Standard'; sc.render.resolution_x=int(cols*sz*.8); sc.render.resolution_y=rows*sz; sc.render.filepath=path; bpy.ops.render.render(write_still=True)
    for o in obs+[c,l]: bpy.data.objects.remove(o)
