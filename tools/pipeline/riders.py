"""The captains in the saddle: the war horse of horse.py under the captains of officers.py. blender -b --factory-startup --python riders.py -- <name> <outdir> [sheet.png]
All share one way of moving (ride): the weapon upright at rest, slanted forward at the gallop, and swung down past the horse's shoulder."""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import horse as HO, officers as O, units as U
from officers import *
HIDE=lambda c,**k:dict(HO.COAT,col=c,**k); HAIRS=lambda c:dict(HO.MANE,col=c)
# who -> the hide of his horse, its mane, the cloths upon it
RIDE=dict(xun=((.55,.53,.49),(.62,.60,.56),(.170,.370,.335)),tai=((.16,.085,.05),(.04,.028,.02),(.34,.110,.045)),zhong=((.36,.20,.09),(.62,.58,.50),(.46,.210,.045)),miao=((.060,.055,.060),(.02,.018,.02),(.200,.050,.210)),zhou=((.60,.56,.50),(.34,.30,.26),(.46,.050,.050)),ning=((.085,.060,.045),(.03,.025,.02),(.040,.25,.25)),yun=((.62,.61,.58),(.66,.65,.62),(.40,.46,.56)),bu=((.34,.050,.026),(.050,.018,.012),(.40,.045,.035)),yu=((.20,.10,.055),(.05,.03,.02),(.050,.190,.085)),fei=((.045,.040,.040),(.02,.018,.016),(.20,.030,.025)),
  liao=((.16,.14,.13),(.04,.035,.03),(.050,.110,.240)),he=((.24,.13,.07),(.06,.04,.025),(.36,.130,.040)),chu=((.12,.075,.045),(.03,.02,.015),(.20,.120,.045)),xiong=((.085,.060,.045),(.02,.016,.014),(.22,.090,.040)),
  cao=((.60,.52,.38),(.16,.10,.06),(.115,.050,.165)),bei=((.50,.49,.46),(.20,.18,.16),(.36,.065,.045)),dao=((.13,.10,.08),(.03,.025,.02),(.060,.080,.120)),en=((.30,.16,.08),(.07,.04,.025),(.170,.040,.130)),qiong=((.22,.12,.07),(.05,.03,.02),(.26,.060,.040)))
def clips():
    G=HO.gait; up=dict(HO.RB,ar=(-.40,-.16,-.06),pr=(-.10,-.16,1),er=(-.9,.5,-.2)); held=dict(HO.RB,sr=(4,10,0),hd=(-2,-8,0),ar=(-.42,-.20,-.08),pr=(-.28,-.62,.74),er=(-.9,.5,-.1)); HO.RB.update(up); d=HO.build_clips()
    d['gallop']=(G(.46,1.0,dict(br=.0,bl=.12,fr=.34,fl=.48),.075,6.5,held,neck=14),True,{'speed':7.})
    high=dict(up,sr=(-26,-6,-4),hd=(20,8,0),ar=(-.34,.10,.40),pr=(-.30,.70,.72),prx=(0,-.6,.8),er=(-.9,.5,.3)); down=dict(up,sr=(26,26,4),hd=(-14,-16,0),ar=(-.40,-.48,.00),pr=(-.50,-1,-.28),prx=(0,-.4,-1),er=(-.9,.3,.1)); by=dict(down,sr=(10,20,2),ar=(-.58,-.14,-.14),pr=(-1,.10,-.20),prx=(0,-1,0))
    R=HO.keyed([(0,{}),(.24,high),(.32,high),(.42,down),(.52,down),(.68,by),(1.1,up)],1.15,up); at=[]; E=lambda t,k:next((a[1]+(b[1]-a[1])*(lambda q:q*q*(3-2*q))((t-a[0])/(b[0]-a[0])) for a,b in zip(k,k[1:]) if t<=b[0]),k[-1][1])
    for f,r in enumerate(R): # the horse gathers itself and lifts its forehand as he raises the blade
        t=f/60; q=E(t,[(0,0),(.28,1),(.42,0),(2,0)]); h=E(t,[(0,0),(.28,0),(.42,1),(.55,.8),(1,0),(2,0)]); L=dict(fr=(40*q+10*h,-70*q,-36*q),fl=(20*q+12*h,-40*q,-20*q),bl=(10*q-10*h,6*q,0),br=(7*q-8*h,5*q,0)); at.append(dict(h=dict(y=.05*q-.10*h,z=.03*q-.015*h,pitch=-(10*q-3*h),legs=L,neck=-12*q+10*h,head=10*q-8*h,tail=-8*h,tail2=14*h),r=r))
    d['attack']=(at,False,{'contact':.42}); g=d['gallop'][0]; d['pass']=([dict(h=g[int(f*1.0)%len(g)]['h'],r=r) for f,r in enumerate(R)],False,{'contact':.42}); return d # the same blow, given in passing at the gallop
def run(name,out,sh=None):
    C.GEN0=dict(C.GEN); O.RIDES[0]=True; H=HO.steed()
    for q in H: q.mat='brow_iron' if q.mat=='steel' else q.mat # a dark iron on the horse's brow: a bright one looks like a skull from above
    R,M,_,_=getattr(O,name)(); O.bigger(R); HO.up_(R)
    a,b,c=RIDE[name]; P=H+R; M=dict(M,brow_iron=dict(DLEATH,col=(.085,.060,.042),rough=.8),coat=HIDE(a),mane=HAIRS(b),blue=dict(cloth(c),wearw=.5)) ; M={k:v for k,v in M.items() if any(p.mat==k for p in P)}
    print(name,'rider parts',sum(tris(p) for p in P),{p.mat for p in P}-set(M)); nb=HO.NB0+len(HO.HB); ob,W,st=finish(name,P,M,out,size=512,lod=(0,7000,2000),nb=nb); A,meta=write_anim(name,clips(),HO.solve_all,out,nb)
    if sh: sheet(ob,W,A,meta,[('idle',0),('gallop',4),('attack',9),('attack',14)],sh,cols=4,sz=520,cam=(2.3,-2.0,1.9),scale=3.3,look=(0,-.1,1.25))
if __name__=='__main__': a=sys.argv[sys.argv.index('--')+1:]; run(a[0],a[1],a[2] if len(a)>2 else None)
