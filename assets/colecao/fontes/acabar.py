# acabamento: brilho em volta das partes acesas, contorno escuro e contraste. uso: acabar.py pasta nome...
import sys, numpy as np
from PIL import Image, ImageFilter
pasta=sys.argv[1]
for n in sys.argv[2:]:
    im=Image.open(f"{pasta}/{n}.png").convert("RGBA"); s=(im.width/1024 if im.width<im.height*2 else im.height/440)
    a=np.asarray(im).astype(np.float32)/255; c,al=a[...,:3],a[...,3:]
    l=c.mean(2,keepdims=True); c=np.clip(l+(c-l)*1.12,0,1); c=np.clip((c-.03)*1.10,0,1); c=c+(c*c*(3-2*c)-c)*.45
    mx,mn=c.max(2),c.min(2); quente=np.clip((mx-.72)/.28,0,1)*np.clip((mx-mn-.35)/.3,0,1)*al[...,0]
    g=Image.fromarray(np.uint8(np.clip(np.dstack([c*quente[...,None]]),0,1)*255))
    def bl(r): return np.asarray(g.filter(ImageFilter.GaussianBlur(r*s))).astype(np.float32)/255
    halo=bl(9)*.35+bl(26)*.45
    borda=np.asarray(im.getchannel("A").filter(ImageFilter.GaussianBlur(4.5*s))).astype(np.float32)/255
    ct=np.clip(borda*3.2,0,1)[...,None]; esc=np.array([.016,.022,.06])
    A=al+(1-al)*ct; rgb=(c*al+esc*(1-al)*ct)
    ha=np.clip(halo.max(2,keepdims=True)*1.0,0,.8)*(1-A); rgb=rgb+halo*al*.22+ha*halo/np.maximum(halo.max(2,keepdims=True),1e-3)
    A2=np.clip(A+ha,0,1); out=np.dstack([np.clip(rgb/np.maximum(A2,1e-4),0,1),A2])
    Image.fromarray(np.uint8(out*255+.5)).save(f"{pasta}/{n}_f.png")
