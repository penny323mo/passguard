"""A sheaf of corn for the strategy mode's store. blender -b --factory-startup --python wheat.py -- <units dir> <out dir>"""
import sys,os; D=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,D)
s_=open(D+'/ways.py').read(); exec(s_[s_.index('src_='):s_.index('def arrow')])
import random; R_=random.Random(9); wipe(); bark,cut_,cord,iron=mats(); st=plain('st',(.50,.28,.05),.6); ea=plain('ea',(.72,.35,.035),.5)
def grainof(p,d,s,m): # one plump seed
    q=d.to_track_quat('Z','Y'); V=[];n=8;K=6
    for j in range(K+1): t=j/K; r=s*.42*math.sin(math.pi*min(1,t*.96+.02))**.8; V+=[tuple(p+q@Vector((r*math.cos(i*math.tau/n),r*math.sin(i*math.tau/n),s*1.5*t))) for i in range(n)]
    return V,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(K) for i in range(n)]
GV=[];GF=[];SV=[];SF=[]
def put(V,F,A,B): o=len(A); A+=V; B+=[tuple(i+o for i in f) for f in F]
for k in range(74):
    a=R_.random()*math.tau; q=math.sqrt(R_.random()); foot=Vector((math.cos(a)*q*.24,math.sin(a)*q*.18,-.62)); waist=Vector((math.cos(a)*q*.125,math.sin(a)*q*.10,-.16)); top=Vector((math.cos(a)*q*.50,math.sin(a)*q*.32,.30+.16*R_.random()-.16*q)); out=(top-waist).normalized()
    for p,r in((foot,waist),(waist,top)): v,f=pole(tuple(p),tuple(r),.0105,6,.002,.002); put([tuple(x) for x in v],f,SV,SF)
    side=out.orthogonal().normalized()
    for j in range(9):
        for h in range(3): d=side.copy(); d.rotate(__import__('mathutils').Quaternion(out,h*2.094+j*.9)); put(*grainof(top+out*(.034*j)+d*.012,(out+d*.55).normalized(),.050*(1-.045*j),0),GV,GF)
mesh('s',SV,SF,st); mesh('g',GV,GF,ea)
for z in(-.19,-.155,-.12): bpy.ops.mesh.primitive_torus_add(major_radius=.142,minor_radius=.021,location=(0,0,z)); o=bpy.context.object; o.scale=(1.06,.88,1); o.data.materials.append(cord); [setattr(p,'use_smooth',True) for p in o.data.polygons]
stage((-.6,-4.4,1.0),(.0,0,.0),21.5,1.15,1.2); shoot(f'{OUT}/res_food.png',512,512,100,96,1.,True); print('DONE')
