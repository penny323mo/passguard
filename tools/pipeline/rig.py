"""Humanoid skeleton and pose solver. Blender space: metres, Z up, character faces -Y, right hand at -X."""
import numpy as np

BONES = ['hips','spine','chest','head','ua_r','la_r','ha_r','ua_l','la_l','ha_l',
         'th_r','sh_r','ft_r','th_l','sh_l','ft_l','prop_r','prop_l','string','arrow']
B = {n:i for i,n in enumerate(BONES)}
def _m(p): return np.array([-p[0],p[1],p[2]],float)
J = dict(hips=np.array([0,.01,.88]), spine=np.array([0,.015,1.00]), chest=np.array([0,.02,1.16]), head=np.array([0,.01,1.46]),
         headtop=np.array([0,-.01,1.68]))
_r = dict(sho=(-.175,.02,1.345), elb=(-.288,.005,1.105), wri=(-.385,-.07,.876), hnd=(-.422,-.108,.765),
          hip=(-.092,.0,.845), kne=(-.150,.025,.445), ank=(-.170,.055,.095), toe=(-.205,-.075,.02))
for k,v in _r.items(): J[k+'_r']=np.array(v,float); J[k+'_l']=_m(v)
HEAD = {'hips':'hips','spine':'spine','chest':'chest','head':'head'}
for s in 'rl':
    HEAD.update({'ua_'+s:'sho_'+s,'la_'+s:'elb_'+s,'ha_'+s:'wri_'+s,'th_'+s:'hip_'+s,'sh_'+s:'kne_'+s,'ft_'+s:'ank_'+s,'prop_'+s:'hnd_'+s})
HEAD['string']='hnd_l'; HEAD['arrow']='hnd_l'
TAIL = {'hips':'spine','spine':'chest','chest':'head','head':'headtop'}
for s in 'rl': TAIL.update({'ua_'+s:'elb_'+s,'la_'+s:'wri_'+s,'ha_'+s:'hnd_'+s,'th_'+s:'kne_'+s,'sh_'+s:'ank_'+s,'ft_'+s:'toe_'+s})
DEFORM = BONES[:16]

def nrm(v): v=np.asarray(v,float); return v/max(np.linalg.norm(v),1e-9)
def rx(a): c,s=np.cos(a),np.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
def ry(a): c,s=np.cos(a),np.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def rz(a): c,s=np.cos(a),np.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1]])
def eul(yaw,pitch,roll):
    """yaw>0 turns left, pitch>0 leans forward, roll>0 leans to the character's left. Degrees."""
    y,p,r=np.radians([yaw,pitch,roll]); return rz(y)@rx(p)@ry(r)
def frame(d,ref):
    """Right-handed basis whose Z axis is d; ref fixes the X-ish direction."""
    z=nrm(d); x=np.asarray(ref,float)-np.dot(ref,z)*z
    if np.linalg.norm(x)<1e-5: x=np.cross(z,[.3,.9,.1])
    x=nrm(x); return np.stack([x,np.cross(z,x),z],1)
def mat(R,p): M=np.eye(4); M[:3,:3]=R; M[:3,3]=p; return M

def ik(a,t,l1,l2,pole):
    """Two bone IK. Returns the middle joint and the reachable end."""
    d=t-a; D=np.linalg.norm(d); D2=np.clip(D,abs(l1-l2)+.004,(l1+l2)*.997); u=nrm(d)
    end=a+u*D2; c=(l1*l1+D2*D2-l2*l2)/(2*D2); h=np.sqrt(max(l1*l1-c*c,0))
    p=np.asarray(pole,float); p=nrm(p-np.dot(p,u)*u); return a+u*c+p*h,end

LEN={}
for s in 'rl':
    LEN['ua']=np.linalg.norm(J['elb_r']-J['sho_r']); LEN['la']=np.linalg.norm(J['wri_r']-J['elb_r'])
    LEN['th']=np.linalg.norm(J['kne_r']-J['hip_r']); LEN['sh']=np.linalg.norm(J['ank_r']-J['kne_r'])
GRIP=np.linalg.norm(J['hnd_r']-J['wri_r'])*.62
SIDE={'r':np.array([-1.,0,0]),'l':np.array([1.,0,0])}
REST={}
def limb(head,tail,ref): return mat(frame(np.asarray(tail)-head,ref),head)
for b in BONES:
    h=J[HEAD[b]]
    if b in('hips','spine','chest','head','prop_r','prop_l','string','arrow'): REST[b]=mat(np.eye(3),h)
    else:
        s=b[-1]
        if b[:2] in('ua','la','th','sh'): # bend normal is the reference axis
            a,m,e=(J['sho_'+s],J['elb_'+s],J['wri_'+s]) if b[:2] in('ua','la') else (J['hip_'+s],J['kne_'+s],J['ank_'+s])
            REST[b]=limb(h,J[TAIL[b]],np.cross(m-a,e-m))
        elif b[:2]=='ft': REST[b]=mat(np.eye(3),h)
        else: REST[b]=limb(h,J[TAIL[b]],[0,1,0])
IREST={b:np.linalg.inv(REST[b]) for b in BONES}

BASE=dict(hp=(0,0,-.03),hr=(0,0,0),sr=(0,2,0),hd=(0,0,0),
          fr=(-.15,.03,0),fl=(.15,.03,0),fpr=(0,0),fpl=(0,0),   # foot: ankle xy + lift ; (pitch, yaw)
          kr=(-.25,-1,0),kl=(.25,-1,0),
          ar=(-.30,-.10,-.28),al=(.30,-.10,-.28),               # grip point relative to chest joint, chest space
          er=(-.7,.6,-.5),el=(.7,.6,-.5),
          pr=(0,-.2,1),pl=(0,-.2,1),prx=(1,0,0),plx=(1,0,0),    # prop +Z axis and +X reference (world, before body yaw)
          st=(0,0,0),aw=(0,0,0),asc=(1,0,0),                   # string offset, arrow offset (bow space), arrow visible
          root=(0,0,0),rr=(0,0,0),pw=(0,0,0))                   # whole body offset and rotation (deaths); prop follow weight

def solve(ch,free=False):
    """ch: channel dict -> list of 4x4 skin matrices in Blender space."""
    c={k:np.asarray(ch.get(k,v),float) for k,v in BASE.items()}; W={}
    R0=eul(*c['rr']); O=c['root']
    Rh=eul(*c['hr']); ph=J['hips']+c['hp']; W['hips']=mat(Rh,ph)
    a=c['sr']; Rs=Rh@eul(*(a*.45)); ps=ph+Rh@(J['spine']-J['hips']); W['spine']=mat(Rs,ps)
    Rc=Rs@eul(*(a*.55)); pc=ps+Rs@(J['chest']-J['spine']); W['chest']=mat(Rc,pc)
    Rhd=Rc@eul(*c['hd']); W['head']=mat(Rhd,pc+Rc@(J['head']-J['chest']))
    for s in 'rl':
        hip=ph+Rh@(J['hip_'+s]-J['hips']); f=c['f'+s]; ank=np.array([f[0],f[1]+J['ank_r'][1]-.03,J['ank_r'][2]+f[2]])
        kn,ank=ik(hip,ank,LEN['th'],LEN['sh'],c['k'+s]); n=np.cross(kn-hip,ank-kn)
        W['th_'+s]=limb(hip,kn,n); W['sh_'+s]=limb(kn,ank,n)
        p,y=np.radians(c['fp'+s]); W['ft_'+s]=mat(rz(y)@rx(p),ank)
        sh=pc+Rc@(J['sho_'+s]-J['chest']); g=pc+Rc@c['a'+s]; pole=Rc@c['e'+s]
        d0=nrm(g-sh); wr=g-d0*GRIP; el,wr=ik(sh,wr,LEN['ua'],LEN['la'],pole); n=np.cross(el-sh,wr-el)
        W['ua_'+s]=limb(sh,el,n); W['la_'+s]=limb(el,wr,n); hdv=nrm(nrm(wr-el)+.6*nrm(g-wr+1e-6*pole))
        W['ha_'+s]=limb(wr,wr+hdv,Rc@np.array([0,1.,0])); grip=wr+hdv*GRIP
        W['prop_'+s]=mat(frame(c['p'+s],c['p'+s+'x'])@np.eye(3),grip)
    bow=W['prop_l']; W['string']=bow@mat(np.eye(3),c['st']); A=np.eye(3)*max(c['asc'][0],1e-3); W['arrow']=bow@mat(A,c['aw'])
    G=mat(R0,O+J['hips']-R0@J['hips']) if np.any(c['rr']) else mat(np.eye(3),O)
    return [G@W[b]@IREST[b] for b in BONES]

def pchip(ts,vs,t):
    ts=np.asarray(ts,float); vs=np.asarray(vs,float)
    if len(ts)==1 or t<=ts[0]: return vs[0]
    if t>=ts[-1]: return vs[-1]
    h=np.diff(ts); d=np.diff(vs,axis=0)/h[:,None]; m=np.zeros_like(vs)
    for i in range(1,len(ts)-1):
        w1,w2=2*h[i]+h[i-1],h[i]+2*h[i-1]; ok=d[i-1]*d[i]>0
        with np.errstate(divide='ignore',invalid='ignore'): m[i]=np.where(ok,(w1+w2)/(w1/d[i-1]+w2/d[i]),0)
    i=min(np.searchsorted(ts,t,'right')-1,len(h)-1); u=(t-ts[i])/h[i]
    return (2*u**3-3*u*u+1)*vs[i]+(u**3-2*u*u+u)*h[i]*m[i]+(-2*u**3+3*u*u)*vs[i+1]+(u**3-u*u)*h[i]*m[i+1]

def keyed(keys,dur,base,fps=60):
    """keys: [(t,{channel:value})]; channels missing at t=0 start from base."""
    names={k for _,d in keys for k in d}; tr={}
    for n in names:
        ks=[(t,d[n]) for t,d in keys if n in d]
        if ks[0][0]>0: ks.insert(0,(0,base.get(n,BASE[n])))
        tr[n]=([k[0] for k in ks],[k[1] for k in ks])
    out=[]
    for f in range(int(round(dur*fps))+1):
        c=dict(base); c.update({n:pchip(*tr[n],f/fps) for n in names}); out.append(c)
    return out

def walk(speed,period,base,duty=.62,lift=.09,bob=.022,sway=.025,arm=.12,lean=4,fps=60,width=.12):
    """speed in m/s of the unscaled body. Planted feet move back at exactly this speed."""
    n=int(round(period*fps)); out=[]; travel=speed*duty*period
    for f in range(n):
        ph=f/n; c=dict(base); hp=np.array(base.get('hp',BASE['hp']),float); w=2*np.pi
        hp+= [sway*np.sin(w*ph+.35),0,bob*np.cos(2*w*(ph-.08))-bob]; c['hp']=hp
        c['hr']=np.array(base.get('hr',(0,0,0)))+[7*np.cos(w*ph),lean*.4,2.5*np.sin(w*ph)]
        c['sr']=np.array(base.get('sr',(0,2,0)))+[-11*np.cos(w*ph),lean,-3*np.sin(w*ph)]
        for s,o in(('r',0.),('l',.5)):
            p=(ph+o)%1; x=SIDE[s][0]*width
            if p<duty: q=p/duty; y=-travel/2+travel*q; z=0; pit=-16*max(0,1-q/.14) if q<.14 else 0
            else: q=0; u=(p-duty)/(1-duty); e=u*u*(3-2*u); y=travel/2-travel*e; z=lift*np.sin(np.pi*u)**.9; pit=38*(1-u)**2*np.sin(np.pi*min(u*1.6,1)) -16*u**3
            if p<duty and q>.72: k=(q-.72)/.28; pit=30*k*k; z=.052*k*k
            c['f'+s]=(x,y+.02,z); c['fp'+s]=(pit,SIDE[s][0]*-7)
            if arm: 
                g=np.array(base.get('a'+s,BASE['a'+s]),float); c['a'+s]=g+[0,arm*np.cos(w*(ph+o)+np.pi)*-1,.02*np.cos(w*(ph+o))]
        out.append(c)
    return out
