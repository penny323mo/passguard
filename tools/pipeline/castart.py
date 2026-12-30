"""Cards, foes and commanders, path traced from the game's own soldiers. blender -b --factory-startup --python castart.py -- <built soldiers dir> <out dir> [only] [samples]"""
import os,sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); A0=sys.argv[sys.argv.index('--')+1:]; ONLY=A0[2] if len(A0)>2 else ''; SP=int(A0[3]) if len(A0)>3 else 96; sys.argv=sys.argv[:sys.argv.index('--')+1]+A0[:2]; from rt import *; import heads as HD
AIR[0]=False; PI=math.pi; SC=dict(archer=.56,guard=.56,lancer=.56,light=.56,peasant=.56,axe=.585,giant=.93,general=.86) # as in data/balance.json
# name, size, [unit, x, depth, yaw, clip, frame], eye, target, fov, wearing blue
J=[('card_hero',512,512,[('archer',0,0,2.5,'attack',12)],(0,1.05,3.2),(.10,.62),21.5,1),
('card_archer',512,512,[('archer',-.42,.10,2.6,'attack',13),('archer',.42,.10,2.6,'attack',11),('archer',0,.42,2.6,'attack',12)],(0,1.25,3.6),(.10,.50),21,1),
('card_guard',512,512,[('guard',-.40,.12,2.9,'brace',9),('guard',.40,.12,2.9,'brace',20),('guard',0,.42,2.9,'brace',14)],(.3,1.2,3.4),(0,.50),20.5,1),
('card_cavalry',512,512,[('lancer',.06,0,2.45,'gallop',5)],(0,1.3,4.4),(.10,.62),19,1),
('foe_light',384,384,[('light',0,0,2.6,'attack',6)],(0,.95,3),(.10,.56),19.5,0),('foe_axe',384,384,[('axe',0,0,2.7,'attack',7)],(0,.95,3),(0,.60),20,0),
('foe_giant',384,384,[('giant',0,0,2.7,'attack',18)],(0,1.5,4.6),(0,.98),23,0),('foe_general',384,384,[('general',0,0,2.6,'idle',0)],(0,1.4,4.4),(0,.98),22.5,0),
('card_light',512,512,[('light',-.42,.10,2.6,'attack',6),('light',.42,.10,2.6,'attack',8),('light',0,.42,2.6,'attack',7)],(0,1.25,3.6),(.10,.50),21,1),
('card_peasant',512,512,[('peasant',0,0,2.55,'attack',3)],(0,1.05,3),(-.02,.66),15.5,1),
('card_axe',512,512,[('axe',0,0,2.7,'attack',7)],(0,.95,3),(0,.60),21,1),('card_giant',512,512,[('giant',0,0,2.7,'attack',18)],(0,1.5,4.6),(0,.98),23,1),('card_general',512,512,[('general',0,0,2.6,'idle',0)],(0,1.4,4.4),(0,.98),22.5,1),
('red_archer',384,384,[('archer',0,0,2.6,'attack',13)],(0,.95,3),(.10,.56),20,0),('red_guard',384,384,[('guard',0,0,2.9,'brace',9)],(.3,.95,3),(0,.54),20,0),('red_hero',384,384,[('archer',0,0,2.5,'attack',12)],(0,1.05,3.2),(.10,.62),21.5,0),
('lead_huo',512,640,[('general',0,0,2.75,'idle',0)],(0,1.45,4.0),(0,1.16),17.5,1),('lead_su',512,640,[('archer',0,0,2.5,'attack',12)],(0,1.0,3.0),(.05,.78),17,1),('lead_yue',512,640,[('giant',0,0,2.8,'idle',6)],(0,1.6,4.2),(0,1.18),19,1),('lead_cang',512,640,[('axe',0,0,2.55,'attack',7)],(0,1.0,3.0),(0,.80),17.5,1),
('foe_fire',384,384,[('axe',0,0,2.55,'attack',9)],(0,1.05,3.0),(0,.80),19.5,0),('foe_frost',384,384,[('general',0,0,3.4,'attack',10)],(0,1.4,4.4),(0,1.05),21,0),('foe_thunder',384,384,[('giant',0,0,2.8,'attack',8)],(0,1.6,4.6),(0,1.10),23,0)]
for n,w,h,U_,eye,tg,fov,blue in J:
    if ONLY and not n.startswith(ONLY): continue
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    for u,x,d,yaw,clip,f in U_:
        o=soldier(u,0,clip,f,bool(blue)); sc_=.68 if n in('card_hero','red_hero','lead_su','lead_cang','foe_fire') else SC[u]
        def stand(o,x=x,d=d,yaw=yaw,sc_=sc_): o.location=(-x,-d,0); o.rotation_euler=(0,0,yaw-PI); o.scale=(sc_,)*3
        stand(o)
        if 1:
            HD.behead(o,u); few=len(U_)>1; HD.head(u,HD.bones(u,clip,f),stand,beard=dict(general='full',giant='full',axe='full',light='short',guard='short',lancer='short',peasant='short').get(u,''),brow=dict(archer=.7,general=1.5,axe=1.3).get(u,1.),lod=.5 if few else 1.)
        m=o.modifiers.new('w','WELD'); m.merge_threshold=.0006; m=o.modifiers.new('s','SUBSURF'); m.levels=m.render_levels=1
    big=1.7 if eye[1]>1.35 else 1.
    def area(at,to,size,e,c):
        l=bpy.data.objects.new('a',bpy.data.lights.new('a','AREA')); l.data.size=size; l.data.energy=e*big**2; l.data.color=c; l.location=at; l.rotation_euler=(Vector(at)-Vector(to)).to_track_quat('Z','Y').to_euler(); col.objects.link(l)
    mid=(0,0,.6*big); area((-1.9*big,-2.3*big,2.5*big),mid,.7,120,(1,.88,.72)); area((1.7*big,1.9*big,1.9*big),mid,.6,190,(1,.62,.34)); area((-1.9*big,1.8*big,1.5*big),mid,.8,110,(.42,.62,1)); area((2.6*big,-2.4*big,.8*big),mid,2.5,26,(.55,.68,1))
    wd=bpy.data.worlds.get('w') or bpy.data.worlds.new('w'); sc.world=wd; wd.use_nodes=True; b=wd.node_tree.nodes['Background']; b.inputs[0].default_value=(.50,.60,.80,1); b.inputs[1].default_value=.30
    c=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); col.objects.link(c); sc.camera=c; c.location=(-eye[0],-eye[2],eye[1]); c.rotation_euler=(c.location-Vector((-tg[0],0,tg[1]))).to_track_quat('Z','Y').to_euler(); c.data.sensor_fit='VERTICAL'; c.data.angle=math.radians(fov); shoot(f'{OUT}/{n}.png',w,h,100,SP,.35,True)
