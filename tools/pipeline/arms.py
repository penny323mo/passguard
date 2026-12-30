"""Chain link and throwing axe of the riverman. blender -b --factory-startup --python arms.py -- <any dir> <out dir>
Helpers and part names are those of sources.py."""
import os,sys; D1=os.path.dirname(os.path.abspath(__file__)); s1=open(D1+'/sources.py').read(); exec(s1[:s1.index('def sheaf')])
def link(): # lies along y, which the game turns to its own -z
    P=NEW('iron'); n=14; pts=[]
    for i in range(n+1): a=i*math.tau/n; pts.append((.034*math.cos(a),.072*math.sin(a),0))
    P['iron'].add(*tube(pts,.0135,6)); return P
def axe():
    P=NEW('wood','iron','rope'); P['wood'].add(*tube([(0,-.36,0),(0,0,.004),(0,.36,0)],.020,8))
    for s in(-1,1): # a broad bit on either side of the haft
        E=[(.02,.17),(.10,.13),(.19,.06),(.235,.24),(.19,.40),(.10,.32),(.02,.29)]; m=len(E); T=[.030,.022,.006,.004,.006,.022,.030]
        V=[(s*x,y,t) for (x,y),t in zip(E,T)]+[(s*x,y,-t) for (x,y),t in zip(E,T)]; F=[tuple(range(m)),tuple(range(2*m-1,m-1,-1))]+[(i,i+m,(i+1)%m+m,(i+1)%m) for i in range(m)]
        P['iron'].add(V,F if s>0 else [f[::-1] for f in F],at(0,0,0))
    P['iron'].add(*tube([(0,.36,0),(0,.42,0)],.026,8)); P['rope'].add(*tube([(0,-.34,0),(0,-.16,0)],.027,8)); return P
tail=s0[s0.index('for name,make in'):].replace("(('tower',tower),('market',market),('foundry',foundry),('drill',drill))","(('link',link),('axe',axe))").replace('mark_{name}','{name}'); exec(tail)
