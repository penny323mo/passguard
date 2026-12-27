"""Element card pictures from the same fire, lightning and signs as the battle effects.  $PY elart.py <out dir>"""
import os,sys; O=sys.argv[1]; src=open(os.path.dirname(os.path.abspath(__file__))+'/fxart.py').read(); exec(src[:src.index("n=128; D=40")]) # its tools, not its sheet
n=384; D=72; gy,gx,gz=np.meshgrid(np.linspace(-1,1,n),np.linspace(-1,1,n),np.linspace(1,-1,D),indexing='ij'); Pt=np.stack([gx,gy,gz],-1).astype('f4'); exec(src[src.index("HOT=["):src.index("rim=np.clip")]); exec(src[src.index("y,x=np.mgrid[0:512"):src.index("def still")]); exec(src[src.index("def bolt"):src.index("for i in range(4): still(8")])
over=lambda a,b: np.concatenate([(a[...,:3]*a[...,3:]+b[...,:3]*b[...,3:]*(1-a[...,3:]))/np.maximum(a[...,3:]+b[...,3:]*(1-a[...,3:]),1e-4),a[...,3:]+b[...,3:]*(1-a[...,3:])],-1)
def light(v,deep,hot): v=np.maximum(v,0); c=np.array(deep)*(1-clip(v-.55)[...,None]*1.6)+np.array(hot)*clip(v-.55)[...,None]*1.6; return np.concatenate([np.clip(c,0,1),clip(v*1.25)[...,None]],-1)
big=lambda a:a[np.linspace(0,a.shape[0]-1,512).astype(int)][:,np.linspace(0,a.shape[1]-1,512).astype(int)]
def out(name,im,soft=.16): im=im.copy(); im[...,3]*=ss(1,1-soft*1.6,np.abs(x))*ss(1,1-soft,np.abs(y)); pre=im.copy(); pre[...,:3]*=pre[...,3:]; s=shrink(pre,1) if im.shape[0]<=384 else pre; s[...,:3]/=np.maximum(s[...,3:],1e-4); png(f'{O}/el_{name}.png',s[::-1]); print(name)
# fire: one tall flame with tongues, embers above it
h=(gy+1)/2; sway=.16*np.sin(h*5.2+.6)*h; wd=.50*(1-h)**.80*np.clip(h*4.5,0,1)**.6+.01; r=np.sqrt((gx-sway)**2+gz**2*1.1); f=sum(.5**(o+1)*(vn(np.stack([gx*2.7*2**o+4,gy*1.5*2**o+o*3,gz*2.7*2**o+2+o*7],-1))-.5) for o in range(6))*2.1
fl=march(np.clip((wd-r)/.15+f*(1.4+4.2*h),0,1.4)*np.clip((1-h)*6,0,1)*np.clip((1-np.abs(gx))*8,0,1),np.maximum(1.20-h*.95-(r/(wd+.05))*.34+f*1.1,.24),11); fl=big(fl); g=np.random.default_rng(4); em=np.zeros((512,512))
for _ in range(34): a,b,w=g.uniform(-.75,.75),g.uniform(-.2,.95),g.uniform(.006,.016); em=np.maximum(em,np.exp(-(((x-a)/w)**2+((y-b)/(w*1.9))**2)))
glow=light(clip(1-np.hypot(x,(y+.25)*.9))**2*.42,(.85,.20,.03),(1,.5,.1)); out('fire',over(light(em,(1,.45,.08),(1,.9,.5)),over(fl,glow)))
# thunder: a great bolt out of dark cloud
def stroke(sd,sx,sc_): b=bolt(sd); xi=clip((x/sc_-sx+1)/2)*511; return b[((y+1)/2*511).astype(int),xi.astype(int)]
bo=np.maximum(stroke(52,0,1.25)*ss(-1.,-.80,y),stroke(51,.35,.9)*.45*ss(-.9,-.3,y)); cl=np.clip((np.sqrt((gx*.8)**2+((gy-.72)*1.9)**2+gz**2)*-1+.72)*3+f*2.6,0,1.3); f2=fbm3(Pt*2.4+3,6); cl=np.clip((.70-np.sqrt((gx*.78)**2+((gy-.70)*2.0)**2+gz**2))*3+f2*2.8,0,1.2); cd=big(march(cl,cl*0,9,(.42,.48,.68))); lit=clip(1-np.hypot(x*1.2,(y-.45)*1.4))**1.5; cd[...,:3]=np.clip(cd[...,:3]*(.55+1.5*lit[...,None]),0,1)
hit=light(clip(1-np.hypot(x*1.0,(y+.92)*2.2))**2*1.1,(.45,.55,1),(1,1,1)); out('thunder',over(light(bo*1.15,(.42,.56,1.),(1,1,.94)),over(hit,over(cd,light(clip(1-R)**1.6*.45,(.25,.32,.95),(.6,.7,1))))))
# arcane: the enchanter's sign, seen tilted, with a shaft of light rising from it
exec(src[src.index("def ringy"):src.index("still(2,")]); keep=(x,y,R,an); y2=(y+.42)/.46; R=np.hypot(x,y2); an=np.arctan2(y2,x); exec(src[src.index("def poly"):src.index("still(3,s")]); sg=clip(s)*(R<1); disc=clip(1-R)**1.2*.45; x,y,R,an=keep
nz=noise(512,14,8); sh=np.zeros((512,512)); 
for a,w,hh,v in((0,.20,.92,.85),(-.33,.055,.40,.55),(.36,.06,.55,.6),(-.58,.04,.15,.4),(.62,.035,.2,.4)): sh=np.maximum(sh,v*np.exp(-((x-a)/w)**2)*ss(hh,-.35,y)*ss(-.62,-.36,y)*(.75+.8*nz))
mo=np.zeros((512,512))
for _ in range(46): a,b,w=g.normal()*.34,g.uniform(-.4,.9),g.uniform(.006,.018); mo=np.maximum(mo,np.exp(-(((x-a)/w)**2+((y-b)/w)**2)))
orb=np.exp(-(np.hypot(x,y-.12)/.13)**2)*1.5+np.exp(-np.hypot(x,y-.12)/.16)*.6; out('arcane',over(light(np.maximum(mo,orb),(.72,.38,1),(1,.96,1)),over(light(sh*1.1,(.52,.20,1.),(.95,.82,1)),light(np.maximum(sg*1.1,disc),(.58,.24,1.),(1,.90,1)))))
# whirlwind: a leaning funnel of dust
cx=.10*np.sin(gy*3.1+.8); rr=np.sqrt((gx-cx)**2+gz**2); an3=np.arctan2(gz,gx-cx); wall=.10+.62*((gy+1)/2)**1.55; tw=an3*1.+gy*5.+np.log(rr+.05)*2.2; sw=np.stack([np.cos(tw)*2.2+7,gy*2.0+3,np.sin(tw)*2.2+7],-1); q=fbm3(sw,6); dn=np.clip(1-np.abs(rr-wall*.78)/(wall*.42),0,1)*1.3+q*2.4*(rr<wall*1.4)-.12; foot=np.clip((.50-np.sqrt(gx**2+((gy+.93)*2.6)**2+gz**2))*3+f2*2.4,0,1); dn=np.clip(np.maximum(dn*np.clip((1-gy)*6,0,1),foot),0,1.2)*np.clip((1-np.abs(gx))*7,0,1); tr=big(march(dn,dn*0,7.5,(.62,.80,.76))); de=np.zeros((512,512))
for _ in range(40): a=g.uniform(0,6.28); b=g.uniform(-.8,.9); w=.10+.62*((b+1)/2)**1.55; u,v=np.cos(a)*w*1.15,b; z=g.uniform(.006,.016); de=np.maximum(de,clip(1.6-np.hypot((x-u)*1.3+(y-v)*.5,y-v)/z)*.85)
out('tornado',over(np.concatenate([np.broadcast_to([.20,.17,.13],(512,512,3)),de[...,None]],-1),tr))
