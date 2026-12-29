"""The battlefield as the camera sees it, path traced: road, grass, stones, trees and the light on them.
blender -b --factory-startup --python field.py -- <units dir> <out dir> [scale%] [samples] <forest|pine|bridge|fort|ruin> <def|att> <tall|wide>
Writes two linear EXR files: with the sun, and without it. fieldpack.py turns them into the picture the game uses."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import rt
from rt import *
rt.AIR[0]=False; KIND,SIDE,VIEW=A[4:7]; NAME=KIND; SNOW=KIND=='pine'; SPAN=KIND=='bridge'; ASH=KIND=='ruin'; KIND='forest' if SNOW or SPAN else 'fort' if ASH else KIND; ATT=SIDE=='att'; G=lambda x,y,z:(x,-z,y) # game axes to Blender axes
g=np.random.default_rng(77 if KIND=='forest' else 78)
# ---- the game's own camera (BattleEnv.place)
def view(asp):
    f=math.radians(38); hf=2*math.atan(math.tan(f/2)*min(asp,.62)); d=5/.76*.5/math.tan(hf/2); p=math.radians(49); F=np.array([0,-math.sin(p),-math.cos(p)]); U_=np.array([0,math.cos(p),-math.sin(p)]); y=-(1-.54)*math.tan(f/2); c=np.array([0,0,-1.])-(F+U_*y)*d
    return np.array([-c[0],c[1],-c[2]-10.2]) if ATT else c
TALL=VIEW=='tall'; pos=view(.44 if TALL else .62); vf=math.radians(38*(1.06 if TALL else 1.04)); asp=.485 if TALL else 2.25; H=2816 if TALL else 1700; Wd=int(H*asp/2)*2
cam=bpy.data.cameras.new('c'); cam.sensor_fit='VERTICAL'; cam.angle=vf; co=bpy.data.objects.new('c',cam); co.location=G(*pos); co.rotation_euler=(math.radians(41),0,math.pi if ATT else 0); col.objects.link(co); sc.camera=co
half=6.6 if TALL else 25.; z0,z1=(-27.,5.5) if not ATT else (-15.5,17.)
def seen(x,z,h=0,m=1.12): # is this spot in the picture?
    s=-1 if ATT else 1; dx=(x-pos[0])*s; dz=(z-pos[2])*s; dy=h-pos[1]; p=math.radians(49); dep=-dy*math.sin(p)*1-dz*math.cos(p); up=dy*math.cos(p)-dz*math.sin(p); t=math.tan(vf/2)*m; return dep>0 and abs(up)<t*dep and abs(dx)<t*asp*dep
# ---- light: the same sun as in the game, a blue sky
a,b=math.radians(-42),math.radians(238 if ATT else 58); d=np.array([-math.sin(b)*math.cos(a),math.sin(a),-math.cos(b)*math.cos(a)]); sl=bpy.data.lights.new('s','SUN'); sl.energy=5.6; sl.color=(1.,.90,.74) if KIND=='forest' else (1.,.76,.52); sl.angle=.022; so=bpy.data.objects.new('s',sl); so.rotation_euler=Vector(G(*d)).to_track_quat('-Z','Y').to_euler(); col.objects.link(so)
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; bg=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND'); bg.inputs[0].default_value=(.50,.66,1.,1) if KIND=='forest' else (.60,.62,1.,1); bg.inputs[1].default_value=1.25
# ---- the ground: a trodden road with cart ruts between grassy banks
def road(x,z): return np.abs(x-.10*np.sin(z*.55))+fbm(x+90,z+90,21,5,.22)*.9+fbm(x+90,z+90,22,4,1.1)*.35
SHORE=-4.55; bank=lambda x,z: z-(SHORE+.45*np.sin(x*1.3+.6)+.25*np.sin(x*3.1)) # above nought: dry land; below: the river
def ground():
    st=.045 if TALL else .09; xs=np.arange(-half,half+st,st); zs=np.arange(z0,z1+st,st); X,Z=np.meshgrid(xs,zs); X=X.ravel(); Z=Z.ravel(); e=road(X,Z); sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); gr=sm(2.75,3.35,e); soil=sm(2.2,2.95,e)*(1-gr); mid=.10*np.sin(Z*.55)+.12*np.sin(Z*.21+2)
    rut=sum(np.exp(-((X-mid-q)/.085)**2) for q in(-.62,.60))*np.clip(fbm(X+40,Z+40,31,4,.35)*2.2+.55,0,1)*(1. if KIND=='forest' else .25); lump=fbm(X+90,Z+90,24,6,.9); foot=np.clip(-fbm(X+90,Z+90,25,3,3.2),0,1)*(1-gr)
    h=gr*.10+sm(3.2,6.,e)*.35+lump*(.03+.14*gr)-rut*.045-foot*.035+fbm(X+7,Z+3,26,4,6.)*.012; h=h-(3.4*sm(0.,1.1,-bank(X,Z)) if SPAN else 0.); n=len(xs); m=len(zs); i=(np.arange(m-1)[:,None]*n+np.arange(n-1)).ravel(); F=np.c_[i,i+n,i+n+1,i+1]
    me=bpy.data.meshes.new('g'); me.from_pydata(np.c_[X,-Z,h].tolist(),[],F.tolist()); me.polygons.foreach_set('use_smooth',[True]*len(F)); at=me.color_attributes.new('mix','FLOAT_COLOR','POINT'); wear=np.clip(.5+fbm(X+90,Z+90,27,6,.35)*.9,0,1); at.data.foreach_set('color',np.c_[soil,gr,np.clip(rut*.6+foot*.9,0,1),wear].ravel().astype('f4')); o=bpy.data.objects.new('g',me); col.objects.link(o)
    mt,t,bs=new('ground'); L=t.links.new; vc=t.nodes.new('ShaderNodeVertexColor'); vc.layer_name='mix'; s=t.nodes.new('ShaderNodeSeparateColor'); L(vc.outputs[0],s.inputs[0]); tc=t.nodes.new('ShaderNodeTexCoord')
    def tx_(name,sc_,tint,rot=0.):
        mp=t.nodes.new('ShaderNodeMapping'); mp.inputs[3].default_value=(sc_,)*3; mp.inputs[2].default_value=(0,0,rot); L(tc.outputs['Object'],mp.inputs[0]); d_=img(t,tex_file(name,'diff'),vec=mp.outputs[0]); q=t.nodes.new('ShaderNodeMix'); q.data_type='RGBA'; q.blend_type='MULTIPLY'; q.inputs[0].default_value=1; L(d_.outputs[0],q.inputs[6]); q.inputs[7].default_value=(*tint,1); return q.outputs[2]
    def mx(f,a_,b_,mode='MIX'):
        q=t.nodes.new('ShaderNodeMix'); q.data_type='RGBA'; q.blend_type=mode; L(f,q.inputs[0]) if not isinstance(f,float) else setattr(q.inputs[0],'default_value',f); L(a_,q.inputs[6]); L(b_,q.inputs[7]) if not isinstance(b_,tuple) else setattr(q.inputs[7],'default_value',(*b_,1)); return q.outputs[2]
    if SPAN: p=mx(vc.outputs[1],tx_('rock_wall_08',.36,(1.55,1.42,1.22)),tx_('dirt_aerial_03',.30,(1.05,.98,.88))); so_=tx_('brown_mud_leaves_01',.42,(.85,.80,.70)); gg=tx_('leafy_grass',.45,(.60,.74,.42))
    elif KIND=='forest': q_=(1.22,1.20,1.16) if SNOW else (.98,.93,.86); p=mx(vc.outputs[1],tx_('park_dirt',.34,q_),tx_('dirt_aerial_03',.23,tuple(v*1.09 for v in q_),1.1)); so_=tx_('brown_mud_leaves_01',.42,(.85,.80,.70)); gg=tx_('leafy_grass',.45,(.95,1.12,.62))
    else: p=mx(vc.outputs[1],tx_('rock_wall_08',.36,(1.75,1.50,1.20)),tx_('rock_wall_08',.36,(1.35,1.15,.95))); so_=tx_('dirt_aerial_03',.36,(.75,.68,.60)); gg=tx_('dirt_aerial_03',.30,(.62,.56,.50))
    c=mx(s.outputs[1],mx(s.outputs[0],p,so_),gg); c=mx(s.outputs[2],c,mx(1.,c,(.62,.56,.50),'MULTIPLY')); L(c,bs.inputs['Base Color']); bs.inputs['Roughness'].default_value=.92; bs.inputs['Specular IOR Level'].default_value=.25; bp=t.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=.8; bp.inputs['Distance'].default_value=.03; L(c,bp.inputs['Height']); L(bp.outputs[0],bs.inputs['Normal']); o.data.materials.append(mt)
ground()
H_=lambda x,z:float(np.interp(road(np.array([x]),np.array([z]))[0],[2.75,3.35,6.],[0,.10,.42]))
# ---- scanned plants and stones, each kept once and placed many times
def kit(name,size,pick=None):
    ms=load(f'{S}/environments/{name}/{name}_1k.gltf'); out=[]
    for o in ms:
        if pick and not pick(o.name): o.hide_render=True; continue
        o.data=o.data.copy(); o.data.transform(o.matrix_world); o.parent=None; o.matrix_world.identity(); P=np.empty(len(o.data.vertices)*3,'f4'); o.data.vertices.foreach_get('co',P); P=P.reshape(-1,3); lo,hi=P.min(0),P.max(0); k=float(size/(hi-lo).max()); o.data.transform(__import__('mathutils').Matrix.Translation(Vector((-(lo[0]+hi[0])/2,-(lo[1]+hi[1])/2,-lo[2]))));  o['k']=k; o.location=(0,0,-200); o.hide_render=False; out.append(o); print('  kit',name,o.name,(hi-lo).round(2),len(P),flush=True)
        for q in o.data.materials: # leaves let light through
            if q and any(w_ in q.name.lower() for w_ in('leaf','leaves','grass','fern','shrub','searsia')): pass
    return out
def put(o,x,z,s,y=None,tilt=.06):
    if SPAN and bank(x,z)<.15 and y is None: return
    inst(o,G(x,(H_(x,z) if y is None else y),z),(g.normal()*tilt,g.normal()*tilt,g.random()*math.tau),s*o['k'])
def dim(objs,k): # scanned colours lean yellow and bright: bring them to one key
    for o in objs:
        for q in o.data.materials:
            if not q or q.get('dim'): continue
            q['dim']=1; t=q.node_tree; bs=next((n for n in t.nodes if n.type=='BSDF_PRINCIPLED'),None)
            if bs and bs.inputs['Base Color'].links: l=bs.inputs['Base Color'].links[0].from_socket; m=t.nodes.new('ShaderNodeMix'); m.data_type='RGBA'; m.blend_type='MULTIPLY'; m.inputs[0].default_value=1; t.links.new(l,m.inputs[6]); m.inputs[7].default_value=(*k,1); t.links.new(m.outputs[2],bs.inputs['Base Color'])
stones=kit('rock_moss_set_01',1.)+kit('rock_moss_set_02',1.)
area=(z1-z0)*2*half
if KIND=='forest':
    grass=kit('grass_medium_01',1.); fern=kit('fern_02',1.); bush=kit('shrub_02',1.)+kit('shrub_04',1.); trees=kit('tree_small_02',1.); trees2=kit('island_tree_02',1.); sears=kit('searsia_lucida',1.); boul=kit('namaqualand_boulder_02',1.); dim(grass,(1.05,1.2,.70)); dim(fern+bush,(1.05,1.2,.80)); dim(trees+trees2+sears,(1.15,1.28,.80))
    if SNOW: pines=kit('pine_sapling_small',1.); dim(pines,(.80,.95,.72)); trees2=pines; sears=pines+trees
    n=0
    for _ in range(int(area*(110 if TALL else 60))):
        x=g.uniform(-half,half); z=g.uniform(z0,z1); e=float(road(np.array([x]),np.array([z]))[0]); mid=abs(x-.10*np.sin(z*.55)-.12*np.sin(z*.21+2)); p=(.05 if mid<.35 else .006) if e<2.0 else .10 if e<2.5 else .6 if e<2.9 else 1. if e<5.5 else .5
        if g.random()<p*(.30 if SNOW else 1.) and seen(x,z): put(grass[g.integers(len(grass))],x,z,g.uniform(.20,.42)*(1. if e>2.7 else .5)); n+=1
    print('grass',n,flush=True)
    for z in np.arange(z0,z1,.42 if TALL else .5):
        for sd in(-1,1):
            x=sd*(3.35+abs(g.normal())*.5); o=(fern if g.random()<.5 else bush); put(o[g.integers(len(o))],x,z+g.uniform(-.2,.2),g.uniform(.45,.95))
            if g.random()<.33: put(boul[0] if g.random()<.5 else stones[g.integers(len(stones))],sd*(3.1+abs(g.normal())*.4),z,g.uniform(.25,.75),tilt=.3)
    for z in np.arange(z0-2,z1+1,1.45):
        for sd in(-1,1):
            r=4.0; k=0
            while r<half+2.5:
                x=sd*(r+g.uniform(-.25,.35)); zz=z+g.uniform(-.5,.5)+(k%2)*.7; T=[trees,trees2,sears][int(g.choice([0,1,2],p=[.5,.2,.3]))]; T_=T[g.integers(len(T))]; put(T_,x,zz,g.uniform(2.2,2.9)*(1.15 if k else .85),tilt=.05); r+=1.6; k+=1
for _ in range(int(area*(9 if TALL else 5))): # loose stones on and beside the road
    x=g.uniform(-min(half,4.5),min(half,4.5)); z=g.uniform(z0,z1); put(stones[g.integers(len(stones))],x,z,.022+.05*g.random()**3+(.05*g.random() if abs(x)>2.6 else 0),tilt=.8)
# ---- masonry: the game's own models, dressed in scanned stone; roofs are laid tile by tile
M4=__import__('mathutils').Matrix; stone=surface('wall','rock_wall_08',.62,(1.95,1.76,1.52) if KIND=='forest' else (1.9,1.62,1.36),1.2); pave=surface('pave','rock_wall_08',.95,(1.75,1.55,1.30),1.); steel=surface('steel','rusty_metal_02',.8,(.5,.5,.55),.4)
def plain(n,c,rough=.9): m,t,b_=new(n); b_.inputs['Base Color'].default_value=(*c,1); b_.inputs['Roughness'].default_value=rough; return m
dark=plain('dark',(.01,.01,.012)); own,foe=plain('blue',(.035,.09,.30)),plain('red',(.30,.022,.018))
def timber(n,c): # sawn boards: long grain, a dark gap every hand's width, no two boards alike
    m,t,b_=new(n); L=t.links.new; N=t.nodes.new; co=N('ShaderNodeTexCoord'); mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(5,5,60); L(co.outputs['Object'],mp.inputs[0]); gr=N('ShaderNodeTexNoise'); gr.inputs['Scale'].default_value=1.; gr.inputs['Detail'].default_value=9; gr.inputs['Distortion'].default_value=.6; L(mp.outputs[0],gr.inputs[0])
    sx=N('ShaderNodeSeparateXYZ'); L(co.outputs['Object'],sx.inputs[0]); mu=N('ShaderNodeMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=11.; L(sx.outputs[2],mu.inputs[0]); fl=N('ShaderNodeMath'); fl.operation='FLOOR'; L(mu.outputs[0],fl.inputs[0]); fr=N('ShaderNodeMath'); fr.operation='FRACT'; L(mu.outputs[0],fr.inputs[0]); wn=N('ShaderNodeTexWhiteNoise'); wn.noise_dimensions='1D'; L(fl.outputs[0],wn.inputs['W'])
    gp=N('ShaderNodeValToRGB'); e=gp.color_ramp.elements; e[0].position=.0; e[0].color=(.06,.06,.06,1); e[1].position=.12; e[1].color=(1,1,1,1); L(fr.outputs[0],gp.inputs[0]); cr=N('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.30; e[0].color=(*[x*.38 for x in c],1); e[1].position=.72; e[1].color=(*[x*1.35 for x in c],1); L(gr.outputs[0],cr.inputs[0])
    def mul(a,b,f=1.): q=N('ShaderNodeMix'); q.data_type='RGBA'; q.blend_type='MULTIPLY'; q.inputs[0].default_value=f; L(a,q.inputs[6]); L(b,q.inputs[7]); return q.outputs[2]
    L(mul(mul(cr.outputs[0],gp.outputs[0]),wn.outputs[0],.45),b_.inputs['Base Color']); b_.inputs['Roughness'].default_value=.78; ad=N('ShaderNodeMath'); ad.operation='MULTIPLY_ADD'; L(gr.outputs[0],ad.inputs[0]); ad.inputs[1].default_value=.35; L(gp.outputs[0],ad.inputs[2]); bp=N('ShaderNodeBump'); bp.inputs['Strength'].default_value=.7; bp.inputs['Distance'].default_value=.012; L(ad.outputs[0],bp.inputs['Height']); L(bp.outputs[0],b_.inputs['Normal']); return m
oak=timber('oak',(.165,.092,.046)); gable_=timber('gable',(.215,.140,.082)); under_=plain('under',(.085,.034,.020))
def flagcloth(o,c): # each cloth of the mesh on its own
    X=np.array([v.co.x for v in o.data.vertices])
    if X.min()<-1 and X.max()>1:
        import bmesh
        halves=[]
        for s_ in(-1,1): h=o.copy(); h.data=o.data.copy(); b=bmesh.new(); b.from_mesh(h.data); bmesh.ops.delete(b,geom=[v for v in b.verts if v.co.x*s_<0],context='VERTS'); b.to_mesh(h.data); b.free(); halves.append(flagcloth_(h,c))
        me=halves; V=[];F=[];C=[]
        for h in me: n0=len(V); V+=[tuple(v.co) for v in h.data.vertices]; F+=[tuple(n0+k for k in f.vertices) for f in h.data.polygons]; C+=[tuple(q.color) for q in h.data.color_attributes['t'].data]
        r=mesh('flags',V,F,CLOTH_); at=r.data.color_attributes.new('t','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.array(C,'f4').ravel()); r.hide_render=True; return r
    return flagcloth_(o,c)
def flagcloth_(o,c): # woven, sun-bleached, hanging in folds, with a worn gold edge and a ring for a device
    import bmesh
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.triangulate(b,faces=b.faces)
    for _ in range(7):
        ed=[e for e in b.edges if e.calc_length()>.03]
        if not ed: break
        bmesh.ops.subdivide_edges(b,edges=ed,cuts=1); bmesh.ops.triangulate(b,faces=b.faces)
    b.to_mesh(o.data); b.free(); me=o.data; P=np.array([v.co for v in me.vertices]); lo,hi=P.min(0),P.max(0); sz=np.maximum(hi-lo,1e-5); thin=int(sz.argmin()); up=2 if thin!=2 else 1; ac=[k for k in range(3) if k not in(thin,up)][0]; u,v=(P[:,ac]-lo[ac])/sz[ac],(P[:,up]-lo[up])/sz[up]; W_=sz[ac]
    P[:,thin]+=.16*W_*(1-v*.8)*np.sin(u*8.5+v*1.6)*.6+.03*W_*np.sin(u*23+v*5); edge=np.minimum(np.minimum(u,1-u)*W_,v*sz[up]); r=np.hypot((u-.5)*W_,(v-.56)*sz[up])/W_; gold=np.clip((.055*W_-abs(edge-.09*W_))/.02/W_,0,1)+np.clip((.035-abs(r-.23))/.012,0,1)+np.clip((.10-r)/.02,0,1); gold=np.clip(gold,0,1)[:,None]*(.55+.4*g.random((len(P),1))); fade=(.70+.45*v+.16*np.sin(u*31)*np.sin(v*19)+.10*g.normal(size=len(P)))[:,None]; C=np.array(c)*fade*(1-gold)+np.array([.34,.22,.075])*gold
    me.vertices.foreach_set('co',P.astype('f4').ravel()); at=me.color_attributes.new('t','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.c_[np.clip(C,.002,1),np.ones(len(C))].astype('f4').ravel()); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); base(o,CLOTH_); return o
def tilemat(n,c):
    m,t,b_=new(n); L=t.links.new; vc=t.nodes.new('ShaderNodeVertexColor'); vc.layer_name='t'; q=t.nodes.new('ShaderNodeMix'); q.data_type='RGBA'; q.blend_type='MULTIPLY'; q.inputs[0].default_value=1; L(vc.outputs[0],q.inputs[6]); q.inputs[7].default_value=(*c,1); L(q.outputs[2],b_.inputs['Base Color']); b_.inputs['Roughness'].default_value=.62; return m
CLOTH_=tilemat('cloth',(1,1,1)); CLOTH_.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.93; OWN_C,FOE_C=(.028,.060,.165),(.175,.026,.020)
BLUE,RED=tilemat('tb',(.050,.095,.20)),tilemat('tr',(.21,.055,.028)); 
def tiles(o,size,mat): # rows of slightly uneven, rounded tiles on every slope of a roof
    me=o.data; w_,h_=.105*size,.135*size; V=[];F=[];C=[]
    for f in me.polygons:
        n=np.array(f.normal); P=np.array([me.vertices[k].co for k in f.vertices])
        if n[2]<.15: continue
        t=np.cross([0,0,1.],n); t/=np.linalg.norm(t)+1e-9; u=np.cross(n,t); u=u if u[2]>0 else -u; Q=np.c_[P@t,P@u]; o0=P[0]-t*(P[0]@t)-u*(P[0]@u); lo,hi=Q.min(0),Q.max(0)
        for r_ in range(int(lo[1]//h_)-1,int(hi[1]//h_)+1):
            for k in range(int(lo[0]//w_)-1,int(hi[0]//w_)+2):
                a_=(k+.5*(r_%2))*w_; b_=r_*h_; c=np.array([a_,b_+h_*.4]); inside=True; q0=None
                if ASH and size>1.2 and math.sin(a_*2.3+n[0]*2+.8)+math.sin(b_*2.9+a_*1.4)+.5*math.sin(a_*7+b_*5)>1.05: continue # burnt through
                for e in range(len(Q)):
                    A_,B_=Q[e],Q[(e+1)%len(Q)]; z=(B_[0]-A_[0])*(c[1]-A_[1])-(B_[1]-A_[1])*(c[0]-A_[0])
                    if abs(z)<1e-9: continue
                    q0=q0 or np.sign(z); inside&=np.sign(z)==q0
                if not inside: continue
                j_=g.normal(size=3)*.006*size; tone=.62+.55*g.random(); m0=len(V)
                for v_,lift in((b_-h_*.12,.030),(b_+h_*1.05,.008)):
                    for z in(-1,-.5,0,.5,1): V.append(o0+t*(a_+z*w_*.48+j_[0])+u*(v_+j_[1])+n*(size*(lift+.018*(1-z*z))+abs(j_[2]))); C.append((tone,tone*(.96+.08*g.random()),tone,1))
                for z in(-1,-.5,0,.5,1): V.append(o0+t*(a_+z*w_*.48+j_[0])+u*(b_-h_*.12+j_[1])); C.append((tone*.5,)*3+(1,))
                for z in range(4): F+=[(m0+z,m0+z+1,m0+z+6,m0+z+5),(m0+z+10,m0+z+11,m0+z+1,m0+z)]
    ob=mesh('tiles',V,F,mat); at=ob.data.color_attributes.new('t','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.array(C,'f4').ravel()); return ob
def parts(name):
    out={}
    for o in load(f'{S}/environments/fort/fort.glb' if name=='fort' else f'{R}/game/assets/env/{name}.glb'):
        o.data=o.data.copy(); o.data.transform(o.matrix_world); o.parent=None; o.matrix_world.identity(); o.data.materials.clear(); o.hide_render=True
        q=o.modifiers.new('b','BEVEL'); q.width=.012; q.segments=2; q.limit_method='ANGLE'; out[o.name]=o
    return out
def set_(o,m,mat): c=o.copy(); c.data=o.data if len(o.data.materials) and o.data.materials[0]==mat else o.data.copy(); (c.data.materials.clear(),c.data.materials.append(mat)); c.matrix_world=m; c.hide_render=False; col.objects.link(c); return c
def base(o,mat): o.data.materials.clear(); o.data.materials.append(mat); return o
def many(o,ms):
    for m in ms: c=o.copy(); c.matrix_world=m; c.hide_render=False; col.objects.link(c)
K=parts('castle'); shift=[M4.Translation(Vector(G(dx,-.22,.62))) for dx in([0] if TALL else [-9,0,9])]
for n,o in K.items():
    if n.startswith('gate'): continue # the enemy's gate breaks, so the game draws it
    if n=='roof': o.hide_render=True; under=base(o,under_); many(under,shift); q=tiles(o,1.,RED if ATT else BLUE); q.hide_render=True; many(q,shift); continue
    if n=='flag': many(flagcloth(o,FOE_C if ATT else OWN_C),shift); continue
    many(base(o,dict(stone=stone,trim=stone,floor=pave,iron=steel).get(n,stone)),shift)
rot=lambda a_: M4.Rotation(a_,4,'Z')
if KIND=='fort':
    T=parts('fort'); xf=dict(a=[],b=[],h=[]); ban=[[],[]]
    for q in range(6):
        for sd in(-1,1):
            k='b' if (q+(sd>0))%3==1 else 'a'; z=-1.75-q*4.; m=M4.Translation(Vector(G(sd*3.22,0,z)))@rot(0 if sd>0 else math.pi); xf[k].append(m); L_=bpy.data.lights.new('t','POINT'); L_.energy=9; L_.color=(1,.50,.18); L_.shadow_soft_size=.08; lo_=bpy.data.objects.new('t',L_); p_=m@Vector(G(-.46,1.12,0 if k=='a' else 1.98)); lo_.location=p_; col.objects.link(lo_)
            if k=='a': ban[q>=2].append(m@M4.Translation(Vector(G(0,0,-1.))))
    for q in range(-3 if ATT else 0,9):
        for sd in(-1,1):
            for r_ in range(1 if TALL else 6): xf['h'].append(M4.Translation(Vector(G(sd*(6.1+r_*3.3+g.random()*.4),-.25,.5-q*3.3-g.random()*.5)))@rot(g.uniform(-.12,.12)+(math.pi if sd<0 else 0)+(math.pi/2 if (q+r_)%3==0 else 0))@M4.Scale(g.uniform(.85,1.1),4))
    if ATT: xf['h']+=[M4.Translation(Vector(G((c-3)*2.7,-.25,5.6+r_*3.1)))@rot(g.uniform(-.15,.15)+(math.pi/2 if (c+r_)%2 else 0)) for r_ in range(4) for c in range(7)]
    for n,o in T.items():
        k,_,part=n.partition('_')
        if k=='banner': q=o.copy(); q.data=o.data.copy(); many(flagcloth(o,OWN_C),ban[0 if not ATT else 1]); many(flagcloth(q,FOE_C),ban[1 if not ATT else 0]); continue
        if part=='roof': o=mesh('gable',[G(x,y,z) for x,y,z in((1.28,1.50,1.5),(1.28,1.50,-1.5),(0,2.83,-1.5),(0,2.83,1.5),(-1.28,1.50,-1.5),(-1.28,1.50,1.5))],[(0,1,2,3),(4,5,3,2),(0,3,5),(1,4,2)],gable_,False); o.hide_render=True; many(o,xf[k]); q=tiles(o,1.5,RED); q.hide_render=True; many(q,xf[k]); continue
        many(base(o,dict(stone=stone,floor=pave,wood=oak,iron=steel,dark=dark)[part]),xf[k])
elif ATT:
    for _ in range(150 if TALL else 330): x=g.uniform(-half,half) if not TALL else g.uniform(-5,5); z=g.uniform(4.3,z1); T_=(trees,trees2,sears)[int(g.integers(3))]; put(T_[g.integers(len(T_))],x,z,g.uniform(2.,2.7))
def blocks(name,B,m): # x0,x1,y0,y1,z0,z1: dressed stones with broken edges
    V=[];F=[]
    for x0,x1,y0,y1,z0_,z1_ in B:
        b=min(.035,(x1-x0)*.12,(z1_-z0_)*.12); n=len(V); j=lambda: g.normal()*.006
        for y,i_ in((y0,0.),(y1-b,0.),(y1,b)): V+=[G(x0+i_+j(),y+j()*.4,z0_+i_+j()),G(x1-i_+j(),y+j()*.4,z0_+i_+j()),G(x1-i_+j(),y+j()*.4,z1_-i_+j()),G(x0+i_+j(),y+j()*.4,z1_-i_+j())]
        for k in(0,4): F+=[(n+k+q,n+k+4+q,n+k+4+(q+1)%4,n+k+(q+1)%4) for q in range(4)]
        F.append((n+8,n+11,n+10,n+9))
    o=mesh(name,V,F,m,False); return o
if SPAN: # a stone bridge over a deep river: worn slabs, low walls, piers with pointed feet, and rocks along the shore
    DK=2.78; tints=[(1.62,1.46,1.24),(1.42,1.30,1.13),(1.78,1.62,1.38),(1.30,1.22,1.12),(1.55,1.34,1.08)]; lay=[surface('slab%d'%i,'rock_wall_08',.30+.05*i,t_,1.) for i,t_ in enumerate(tints)]; B=[[] for _ in lay]; z=SHORE+.55
    while z>z0:
        l_=g.uniform(.42,.72); x=-DK
        while x<DK-.05:
            w_=g.uniform(.45,1.05); x1=x+w_ if DK-x-w_>.35 else DK; y=g.normal()*.007; B[int(g.integers(len(B)))].append((x+.012,x1-.012,-.35,y,z-l_+.012,z-.012)); x=x1
        z-=l_
    for i,m_ in enumerate(lay): blocks('deck%d'%i,B[i],m_)
    W_=[[] for _ in lay]; C_=[]
    for sd in(-1,1):
        for row,(y0,y1) in enumerate(((-.9,-.42),(-.42,.05),(.05,.30))):
            z=SHORE+.7
            while z>z0: l_=g.uniform(.35,.75); W_[int(g.integers(len(W_)))].append((*sorted((sd*(DK+.01+g.random()*.015),sd*(DK+.27))),y0,y1,z-l_+.01,z-.01)); z-=l_
        z=SHORE+.75
        while z>z0: l_=g.uniform(.7,1.1); C_.append((*sorted((sd*(DK-.04),sd*(DK+.33))),.30,.40+g.normal()*.006,z-l_+.008,z-.008)); z-=l_
        for z in np.arange(SHORE+.6,z0,-4.6): C_+=[(*sorted((sd*(DK-.08),sd*(DK+.38))),.0,.62,z-.24,z+.24),(*sorted((sd*(DK-.14),sd*(DK+.44))),.62,.72,z-.30,z+.30)]
        for z in np.arange(SHORE-2.0,z0,-4.6): # piers
            for y0,y1,o_ in((-4.,-1.2,1.25),(-1.2,-.62,1.10),(-.62,-.10,.95)):
                x0,x1=sd*(DK+.2),sd*(DK+.2+o_*.45); xp=sd*(DK+.2+o_); a_=.85*o_/.95; V=[G(x,y,zz) for y in(y0,y1) for x,zz in((x0,z-a_),(x1,z-a_),(xp,z),(x1,z+a_),(x0,z+a_))]; mesh('pier',V,[(k,(k+1)%5,5+(k+1)%5,5+k) for k in range(5)]+[(5,6,7,8,9)],lay[int(g.integers(5))],False)
    for i,m_ in enumerate(lay): blocks('wall%d'%i,W_[i],m_)
    blocks('cope',C_,lay[2])
    wt,t_,b_=new('water'); N=t_.nodes.new; L=t_.links.new; b_.inputs['Roughness'].default_value=.07; b_.inputs['IOR'].default_value=1.33; tc=N('ShaderNodeTexCoord'); mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(.55,1.7,1.); L(tc.outputs['Object'],mp.inputs[0])
    nz=N('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=2.6; nz.inputs['Detail'].default_value=7.; nz.inputs['Distortion'].default_value=.5; L(mp.outputs[0],nz.inputs[0]); bp=N('ShaderNodeBump'); bp.inputs['Strength'].default_value=.55; bp.inputs['Distance'].default_value=.12; L(nz.outputs[0],bp.inputs['Height']); L(bp.outputs[0],b_.inputs['Normal'])
    cr=N('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.36; e[0].color=(.012,.030,.030,1); e[1].position=.66; e[1].color=(.040,.078,.070,1); q=e.new(.76); q.color=(.20,.30,.30,1); L(nz.outputs[0],cr.inputs[0]); L(cr.outputs[0],b_.inputs['Base Color'])
    mesh('water',[G(-half-6,-1.55,z0-6),G(half+6,-1.55,z0-6),G(half+6,-1.55,SHORE+2),G(-half-6,-1.55,SHORE+2)],[(0,1,2,3)],wt,False)
    rocks=kit('boulder_01',1.)+boul
    for x in np.arange(-half,half,.42): # the shore
        if abs(x)<DK+.35: continue
        zs=SHORE+.45*math.sin(x*1.3+.6)+.25*math.sin(x*3.1)
        for k in range(3): o_=(rocks+stones)[int(g.integers(len(rocks+stones)))]; put(o_,x+g.normal()*.15,zs-.15-k*.40+g.normal()*.1,g.uniform(.45,1.0),y=-.25-k*.62,tilt=.5)
    for _ in range(26 if TALL else 90): # rocks that break the water, some with a tuft of green
        x=g.uniform(DK+1.2,half)*(1 if g.random()<.5 else -1); z=g.uniform(z0,SHORE-1.6); s_=g.uniform(.5,1.5)*(1. if TALL else 1.3); put(rocks[int(g.integers(len(rocks)))],x,z,s_,y=-1.78,tilt=.3)
        if s_>1.05 and g.random()<.6: put(fern[int(g.integers(len(fern)))],x,z,s_*.6,y=-1.78+s_*.35)
if NAME=='fort': # a street people live in: a carriageway of great slabs, setts at its sides, kerbs and a gutter; at the foot of the walls barrels, crates, sacks and weeds
    gs=np.random.default_rng(12); big=[surface('flag%d'%i,'rock_wall_08',.30+.05*i,t_,1.) for i,t_ in enumerate([(1.95,1.74,1.42),(1.70,1.54,1.30),(2.15,1.90,1.52),(1.52,1.42,1.30),(1.85,1.56,1.22)])]; small=[surface('sett%d'%i,'rock_wall_08',.55+.1*i,t_,1.) for i,t_ in enumerate([(1.10,1.02,.92),(.92,.88,.84),(1.26,1.12,.94),(.82,.82,.84)])]; B=[[] for _ in big]; Q=[[] for _ in small]
    RW=1.36; GU=2.46; z=z1
    while z>z0: # the carriageway: worn hollow where the wheels run
        l_=gs.uniform(.40,.66); x=-RW
        while x<RW-.05:
            w_=gs.uniform(.40,.92); x1=x+w_ if RW-x-w_>.32 else RW; m_=(x+x1)/2; y=.034+gs.normal()*.006-.010*math.exp(-((abs(m_)-.6)/.22)**2); B[int(gs.integers(len(B)))].append((x+.011,x1-.011,-.3,y,z-l_+.011,z-.011)); x=x1
        z-=l_
    for sd in(-1,1):
        z=z1
        while z>z0: l_=gs.uniform(.5,.95); B[3].append((*sorted((sd*(RW+.012),sd*(RW+.15))),-.3,.062+gs.normal()*.004,z-l_+.01,z-.01)); z-=l_
        z=z1; r_=0
        while z>z0: # setts, a course at a time
            l_=.185; x=RW+.16+(.09 if r_%2 else 0.)
            while x<GU-.06:
                w_=min(gs.uniform(.16,.25),GU-x)
                if w_>.07 and gs.random()>.012: Q[int(gs.integers(len(Q)))].append((*sorted((sd*(x+.009),sd*(x+w_-.009))),-.3,.030+gs.normal()*.007,z-l_+.009,z-.009))
                x+=w_
            z-=l_; r_+=1
    for i,m_ in enumerate(big): blocks('flags%d'%i,B[i],m_)
    for i,m_ in enumerate(small): blocks('setts%d'%i,Q[i],m_)
    dark_oak=timber('cask',(.16,.095,.052)); pale=timber('crate',(.30,.20,.115)); hoop=steel; sack=surface('sack','dirt_aerial_03',1.4,(.92,.80,.60),.5)
    def turned(prof,n=18): # a body of revolution from (radius, height) pairs
        V=[(r*math.cos(k*math.tau/n),r*math.sin(k*math.tau/n),y) for r,y in prof for k in range(n)]; F=[(a*n+k,a*n+(k+1)%n,(a+1)*n+(k+1)%n,(a+1)*n+k) for a in range(len(prof)-1) for k in range(n)]+[tuple(range((len(prof)-1)*n,len(prof)*n))]; return V,F
    def hold(name,V,F,m,smooth=False): o=mesh(name,V,F,m,smooth); o.hide_render=True; return o
    cask=[hold('cask',*turned([(.135,0),(.160,.10),(.170,.20),(.160,.30),(.135,.40),(.120,.40),(.120,.375)]),dark_oak,False),hold('hoops',[v for y in(.05,.13,.27,.35) for v in turned([(.150+.022*(1-abs(y-.2)/.15*.55),y-.012),(.152+.022*(1-abs(y-.2)/.15*.55),y+.012)])[0]],[tuple(q+k*36 for q in f_) for k in range(4) for f_ in turned([(1,0),(1,1)])[1][:18]],hoop)]
    slats=[]
    for sx_ in(-1,1):
        for k in range(4): slats+=[(sx_*.17,0,.05+k*.088,.022,.36,.078),(0,sx_*.17,.05+k*.088,.36,.022,.078)]
        for sy_ in(-1,1): slats.append((sx_*.175,sy_*.175,.18,.045,.045,.37))
    slats+=[(-.135+k*.09,0,.365,.082,.37,.02) for k in range(4)]; V=[];F=[]
    for x,y,zz,a_,b_,c_ in slats: n=len(V); V+=[(x+i*a_/2,y+j*b_/2,zz+k*c_/2) for k in(-1,1) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))]; F+=[tuple(n+q for q in f_) for f_ in((0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7))]
    crate=[hold('crate',V,F,pale)]; bag=[hold('bag',*turned([(.12,0),(.150,.04),(.145,.14),(.125,.24),(.085,.31),(.035,.35),(.030,.37),(.075,.43)],14),sack,True)]
    def stand(kit_,x,zz,y=.03,s=1.,tip=0.): m=M4.Translation(Vector(G(x,y,zz)))@rot(gs.random()*math.tau)@M4.Rotation(tip,4,'X')@M4.Scale(s,4); [many(o,[m]) for o in kit_]
    zz=z1-1.
    while zz>z0: # nothing stands where men fight: all of it lies beyond the last column
        sd=1 if gs.random()<.5 else -1; n=int(gs.integers(2,6)); what=gs.random()
        for k in range(n):
            x=sd*gs.uniform(2.58,2.84); q=zz-k*.36+gs.normal()*.04; r=gs.random()
            if what<.4: stand(cask,x,q,s=gs.uniform(.9,1.1))
            elif what<.75: stand(crate,x,q,s=gs.uniform(.8,1.1)); (stand(crate,x,q,y=.42,s=.75) if r<.35 else None)
            else: stand(bag,x,q,s=gs.uniform(.85,1.1),tip=gs.normal()*.30)
        zz-=n*.36+gs.uniform(.5,1.9)
    def awning(sd,zc,c): # striped cloth on two poles, hung from the wall and sagging a little
        V=[];C=[];nu,nv=28,10; w_=1.55
        for j in range(nv+1):
            for i in range(nu+1): u=i/nu; v=j/nv; V.append(G(sd*(3.02-.62*v),1.12-.30*v-.07*math.sin(v*math.pi)-.035*abs(math.sin(u*math.pi*4))*v,zc+(u-.5)*w_)); k=int(u*12.999)%2; q=c if k else (.20,.165,.115); d_=(.62+.25*gs.random())*(1-.25*v)*(.75+.25*math.sin(u*17+v*5)); C.append((*[x*d_ for x in q],1))
        o=mesh('awning',V,[(a*(nu+1)+b,a*(nu+1)+b+1,(a+1)*(nu+1)+b+1,(a+1)*(nu+1)+b) for a in range(nv) for b in range(nu)],CLOTH_); at=o.data.color_attributes.new('t','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.array(C,'f4').ravel())
        for e in(-.5,.5): V,F=turned([(.016,0),(.016,.80)],8); o=mesh('pole',V,F,dark_oak); o.location=G(sd*2.41,0,zc+e*(w_-.06))
    ga=np.random.default_rng(31)
    for q in range(-4,8): # between two torches, never two in a row on one side
        sd=1 if q%2 else -1; zc=-3.75-q*4.+ga.uniform(-.3,.3)
        if zc<(1. if ATT else -1.): awning(sd,zc,[(.105,.026,.020),(.030,.048,.092),(.115,.070,.026),(.040,.066,.038)][q%4])
    weeds=kit('grass_medium_01',1.)+kit('fern_02',1.); dim(weeds,(.80,1.0,.55))
    for _ in range(520):
        x=(1 if gs.random()<.5 else -1)*gs.uniform(2.55,2.92); put(weeds[int(gs.integers(len(weeds)))],x,gs.uniform(z0,z1),gs.uniform(.18,.50),y=.0)
if NAME=='forest': # an old paved road half swallowed by the wood: worn stones in the earth, fallen leaves, a rail fence, flowers in the verge
    gs=np.random.default_rng(21); go=bpy.data.objects['g']; P_=np.empty(len(go.data.vertices)*3,'f4'); go.data.vertices.foreach_get('co',P_); P_=P_.reshape(-1,3); nx=int(np.argmax(P_[:,1]!=P_[0,1])); st_=float(P_[1,0]-P_[0,0]); HG=P_[:,2].reshape(-1,nx)
    def lie(x,z): j=np.clip(np.rint((np.asarray(x)+half)/st_).astype(int),0,nx-1); i=np.clip(np.rint((np.asarray(z)-z0)/st_).astype(int),0,len(HG)-1); return HG[i,j]
    peb=[surface('peb%d'%i,'rock_wall_08',.42+.07*i,t_,1.) for i,t_ in enumerate([(2.35,2.02,1.60),(2.05,1.82,1.50),(2.65,2.25,1.72),(1.85,1.72,1.50),(2.25,1.86,1.40)])]; VV=[[] for _ in peb]; FF=[[] for _ in peb]; sp=.30; n_=0
    X,Z=np.meshgrid(np.arange(-2.55,2.55,sp),np.arange(z0,z1,sp*.88)); X=X+(np.arange(X.shape[0])%2)[:,None]*sp*.5; X=X.ravel()+gs.normal(size=X.size)*.024; Z=Z.ravel()+gs.normal(size=Z.size)*.024
    keep=fbm(X+60,Z+60,41,4,.42)*1.5+fbm(X+60,Z+60,42,3,1.7)*.45+.16-np.clip(np.abs(X)-1.5,0,2)*.42; mid=.10*np.sin(Z*.55)+.12*np.sin(Z*.21+2); keep=keep-sum(np.exp(-((X-mid-q)/.11)**2) for q in(-.62,.60))*.30; Y=lie(X,Z)
    for x,z,k,y in zip(X,Z,keep,Y):
        if k<gs.uniform(-.12,.16): continue
        q=int(gs.integers(len(peb))); V=VV[q]; n=len(V); m=9; r=sp*gs.uniform(.47,.57); el=gs.uniform(.84,1.); a0=gs.random()*6.3; w_=r*(1+gs.normal(size=m)*.09); a_=a0+np.arange(m)*math.tau/m; up=y+gs.uniform(-.006,.016)-.012*max(0,.35-k); tx,tz=gs.normal(size=2)*.05
        for s_,h_ in((1.02,-.08),(1.,-.002),(.90,.012),(.50,.017)):
            for c_,b_ in zip(w_*np.cos(a_)*s_,w_*np.sin(a_)*s_*el): V.append(G(x+c_,up+h_+c_*tx+b_*tz,z+b_))
        FF[q]+=[(n+a*m+b,n+a*m+(b+1)%m,n+(a+1)*m+(b+1)%m,n+(a+1)*m+b) for a in range(3) for b in range(m)]+[tuple(range(n+3*m,n+4*m))]; n_+=1
    for i,m_ in enumerate(peb): mesh('peb',VV[i],FF[i],m_,True)
    print('stones',n_,flush=True)
    V=[];F=[];C=[] # leaves, blown together at the sides
    for _ in range(int((z1-z0)*(110 if TALL else 90))):
        x=(gs.uniform(-2.6,2.6) if gs.random()<.35 else (1 if gs.random()<.5 else -1)*(2.55-abs(gs.normal())*.45)); z=gs.uniform(z0,z1); y=float(lie(x,z))+.034; s_=gs.uniform(.028,.055); a_=gs.random()*6.3; ca,sa=math.cos(a_),math.sin(a_); n=len(V); c=[(.115,.055,.018),(.16,.095,.025),(.070,.040,.020),(.085,.085,.026)][int(gs.integers(4))]; d_=gs.uniform(.7,1.2)
        for u,v,h_ in((-1.3,0,.008),(-.4,.62,0),(.5,.5,.002),(1.3,0,.014),(.5,-.5,.002),(-.4,-.62,0)): V.append(G(x+(u*ca-v*sa)*s_,y+h_+gs.random()*.01,z+(u*sa+v*ca)*s_)); C.append((*[q*d_ for q in c],1))
        F.append(tuple(range(n,n+6)))
    def tinted(name,V,F,C): o=mesh(name,V,F,CLOTH_,False); at=o.data.color_attributes.new('t','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.array(C,'f4').ravel())
    tinted('leaves',V,F,C); V=[];F=[];C=[]
    for _ in range(120 if TALL else 300): # flowers in patches
        cx=(1 if gs.random()<.5 else -1)*gs.uniform(2.75,3.5 if TALL else 5.5); cz=gs.uniform(z0,z1); c=[(.62,.60,.50),(.55,.38,.05),(.24,.16,.40),(.62,.60,.50)][int(gs.integers(4))]
        for _ in range(int(gs.integers(4,11))):
            x=cx+gs.normal()*.13; z=cz+gs.normal()*.16; y=float(lie(x,z))+gs.uniform(.13,.27); r=gs.uniform(.016,.027); n=len(V); V.append(G(x,y+.006,z)); C.append((.45,.28,.03,1))
            for k in range(10): a_=k*math.tau/10; q=r if k%2 else r*.55; V.append(G(x+math.cos(a_)*q,y,z+math.sin(a_)*q)); C.append((*c,1))
            F+=[(n,n+1+k,n+1+(k+1)%10) for k in range(10)]
    tinted('flowers',V,F,C)
    rail=timber('rail',(.20,.150,.100)); V=[];F=[]
    def beam(p,q,r): # a split log between two places, thicker in the middle and never quite straight
        p,q=Vector(G(*p)),Vector(G(*q)); d=(q-p); L_=d.length; d.normalize(); u=d.cross(Vector((0,0,1)) if abs(d.z)<.9 else Vector((1,0,0))); u.normalize(); w_=d.cross(u); n=len(V); bx,by=gs.normal(size=2)*.012; rr=r*(1+gs.normal(size=6)*.16)
        for s_ in(0,.25,.5,.75,1.):
            for k in range(6): a_=k*math.tau/6; g_=rr[k]*(1-.18*abs(s_-.5)*2); V.append(tuple(p+d*(L_*s_)+u*(math.cos(a_)*g_+bx*math.sin(s_*math.pi))+w_*(math.sin(a_)*g_+by*math.sin(s_*math.pi))))
        F.extend([(n+a*6+b,n+a*6+(b+1)%6,n+(a+1)*6+(b+1)%6,n+(a+1)*6+b) for a in range(4) for b in range(6)]+[tuple(range(n,n+6)),tuple(range(n+24,n+30))])
    gf=np.random.default_rng(8)
    for sd in(-1,1):
        z=-1.9; run=0
        while z>-24.:
            if run<=0: run=int(gf.integers(2,6)); z-=gf.uniform(1.2,3.2) # gaps, where it has rotted away
            zz=z-gf.uniform(1.05,1.25); x0,x1=sd*(2.86+gf.normal()*.03),sd*(2.86+gf.normal()*.03); y=float(lie(x0,z)); y1=float(lie(x1,zz)); beam((x0,y-.1,z),(x0+gf.normal()*.03,y+.52,z+gf.normal()*.02),.040)
            if run==1: beam((x1,y1-.1,zz),(x1+gf.normal()*.06,y1+.50,zz),.040)
            for h_ in(.22,.43):
                if gf.random()<.16: beam((x0,y+h_,z),(x0-sd*.12,y+.03,zz+.1),.026)
                else: beam((x0-sd*.03,y+h_,z+.08),(x1-sd*.03,y1+h_+gf.normal()*.02,zz-.08),.027)
            z=zz; run-=1
    mesh('fence',V,F,rail,False); logs=kit('dead_tree_trunk',1.); dim(logs,(.9,.9,.85))
    for sd,z,s_ in((-1,-5.6,1.5),(1,-10.4,1.7),(-1,-15.2,1.6)): # fallen trunks behind the fence, and stones that count the miles
        o_=logs[0]; inst(o_,G(sd*3.35,.12,z),(0,0,gs.uniform(1.2,1.9)),s_*o_['k'])
    for sd,z in((1,-4.6),(-1,-12.2)): blocks('mile',[(sd*2.72-.10,sd*2.72+.10,-.1,.46,z-.07,z+.07),(sd*2.72-.14,sd*2.72+.14,-.1,.06,z-.11,z+.11)],peb[2])
FIRES=[] # x, height, z, size: the game lights these again
if ASH: # the last city burns: heaps of fallen stone against the walls, charred beams, tiles shaken down, soot on everything
    char=timber('char',(.022,.017,.014)); hot,t_,b_=new('hot'); b_.inputs['Base Color'].default_value=(.02,.01,.008,1); b_.inputs['Emission Color'].default_value=(1.,.15,.012,1); b_.inputs['Emission Strength'].default_value=3.2
    CUBE=[(-.5,-.5,-.5),(.5,-.5,-.5),(.5,.5,-.5),(-.5,.5,-.5),(-.5,-.5,.5),(.5,-.5,.5),(.5,.5,.5),(-.5,.5,.5)]; CF=[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
    def lump(name,items,m): # each item: x,y,z, three sizes, three turns
        V=[];F=[]
        for x,y,z,s3,e3 in items:
            R=__import__('mathutils').Euler(e3).to_matrix(); n=len(V); c=Vector(G(x,y,z)); V+=[tuple(c+R@Vector([q*s*(1+g.normal()*.10) for q,s in zip(v,s3)])) for v in CUBE]; F+=[tuple(n+k for k in q) for q in CF]
        return mesh(name,V,F,m,False)
    tau=math.tau; bricks=[];tl=[];bm=[];em=[]
    ends=[(sd,z) for sd in(-1,1) for z in(np.arange(-3.6,z0,-3.1) if not ATT else np.arange(-1.6,-16.,-2.7))]
    if ATT: ends=[(sd,z) for sd in(-1,1) for z in np.arange(-11.5,3.,2.9)]
    gq=np.random.default_rng(5) # the heaps lie at the same places in the tall and the wide picture
    for k,(sd,z) in enumerate(ends):
        z=z+gq.uniform(-.7,.7); big=gq.uniform(.6,1.1); cx=sd*(2.95+.25*gq.random())
        for _ in range(int(290*big)):
            q=abs(g.normal())*.50*big; a_=g.random()*tau; x=cx+math.cos(a_)*q*.75; zz=z+math.sin(a_)*q*1.6; y=max(0,.62*big-q*.85)*g.random(); s=g.uniform(.06,.24)
            if abs(x)>2.35 or g.random()<.18: bricks.append((x,y+s*.25,zz,(s*1.5,s,s*.8),(g.uniform(-.5,.5),g.uniform(-.5,.5),g.random()*tau)))
        for _ in range(26): tl.append((cx-sd*abs(g.normal())*.35,.03+g.random()*.10,z+g.normal()*.8,(.15,.20,.022),(g.uniform(-.4,.4),g.uniform(-.4,.4),g.random()*tau)))
        for _ in range(int(g.integers(2,5))): bm.append((cx-sd*g.uniform(0,.15),.20+g.random()*.25,z+g.normal()*.45,(g.uniform(1.0,2.0),.12,.12),(g.uniform(-.25,.25),g.uniform(-.45,.45),g.uniform(-.9,.9)+tau/4)))
        if k%2==0:
            FIRES.append((float(cx-sd*.05),.18,float(z),float(big))); L_=bpy.data.lights.new('f','POINT'); L_.energy=55*big; L_.color=(1,.36,.09); L_.shadow_soft_size=.25; lo_=bpy.data.objects.new('f',L_); lo_.location=G(cx-sd*.25,.75,z); col.objects.link(lo_)
            for _ in range(90): em.append((cx+g.normal()*.25,.10+.25*g.random(),z+g.normal()*.35,(.035,.028,.028),(g.random()*3,g.random()*3,g.random()*3)))
    for _ in range(int(area*.5) if TALL else 160): x=g.uniform(-2.6,2.6); z=g.uniform(z0,z1); s=g.uniform(.03,.10); bricks.append((x,s*.3,z,(s*1.4,s,s*.8),(g.random(),g.random(),g.random()*tau)))
    lump('bricks',bricks,stone); lump('tiles',tl,surface('clay','rock_wall_08',1.6,(1.5,.52,.34),.6)); lump('beams',bm,char); lump('embers',em,hot)
    def soot(m): # black stains that follow no slab, thickest by the walls
        t=m.node_tree; b=next((n for n in t.nodes if n.type=='BSDF_PRINCIPLED'),None)
        if not b or not b.inputs['Base Color'].links: return
        N=t.nodes.new; L=t.links.new; geo=N('ShaderNodeNewGeometry'); nz=N('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=.62; nz.inputs['Detail'].default_value=6.; nz.inputs['Roughness'].default_value=.62; L(geo.outputs['Position'],nz.inputs[0]); cr=N('ShaderNodeValToRGB'); e=cr.color_ramp.elements; e[0].position=.40; e[0].color=(.20,.18,.18,1); e[1].position=.60; e[1].color=(.86,.83,.82,1); L(nz.outputs[0],cr.inputs[0])
        q=N('ShaderNodeMix'); q.data_type='RGBA'; q.blend_type='MULTIPLY'; q.inputs[0].default_value=1; L(b.inputs['Base Color'].links[0].from_socket,q.inputs[6]); L(cr.outputs[0],q.inputs[7]); L(q.outputs[2],b.inputs['Base Color'])
    for m in list(bpy.data.materials):
        if m.use_nodes and any(m.name.startswith(k) for k in('ground','wall','pave','tr','gable')): soot(m)
def whiten(m,k_=.94): # snow lies on whatever faces the sky, thicker here and thinner there; feet have worn it off the paths
    t=m.node_tree; b=next((n for n in t.nodes if n.type=='BSDF_PRINCIPLED'),None)
    if not b: return
    N=t.nodes.new; L=t.links.new
    def math_(op,a,c):
        q=N('ShaderNodeMath'); q.operation=op; q.use_clamp=True
        for k,v in enumerate((a,c)): L(v,q.inputs[k]) if hasattr(v,'node') else setattr(q.inputs[k],'default_value',v)
        return q.outputs[0]
    def ramp(v,a,c): q=N('ShaderNodeMapRange'); q.interpolation_type='SMOOTHSTEP'; L(v,q.inputs[0]); q.inputs[1].default_value=a; q.inputs[2].default_value=c; return q.outputs[0]
    ge=N('ShaderNodeNewGeometry'); sx=N('ShaderNodeSeparateXYZ'); L(ge.outputs['Normal'],sx.inputs[0]); nz=N('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=2.6; nz.inputs['Detail'].default_value=7; L(ge.outputs['Position'],nz.inputs['Vector']); n2=N('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value=.9; n2.inputs['Detail'].default_value=9; L(ge.outputs['Position'],n2.inputs['Vector'])
    if m.name.startswith('ground'):
        vc=N('ShaderNodeVertexColor'); vc.layer_name='mix'; sc_=N('ShaderNodeSeparateColor'); L(vc.outputs[0],sc_.inputs[0]); lie=math_('ADD',math_('MULTIPLY',sc_.outputs[1],.95),math_('MULTIPLY',ramp(nz.outputs[0],.50,.66),.62) if NAME!='pine' else math_('MULTIPLY',ramp(n2.outputs[0],.40,.60),math_('ADD',.55,math_('MULTIPLY',ramp(nz.outputs[0],.38,.60),.45)))); lie=math_('MULTIPLY',lie,math_('ADD',.80,math_('MULTIPLY',ramp(n2.outputs[0],.36,.56),.20))); f=math_('SUBTRACT',lie,math_('MULTIPLY',sc_.outputs[2],.35 if NAME!='pine' else .9))
    else: f=math_('MULTIPLY',ramp(sx.outputs[2],.30,.72),ramp(nz.outputs[0],.30,.48))
    if NAME=='pine' and m.name.startswith('ground'): c_=b.inputs['Base Color']; w_=N('ShaderNodeMix'); w_.data_type='RGBA'; w_.blend_type='MULTIPLY'; w_.inputs[0].default_value=1; L(c_.links[0].from_socket,w_.inputs[6]); w_.inputs[7].default_value=(.52,.58,.70,1); L(w_.outputs[2],c_) # frozen mud
    f=math_('MULTIPLY',f,k_); q=N('ShaderNodeMix'); q.data_type='RGBA'; L(f,q.inputs[0]); c=b.inputs['Base Color']
    if c.links: L(c.links[0].from_socket,q.inputs[6])
    else: q.inputs[6].default_value=c.default_value[:]
    q.inputs[7].default_value=(.58,.635,.72,1); L(q.outputs[2],c)
def winter():
    for m in bpy.data.materials:
        if m.use_nodes and not any(m.name.startswith(k) for k in ('corn','ore','dark','cutw')): n_=m.name.lower(); whiten(m,.95 if n_.startswith('ground') else .42 if n_.startswith('pave') else .5 if any(k in n_ for k in ('pine','tree','fern','shrub','grass')) else .8)

# ---- light
if SNOW: winter()
def exr(tag,sun):
    sl.energy=sun; sc.render.image_settings.file_format='OPEN_EXR'; sc.render.image_settings.color_depth='16'; shoot(f'{OUT}/{NAME}_{SIDE}_{VIEW}_{tag}.exr',Wd,H,PCT,SPP)
json.dump(dict(pos=pos.tolist(),fov=math.degrees(vf),asp=Wd/H,turn=ATT,**(dict(fires=FIRES) if ASH else {})),open(f'{OUT}/{NAME}_{SIDE}_{VIEW}.json','w'))
sc.cycles.transparent_max_bounces=24; e=sl.energy; exr('sun',e); exr('sky',0.)
if len(A)>7: # a quick look
    sl.energy=e; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_depth='8'; shoot(f'{OUT}/look_{NAME}_{SIDE}_{VIEW}.png',Wd,H,PCT,SPP)
