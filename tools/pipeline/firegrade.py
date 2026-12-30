"""Give the simulated explosion the colours of heat, and put it into the sheet of effects.
ffmpeg turns frames into raw RGBA and back, so only numpy is needed.
python firegrade.py <folder with boom_*.png and dust_*.png> <fx_sheet.png>"""
import sys,glob,subprocess,numpy as np
def rd(p,w,h): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',p,'-f','rawvideo','-pix_fmt','rgba','-'],capture_output=True,check=True).stdout,np.uint8).reshape(h,w,4).astype(np.float32)/255
def blur(a,n):
    for ax in (0,1):
        for _ in range(3): c=np.cumsum(np.pad(a,[(n+1,n) if i==ax else (0,0) for i in range(2)],mode='edge'),ax); a=(np.take(c,range(2*n+1,c.shape[ax]),ax)-np.take(c,range(0,c.shape[ax]-2*n-1),ax))/(2*n+1)
    return a
T=[0,.16,.34,.52,.70,.86,1.]; C=np.array([(.085,.055,.045),(.30,.055,.022),(.64,.13,.020),(.93,.30,.035),(1.,.56,.12),(1.,.80,.36),(1.,.95,.74)])
F=sorted(glob.glob(sys.argv[1]+'/boom_*.png')); assert len(F)==32,len(F); S=rd(sys.argv[2],2048,2560).copy()
for i,p in enumerate(F):
    a=rd(p,256,256); A=a[...,3]; rgb=a[...,:3]; l=rgb@np.array([.45,.45,.10]); m=blur(l*A,9)/np.maximum(blur(A,9),.02)
    hot=np.clip((rgb[...,0]-rgb[...,2]-.03)/.22,0,1); hot=hot*hot*(3-2*hot)
    age=i/31; heat=np.clip((l-.16)/.66+(l-m)*2.6-.10-.55*age,0,1) # folds between the lobes stay darker than the lobes
    fire=np.stack([np.interp(heat,T,C[:,k]) for k in range(3)],-1); soot=np.clip((l-m)*1.6+l*1.25,.03,1)[...,None]*np.array([1.,.95,.90])
    S[i//8*256:i//8*256+256,i%8*256:i%8*256+256]=np.dstack([fire*hot[...,None]+soot*(1-hot[...,None]),A])
G=sorted(glob.glob(sys.argv[1]+'/dust_*.png')); assert len(G)==16,len(G)
for i,p in enumerate(G): # dust: the light side pale, the folds in shade; the game gives it the colour of the ground
    a=rd(p,256,256); A=a[...,3]; l=a[...,:3].mean(-1); m=blur(l*A,12)/np.maximum(blur(A,12),.02); v=np.clip(.72+(l-m)*2.0+(m-.62)*1.1,.45,1); S[1024+i//8*256:1280+i//8*256,i%8*256:i%8*256+256]=np.dstack([v,v,v,A])
subprocess.run(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgba','-s','2048x2560','-i','-','-frames:v','1',sys.argv[2]],input=(np.clip(S,0,1)*255+.5).astype(np.uint8).tobytes(),check=True)
