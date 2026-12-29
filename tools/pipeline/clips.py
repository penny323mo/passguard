"""All humanoid clips, authored for this project. Returns {name:(frames,loop,events)} per unit kind."""
import numpy as np
from rig import *
def loop_idle(base,dur=2.0,breath=1.2,sway=.008,fps=60):
    n=int(dur*fps); o=[]
    for f in range(n):
        w=2*np.pi*f/n; c=dict(base); c['hp']=np.array(base.get('hp',BASE['hp']))+[sway*np.sin(w),0,.005*np.sin(w*2)-.004]
        c['sr']=np.array(base.get('sr',BASE['sr']))+[0,breath*np.sin(2*w),0]; c['hd']=np.array(base.get('hd',(0,0,0)))+[4*np.sin(w+.6),0,0]; o.append(c)
    return o
def deaths(base):
    b=dict(base)
    back=keyed([(0,{}),(.12,dict(sr=(8,-22,4),hd=(0,-25,0),hp=(0,.05,-.05))),
      (.42,dict(hp=(.02,.10,-.22),rr=(6,-30,4),root=(0,.18,-.03),fr=(-.17,-.10,.02),fl=(.17,.10,0),ar=(-.55,-.05,.05),al=(.52,-.12,.12))),
      (.74,dict(rr=(10,-84,8),root=(.02,.42,-.72),hp=(0,.02,-.06),sr=(4,-4,3),hd=(8,-6,0),fr=(-.20,-.12,.05),fl=(.22,.02,.02),ar=(-.62,.06,.16),al=(.58,.0,.20),pr=(-1,-.2,.05),pl=(1,.1,.1))),
      (.84,dict(rr=(10,-80,8),root=(.02,.43,-.70))),(.98,dict(rr=(10,-87,8),root=(.02,.44,-.745),hd=(14,4,0)))],1.0,b)
    fwd=keyed([(0,{}),(.14,dict(sr=(-10,24,-6),hd=(0,22,0),hp=(0,-.03,-.10))),
      (.44,dict(hp=(0,-.04,-.42),hr=(-6,12,0),sr=(-14,34,-8),hd=(0,28,0),fr=(-.17,.20,.05),fl=(.16,.16,.05),fpr=(50,0),fpl=(48,0),ar=(-.34,-.28,-.36),al=(.36,-.30,-.30))),
      (.80,dict(rr=(-14,82,-6),root=(-.03,-.50,-.70),hp=(0,-.02,-.05),hr=(0,0,0),sr=(-6,4,-4),hd=(26,-6,0),fr=(-.18,.10,.03),fl=(.20,.0,.03),fpr=(40,0),fpl=(42,0),ar=(-.45,-.10,.24),al=(.52,-.06,.10),pr=(-.9,-.6,.0),pl=(.9,-.5,.05))),
      (.98,dict(rr=(-14,86,-6),root=(-.03,-.51,-.735)))],1.0,b)
    side=keyed([(0,{}),(.10,dict(sr=(24,-6,14),hd=(18,-8,10),hp=(.04,.02,-.05))),
      (.40,dict(rr=(20,-8,38),root=(.20,.05,-.12),hp=(0,0,-.16),fr=(-.10,-.05,.04),ar=(-.40,-.25,.12),al=(.50,-.15,-.10))),
      (.76,dict(rr=(26,-14,84),root=(.42,.08,-.66),hp=(0,0,-.10),sr=(10,14,8),hd=(8,8,12),fr=(-.12,-.22,.04),fl=(.14,.06,.0),ar=(-.20,-.42,.0),al=(.42,-.34,.02),pr=(-.2,-1,.1),pl=(.3,-1,.0))),
      (.98,dict(rr=(26,-14,88),root=(.42,.08,-.69)))],1.0,b)
    return {'death_a':(back,False,{}),'death_b':(fwd,False,{}),'death_c':(side,False,{})}
def hit(base):
    sr=np.array(base.get('sr',BASE['sr']),float); hp=np.array(base.get('hp',BASE['hp']),float)
    return {'hit':(keyed([(0,{}),(.07,dict(sr=sr+[14,-20,5],hd=(-10,-16,0),hp=hp+[.01,.07,-.03])),(.20,dict(sr=sr+[6,-6,2],hd=(-3,-4,0),hp=hp+[0,.03,-.02])),(.36,dict(sr=sr,hd=(0,0,0),hp=hp))],.36,base),False,{})}
def lifted(base):
    n=48; o=[]
    for f in range(n):
        w=2*np.pi*f/n; c=dict(base); c['fr']=(-.13,.12+.05*np.sin(w),.16+.02*np.cos(w)); c['fl']=(.13,.02-.05*np.sin(w),.13-.02*np.cos(w)); c['fpr']=(38,0); c['fpl']=(30,0)
        c['hp']=(0,.0,.12); c['sr']=np.array(base.get('sr',BASE['sr']))+[0,8+2*np.sin(w),0]; o.append(c)
    return {'lift':(o,True,{})}
def common(base,speed,period,**kw):
    d={'idle':(loop_idle(base),True,{}),'walk':(walk(speed,period,base,**kw),True,{'speed':speed})}; d.update(deaths(base)); d.update(hit(base)); d.update(lifted(base)); return d

# ---- archer: bow in the left hand, side-on stance when drawing. Bow prop: +Z up the stave, +X toward the archer's string side.
ARCH=dict(hp=(0,.0,-.045),hr=(-18,0,0),sr=(-14,3,0),hd=(26,0,0),fr=(-.13,.17,0),fl=(.13,-.10,0),fpr=(0,-38),fpl=(0,-6),
          al=(.26,-.24,-.26),ar=(-.24,-.18,-.30),pl=(.25,-.35,1),plx=(0,1,0),asc=(0,0,0),pr=(0,-.3,1))
def archer(speed):
    d=common(ARCH,speed,.98,arm=.05); up=dict(al=(.42,-.40,.20),pl=(.06,.10,1),plx=(.12,1,-.05),el=(.6,.2,-.6))
    full=dict(hr=(-46,0,0),sr=(-30,-2,0),hd=(70,2,0),al=(.44,-.42,.215),ar=(.0,-.10,.22),er=(-.9,.55,.35))
    k=[(0,dict(asc=(0,0,0))),(.10,dict(ar=(-.16,.13,.12),asc=(0,0,0))),                       # reach to the quiver
       (.24,dict(up,ar=(.30,-.34,.18),hr=(-40,0,0),sr=(-24,2,0),hd=(60,0,0),asc=(0,0,0),st=(0,0,0),aw=(0,0,0))),
       (.26,dict(asc=(1,0,0))),
       (.40,dict(full,st=(.38,0,0),aw=(.38,0,0),al=(.44,-.42,.225))),(.45,dict(full,st=(.40,0,0),aw=(.40,0,0),asc=(1,0,0))),
       (.467,dict(st=(-.03,0,0),aw=(.40,0,0),asc=(0,0,0),ar=(-.03,-.05,.23))),(.50,dict(st=(.02,0,0),ar=(-.10,.02,.22),al=(.45,-.44,.20))),
       (.54,dict(st=(0,0,0))),(.70,dict(up,hr=(-36,0,0),sr=(-20,2,0),hd=(52,0,0),ar=(-.20,.0,.06))),
       (1.0,dict(ARCH,st=(0,0,0),aw=(0,0,0),asc=(0,0,0)))]
    d['attack']=(keyed(k,1.0,ARCH),False,{'release':.45}); return d

# ---- shield guard: big shield on the left arm, sword right. Shield prop: +Z up, +X out of the face (forward).
GUARD=dict(hp=(0,-.01,-.10),hr=(14,3,0),sr=(6,9,0),hd=(-16,-4,0),fr=(-.17,.18,0),fl=(.13,-.15,0),fpr=(0,-24),fpl=(0,4),
           al=(.13,-.36,-.10),el=(.9,-.1,-.6),pl=(0,-.10,1),plx=(-.12,-1,0),ar=(-.36,-.10,-.16),pr=(.05,-.75,.7),prx=(1,0,0))
def guard(speed):
    b=dict(GUARD,hp=(0,0,-.05),fr=(-.14,.03,0),fl=(.14,.03,0),sr=(2,4,0),hr=(4,0,0)); d=common(b,speed,1.0,arm=.03)
    d['brace']=(loop_idle(GUARD,1.6,1.0,.006),True,{})
    d['attack']=(keyed([(0,{}),(.18,dict(ar=(-.42,.10,.08),pr=(-.25,.35,1),sr=(-12,2,0),hp=(0,.03,-.09),al=(.16,-.34,-.08))),
        (.30,dict(ar=(-.20,-.50,.02),pr=(.12,-1,.05),sr=(22,16,0),hp=(0,-.08,-.12),al=(.22,-.28,-.12))),
        (.40,dict(ar=(.02,-.44,-.20),pr=(.55,-.9,-.25),sr=(26,15,0))),(.72,dict(GUARD))],.80,GUARD),False,{'contact':.30})
    d['block']=(keyed([(0,{}),(.05,dict(al=(.10,-.25,-.02),hp=(0,.07,-.13),sr=(8,-3,0),hd=(-14,8,0),pl=(0,.08,1))),(.20,dict(al=(.13,-.37,-.10),hp=(0,-.015,-.10),sr=(6,10,0),pl=(0,-.12,1))),(.32,dict(GUARD))],.34,GUARD),False,{})
    return d

# ---- light infantry: spear in both hands
LIGHT=dict(hp=(0,0,-.05),hr=(-10,2,0),sr=(-6,6,0),hd=(14,-3,0),fr=(-.14,.12,0),fl=(.13,-.09,0),fpr=(0,-22),fpl=(0,0),
           ar=(-.26,.02,-.30),al=(.10,-.40,-.16),pr=(.12,-1,.42),prx=(1,0,0),er=(-.8,.7,-.1),el=(.8,-.1,-.6))
def light(speed):
    d=common(dict(LIGHT,fr=(-.13,.03,0),fl=(.13,.03,0)),speed,.96,arm=.03)
    d['attack']=(keyed([(0,{}),(.22,dict(ar=(-.30,.20,-.18),al=(.06,-.30,-.10),pr=(.10,-1,.16),sr=(-20,2,0),hp=(0,.07,-.07))),
        (.36,dict(ar=(-.12,-.30,-.14),al=(.16,-.52,-.08),pr=(.03,-1,.03),sr=(16,16,0),hp=(0,-.13,-.12),fl=(.13,-.24,0))),
        (.46,dict(ar=(-.14,-.26,-.15),hp=(0,-.12,-.12))),(.86,dict(LIGHT))],.95,LIGHT),False,{'contact':.36}); return d

# ---- axeman: an axe in each hand
AXE=dict(hp=(0,-.01,-.09),hr=(0,5,0),sr=(0,14,0),hd=(0,-12,0),fr=(-.19,.10,0),fl=(.18,-.07,0),fpr=(0,-20),fpl=(0,16),
         ar=(-.37,-.22,-.24),al=(.37,-.22,-.24),pr=(-.18,-.75,.7),pl=(.18,-.75,.7),prx=(0,-1,-.6),plx=(0,-1,-.6))
def axe(speed):
    d=common(dict(AXE,fr=(-.16,.03,0),fl=(.16,.03,0)),speed,.92,arm=.13,lean=7,bob=.03,sway=.035)
    d['attack']=(keyed([(0,{}),(.26,dict(ar=(-.34,.06,.34),pr=(-.10,.75,.65),prx=(0,-.6,.8),sr=(-22,-8,-4),hp=(0,.05,-.06),al=(.32,-.30,-.10))),
        (.345,dict(ar=(-.24,-.30,.20),pr=(.10,-.25,1.05),prx=(0,-1,-.1))),
        (.42,dict(ar=(-.06,-.52,-.16),pr=(.35,-1,-.35),prx=(0,-.4,-1),sr=(20,30,4),hp=(0,-.12,-.17),al=(.36,.04,.26),pl=(.12,.75,.65),plx=(0,-.6,.8))),
        (.55,dict(al=(.24,-.30,.16),pl=(-.10,-.25,1.05),plx=(0,-1,-.1))),
        (.66,dict(al=(.04,-.50,-.18),pl=(-.35,-1,-.35),plx=(0,-.4,-1),sr=(-20,30,-4),ar=(-.34,-.18,-.26),hp=(0,-.13,-.17))),(1.0,dict(AXE))],1.1,AXE),False,{'contact':.42}); return d

# ---- giant: cleaver right, round shield left
GIANT=dict(hp=(0,0,-.10),hr=(0,6,0),sr=(0,16,0),hd=(0,-16,0),fr=(-.22,.08,0),fl=(.22,-.05,0),fpr=(0,-22),fpl=(0,22),
           ar=(-.44,-.18,-.30),pr=(-.10,-.85,.35),prx=(0,-.5,-1),al=(.42,-.24,-.20),pl=(0,-.1,1),plx=(.65,-1,0))
def giant(speed):
    d=common(dict(GIANT,fr=(-.2,.03,0),fl=(.2,.03,0)),speed,1.25,arm=.10,lean=6,bob=.035,sway=.06,width=.17,lift=.12)
    d['attack']=(keyed([(0,{}),(.55,dict(ar=(-.34,.10,.46),pr=(-.05,.9,.4),prx=(0,-.4,.9),sr=(-24,-16,-4),hp=(0,.08,-.05))),(.68,dict(ar=(-.32,.12,.48))),
        (.74,dict(ar=(-.22,-.34,.30),pr=(.05,-.15,1.1),prx=(0,-1,.1))),
        (.80,dict(ar=(-.06,-.60,-.30),pr=(.15,-1,-.45),prx=(0,-.4,-1),sr=(16,42,0),hp=(0,-.16,-.26),fl=(.22,-.22,0))),(1.10,dict(ar=(-.06,-.58,-.32),hp=(0,-.15,-.27))),(1.75,dict(GIANT))],1.8,GIANT),False,{'contact':.80}); return d

# ---- villager: walks with the mattock on the shoulder, and swings it overhead with both hands
PEAS=dict(hp=(0,0,-.05),hr=(-4,2,0),sr=(-2,8,0),hd=(4,-4,0),fr=(-.15,.10,0),fl=(.15,-.10,0),fpr=(0,-20),fpl=(0,10),ar=(-.16,-.30,-.26),al=(.12,-.40,-.12),pr=(.45,-.45,.75),prx=(0,-1,-.4),er=(-.8,.5,-.3),el=(.8,-.1,-.6))
def peasant(speed):
    d=common(dict(PEAS,fr=(-.13,.03,0),fl=(.13,.03,0),ar=(-.17,-.26,-.10),pr=(-.10,.62,.75),prx=(0,-.7,.7),al=(.24,-.10,-.42),el=(.7,.5,-.2)),speed,.98,arm=.03,lean=3)
    d['attack']=(keyed([(0,{}),(.34,dict(ar=(-.14,-.14,.34),al=(.04,-.22,.24),pr=(.0,.72,.70),prx=(0,-.7,.7),sr=(-6,-16,0),hd=(2,8,0),hp=(0,.05,-.03))),(.42,dict(ar=(-.13,-.12,.36),al=(.04,-.20,.26))),
        (.50,dict(ar=(-.12,-.42,.16),al=(.05,-.44,.10),pr=(.05,-.45,.9),prx=(0,-.9,-.45),sr=(2,10,0),hp=(0,-.05,-.09))),
        (.56,dict(ar=(-.10,-.46,-.24),al=(.07,-.42,-.18),pr=(.06,-1,-.42),prx=(0,.4,-1),sr=(6,38,0),hd=(0,-14,0),hp=(0,-.10,-.20))),(.72,dict(ar=(-.10,-.45,-.26),hp=(0,-.09,-.20))),(1.1,dict(PEAS))],1.15,PEAS),False,{'contact':.56}); return d

# ---- general: long glaive held in both hands, slow and heavy, sweeps a wide arc
GEN=dict(hp=(0,0,-.07),hr=(0,8,0),sr=(-2,12,0),hd=(2,-12,0),fr=(-.19,.10,0),fl=(.19,-.08,0),fpr=(0,-24),fpl=(0,14),
         ar=(-.34,-.12,-.26),al=(.12,-.40,-.10),pr=(.35,-.35,1),prx=(0,-1,-.3),er=(-.9,.5,-.1),el=(.8,-.1,-.6))
def general(speed):
    d=common(dict(GEN,fr=(-.17,.03,0),fl=(.17,.03,0)),speed,1.15,arm=.03,lean=4,bob=.03,sway=.04,width=.16)
    d['attack']=(keyed([(0,{}),(.45,dict(ar=(-.46,.14,.02),al=(-.12,-.34,.00),pr=(-1,.35,.28),prx=(0,-.6,-1),sr=(-6,-52,0),hr=(0,-16,0),hp=(-.03,.06,-.12),hd=(4,38,0))),(.74,dict(ar=(-.48,.16,.04),al=(-.14,-.32,.02),pr=(-1,.42,.26),prx=(0,-.6,-1),sr=(-6,-60,0),hr=(0,-18,0),hp=(-.03,.07,-.13),hd=(4,44,0))),
        (.90,dict(ar=(-.16,-.50,-.12),al=(.16,-.44,-.10),pr=(-.05,-1,.02),prx=(-1,0,0),sr=(12,10,0),hr=(0,8,0),hp=(0,-.12,-.17),hd=(4,-6,0),fl=(.20,-.20,0))),
        (1.04,dict(ar=(.12,-.42,-.10),al=(.44,-.16,-.06),pr=(1,-.35,.12),prx=(0,1,-.4),sr=(8,58,0),hr=(0,22,0),hp=(.03,-.10,-.15),hd=(2,-34,0))),(1.18,dict(ar=(.13,-.40,-.10),al=(.44,-.12,-.06),pr=(1,-.2,.15),sr=(6,62,0),hr=(0,24,0),hp=(.03,-.09,-.14))),(1.5,dict(GEN))],1.55,GEN),False,{'contact':.90}); return d

# ---- lancer (rider). Horse bounce is added by horse.py so both share one root curve.
RIDE=dict(hp=(0,0,0),hr=(0,0,0),sr=(0,6,0),hd=(0,-4,0),fr=(-.30,-.12,.42),fl=(.30,-.12,.42),fpr=(-14,-10),fpl=(-14,10),kr=(-.6,-1,.1),kl=(.6,-1,.1),
          ar=(-.33,-.10,-.20),pr=(-.05,-.35,1),prx=(1,0,0),al=(.12,-.34,-.22))
