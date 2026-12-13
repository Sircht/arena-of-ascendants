#!/usr/bin/env python3
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
RAIZ=Path.home()/"workspace/arena-of-ascendants-work/worktree-bapbap-loop"
DOWN=Path.home()/"workspace/browser_downloads/node-session-2f9eea93-ffaa-42d7-9fdf-cc89b930a2cb"
HEROIS={"war":(3,29),"arc":(9,30),"mag":(16,31),"dk":(24,32),"brom":(26,33),"ves":(27,34)}
def fonte(n): return list(DOWN.glob(f"*-{n}-*"))[0]
def alfa(img):
 rgb=np.asarray(img.convert("RGB")).astype(np.int16); escuro=rgb.max(axis=2)<30
 rot,_=ndimage.label(escuro); borda=set(np.unique(np.concatenate([rot[0],rot[-1],rot[:,0],rot[:,-1]])))-{0}
 fundo=np.isin(rot,list(borda)); a=np.where(fundo,0,255).astype(np.uint8)
 a=np.asarray(Image.fromarray(a).filter(ImageFilter.GaussianBlur(0.7)))
 out=img.convert("RGBA"); out.putalpha(Image.fromarray(a)); return out
def quadro(folha,col,linha):
 w,h=folha.size; cel=folha.crop((round(col*w/4),round(linha*h/2),round((col+1)*w/4),round((linha+1)*h/2)))
 cel=alfa(cel); return cel.crop(cel.getchannel("A").getbbox())
def normalizar(frames,altura=384):
 escala=altura/max(f.height for f in frames); largura=max(round(f.width*escala) for f in frames)+16; saida=[]
 for f in frames:
  novo=f.resize((round(f.width*escala),round(f.height*escala)),Image.Resampling.LANCZOS)
  tela=Image.new("RGBA",(largura,altura+8),(0,0,0,0)); tela.alpha_composite(novo,((largura-novo.width)//2,altura+8-novo.height)); saida.append(tela)
 return saida
for cls,(ns,nf) in HEROIS.items():
 pasta=RAIZ/"assets"/cls; splash=Image.open(fonte(ns)).convert("RGB"); splash.thumbnail((768,1024),Image.Resampling.LANCZOS); splash.save(pasta/"splash_rework.jpg",quality=90)
 folha=Image.open(fonte(nf)); alt={"war":184,"arc":180,"mag":170,"dk":193,"brom":163,"ves":200}[cls]; idle=normalizar([quadro(folha,c,0) for c in range(4)],alt); run=normalizar([quadro(folha,c,1) for c in range(4)],alt)
 if cls=="ves":
  for i,f in enumerate(idle): f.save(pasta/f"atk_s{i}.png",optimize=True)
  for i,f in enumerate(run): f.save(pasta/f"run_s{i}.png",optimize=True)
  f28=Image.open(fonte(28)); w,h=f28.size; frente=alfa(f28.crop((0,0,round(w/4),h))); frente=frente.crop(frente.getchannel("A").getbbox()); base=normalizar([frente],850)[0]
 else:
  for i,f in enumerate(idle): f.save(pasta/("idle.png" if i==0 else f"idle{i+1}.png"),optimize=True)
  for i,f in enumerate(run): f.save(pasta/f"run{i+1}.png",optimize=True)
  if cls=="dk":
   f25=Image.open(fonte(25)); w,h=f25.size; frente=alfa(f25.crop((0,0,round(w/4),h))); frente=frente.crop(frente.getchannel("A").getbbox()); base=normalizar([frente],850)[0]
  else: base=normalizar([quadro(folha,0,0)],850)[0]
 tela=Image.new("RGBA",(1024,960),(0,0,0,0)); x,y=(1024-base.width)//2,960-base.height-24
 sil=Image.new("RGBA",base.size,(4,6,18,255)); sil.putalpha(base.getchannel("A").filter(ImageFilter.MaxFilter(9)))
 tela.alpha_composite(sil,(x,y)); tela.alpha_composite(base,(x,y)); tela.save(pasta/"selecao.png",optimize=True)
 print(cls,splash.size,idle[0].size)
