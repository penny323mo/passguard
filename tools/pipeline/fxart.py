"""The battle effects sheet: fire and smoke marched through in depth, and still pictures for light, frost, scorch and signs.  $PY fxart.py <out.png>
2048 x 1536. Top left 1024: fireball, 8x8 frames. Top right 1024 x 512: looping flame, 8x4. Right below it: smoke puff 8x4. Lower half: 8x4 stills of 256.
This is the source sheet. The game uses the packed 2048 x 2560 sheet: fxpack.sh takes the flame and the stills from here and the explosion and dust from fluidart.py."""
import sys,zlib,struct
import numpy as np
rng=np.random.default_rng(3)
def png(p,a):
    a=(np.clip(a,0,1)*255+.5).astype('u1'); h,w,_=a.shape; raw=np.concatenate([np.zeros((h,1),'u1'),a.reshape(h,-1)],1).tobytes(); c=lambda t,d:struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)); open(p,'wb').write(b'\x89PNG\r\n\x1a\n'+c(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))+c(b'IDAT',zlib.compress(raw,9))+c(b'IEND',b''))
def samp(f,x,y):
    n=f.shape[0]; x=np.clip(x,0,n-1.001); y=np.clip(y,0,n-1.001); i=y.astype(int); j=x.astype(int); s=y-i; t=x-j
    if f.ndim==3: s=s[...,None]; t=t[...,None]
    return (f[i,j]*(1-t)+f[i,j+1]*t)*(1-s)+(f[i+1,j]*(1-t)+f[i+1,j+1]*t)*s
def noise(n,f,seed):
    g=np.random.default_rng(seed); o=np.zeros((n,n)); a=1; y,x=np.mgrid[0:n,0:n]/n
    while f<n/2 and a>.05:
        q=g.random((int(f)+2,int(f)+2)); u=x*f; v=y*f; i=v.astype(int); j=u.astype(int); s=v-i; t=u-j; s=s*s*(3-2*s); t=t*t*(3-2*t); o+=a*((q[i,j]*(1-t)+q[i,j+1]*t)*(1-s)+(q[i+1,j]*(1-t)+q[i+1,j+1]*t)*s-.5); a*=.55; f*=2
    return o
def shrink(a,m): n=a.shape[0]//m; return a[:n*m,:n*m].reshape(n,m,n,m,-1).mean((1,3))
A=np.zeros((2048,2048,4)); N=256
def put(x,y,s,im): A[y:y+s,x:x+s]=im[::-1]
# ---- clouds of fire and smoke, marched through in depth: churning noise, glowing where hot, lit from the upper left where not
V=rng.random((32,32,32)).astype('f4')
def vn(p): # value noise that repeats every 32
    i=np.floor(p).astype(int); f=p-i; f=f*f*(3-2*f); i&=31; k=(i+1)&31; a,b,c=i[...,0],i[...,1],i[...,2]; d,e,g=k[...,0],k[...,1],k[...,2]; x,y,z=f[...,0],f[...,1],f[...,2]
    l=lambda q,r,t:q+(r-q)*t; return l(l(l(V[a,b,c],V[d,b,c],x),l(V[a,e,c],V[d,e,c],x),y),l(l(V[a,b,g],V[d,b,g],x),l(V[a,e,g],V[d,e,g],x),y),z)
def fbm3(p,o=4): return sum(.5**(k+1)*(vn(p*2**k+k*7)-.5) for k in range(o))*2.1
n=128; D=40; gy,gx,gz=np.meshgrid(np.linspace(-1,1,n),np.linspace(-1,1,n),np.linspace(1,-1,D),indexing='ij'); Pt=np.stack([gx,gy,gz],-1).astype('f4')
HOT=[(0,(.05,.012,.004)),(.25,(.42,.05,.006)),(.45,(.95,.25,.025)),(.68,(1,.55,.10)),(.88,(1,.84,.40)),(1.2,(1,.97,.85))]
def march(den,heat,k,smoke=(.16,.14,.13),lit=None):
    a=1-np.exp(-np.clip(den,0,None)*k*2/D); T=np.cumprod(np.concatenate([np.ones((n,n,1)),1-a[...,:-1]],-1),-1); w=T*a; h=np.clip(heat,0,1.2); c=np.stack([np.interp(h,[q for q,_ in HOT],[v[i] for _,v in HOT]) for i in range(3)],-1); m=np.clip(h*3.2,0,1)[...,None]
    if lit is None: d=np.clip(den,0,1); g=np.roll(d,(-3,3,3),(0,1,2)); lit=np.clip(1.15-1.25*(.55*g+.45*np.roll(d,(-7,7,6),(0,1,2))),.28,1.15)
    c=c*m+np.array(smoke)*lit[...,None]*(1-m); al=w.sum(-1); return np.concatenate([(c*w[...,None]).sum(2)/np.maximum(al,1e-3)[...,None],al[...,None]],-1)
rim=np.clip((1-np.maximum(np.abs(gx),np.abs(gy)))/.10,0,1)
for k in range(64): # fireball: bursts out, rolls upward, cools from the skin inwards, ends as smoke
    t=k/63; Rr=.20+.66*(1-(1-t)**3.2); q=Pt*np.array([1,1,1])-np.array([0,.10*t-.05,0]); r=np.sqrt((q**2).sum(-1)); f=fbm3(q*(3.3/(.55+Rr))*1.15+np.array([3.,-t*2.2,5.]),5); dn=np.clip((Rr-r)/Rr*3.0+f*3.4*(.6+t),0,1.6)*rim*np.clip((1-t)/.35,0,1)
    he=1.55*(1-t)**1.7+.10-(r/Rr)*(.30+.55*t)+f*(.5+1.4*t)-.55*t; put(k%8*128,k//8*128,128,march(dn,he,9*(1-.45*t)))
for k in range(32): # flame: the noise climbs exactly one period, so the loop has no seam
    t=k/32; h=(gy+1)/2; sway=.13*np.sin(2*np.pi*t+h*4)*h; wd=.50*(1-h)**.75*np.clip(h*9+.25,0,1)+.02; r=np.sqrt((gx-sway)**2+gz**2*1.2); f=fbm3(np.stack([gx*3.1+4,gy*2.0-t*8,gz*3.1+2],-1),1)*0+sum(.5**(o+1)*(vn(np.stack([gx*3.1*2**o+4,gy*1.9*2**o-t*32*(1 if o else 1),gz*3.1*2**o+2+o*7],-1))-.5) for o in range(4))*2.1
    dn=np.clip((wd-r)/.16+f*(1.2+3.6*h),0,1.4)*rim*np.clip((1-h)*5,0,1); he=1.18-h*1.05-(r/(wd+.05))*.30+f*.9; put(1024+k%8*128,k//8*128,128,march(dn,np.maximum(he,.26),8))
for k in range(32): # smoke or dust, white: the game colours it
    t=k/31; Rr=.36+.50*(1-(1-t)**2.2); r=np.sqrt((Pt**2).sum(-1)); f=fbm3(Pt*(2.6/(.5+Rr))*1.3+np.array([9.,1-t*1.2,2.]),5); dn=np.clip((Rr-r)/Rr*2.2+f*3.6,0,1.2)*rim; im=march(dn,dn*0,6.5*(1-t)**1.1,(1,1,1)); im[...,:3]=np.clip(im[...,:3],0,1); put(1024+k%8*128,512+k//8*128,128,im)
# ---- stills, white unless their colour is their own
y,x=np.mgrid[0:512,0:512]/255.5-1; R=np.hypot(x,y); an=np.arctan2(y,x); clip=lambda v:np.clip(v,0,1); ss=lambda a,b,v:(lambda t:t*t*(3-2*t))(clip((v-a)/(b-a))); fade=ss(1,.86,R)
def still(i,a,c=(1,1,1)):
    c=np.asarray(c,float); c=np.broadcast_to(c if c.ndim>1 else c[None,None],(512,512,3)); im=np.concatenate([c,clip(a)[...,None]],-1); pre=im.copy(); pre[...,:3]*=pre[...,3:]; s=shrink(pre,2); s[...,:3]/=np.maximum(s[...,3:],1e-3); put(i%8*256,1024+i//8*256,256,s)
n1=noise(512,8,21); n2=noise(512,20,22)
still(0,clip(1-R)**2.4)                                                                        # glow
star=lambda k,w:np.maximum(0,1-np.abs(np.sin(an*k/2))/(w+.02/(R+.02)))*clip(1-R)**1.5
still(1,clip(1-R)**4*1.3+star(4,.05)*.9+star(8,.03)*.35)                                       # flare
def ringy(r0,w): return np.exp(-((R-r0)/w)**2)
still(2,(ringy(.80,.035)*1.1+ss(.30,.80,R)*ss(.84,.78,R)*.45*(1+n2))*fade)                       # shock ring
# sign: two circles, a star of eight points and marks between
def poly(k,r0,rot): q=(an+rot)%(2*np.pi/k)-np.pi/k; return np.abs(R*np.cos(q)-r0*np.cos(np.pi/k))
s=ringy(.93,.012)+ringy(.80,.008)+ringy(.40,.010); 
for rot in(0,np.pi/4): s=np.maximum(s,np.exp(-(poly(4,.80,rot)/.010)**2)*(R<.81))
m=((an/(2*np.pi)*24)%1); g=np.random.default_rng(6); bits=g.random((24,5,4))>.42; ci=np.floor(an/(2*np.pi)*24).astype(int)%24; ri=np.clip(((R-.82)/.09*5).astype(int),0,4); s=np.maximum(s,((R>.825)&(R<.905)&(m>.2)&(m<.8)&bits[ci,ri,np.clip(((m-.2)/.6*4).astype(int),0,3)])*.9)
still(3,s+clip(np.exp(-((R-.80)/.10)**2)*.25)+clip(.9-R)**2*.22)
# frost: branching needles
f=np.zeros((512,512))
for k in range(13):
    a0=k*2*np.pi/13+g.normal()*.15; L=.70+.27*g.random(); u=x*np.cos(a0)+y*np.sin(a0); v=-x*np.sin(a0)+y*np.cos(a0); f=np.maximum(f,(u>0)*clip(1-np.abs(v)/(.030*(1-u/L)+.002))*(u<L))
    for q in np.linspace(.22,.85,7)*L:
        for sg in(-1,1): u2=(u-q)*.62+sg*v*.78; v2=-(u-q)*.78*sg+v*.62; l2=.26*(1-q/L)+.05; f=np.maximum(f,(u2>0)*(u2<l2)*clip(1-np.abs(v2)/(.013*(1-u2/l2)+.001))*.85)
still(4,f*.95+ss(.95,.15,R+n1*.35)*.55,np.stack([.62+.38*f,.84+.16*f,np.ones_like(f)],-1))
sc=ss(.95,.35,R+n1*.75); still(5,sc*fade*.80,np.stack([.075+.02*n2,.055+.015*n2,.045+.01*n2],-1))      # scorch
cr=np.zeros((512,512))
for k in range(9):
    a0=k*2*np.pi/9+g.normal()*.2; w=np.cumsum(g.normal(size=512))*.0035; u=x*np.cos(a0)+y*np.sin(a0); v=-x*np.sin(a0)+y*np.cos(a0)-w[np.clip((u*511).astype(int),0,511)]; cr=np.maximum(cr,(u>0)*clip(1.6-np.abs(v)/(.022*(1-u/.95)+.001))*(u<.95))
still(6,cr*.85+ss(.7,.1,R+n1*.6)*.35,(.10,.08,.06))                                            # cracked ground
still(7,np.exp(-(x/.30)**2)*ss(1,-.6,y)*ss(-1,-.92,y)*(.75+.6*samp(noise(512,30,33),(x+1)*255,np.zeros_like(x)+200)))  # shaft of light, foot at the bottom
def bolt(seed): # forked lightning, top to bottom, with its glow
    g=np.random.default_rng(seed); o=np.zeros((512,512)); 
    def line(px,py,ex,ey,w,depth):
        k=22; t=np.linspace(0,1,k); q=np.cumsum(g.normal(size=k))*.030; q-=q[-1]*t; X=px+(ex-px)*t+q*(1 if depth==0 else .7); Y=py+(ey-py)*t
        for i in range(k-1):
            dx,dy=X[i+1]-X[i],Y[i+1]-Y[i]; h=clip(((x-X[i])*dx+(y-Y[i])*dy)/(dx*dx+dy*dy+1e-9)); D=np.hypot(x-X[i]-h*dx,y-Y[i]-h*dy); np.maximum(o,clip(np.exp(-(D/w)**2)*1.0+.40*np.exp(-D/(w*5))),out=o)
            if depth<2 and g.random()<(.17 if depth==0 else .10): s=g.choice([-1,1]); line(X[i],Y[i],np.clip(X[i]+s*(.25+.35*g.random()),-.9,.9),max(-.95,Y[i]-.25-.4*g.random()),w*.55,depth+1)
    line(g.normal()*.1,1,0,-1,.030,0); return o*ss(1,.75,np.abs(x))
for i in range(4): still(8+i,bolt(50+i))
still(12,clip(1-np.hypot(x*3.2,y))**1.2*1.2+clip(1-R)**5)                                       # ember or mote
sl=ss(.62,.80,R)*ss(1,.90,R)*ss(-.35,.6,np.cos(an)); still(13,sl*(1.1+.9*n2))                       # sweep of a blade
fe=ss(0,.10,1-np.abs(x)*(2.6+1.5*y))*ss(-1,-.2,y)*ss(1,.2,y); still(14,fe)                          # streak
sp=(np.sin(an*3+np.log(R+.05)*5.5+n1*2)*.5+.5)**2*fade*ss(.05,.3,R); still(15,sp)                 # whirl on the ground
png(sys.argv[1],A[:1536]); print('sheet',A.shape)
