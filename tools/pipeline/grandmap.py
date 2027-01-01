"""The land under the grand map, seen from straight above in a low sun: the two rivers, the ranges, the basin of Shu and the sea.
blender -b --factory-startup --python grandmap.py -- <out.png> <w> <h> <samples>      (the towns of game/data/grand.json stand on it: x, y from the upper left)"""
import bpy,sys,math,json,os,numpy as np
out,w,h,sm=sys.argv[sys.argv.index('--')+1:][:4]; w=int(w);h=int(h); A=w/h; rs=np.random.RandomState(7)
NX=1400; NY=int(NX/A); X,Y=np.meshgrid(np.linspace(0,1,NX),np.linspace(0,1,NY)); U=X*A
def noise(x,y,s):
    g=np.random.RandomState(s).rand(257,257); xi=np.floor(x).astype(int); yi=np.floor(y).astype(int); fx=x-xi; fy=y-yi; fx=fx*fx*(3-2*fx); fy=fy*fy*(3-2*fy); a=lambda i,j:g[(yi+j)%256,(xi+i)%256]
    return (a(0,0)*(1-fx)+a(1,0)*fx)*(1-fy)+(a(0,1)*(1-fx)+a(1,1)*fx)*fy
def fbm(f,o,s): return sum(noise(U*f*2**i,Y*f*2**i,s+i)*.5**i for i in range(o))/sum(.5**i for i in range(o))
def ridge(f,o,s): return sum((1-np.abs(2*noise(U*f*2**i,Y*f*2**i,s+i)-1))**2*.5**i for i in range(o))/sum(.5**i for i in range(o))
def line(P,n=60): # a smooth line through the points
    P=np.array(P,float); P=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]); o=[]
    for i in range(1,len(P)-2):
        t=np.linspace(0,1,n,endpoint=False)[:,None]; a,b,c,d=P[i-1:i+3]; o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t**2+(-a+3*b-3*c+d)*t**3))
    return np.vstack(o+[P[-2][None]])
wx=(fbm(7,4,90)-.5)*.060+(fbm(30,3,97)-.5)*.022; wy=(fbm(7,4,95)-.5)*.060+(fbm(30,3,99)-.5)*.022
def dist(P,warp=1.):
    L=line(P); best=np.full(X.shape,9.)
    for q in L[::2]: best=np.minimum(best,np.hypot((X+wx*warp-q[0])*A,Y+wy*warp-q[1]))
    return best
def rng(P,wd): return np.exp(-(dist(P)/wd)**2)
M=np.zeros(X.shape)
for P,wd,v in [([(.0,.30),(.10,.38),(.17,.45),(.10,.56),(.05,.72),(.07,.95)],.085,1.1),([(.17,.44),(.30,.405),(.42,.425),(.50,.43)],.032,1.),([(.27,.54),(.34,.55),(.43,.55),(.47,.57)],.030,.8),([(.46,.53),(.45,.64),(.44,.74),(.42,.86)],.040,.75),
  ([(.24,.78),(.34,.74),(.42,.72)],.045,.7),([(.52,.05),(.55,.14),(.54,.25)],.040,.75),([(.60,.02),(.61,.12),(.60,.24)],.022,.6),([(.66,.55),(.72,.56),(.79,.575)],.022,.55),([(.66,.72),(.68,.80),(.66,.94)],.035,.6),([(.78,.72),(.80,.82),(.76,.95)],.040,.65),([(.84,.80),(.86,.90)],.035,.6),
  ([(.0,.08),(.08,.20),(.20,.24)],.045,.7),([(.33,.05),(.38,.16),(.36,.27)],.040,.5),([(.49,.86),(.56,.93),(.66,.96)],.045,.6),([(.84,.215),(.88,.235)],.024,.5)]: M=np.maximum(M,v*rng(P,wd))
towns=json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../game/data/grand.json')))['cities'].values()
flat=np.ones(X.shape)
for c in towns: flat*=1-.93*np.exp(-(np.hypot((X-c['x'])*A,Y-c['y'])/.036)**2)
M*=flat
coast=dist([(.80,-.05),(.765,.06),(.80,.13),(.86,.165),(.955,.20),(.90,.255),(.895,.33),(.935,.42),(.965,.50),(.955,.57),(.925,.60),(.975,.66),(.985,.74),(.945,.84),(.88,.94),(.84,1.05)],.8)
L=line([(.80,-.05),(.765,.06),(.80,.13),(.86,.165),(.955,.20),(.90,.255),(.895,.33),(.935,.42),(.965,.50),(.955,.57),(.925,.60),(.975,.66),(.985,.74),(.945,.84),(.88,.94),(.84,1.05)])
# which side of the shore: how far east the easternmost crossing lies in each row
ys=Y+wy*.8; xs=X+wx*.8; sx=np.interp(ys.ravel(),np.linspace(-.05,1.05,500),[max([L[i,0] for i in range(len(L)-1) if (L[i,1]-v)*(L[i+1,1]-v)<=0] or [.9]) for v in np.linspace(-.05,1.05,500)]).reshape(X.shape); sea=np.clip((xs-sx)*A/.02,-1,1)
bay=np.clip((.085-np.hypot((xs-.835)*A,(ys-.045)*1.0))/.02,-1,1); sea=np.maximum(sea,bay)
Yel=[(-.02,.30),(.10,.27),(.20,.235),(.27,.13),(.36,.07),(.45,.10),(.475,.20),(.48,.315),(.55,.295),(.64,.285),(.72,.235),(.775,.13),(.80,.09)]
Yan=[(.10,1.02),(.13,.88),(.20,.79),(.28,.70),(.36,.655),(.44,.635),(.50,.685),(.56,.72),(.63,.64),(.69,.61),(.745,.62),(.80,.575),(.845,.53),(.90,.505),(.98,.515)]
riv=np.minimum(dist(Yel,.85)/.0052,dist(Yan,.85)/.0068); riv=np.minimum(riv,dist([(.30,.455),(.42,.475),(.50,.495),(.565,.545),(.60,.60),(.63,.64)],.85)/.0034); riv=np.minimum(riv,dist([(.27,.345),(.36,.335),(.44,.33),(.48,.315)],.85)/.0028); riv=np.minimum(riv,dist([(.17,.55),(.21,.66),(.24,.73)],.85)/.0026); riv=np.minimum(riv,dist([(.60,.97),(.60,.86),(.57,.78),(.555,.725)],.85)/.0030)
xl=X+wx*1.5; yl=Y+wy*1.5; lake=np.minimum(np.hypot((xl-.545)*A/.046,(yl-.765)/.022),np.hypot((xl-.765)*A/.022,(yl-.715)/.036)); lake=np.minimum(lake,np.hypot((xl-.90)*A/.022,(yl-.635)/.015)); wet=np.minimum(riv,lake)
Z=.0035+.006*fbm(9,5,20)+M*(.008+.058*ridge(17,6,40)**1.3)*(.55+.7*fbm(6,3,60)); Z+=.0022*ridge(34,4,70)*np.clip(1-Y*.3,0,1)
bank=np.clip((wet-1)/2.2,0,1); Z=Z*(.12+.88*bank**.7)-np.where(wet<1,.004,0); Z=np.where(sea>-.25,Z*np.clip(-sea*4,0,1)-.006*np.clip(sea+.25,0,1),Z)
water=(wet<1)|(sea>0)
# what grows there: loess in the north-west, green in the south, bare rock and a little snow on the heights
n=fbm(14,5,120); m2=fbm(40,3,130); ny=np.clip((Y-.30)*2.1+(X-.5)*.35+(n-.5)*.9,0,1)[...,None]
col=np.array([.285,.205,.098])*(1-ny)+np.array([.115,.135,.052])*ny; col=col*(.72+.56*m2[...,None]); wood=np.clip((fbm(18,5,140)-.50)*6,0,1)*np.clip((Y-.22)*3,0,1)*np.clip(1.1-M*.7,0,1); col=col*(1-.55*wood[...,None])+np.array([.030,.050,.022])*.55*wood[...,None]
rk=np.clip((Z-.026)/.022,0,1)[...,None]; col=col*(1-rk)+np.array([.235,.200,.155])*(.7+.6*m2[...,None])*rk; sn=np.clip((Z-.050-.012*n)/.008,0,1)[...,None]; col=col*(1-sn)+np.array([.62,.60,.56])*sn
sand=np.exp(-((wet-1.15)/.35)**2)[...,None]*.5; sand=np.maximum(sand,(np.exp(-((sea+.15)/.22)**2)*.6)[...,None]); col=col*(1-sand)+np.array([.33,.26,.15])*sand
deep=np.clip(sea,0,1)[...,None]; wc=np.array([.040,.082,.090])*(1-deep)+np.array([.018,.046,.062])*deep; col=np.where(water[...,None],wc,col)
me=bpy.data.meshes.new('land'); V=np.stack([(U-A/2)*10,(.5-Y)*10,np.where(water,-.002,Z)*10],-1).reshape(-1,3); I=np.arange(NX*NY).reshape(NY,NX); F=np.stack([I[:-1,:-1],I[1:,:-1],I[1:,1:],I[:-1,1:]],-1).reshape(-1,4)
me.vertices.add(len(V)); me.vertices.foreach_set('co',V.ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index',F.ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start',np.arange(0,F.size,4)); me.update(); me.polygons.foreach_set('use_smooth',np.ones(len(F),bool))
ca=me.color_attributes.new('c','FLOAT_COLOR','POINT'); ca.data.foreach_set('color',np.concatenate([col,np.where(water,.30,.95)[...,None]],-1).reshape(-1)); me.validate(); o=bpy.data.objects.new('land',me); s=bpy.context.scene
for q in list(bpy.data.objects):
    if q is not o: bpy.data.objects.remove(q)
s.collection.objects.link(o); mt=bpy.data.materials.new('m'); mt.use_nodes=True; nt=mt.node_tree; b=nt.nodes['Principled BSDF']; v=nt.nodes.new('ShaderNodeVertexColor'); v.layer_name='c'; nt.links.new(v.outputs['Color'],b.inputs['Base Color']); nt.links.new(v.outputs['Alpha'],b.inputs['Roughness']); me.materials.append(mt)
def sun(e,c,rot,ang): l=bpy.data.lights.new('s','SUN'); l.energy=e; l.color=c; l.angle=ang; q=bpy.data.objects.new('s',l); q.rotation_euler=rot; s.collection.objects.link(q)
sun(4.6,(1.,.84,.62),(math.radians(62),0,math.radians(48)),.03); W=bpy.data.worlds.new('w'); s.world=W; W.use_nodes=True; W.node_tree.nodes['Background'].inputs[0].default_value=(.42,.52,.66,1); W.node_tree.nodes['Background'].inputs[1].default_value=.75
c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=10*max(A,1)*.995; q=bpy.data.objects.new('c',c); q.location=(0,0,20); s.collection.objects.link(q); s.camera=q
s.render.engine='CYCLES'; s.cycles.samples=int(sm); s.cycles.use_denoising=True; s.cycles.device='CPU'; s.render.resolution_x=w; s.render.resolution_y=h; s.view_settings.view_transform='AgX'; s.view_settings.look='AgX - Medium High Contrast'; s.render.filepath=out; bpy.ops.render.render(write_still=True)
