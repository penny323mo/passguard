"""The cover (PG-REQ-417): the gate of passgate.py at nightfall, quiet: no host, no banners, no people; lamps in the tower and one over the gate. tools/blender.sh -b --factory-startup --python covergate.py -- <out.png> <w> <h> [samples]"""
import os,sys; D=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,D); s=open(D+'/passgate.py').read()
def r(a,b):
    global s; assert s.count(a)>=1,a; s=s.replace(a,b)
r("for x in(-5.4,4.3): banner(","for x in(): banner("); r("for x in(-22,-13.5,-9.3,8.2,12.4,21): banner(","for x in(): banner("); r("for i,x in enumerate((-7.5,-5.2,4.3,6.6)): banner(","for i,x in enumerate(()): banner("); r("('虎牢關','董呂','漢')","('','','')"); r("obj('host',V,F,iron); obj('spears',Vs,Fs,wood,smooth=False)","")
r("cr.elements[0].color=(.95,.33,.10,1)","cr.elements[0].color=(1.5,.42,.09,1)"); r("cr.elements[1].color=(.030,.035,.075,1)","cr.elements[1].color=(.006,.010,.026,1)"); r("k.color=(.62,.20,.095,1)","k.color=(.52,.125,.040,1)"); r("k.color=(.17,.085,.10,1)","k.color=(.060,.034,.050,1)")
r("sun(5.0,(math.radians(68),0,math.radians(-58)),(1,.56,.28)); sun(.9,","sun(.55,(math.radians(52),0,math.radians(38)),(.42,.58,1)); fires(); sun(.25,")
r("em.inputs[0].default_value=(.42,.17,.11,1); em.inputs[1].default_value=.45","em.inputs[0].default_value=(.62,.17,.045,1); em.inputs[1].default_value=.34")
r("cam.location=(0 if portrait else 3.,-33,3.0); cam.data.lens=47 if portrait else 38","cam.location=(0,-36,2.2); cam.data.lens=31"); r("L=Vector((0,-1,8.0 if portrait else 6.6))","L=Vector((0,-1,8.6))")
s=s.replace("def sun(","""def fires():
    R=np.random.default_rng(8)
    for x,y,z,e in((0,-7,3.0,420),(-8,6,11,1300),(8,6,11,1300)):
        l=bpy.data.objects.new('f',bpy.data.lights.new('f','POINT')); l.data.energy=e; l.data.color=(1,.34,.08); l.data.shadow_soft_size=1.2; l.location=(x,y,z); sc.collection.objects.link(l)
def sun(""",1)
r("range_(6,26,1,(.10,.075,.058),3,15,.07); range_(55,46,3,(.13,.10,.09),8,0,.035); range_(120,72,8,(.17,.13,.12),12,0,.022)","range_(14,15,1,(.022,.018,.018),3,19,.07); range_(70,27,3,(.030,.022,.022),8,0,.030); range_(130,44,8,(.040,.026,.024),12,0,.020)")
r("cr.elements.new(.16)","cr.elements.new(.15)"); r("inputs[1].default_value=1.0","inputs[1].default_value=1.25"); exec(compile(s,D+'/passgate.py','exec'))
