"""Air and age for the campaign map and its cities: cloud shade, valley mist, mixed woods, dull roofs. Works on the pictures made by mapart.py.
<python with numpy> mapgrade.py <raw dir> <out dir>        needs ffmpeg"""
import sys,subprocess,numpy as np
I,O=sys.argv[1:3]; W,H=1500,2185
def read(p,w,h,a=False): c=4 if a else 3; r=subprocess.run(['ffmpeg','-v','error','-i',p,'-f','rawvideo','-pix_fmt','rgba' if a else 'rgb24','-'],capture_output=True).stdout; return np.frombuffer(r,'u1').reshape(h,w,c).astype('f4')/255
def write(p,x,q=[]): h,w,c=x.shape; subprocess.run(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgba' if c==4 else 'rgb24','-s',f'{w}x{h}','-i','-',*q,p],input=(np.clip(x,0,1)*255+.5).astype('u1').tobytes(),check=True)
def fbm(h,w,cell,seed,oct=5):
    g=np.random.default_rng(seed); o=np.zeros((h,w),'f4'); a=1.
    for k in range(oct):
        c=cell/2**k; n=g.random((int(h/c)+3,int(w/c)+3)).astype('f4'); y=np.arange(h)/c; x=np.arange(w)/c; i=y.astype(int); j=x.astype(int); s=(y-i)[:,None]; t=(x-j)[None]; s=s*s*(3-2*s); t=t*t*(3-2*t); o+=a*((n[i][:,j]*(1-t)+n[i][:,j+1]*t)*(1-s)+(n[i+1][:,j]*(1-t)+n[i+1][:,j+1]*t)*s-.5); a*=.5
    return o
S=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))[...,None]
grey=lambda c:(c@np.array([.3,.59,.11],'f4'))[...,None]
def world():
    c=read(I+'/war_map.jpg',W,H); y=np.linspace(0,1,H)[:,None]*np.ones((1,W)); r,g,b=c[...,0],c[...,1],c[...,2]; l=grey(c)
    leaf=S(.02,.12,g-b)*S(-.05,.05,g-r); snow=S(.52,.80,l[...,0])*S(.20,.06,c.max(2)-c.min(2))
    wood=fbm(H,W,260,3); fine=fbm(H,W,42,5,3); autumn=S(.12,.55,wood+.6*fine)*(1-S(.0,.35,y*0+.35-y)) # some woods have begun to turn
    c=c*(1-leaf)+leaf*((l+(c-l)*.50)*np.array([.92,.88,.94])); c=c*(1-leaf*autumn*.75)+leaf*autumn*.75*(l*np.array([1.22,.98,.62])*1.02)
    c=c*(1-snow)+snow*((l*.84+.02)*np.array([.93,.985,1.07])); c=grey(c)+(c-grey(c))*.86 # snow under a high sky, not paper
    sea=S(.06,.20,c[...,2]-c[...,0])*S(.02,.10,g-r)*(1-snow); c=c*(1-sea)+sea*((l+(c-l)*.45)*np.array([.62,.70,.74])) # deep river water, not a swimming pool
    cloud=S(.05,.55,fbm(H,W,620,11,5)); c=c*(1-cloud*np.array([.46,.42,.34])) # shade of clouds
    air=np.array([.60,.66,.72],'f4'); far=S(.50,.0,y)*.30; mist=S(.10,.75,fbm(H,W,380,23,6)+.25*fbm(H,W,90,29,4))*(.10+.26*S(.9,.15,y)); k=np.clip(far+mist,0,.70); c=c*(1-k)+air*k*(.90+.25*(1-cloud))
    x=np.linspace(-1,1,W)[None]*np.ones((H,1)); e=S(.55,1.25,np.sqrt(x**2+((y-.5)*1.9)**2)); c=c*(1-.42*e); c=c*np.array([1.03,1.,.95]); write(O+'/war_map.jpg',c,['-q:v','3'])
def cities():
    for n in('city_red','city_red_keep','city_blue','city_blue_keep'):
        c=read(f'{I}/{n}.png',480,427,True); a=c[...,3:]; c=c[...,:3]; l=grey(c); red=S(.10,.30,c[...,0]-c[...,1]); blue=S(.06,.22,c[...,2]-c[...,0]); k=np.maximum(red,blue); d=(l+(c-l)*.62)*.92; c=c*(1-k)+d*k; c=grey(c)+(c-grey(c))*.9; c=c*(1-.12)+np.array([.60,.66,.72])*.12*(.4+.6*l); write(f'{O}/{n}.png',np.concatenate([c,a],2))
world(); cities()
