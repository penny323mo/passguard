"""Cover of the loading screen and the app icons, cut from the picture of covergate.py (PG-REQ-417). python3 coverweb.py <gate.png, 2200x1500> <web/static> <game/assets/ui>"""
import subprocess,sys
G,O,U=sys.argv[1:4]
def ff(f,out,*q): subprocess.run(['ffmpeg','-v','error','-y','-i',G,'-vf',f,'-frames:v','1',*q,out],check=True)
ff('crop=2200:1360:0:60,scale=1600:-2',f'{O}/cover-wide.jpg','-q:v','4'); ff('crop=1070:1498:565:0,scale=1000:1400',f'{O}/cover-tall.jpg','-q:v','4'); ff('scale=1500:-2',f'{U}/home.jpg','-q:v','3')
for s in(180,192,512): ff(f'crop=860:860:670:330,eq=contrast=1.08:saturation=1.1,scale={s}:{s}:flags=lanczos',f'{O}/app-{s}.png')
