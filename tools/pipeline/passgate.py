"""The pass at dusk, behind the pages of the Three Kingdoms campaign: a gate tower under curved roofs, wall, mountains, mist, banners. blender -b --factory-startup --python passgate.py -- <out.png> <w> <h> [samples]"""
import bpy,sys,os,math,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import heroes as H; from heroes import grid,obj,tube,mat,unit,noise; from mathutils import Vector
a=sys.argv[sys.argv.index('--')+1:]; out,w,h=a[0],int(a[1]),int(a[2]); spl=int(a[3]) if len(a)>3 else 96; PLACE,FOE,OWN=(a[4].split('|') if len(a)>4 else ('虎牢關','董呂','漢'))
bpy.ops.wm.read_factory_settings(use_empty=True); sc=H.sc=bpy.context.scene; rng=np.random.default_rng(3)
def flat(n,c,r=.8,**k): m=mat(n,c,r,0,k.pop('bump',.5),k.pop('bs',3.),dirt=0,**k); [setattr(x.inputs['Distance'],'default_value',.05) for x in m.node_tree.nodes if x.type=='BUMP']; return m
stone=bpy.data.materials.new('stone'); stone.use_nodes=True; t=stone.node_tree; b=t.nodes['Principled BSDF']; tc=t.nodes.new('ShaderNodeTexCoord'); mp=t.nodes.new('ShaderNodeMapping'); mp.inputs['Rotation'].default_value=(math.pi/2,0,0); br=t.nodes.new('ShaderNodeTexBrick'); br.inputs['Scale'].default_value=1.0; br.inputs['Brick Width'].default_value=.95; br.inputs['Row Height'].default_value=.34; br.inputs['Mortar Size'].default_value=.018; br.inputs['Color1'].default_value=(.20,.17,.145,1); br.inputs['Color2'].default_value=(.115,.10,.09,1); br.inputs['Mortar'].default_value=(.035,.03,.028,1); t.links.new(tc.outputs['Object'],mp.inputs[0]); t.links.new(mp.outputs[0],br.inputs[0]); t.links.new(br.outputs[0],b.inputs['Base Color']); bu=t.nodes.new('ShaderNodeBump'); bu.inputs['Distance'].default_value=.05; bu.invert=True; t.links.new(br.outputs[1],bu.inputs['Height']); t.links.new(bu.outputs[0],b.inputs['Normal']); b.inputs['Roughness'].default_value=.9
tile=flat('tile',(.045,.050,.058),.55); ridge=flat('ridge',(.075,.075,.08),.6); red=flat('red',(.24,.035,.022),.55); wood=flat('wood',(.10,.035,.02),.6); gold=mat('g',(.65,.40,.12),.35,1.,0,dirt=0); dark=flat('dark',(.012,.010,.010)); green=flat('gr',(.03,.11,.09),.5)
def box(c,s,m,tap=0.):
    x,y,z=s; V=[(c[0]+i*x*(1-tap*(k>0)),c[1]+j*y*(1-tap*(k>0)),c[2]+k*z) for k in(-1,1) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))]; return obj('box',V,[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m,smooth=False)
def roof(c,hx,hy,ht,ov,lift): # four slopes that swing up at the corners, with ribs of tile
    X,Y=hx+ov,hy+ov; n=72; sides=[]
    for s in range(4):
        L,D=((X,Y) if s%2==0 else (Y,X)); rx=max(0,hx-hy*.35) if s%2==0 else 0.; top=rx
        P=[]
        for j in range(15):
            v=j/14; r=[]
            for i in range(n+1):
                u=i/n*2-1; half=L*(1-v)+(top if s%2==0 else .02)*v; x=u*half; d=D*(1-v)+(.0 if s%2==0 else max(0,hx-hy*.35))*v; z=ht*(v**1.55)+lift*(abs(u)**5)*(1-v)**2; rib=.035*abs(math.sin(i*math.pi/2)); q=(x,-d,z+rib); ang=s*math.pi/2; r.append([c[0]+q[0]*math.cos(ang)-q[1]*math.sin(ang),c[1]+q[0]*math.sin(ang)+q[1]*math.cos(ang),c[2]+q[2]])
            P.append(r)
        P=np.array(P); V,F=grid(P); obj('roof',V,F,tile,mods=[('SOLIDIFY',dict(thickness=.10,offset=-1))],smooth=False); tube(P[:,0]+[0,0,.05],[.09,.09],ridge,8,2); tube(P[0][::4]+[0,0,-.06],[.05],red,6,1); tip=P[0,0]; tube([tip+[0,0,.05],tip+unit(tip-np.array(c))*.25+[0,0,.28]],[.09,.02],ridge,8)
    rx=max(0,hx-hy*.35); tube([(c[0]-rx-.1,c[1],c[2]+ht+.02),(c[0]+rx+.1,c[1],c[2]+ht+.02)],[.14,.14],ridge,8)
    for q in(-1,1): tube([(c[0]+q*rx,c[1],c[2]+ht),(c[0]+q*(rx+.22),c[1],c[2]+ht+.30),(c[0]+q*(rx+.02),c[1],c[2]+ht+.55)],[.15,.13,.03],ridge,8)
warm=bpy.data.materials.new('warm'); warm.use_nodes=True; e=warm.node_tree.nodes['Principled BSDF']; e.inputs['Emission Color'].default_value=(1,.48,.14,1); e.inputs['Emission Strength'].default_value=5
def hall(z,hx,hy,hh,bays,y=0): # a storey: pillars, lattice lit from within, brackets, a rail
    box((0,y,z+hh/2),(hx*.90,hy*.86,hh/2),dark)
    for i in range(bays+1):
        x=-hx+2*hx*i/bays
        for q in(-1,1): tube([(x,y+q*hy,z),(x,y+q*hy,z+hh)],[.13,.12],red,12)
        for k in(-1,0,1): box((x+k*.18,y-hy-.06,z+hh-.10+abs(k)*.08),(.07,.20,.07),green)
    for i in range(bays):
        x0=-hx+2*hx*(i+.5)/bays; wd=hx/bays-.17; box((x0,y-hy*.90,z+hh*.48),(wd,.02,hh*.36),warm)
        for k in range(7): box((x0-wd+2*wd*k/6,y-hy*.93,z+hh*.48),(.022,.03,hh*.36),wood)
        for k in range(6): box((x0,y-hy*.93,z+hh*.12+hh*.72*k/5),(wd,.03,.022),wood)
    box((0,y-hy,z+hh-.16),(hx+.1,.10,.10),red); box((0,y-hy-.02,z+hh-.34),(hx+.1,.05,.06),green); box((0,y-hy-.45,z+.42),(hx+.55,.03,.04),red); box((0,y-hy-.45,z+.20),(hx+.55,.03,.03),red)
    for i in range(bays*3+1): box((-hx-.5+(2*hx+1)*i/(bays*3),y-hy-.45,z+.25),(.04,.04,.25),red)
# the wall and the gate
WZ=5.2
def wallpart(x0,x1,y,z1,dep=2.2):
    V=[(x0,y-dep-.7,0),(x1,y-dep-.7,0),(x1,y-dep,z1),(x0,y-dep,z1),(x0,y+dep,z1),(x1,y+dep,z1)]; obj('w',V,[(0,1,2,3),(3,2,5,4)],stone,smooth=False); n=int((x1-x0)/.95)
    for i in range(n): box((x0+(i+.5)*(x1-x0)/n,y-dep+.05,z1+.42),(.30,.20,.42),stone)
    box(((x0+x1)/2,y-dep+.05,z1+.06),((x1-x0)/2,.22,.10),stone)
wallpart(-26,-6.2,0,WZ); wallpart(6.2,26,0,WZ); wallpart(-6.4,6.4,-1.3,WZ+1.0,2.6)
Y=-1.3-2.6-.35; arch=[(1.55*math.cos(t),2.3+1.55*math.sin(t)) for t in np.linspace(0,math.pi,24)]; pts=[(1.55,0)]+arch+[(-1.55,0)]; obj('door',[(x,Y-.36-(.0)*z,z) for x,z in pts],[tuple(range(len(pts)))],dark,smooth=False); tube([(x*1.07,Y-.38,z*1.03) for x,z in pts],[.16],stone,8,2)
for q in(-1,1): box((q*.78,Y-.40,1.85),(.74,.03,1.85),wood); [blob_ for blob_ in ()]
for q in(-1,1):
    for i in range(4):
        for j in range(6): obj('stud',[(q*(.25+i*.33)+.05*math.cos(t),Y-.46,.5+j*.52+.05*math.sin(t)) for t in np.linspace(0,6.28,9)[:-1]],[tuple(range(8))],gold)
board=flat('board',(.02,.035,.07),.4); box((0,Y-.35,4.72),(1.75,.06,.50),board)
fn=bpy.data.fonts.load('/Volumes/Ext/GameProjects/PassGuard/repo/game/assets/fonts/title.ttf')
def word(s,c,size,m,rot=(math.pi/2,0,0),flip=False):
    t=bpy.data.curves.new('t','FONT'); t.body=s; t.font=fn; t.size=size; t.align_x='CENTER'; t.align_y='CENTER'; t.extrude=.02; o=bpy.data.objects.new('t',t); o.location=c; o.rotation_euler=rot; sc.collection.objects.link(o); t.materials.append(m)
lit=bpy.data.materials.new('lit'); lit.use_nodes=True; q=lit.node_tree.nodes['Principled BSDF']; q.inputs['Base Color'].default_value=(.8,.55,.2,1); q.inputs['Emission Color'].default_value=(1,.62,.22,1); q.inputs['Emission Strength'].default_value=.5
word(PLACE,(0,Y-.43,4.70),.92,lit)
B=WZ+1.0; hall(B,4.6,1.9,2.1,7,-1.3); roof((0,-1.3,B+2.1),4.6,1.9,1.15,1.35,.75); hall(B+3.0,3.4,1.25,1.7,5,-1.3); roof((0,-1.3,B+4.7),3.4,1.25,1.9,1.35,.85)
for q in(-1,1): hall_=None; box((q*17,0,WZ+1.1),(1.7,1.5,1.1),red); roof((q*17,0,WZ+2.2),1.8,1.6,1.3,1.0,.55)
# banners
def banner(x,y,z,hh,ch,col,s=1.):
    tube([(x,y,z),(x,y,z+hh)],[.06,.045],wood,8); cl=flat('cl'+ch+str(x),col,.8); P=[]; W=1.25*s;L=2.9*s
    for j in range(24):
        v=j/23; P.append([(x+.08+u*W,y-.28*math.sin(u*5+v*2.2)*u*s,z+hh-.15-v*L-.10*u*math.sin(v*6)) for u in np.linspace(0,1,18)])
    V,F=grid(np.array(P)); obj('ban',V,F,cl,mods=[('SOLIDIFY',dict(thickness=.01))]); word(ch,(x+.08+W*.5,y-.34*s,z+hh-.15-L*.45),1.05*s,lit)
for x in(-5.4,4.3): banner(x,-4.2,B+.2,4.0,FOE[0],(.10,.018,.016))
for x in(-22,-13.5,-9.3,8.2,12.4,21): banner(x,-2.4,WZ+.3,3.6,FOE[-1] if int(x)%2 else FOE[0],(.13,.018,.016),.9)
for i,x in enumerate((-7.5,-5.2,4.3,6.6)): banner(x,-15-(i%2)*2,0,5.2,OWN,(.045,.060,.12),1.15)
# the host below: a hedge of spears and helmets
iron=flat('iron',(.05,.05,.055),.45); V=[];F=[]; Vs=[];Fs=[]
for i in range(420):
    x=rng.uniform(-13,13); y=rng.uniform(-22,-11); 
    if abs(x)<1.0+(-11-y)*.02: continue
    z=1.62+rng.uniform(-.08,.08); b=len(V)
    for el,r in((0,.17),(40,.15),(75,.05)): V+=[(x+r*math.cos(t),y+r*math.sin(t),z+.19*math.sin(math.radians(el))) for t in np.linspace(0,math.tau,8,False)]
    V+=[(x+.30*math.cos(t),y+.18*math.sin(t),z-.25) for t in np.linspace(0,math.tau,8,False)]+[(x+.33*math.cos(t),y+.2*math.sin(t),z-1.5) for t in np.linspace(0,math.tau,8,False)]
    for k in(0,1,3): F+=[(b+k*8+i_,b+k*8+(i_+1)%8,b+(k+1)*8+(i_+1)%8,b+(k+1)*8+i_) for i_ in range(8)]
    F+=[(b+i_,b+24+i_,b+24+(i_+1)%8,b+(i_+1)%8) for i_ in range(8)]
    lx=rng.normal(0,.10); b=len(Vs); tx,ty,tz=x+.3+lx,y,z+1.5; Vs+=[(x+.3-.015,y,z-1),(x+.3+.015,y,z-1),(tx+.012,ty,tz),(tx-.012,ty,tz),(tx-.045,ty,tz+.06),(tx,ty,tz+.38),(tx+.045,ty,tz+.06)]; Fs+=[(b,b+1,b+2,b+3),(b+4,b+6,b+5)]
obj('host',V,F,iron); obj('spears',Vs,Fs,wood,smooth=False)
g=np.array([[(x,y,.12*math.sin(x*.7+y*.4)) for x in np.linspace(-60,60,60)] for y in np.linspace(-40,30,40)]); V,F=grid(g); obj('ground',V,F,flat('earth',(.075,.055,.038),.95,bs=1.5,bump=1.))
# the cliffs on either hand and the ranges behind, paler with distance
def range_(y,hh,base,col,seed,gap=0.,sx=.05):
    xs=np.linspace(-130,130,420); P=[]
    for v in np.linspace(0,1,26):
        r=[]
        for x in xs:
            n=noise([(x*sx,seed,0)],1.,seed)[0]*.9+noise([(x*sx*2.7,seed,2)],1.,seed)[0]*.45+noise([(x*sx*7,seed,4)],1.,seed)[0]*.18; top=base+hh*max(0,.55+n)*(1 if not gap else np.clip((abs(x)-gap)/10,0,1)**.7); zz=top*v; r.append((x+noise([(x*.22,zz*.22,seed)],1.,1)[0]*2.,y-(1-v)*hh*.55+noise([(x*.33,zz*.33,seed)],1.,5)[0]*3.2,zz))
        P.append(r)
    V,F=grid(np.array(P)); obj('m',V,F,flat('m%d'%seed,col,.95,bs=.6,bump=1.),smooth=False)
range_(6,26,1,(.10,.075,.058),3,15,.07); range_(55,46,3,(.13,.10,.09),8,0,.035); range_(120,72,8,(.17,.13,.12),12,0,.022)
# sky, sun behind the left shoulder of the hills, and mist
wd=bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; t=wd.node_tree; N=t.nodes.new; tc=N('ShaderNodeTexCoord'); sp=N('ShaderNodeSeparateXYZ'); t.links.new(tc.outputs['Generated'],sp.inputs[0]); r=N('ShaderNodeValToRGB'); cr=r.color_ramp; cr.elements[0].position=.0; cr.elements[0].color=(.95,.33,.10,1); cr.elements[1].position=.62; cr.elements[1].color=(.030,.035,.075,1); k=cr.elements.new(.16); k.color=(.62,.20,.095,1); k=cr.elements.new(.34); k.color=(.17,.085,.10,1); t.links.new(sp.outputs[2],r.inputs[0]); ns=N('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value=3; ns.inputs['Detail'].default_value=8; mp=N('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1,1,4.5); t.links.new(tc.outputs['Generated'],mp.inputs[0]); t.links.new(mp.outputs[0],ns.inputs['Vector']); mr=N('ShaderNodeMapRange'); mr.inputs[1].default_value=.35; mr.inputs[2].default_value=.7; mr.inputs[3].default_value=.55; mr.inputs[4].default_value=1.5; t.links.new(ns.outputs[0],mr.inputs[0]); mx=N('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[0].default_value=1; t.links.new(r.outputs[0],mx.inputs[6]); t.links.new(mr.outputs[0],mx.inputs[7]); t.links.new(mx.outputs[2],t.nodes['Background'].inputs[0]); t.nodes['Background'].inputs[1].default_value=1.0
def sun(e,rot,col,ang=.03): l=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); l.data.energy=e; l.data.color=col; l.data.angle=ang; l.rotation_euler=rot; sc.collection.objects.link(l)
sun(5.0,(math.radians(68),0,math.radians(-58)),(1,.56,.28)); sun(.9,(math.radians(50),0,math.radians(50)),(.45,.58,1),.3)
portrait=h>w; cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.clip_end=500; cam.data.sensor_fit='HORIZONTAL'; L=Vector((0,-1,8.0 if portrait else 6.6)); cam.location=(0 if portrait else 3.,-33,3.0); cam.data.lens=47 if portrait else 38; cam.rotation_euler=(cam.location-L).to_track_quat('Z','Y').to_euler()
sc.render.engine='CYCLES'; pr=bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type='METAL'; pr.get_devices()
for d in pr.devices: d.use=d.type=='METAL'
sc.cycles.device='GPU'; sc.cycles.samples=spl; sc.cycles.use_denoising=True; sc.render.resolution_x=w; sc.render.resolution_y=h; sc.view_settings.view_transform='AgX'; sc.view_settings.look='AgX - Medium High Contrast'; sc.view_settings.exposure=.3
# mist by distance, mixed in afterwards
vl=sc.view_layers[0]; vl.use_pass_mist=True; wd.mist_settings.start=30; wd.mist_settings.depth=130; wd.mist_settings.falloff='QUADRATIC'
for m in bpy.data.materials: # haze laid into each thing by how far it stands from the eye
    if not m.node_tree or m.name in('lit','warm'): continue
    t=m.node_tree; o=next((x for x in t.nodes if x.type=='OUTPUT_MATERIAL'),None); s=o.inputs[0].links[0].from_socket; cd=t.nodes.new('ShaderNodeCameraData'); g=t.nodes.new('ShaderNodeNewGeometry'); z=t.nodes.new('ShaderNodeSeparateXYZ'); t.links.new(g.outputs['Position'],z.inputs[0]); a1=t.nodes.new('ShaderNodeMapRange'); a1.inputs[1].default_value=32; a1.inputs[2].default_value=170; a1.inputs[4].default_value=.74; t.links.new(cd.outputs['View Distance'],a1.inputs[0]); a2=t.nodes.new('ShaderNodeMapRange'); a2.inputs[1].default_value=0; a2.inputs[2].default_value=9; a2.inputs[3].default_value=.30; a2.inputs[4].default_value=0; t.links.new(z.outputs[2],a2.inputs[0]); a3=t.nodes.new('ShaderNodeMapRange'); a3.inputs[1].default_value=18; a3.inputs[2].default_value=34; t.links.new(cd.outputs['View Distance'],a3.inputs[0]); mu=t.nodes.new('ShaderNodeMath'); mu.operation='MULTIPLY_ADD'; t.links.new(a2.outputs[0],mu.inputs[0]); t.links.new(a3.outputs[0],mu.inputs[1]); t.links.new(a1.outputs[0],mu.inputs[2]); em=t.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value=(.42,.17,.11,1); em.inputs[1].default_value=.45; mi=t.nodes.new('ShaderNodeMixShader'); t.links.new(mu.outputs[0],mi.inputs[0]); t.links.new(s,mi.inputs[1]); t.links.new(em.outputs[0],mi.inputs[2]); t.links.new(mi.outputs[0],o.inputs[0])
sc.render.filepath=out; bpy.ops.render.render(write_still=True)
