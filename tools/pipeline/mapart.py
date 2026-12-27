"""The campaign map and its cities, path traced. blender -b --factory-startup --python mapart.py -- <map|city> <out dir> [scale%] [samples]"""
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from rt import *
import re
AIR[0]=False; WHAT=U; T=math.radians(38); CT,ST=math.cos(T),math.sin(T); MW=100.; MH=MW*2185/1500
def light(e,sky,sun=(-.78,.30,.62)):
    l=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN')); l.data.energy=e; l.data.color=(1,.84,.62); l.data.angle=.03; l.rotation_euler=Vector(sun).to_track_quat('Z','Y').to_euler(); col.objects.link(l)
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; b=w.node_tree.nodes['Background']; b.inputs[0].default_value=(.46,.60,.88,1); b.inputs[1].default_value=sky
def camera(width,at=(0,0,0)):
    c=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); col.objects.link(c); sc.camera=c; c.data.type='ORTHO'; c.data.sensor_fit='HORIZONTAL'; c.data.ortho_scale=width; c.data.clip_end=900; d=Vector((0,-ST,CT)); c.location=Vector(at)+d*300; c.rotation_euler=(T,0,0)
# ---------------------------------------------------------------- a walled city with coloured roofs
def city(red,keep):
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    st=surface('stone','rock_wall_08',.35,(1.35,1.28,1.18),.9); pv=surface('ground','park_dirt',.3,(1.2,1.12,1.),.5); rf=surface('roof','castle_brick_07',.9,(1.5,.34,.24) if red else (.22,.75,2.9),1.2); wd=surface('wood','brown_leather',.6,(.6,.5,.4),.6); g=np.random.default_rng(4)
    R=5.6 if keep else 4.6; cyl(0,0,-.25,R*1.04,.3,pv,R*1.0,40); n=8; pts=[(R*math.cos((i+.5)*math.tau/n-math.pi/2),R*.88*math.sin((i+.5)*math.tau/n-math.pi/2)) for i in range(n)]
    def tower(x,y,r,h,cone):
        cyl(x,y,0,r*1.1,h,st,r,20); cyl(x,y,h,r*1.24,r*.5,st,None,20)
        for i in range(9): a=i*math.tau/9; cube(x+math.cos(a)*r*1.12,y+math.sin(a)*r*1.12,h+r*.5,r*.34,r*.24,r*.36,st,a)
        if cone: cyl(x,y,h+r*.55,r*1.06,r*2.1,rf,.02,20); cyl(x,y,h+r*2.5,.03,r*1.1,wd,.02,6)
    for i,(x,y) in enumerate(pts):
        x2,y2=pts[(i+1)%n]; L=math.hypot(x2-x,y2-y); a=math.atan2(y2-y,x2-x); cube((x+x2)/2,(y+y2)/2,0,L,.55,1.7,st,a); tower(x,y,.72,2.3,i%2==0 or keep)
        for k in range(7): t=(k+.5)/7; cube(x+(x2-x)*t,y+(y2-y)*t,1.7,L/14,.6,.32,st,a)
    y=pts[-1][1]; cube(0,y-.12,0,2.0,1.1,2.4,st); cube(0,y-.72,0,.95,.1,1.55,wd); [cube(sx*.72,y-.12,2.4,.5,1.1,.4,st) for sx in(-1,1)]
    def house(x,y,a,s):
        w,d,h=1.25*s,.85*s,.62*s; cube(x,y,0,w,d,h,surface_white,a); c,sn=math.cos(a),math.sin(a); V=[(-w*.56,-d*.62,h),(w*.56,-d*.62,h),(w*.56,d*.62,h),(-w*.56,d*.62,h),(-w*.56,0,h+d*.62),(w*.56,0,h+d*.62)]; mesh('r',[(x+c*p-sn*q,y+sn*p+c*q,z) for p,q,z in V],[(0,1,5,4),(2,3,4,5),(0,4,3),(1,2,5)],rf,False)
    global surface_white; surface_white=surface('plaster','cotton_jersey',.4,(1.5,1.4,1.2),.3)
    spots=[(-2.7,-1.3,.2,1.05),(2.6,-1.5,1.3,1.),(-1.1,-2.3,1.5,.85),(1.2,-2.4,.1,.85),(-3.0,.6,1.4,1.),(3.1,.6,.2,1.),(-1.9,2.5,.3,1.),(2.1,2.5,1.4,1.)]
    for x,y,a,s in spots: house(x*R/4.8,y*R/4.8,a,s)
    if keep: cube(0,.5,0,2.7,2.3,4.0,st); cube(0,.5,4.0,3.0,2.6,.4,st); tower(-1.35,-.6,.62,5.0,1); tower(1.35,-.6,.62,5.0,1); tower(0,1.3,1.05,6.6,1)
    else: cube(0,.35,0,1.9,1.7,2.6,st); tower(0,.7,.8,4.1,1)
    light(6.4,1.1,(-.62,-.42,.66)); camera(14.4,(0,.35,2.1 if keep else 1.5)); shoot(f"{OUT}/city_{'red' if red else 'blue'}{'_keep' if keep else ''}.png",480,427,100,SPP,.35,True)
if WHAT=='city':
    for r in(1,0):
        for k in(0,1): city(r,k)
    sys.exit()
# ---------------------------------------------------------------- the country
src=open(R+'/game/sim/campaign.gd').read(); C={m[0]:(float(m[1]),float(m[2]),re.findall(r'"(\w+)"',m[3])) for m in re.findall(r'"(\w\d\d)": \[([\d.]+), ([\d.]+), \[(.*?)\]',src)}; assert len(C)==18
def at(k): u=.5+(C[k][0]-.5)*.62; v=.10+C[k][1]*.76; return np.array([(u-.5)*MW,(.5-v)*MH/CT])
ways=[]
for k in C:
    for f in C[k][2]:
        a,b=at(f),at(k); d=b-a; o=np.array([-d[1],d[0]]); q=rng.uniform(-.15,.15); t=np.linspace(0,1,70)[:,None]; ways.append(a+d*t+o*q*np.sin(t*np.pi)+o*.02*np.sin(t*13))
ways=np.concatenate(ways); towns=np.array([at(k) for k in C]); tt=np.linspace(0,1,150); river=np.c_[-62+tt*128+4*np.sin(tt*11),-44+30*tt+7*np.sin(tt*8+1)+2.5*np.sin(tt*23)]
river2=np.c_[14+9*np.sin(tt*5+.5)+tt*20,-22+tt*130]
def near(p,q):
    o=np.empty(len(p)); 
    for i in range(0,len(p),20000): o[i:i+20000]=np.sqrt(((p[i:i+20000,None]-q[None])**2).sum(2).min(1))
    return o
def ground(p,far=None):
    x,y=p[:,0],p[:,1]; dw=near(p,ways); dt=near(p,towns); dr=near(p,river); jag=fbm(x,y,77,5,.10)*7; free=np.clip((np.minimum(dw-1.2+jag*.5,dt-6.2+jag*.8))/9,0,1); free=free*free*(3-2*free); up=np.clip((y+60)/150,0,1); side=np.clip((np.abs(x)-20)/26,0,1)
    m=np.clip(ridge(x,y)-.25,0,1.3); z=free*(1.0+m*(3+15*up**1.3+9*side*(.35+up)))+free*fbm(x,y,6,5,.11)*1.6+fbm(x,y,9,5,.05)*.7
    bed=np.clip(1-dr/2.5,0,1); bed=bed*bed*(3-2*bed); z=z*(1-np.clip(1-(dr-2)/7,0,1)*.93)-bed*2.4*np.clip((dw-.9)/.8,0,1); return z,dw,dt,dr
def ridge(x,y): return 1-np.abs(fbm(x,y,21,7,.030))*2.2
nx,ny=760,1250; gx,gy=np.meshgrid(np.linspace(-58,58,nx),np.linspace(-112,112,ny)); p=np.c_[gx.ravel(),gy.ravel()]; z,dw,dt,dr=ground(p); ii=np.arange(nx*ny).reshape(ny,nx); F=np.c_[ii[:-1,:-1].ravel(),ii[:-1,1:].ravel(),ii[1:,1:].ravel(),ii[1:,:-1].ravel()]
wob=fbm(p[:,0],p[:,1],12,5,.35)*.5; road=np.clip(1.6-(dw+wob*.7)/.80,0,1); yard=np.clip(1.4-(dt+wob*3)/5.6,0,1)
m,t,b=new('land'); L=t.links.new
def attr(n): x=t.nodes.new('ShaderNodeAttribute'); x.attribute_name=n; return x.outputs['Fac']
def mix(f,a,bb,mode='MIX'):
    x=t.nodes.new('ShaderNodeMix'); x.data_type='RGBA'; x.blend_type=mode
    for k,v in((0,f),(6,a),(7,bb)):
        if isinstance(v,(int,float)): x.inputs[k].default_value=v
        elif isinstance(v,tuple): x.inputs[k].default_value=(*v,1)
        else: L(v,x.inputs[k])
    return x.outputs[2]
def ramp(v,a,bb): x=t.nodes.new('ShaderNodeValToRGB'); x.color_ramp.elements[0].position=a; x.color_ramp.elements[1].position=bb; L(v,x.inputs[0]); return x.outputs[0]
tc=t.nodes.new('ShaderNodeTexCoord')
def tex(n,s,data=False): mp=t.nodes.new('ShaderNodeMapping'); mp.inputs[3].default_value=(s,)*3; L(tc.outputs['Object'],mp.inputs[0]); return img(t,f'{S}/textures/{n}/{n}_diff_1k.jpg',data,1,mp.outputs[0]).outputs[0]
no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=.06; no.inputs['Detail'].default_value=8; L(tc.outputs['Object'],no.inputs[0])
ge=t.nodes.new('ShaderNodeNewGeometry'); sp=t.nodes.new('ShaderNodeSeparateXYZ'); L(ge.outputs['Normal'],sp.inputs[0])
grass=mix(1.,tex('leafy_grass',.10),mix(ramp(no.outputs[0],.35,.65),(.62,.92,.36),(1.0,1.12,.50)),'MULTIPLY'); dry=mix(1.,tex('dirt_aerial_03',.06),(1.15,1.08,.95),'MULTIPLY'); rock=mix(1.,tex('rock_wall_08',.07),(1.12,1.10,1.12),'MULTIPLY')
c=mix(attr('north'),grass,dry); c=mix(ramp(sp.outputs[2],.66,.88),rock,c); c=mix(attr('snow'),c,(.86,.90,.98)); c=mix(attr('road'),c,mix(1.,tex('park_dirt',.16),(2.3,2.0,1.55),'MULTIPLY')); L(c,b.inputs['Base Color']); b.inputs['Roughness'].default_value=.95; bp=t.nodes.new('ShaderNodeBump'); bp.inputs['Distance'].default_value=.35; L(tex('rock_wall_08',.12,True),bp.inputs['Height']); L(bp.outputs[0],b.inputs['Normal'])
land=mesh('land',np.c_[p,z],F,m); n1=fbm(p[:,0],p[:,1],31,5,.04)
for k,v in(('road',np.maximum(road*.92,yard*.62)),('north',np.clip((p[:,1]-24+n1*55)/34,0,1)),('snow',np.clip((z-9.5+n1*4)/2.2,0,1)*np.clip((p[:,1]-5)/40,0,1))): land.data.attributes.new(k,'FLOAT','POINT').data.foreach_set('value',v.astype('f4'))
wm,t,b=new('water'); b.inputs['Base Color'].default_value=(.030,.105,.13,1); b.inputs['Roughness'].default_value=.12; nn=t.nodes.new('ShaderNodeTexNoise'); nn.inputs['Scale'].default_value=1.4; bb=t.nodes.new('ShaderNodeBump'); bb.inputs['Strength'].default_value=.25; t.links.new(nn.outputs[0],bb.inputs['Height']); t.links.new(bb.outputs[0],b.inputs['Normal']); mesh('water',[(-70,-120,-1.05),(70,-120,-1.05),(70,120,-1.05),(-70,120,-1.05)],[(0,1,2,3)],wm)
P=[]
for i,cc in enumerate([(.045,.085,.026),(.060,.105,.030),(.085,.115,.030),(.035,.070,.030)]):
    pm,t,b=new(f'pine{i}'); b.inputs['Base Color'].default_value=(*cc,1); b.inputs['Roughness'].default_value=.9; o=mesh(f'pine{i}',*pine(i),pm,False); o.location=(0,-900,0); P.append(o)
q=np.c_[rng.uniform(-57,57,60000),rng.uniform(-108,110,60000)]; w=fbm(q[:,0],q[:,1],44,5,.045)+np.clip((np.abs(q[:,0])-22)/60,0,.3); z,dw,dt,dr=ground(q); ok=(w>.02+.10*np.clip((q[:,1]+20)/90,0,1))&(dw>1.7)&(dt+fbm(q[:,0],q[:,1],78,4,.12)*5>6.6)&(dr>3.2)&(z<8.5+rng.random(len(q))*2); q=q[ok][:9000]; z=z[ok][:9000]; print('trees',len(q))
for (x,y),h in zip(q,z): inst(P[rng.integers(4)],(x,y,h-.1),rng.random()*6.3,1.9+rng.random()*1.5)
light(5.6,.62); camera(MW); shoot(OUT+'/war_map.png',1500,2185,PCT,SPP,.25)
