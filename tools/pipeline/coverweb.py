"""Cover of the loading screen and the app icons, laid together from the pictures of coverart.py and covergate.py (PG-REQ-417). python3 coverweb.py <dir with yu, yun, fei, gate .png> <web/static>"""
import subprocess,sys
D,O=sys.argv[1:3]
def ff(*a): subprocess.run(['ffmpeg','-v','error','-y',*map(str,a)],check=True)
def cover(out,w,h,bw,bx,by,c,H,foot,q):
    a=int(H*.90); y=int(H*1.02); sw=int(a/1.42); yw=int(y/1.42); d=int(H*.2664)
    f=f"[0]scale={bw}:-1,pad={bw}:{h+by+800}:0:0:0x0c0a0b,crop={w}:{h}:{bx}:{by}[g];"+''.join(f"[{i}]crop=1000:1420:0:30,scale={s}:-1[p{i}];" for i,s in((1,sw),(2,sw),(3,yw)))
    f+=f"[g][p1]overlay={c-d-sw//2}:{foot-a}[x];[x][p2]overlay={c+d-sw//2}:{foot-a}[y];[y][p3]overlay={c-yw//2}:{foot-y}"
    ff('-i',f'{D}/gate.png','-i',f'{D}/yun.png','-i',f'{D}/fei.png','-i',f'{D}/yu.png','-filter_complex',f,'-frames:v','1','-q:v',q,f'{O}/{out}')
cover('cover-wide.jpg',1600,990,2000,200,330,800,1120,1230,4)
cover('cover-tall.jpg',1000,1400,1900,450,60,500,1060,1480,4)
ff('-i',f'{D}/gate.png','-i',f'{D}/yu.png','-filter_complex','[0]crop=900:900:650:150,scale=1024:1024,gblur=sigma=12,eq=brightness=.03:saturation=1.3[g];[1]scale=2200:-1,crop=1024:1024:590:1140[y];[g][y]overlay=0:0','-frames:v','1',f'{D}/icon.png')
for s in(180,192,512): ff('-i',f'{D}/icon.png','-vf',f'scale={s}:{s}:flags=lanczos',f'{O}/app-{s}.png')
