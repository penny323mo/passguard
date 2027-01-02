"""The figures of the cover and the title page (PG-REQ-417): the captains of heroes.py, larger, lit by a burning field behind them, on nothing. tools/blender.sh -b --factory-startup --python coverart.py -- <name> <out.png> [samples] [width]"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import heroes as H; from heroes import *
# who: where the eye stands (bearing, height), what it looks at, how far off, the colour of the light from the front
WHO=dict(yu=(14,-5,(0,-.03,1.575),2.55,(1,.86,.70)),yun=(36,-4,(0,-.03,1.575),2.55,(1,.90,.80)),fei=(-34,-3,(0,-.03,1.575),2.55,(1,.84,.68)),bu=(6,-9,(0,-.03,1.60),2.7,(1,.55,.34)),cao=(30,-4,(0,-.03,1.56),2.45,(.9,.9,1)),liang=(26,-3,(0,-.03,1.56),2.45,(.86,.94,1)))
def shape(pts,at,ang,lean,m,th=.004,bev=.0035,side=0.): # a flat outline (x across, z up) with a bevelled edge, set on the end of a shaft
    c=bpy.data.curves.new('b','CURVE'); c.dimensions='2D'; c.fill_mode='BOTH'; c.extrude=th*.4; c.bevel_depth=bev; c.bevel_resolution=2
    sp=c.splines.new('BEZIER'); sp.bezier_points.add(len(pts)-1); sp.use_cyclic_u=True
    for q,(x,z,*k) in zip(sp.bezier_points,pts): q.co=(x,z,0); t='VECTOR' if k else 'AUTO'; q.handle_left_type=q.handle_right_type=t
    o=bpy.data.objects.new('b',c); H.sc.collection.objects.link(o); c.materials.append(m); o.location=at; o.rotation_mode='ZYX'; o.rotation_euler=(math.pi/2+lean,ang,side); return o
def weapon(name):
    st=mat('blade',(.62,.63,.66),.16,1.,.15,160,wear=(.95,.95,.97)); g=GOLD(); rd=mat('lac',(.16,.016,.012),.30,0,.2,120,coat=.8); bk=mat('lacb',(.030,.022,.018),.30,0,.2,120,coat=.8); tas=hairmat((.10,.005,.004),.55)
    foot,top={'yu':((-.27,.22,.95),(-.305,.14,1.63)),'yun':((-.25,.20,.95),(-.34,.10,1.70)),'fei':((.25,.20,.95),(.34,.10,1.64)),'bu':((.24,.27,.95),(.315,.18,1.72))}[name]; a=np.array(foot); b=np.array(top); u=unit(b-a); tilt=math.atan2(u[0],u[2]); tube([a,b],[.0125],bk if name in('yun','yu') else rd,16,2)
    for q,r in((0,.020),(-.03,.017),(-.06,.019)): tube([b+u*(q-.008),b+u*(q+.008)],[r],g,20,2)
    S=lambda pts,**k:shape(pts,b,tilt,0,k.pop('m',st),**k)
    if name=='yu': # the crescent blade with its hooked back, out of a dragon's mouth
        S([(-.014,.0,1),(.014,.0,1),(.030,.06),(.040,.10),(.072,.095,1),(.046,.145),(.050,.24),(.026,.34),(-.040,.43,1),(-.082,.33),(-.090,.21),(-.066,.10),(-.030,.04)],th=.006); S([(-.020,-.01),(.020,-.01),(.034,.045),(.018,.085),(-.010,.075),(-.030,.04)],m=g,th=.022,bev=.006)
    if name=='yun': S([(-.012,0,1),(.012,0,1),(.014,.03),(.036,.075),(.024,.17),(0,.31,1),(-.024,.17),(-.036,.075),(-.014,.03)],th=.007,bev=.005)
    if name=='fei': # the serpent: a blade that winds
        L=[(.030+.0*i,0) for i in()]; w=lambda t:.030*math.sin(t*math.tau*1.75)*(1-t*.35); hw=lambda t:.021*(1-t)**.45+.001; T=np.linspace(0,1,15); S([(w(t)+hw(t),.02+t*.40) for t in T]+[(w(t)-hw(t),.02+t*.40) for t in T[::-1]],th=.006,bev=.004)
    if name=='bu': # the painted halberd: a point, and a crescent on either side
        S([(-.012,0,1),(.012,0,1),(.030,.09),(.022,.20),(0,.36,1),(-.022,.20),(-.030,.09)],th=.007,bev=.005)
        for q in(-1,1): S([(q*.085,-.02,1),(q*.135,.05),(q*.150,.13),(q*.120,.23,1),(q*.118,.14),(q*.096,.07),(q*.080,.05)],th=.006); [S([(q*.012,z-.007,1),(q*.100,z-.007,1),(q*.100,z+.007,1),(q*.012,z+.007,1)],m=g) for z in(.045,.085)]
    r=np.random.default_rng(4); n=1700; K=14; P=np.zeros((n,K,3)); az=r.uniform(0,math.tau,n); ln=r.uniform(.10,.17,n)*(1.15 if name!='yu' else .8)
    for k in range(K): t=k/(K-1); R=.016+.030*math.sin(t*2.2)*(.5+.5*r.random(n)); P[:,k]=b-u*.055+np.c_[np.cos(az)*R+.05*t*t,np.sin(az)*R,-ln*t]
    strands(P,.00045,tas)
def stage(name,w,spl):
    az,el,look,dist,key=WHO[name]; sc=H.sc; sc.render.engine='CYCLES'; pr=bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type='METAL'; pr.get_devices()
    for d in pr.devices: d.use=d.type=='METAL'
    sc.cycles.device='GPU'; sc.cycles.samples=spl; sc.cycles.use_denoising=True; sc.render.resolution_x=w; sc.render.resolution_y=int(w*1.5); sc.render.film_transparent=True; sc.render.image_settings.color_mode='RGBA'; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - High Contrast'; sc.view_settings.exposure=.15
    L=Vector(look); d=Vector(dirs(np.array(az*1.),np.array(el*1.))); c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera=c; c.data.lens=85; c.data.sensor_fit='HORIZONTAL'; c.location=L+d*dist*.84; c.rotation_euler=d.to_track_quat('Z','Y').to_euler()
    def area(a,e,r,size,p,col): l=bpy.data.objects.new('l',bpy.data.lights.new('l','AREA')); l.data.size=size; l.data.energy=p; l.data.color=col; v=Vector(dirs(np.array(a*1.),np.array(e*1.))); l.location=L+v*r; l.rotation_euler=v.to_track_quat('Z','Y').to_euler(); sc.collection.objects.link(l)
    area(az-58,42,1.4,.40,27 if name!='bu' else 12,key); area(az+50,0,1.7,1.2,1.6,(.55,.70,1)) # one lamp high on the side, the blue of the night opposite
    area(az+148,18,1.2,.55,62,(1,.42,.13)); area(az-150,14,1.2,.55,52,(1,.36,.10)); area(az+180,62,1.3,.6,26,(1,.60,.30)) # the fires behind, left, right and above
    area(az,-58,1.5,1.0,3.5,(1,.40,.14)) # and their glow on the ground
    wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; wd.node_tree.nodes['Background'].inputs[0].default_value=(.05,.06,.09,1); wd.node_tree.nodes['Background'].inputs[1].default_value=.35; return c.location.copy()
def main(name,out,spl=96,w=1100):
    bpy.ops.wm.read_factory_settings(use_empty=True); H.sc=bpy.context.scene; m,st=getattr(H,name)(); weapon(name) if name in("yu","yun","fei","bu") else None; m.eyes(stage(name,w,spl)); H.sc.render.filepath=out; bpy.ops.render.render(write_still=True)
if __name__=='__main__': a=sys.argv[sys.argv.index('--')+1:]; main(a[0],a[1],int(a[2]) if len(a)>2 else 96,int(a[3]) if len(a)>3 else 1100)
