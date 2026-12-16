"""Rasterização das imagens pintadas, não gera geometria placeholder.
Recorte da prancha original + contorno de equipe + máscaras de erosão multiescala.
Python 3, Pillow, NumPy, SciPy. Executar na raiz do projeto.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, maximum_filter, binary_fill_holes, zoom
DIR = Path("assets/vfx/projeteis")
NAMES = ["arc", "mag", "dk", "dk_q", "war", "ves", "aion", "atlas"]
W, H = 256, 144
COLORS = {"aliado": (99, 230, 255), "inimigo": (255, 105, 96)}
sheet = Image.open(DIR / "concept.png").convert("RGB")
sw, sh = sheet.size
for i, name in enumerate(NAMES):
    x, y = i % 2, i // 2
    crop = sheet.crop((x*sw//2,y*sh//4,(x+1)*sw//2,(y+1)*sh//4))
    rgb = np.asarray(crop)
    v = rgb.max(axis=2)
    # Remover fundo preto sem eliminar metal/sombra internos.
    mask = v > 19
    yy, xx = np.where(mask)
    crop = crop.crop((max(0,xx.min()-4),max(0,yy.min()-4),min(crop.width,xx.max()+5),min(crop.height,yy.max()+5)))
    crop.thumbnail((W-18,H-20),Image.Resampling.LANCZOS)
    rgb = np.asarray(crop).astype(np.float32)
    v = rgb.max(axis=2)
    a = np.clip((v-7)/21,0,1)
    a[binary_fill_holes(v>19)] = 1
    # Pivô X=.72; quadro fixo, forma de cada herói preservada.
    canvas = np.zeros((H,W,4),np.float32)
    x0=(W-crop.width)//2;y0=(H-crop.height)//2
    canvas[y0:y0+crop.height,x0:x0+crop.width,:3] = np.minimum(255, rgb/np.maximum(a[:,:,None],0.15))
    canvas[y0:y0+crop.height,x0:x0+crop.width,3] = a
    base = canvas[:,:,3].copy()
    rng=np.random.default_rng(183+i)
    noise=gaussian_filter(rng.random((H,W)),1.8)
    noise=(noise-noise.min())/(noise.max()-noise.min())
    fine=rng.random((H,W))
    coarse=zoom(rng.random((12,22)),(H/12,W/22),order=1)[:H,:W]
    pattern=.45*noise+.2*fine+.35*coarse
    U=np.broadcast_to(np.linspace(0,1,W),(H,W))
    for team,color in COLORS.items():
        strip=Image.new("RGBA",(W*4,H//2))
        for frame in range(8):
            # Primeira parte: erosão sempre presente na cauda, animada em 4 fases.
            phase=frame%4
            n=np.roll(pattern,phase*7,axis=1)
            if frame<4:
                erosion=(1-U)**4 * (0.48+phase*.035)
                a=base*(n>erosion)
            else:
                # Morte: a erosão progride da cauda para o núcleo, com ilhas irregulares.
                score=.58*pattern+.42*U
                threshold=(.28,.46,.62,.79)[frame-4]
                a=base*(score>threshold)
            # Contorno uniforme de equipe, só em volta do corpo, sem duplicar silhueta.
            solid=((base if frame<4 else a)>.65).astype(np.float32)
            edge=np.maximum(0,maximum_filter(solid,size=7)-solid)
            edge*=np.clip((U-.43)*5,0,1)
            if frame>=4: edge*= (score>threshold-.045)
            out=np.zeros((H,W,4),np.float32)
            out[:,:,:3]=color
            out[:,:,3]=edge*.92
            shadow=np.maximum(0,maximum_filter(solid,size=11)-maximum_filter(solid,size=7))*.7
            shadow*=np.clip((U-.43)*5,0,1)
            if frame>=4: shadow*=score>threshold-.045
            out[:,:,:3]=np.where((edge>0)[:,:,None],out[:,:,:3],np.array([10,16,27]))
            out[:,:,3]=np.maximum(out[:,:,3],shadow)
            # Composição em alpha não premultiplicado, preservando o material pintado.
            oa=a+out[:,:,3]*(1-a)
            out[:,:,:3]=(canvas[:,:,:3]*a[:,:,None]+out[:,:,:3]*out[:,:,3,None]*(1-a[:,:,None]))/np.maximum(oa[:,:,None],1e-6)
            out[:,:,3]=oa
            out[:,:,3]*=255
            frame_img=Image.fromarray(np.clip(out,0,255).astype(np.uint8),"RGBA").resize((W//2,H//2),Image.Resampling.LANCZOS)
            strip.paste(frame_img,(W//2*frame,0))
        strip.save(DIR / f"{name}_{team}.png", optimize=True)
