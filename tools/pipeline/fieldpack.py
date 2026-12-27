"""fieldpack.py <dir of field.py output> <out dir> <name...> : one picture per view. Colour is the sunlit light, square-root coded; alpha is how much of it is left in shade."""
import sys,os
import numpy as np, bpy
A=sys.argv[sys.argv.index('--')+1:]; D,O=A[:2]
def rd(p): i=bpy.data.images.load(p); i.colorspace_settings.name='Non-Color'; w,h=i.size; a=np.empty(w*h*4,'f4'); i.pixels.foreach_get(a); return a.reshape(h,w,4)[:,:,:3]
for n in A[2:]:
    f=rd(f'{D}/{n}_sun.exr'); s=rd(f'{D}/{n}_sky.exr'); L=np.array([.21,.72,.07]); a=np.clip((s@L)/np.maximum(f@L,1e-4),.04,1); c=np.sqrt(np.clip(f/1.6,0,1)); print(n,f.shape,'over',float((f>1.6).mean()),'mean',f.mean((0,1)),'shade',float(np.median(a)))
    im=bpy.data.images.new(n,f.shape[1],f.shape[0],alpha=True); im.colorspace_settings.name='Non-Color'; im.alpha_mode='CHANNEL_PACKED'; im.pixels.foreach_set(np.dstack([c,a]).astype('f4').ravel()); im.filepath_raw=f'{O}/{n}.png'; im.file_format='PNG'; im.save()
