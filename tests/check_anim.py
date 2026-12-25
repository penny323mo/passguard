"""Numeric checks on baked clips. Run with Blender's Python (numpy): see tools/check_anim.sh. ANM-01, ANM-06 and ANM-09."""
import numpy as np,json,sys,os,struct
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); sys.path.insert(0,R+'/tools/pipeline'); U=os.environ.get('UNITS',R+'/game/assets/units/')
from rig import J,B
FOOT=.27 # rest foot length in body metres
def load(n):
    b=open(f'{U}{n}_anim.bin','rb').read(); r,nb=struct.unpack('<II',b[:8]); return np.frombuffer(b,'<f4',offset=8).reshape(r,nb,3,4),json.load(open(f'{U}{n}_anim.json'))
def pt(A,b,p): return np.einsum('fij,j->fi',A[:,b],np.r_[p,1])
bad=0
def ok(i,c,n):
    global bad; bad+=not c; print('PASS' if c else 'FAIL',i,n)
for n in('archer','guard','light','axe','giant','general'):
    A,m=load(n); w=m['walk']; a=A[w['start']:w['start']+w['frames']]; v=w['events']['speed']/w['fps']; worst=0
    for s in 'rl':
        ball=J['ank_'+s]+[0,-.06,-.075]; P=pt(a,B['ft_'+s],ball); on=P[:,2]<P[:,2].min()+.012; k=on[1:]&on[:-1]; slip=np.abs(np.diff(P[:,1])-v)[k]; run=0
        for i,q in enumerate(k): run=run+(np.diff(P[:,1])[i]-v) if q else 0; worst=max(worst,abs(run))
    ok('ANM-01',worst<=.10*FOOT,f'{n}: accumulated foot drift {worst*100:.2f} cm of {FOOT*100:.0f} cm foot ({worst/FOOT*100:.1f} %)')
for n in('archer','guard','light','axe','giant','general','lancer'):
    A,m=load(n); top=(0,)
    for c,q in m.items():
        a=A[q['start']:q['start']+q['frames']]
        if q['loop']: e=np.abs(a[-1]-a[0]).max(); (e<1e-5) or ok('LOOP',False,f'{n}/{c}: seam {e:.1e}')
        for b in range(A.shape[1]):
            if b in(18,19) or len(a)<2: continue
            tr=np.einsum('fij,fij->f',a[1:,b,:,:3],a[:-1,b,:,:3]); g=np.degrees(np.arccos(np.clip((tr-1)/2,-1,1))); top=max(top,(float(g.max()),b,c,int(g.argmax())))
    ok('ANM-06',top[0]<=90,f'{n}: largest turn in one 30 Hz sample {top[0]:.0f} deg, bone {top[1]}, {top[2]} frame {top[3]}')
A,m=load('lancer'); 
for c in('walk','gallop'):
    q=m[c]; a=A[q['start']:q['start']+q['frames']]; hip=pt(a,B['hips'],J['hips']); T=a[:,20]; Ti=np.linalg.inv(np.concatenate([T,np.tile([[[0,0,0,1.]]],(len(a),1,1))],1)); rel=np.einsum('fij,fj->fi',Ti,np.c_[hip,np.ones(len(a))])[:,:3]; g=np.ptp(rel,0).max(); ok('ANM-09',g<.05,f'{c}: rider hip moves {g*100:.1f} cm relative to the saddle')
print('FAILED',bad)
