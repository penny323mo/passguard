"""The ground of a cell: a planked stand, a spring, broken stone. Painted for the battle camera's angle. blender -b --factory-startup --python soils.py -- <units dir> <out dir>"""
import sys,os; D=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,D)
src_=open(D+'/works.py').read(); exec(src_[src_.index('import rt'):src_.index('def coil')]); exec(src_[src_.index('def mats'):src_.index('g=np.random.default_rng(21); wipe(); bark')])
g=np.random.default_rng(5)
def box(c,s,yaw=0.,rough=.0):
    V=[]; q,r=math.cos(yaw),math.sin(yaw); b=min(.22*min(s),.02)
    for z,k in((-1,0),(1-b/s[2]*2,0),(1,b)):
        for x,y in((-1,-1),(1,-1),(1,1),(-1,1)):
            X=x*(s[0]/2-k)+g.normal()*rough; Y=y*(s[1]/2-k)+g.normal()*rough; V.append((c[0]+X*q-Y*r,c[1]+X*r+Y*q,c[2]+z*s[2]/2+g.normal()*rough*.5))
    return V,[(3,2,1,0),(8,9,10,11)]+[(j*4+i,j*4+(i+1)%4,(j+1)*4+(i+1)%4,(j+1)*4+i) for j in range(2) for i in range(4)]
def add(name,l,m):
    V=[];F=[]
    for v,f in l: o=len(V); V+=v; F+=[tuple(i+o for i in q) for q in f]
    return mesh(name,V,F,m)
def flat(name,wide,sun):
    c=sc.camera; c.data.type='ORTHO'; c.data.ortho_scale=wide; a=math.radians(55); c.location=(0,-6*math.cos(a),6*math.sin(a)); c.rotation_euler=(math.radians(35),0,0); shoot(f'{OUT}/{name}.png',384,384,100,96,sun,True)
def stone(t=(.95,.90,.82)): return surface('stone','rock_wall_08',1.4,t,1.)
# a stand of planks on logs, its near side open to view
wipe(); bark,cut_,cord,iron=mats(); plank=[]; logs=[]
for i in range(8): plank.append(box((-.415+i*.1186,g.normal()*.008,.15+g.normal()*.004),(.109,.90+g.normal()*.02,.035),g.normal()*.012,.0015))
for y in(-.40,0,.40): logs.append(pole((-.49,y,.07),(.49,y,.07),.058,18,.01))
for x in(-.46,.46): logs.append(pole((x,-.45,.0),(x,-.45,.25),.032,16,.05)); logs.append(pole((x,.45,.0),(x,.45,.25),.032,16,.05))
add('p',plank,surface('plank','brown_leather',6.,(.62,.80,.78),1.6)); add('l',logs,bark); mesh('d',[(-.47,-.42,.004),(.47,-.42,.004),(.47,.44,.004),(-.47,.44,.004)],[(0,1,2,3)],plain('dark',(.012,.010,.008),1.))
stage((-.4,-3.6,3.1),(0,.0,.05),23,.9); flat('soil_hill',1.2,1.0)
# a spring led round a paved floor
wipe(); st=stone(); l=[]
for r,n,w,h in((.17,7,.20,.05),(.31,14,.085,.055),(.475,26,.07,.10)):
    for i in range(n): a=(i+.5*g.random()*.3)*math.tau/n; l.append(box((r*math.cos(a),r*math.sin(a),h/2),(w,r*math.tau/n*.93,h),a,.003))
l.append(box((0,0,.025),(.14,.14,.05),.4,.004)); add('s',l,st); n=96
wm=plain('water',(.02,.16,.19),.05); wm.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value=(.02,.30,.36,1); wm.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=.22
mesh('w',[(r*math.cos(i*math.tau/n),r*math.sin(i*math.tau/n),.045+.004*math.sin(9*i*math.tau/n+r*40)) for r in(.35,.445) for i in range(n)],[(i,(i+1)%n,n+(i+1)%n,n+i)[::-1] for i in range(n)],wm)
stage((-.4,-3.6,3.1),(0,.0,.05),23,.9); flat('soil_well',1.2,1.0)
# a wall that fell here
wipe(); l=[]
for k in range(120):
    x,y=g.uniform(-.45,.45,2); s=.04+.10*g.random()**2.2; l.append(box((x,y,s*.28),(s*1.3,s,s*(.5+.4*g.random())),g.random()*3.1,s*.09))
add('s',l,stone((.86,.80,.74))); stage((-.4,-3.6,3.1),(0,.0,.05),23,.9); flat('soil_rubble',1.2,1.0); print('DONE')
