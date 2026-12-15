#!/usr/bin/env python3
"""Gera PNGs transparentes dos símbolos próprios. Cores em data/simbolos_atributos.json."""
import json, math, os
from PIL import Image, ImageDraw
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CFG=json.load(open(os.path.join(ROOT,'data/simbolos_atributos.json'),encoding='utf-8'))
S=1024; OUT=256
def C(h): return tuple(int(h[i:i+2],16) for i in (1,3,5))+(255,)
def canvas(): 
 im=Image.new('RGBA',(S,S),(0,0,0,0)); return im,ImageDraw.Draw(im)
def save(im,name):
 p=os.path.join(ROOT,'assets/ui/simbolos',name+'.png'); os.makedirs(os.path.dirname(p),exist_ok=True)
 im.resize((OUT,OUT),Image.LANCZOS).save(p); print(p)
def poly(d,pts,fill,outline=(20,16,28,255),w=34): d.polygon(pts,fill=fill); d.line(pts+[pts[0]],fill=outline,width=w,joint='curve')
def sword(d,flip,cor,des):
 # lâmina diagonal, guarda e cabo, forma simples legível pequena
 pts=[(790,90),(625,245),(330,690),(220,575),(590,175)] if not flip else [(234,90),(399,245),(694,690),(804,575),(434,175)]
 poly(d,pts,cor,w=42)
 if not flip:
  d.line([(250,610),(390,750)],fill=des,width=72); d.line([(330,690),(180,850)],fill=(92,58,32,255),width=76); d.ellipse([120,800,250,930],fill=des,outline=(20,16,28,255),width=28)
 else:
  d.line([(774,610),(634,750)],fill=des,width=72); d.line([(694,690),(844,850)],fill=(92,58,32,255),width=76); d.ellipse([774,800,904,930],fill=des,outline=(20,16,28,255),width=28)
for nome,cfg in CFG['icones'].items():
 im,d=canvas(); cor=C(cfg['cor']); des=C(cfg['destaque']); dark=(20,16,28,255)
 if nome=='fisico': sword(d,False,cor,des); sword(d,True,cor,des)
 elif nome=='magico':
  pts=[]
  for i in range(8):
   a=-math.pi/2+i*math.pi/4; r=430 if i%2==0 else 130; pts.append((512+math.cos(a)*r,512+math.sin(a)*r))
  poly(d,pts,cor,w=36); d.ellipse([452,452,572,572],fill=des,outline=dark,width=26)
 elif nome=='defesa':
  poly(d,[(512,80),(850,210),(820,560),(512,940),(204,560),(174,210)],cor,w=42)
  poly(d,[(512,190),(735,275),(715,535),(512,800),(309,535),(289,275)],des,w=24)
  d.line([(512,210),(512,790)],fill=cor,width=42)
 elif nome=='vida':
  pts=[]
  for t in range(0,361,4):
   a=math.radians(t); x=16*math.sin(a)**3; y=13*math.cos(a)-5*math.cos(2*a)-2*math.cos(3*a)-math.cos(4*a); pts.append((512+x*27,500-y*27))
  poly(d,pts,cor,w=40); d.ellipse([300,250,470,390],fill=des)
 elif nome=='velocidade':
  poly(d,[(300,120),(560,120),(560,560),(860,700),(880,850),(250,850),(250,700),(300,560)],cor,w=42)
  d.rectangle([230,790,900,900],fill=des,outline=dark,width=34); d.rectangle([285,130,575,260],fill=des,outline=dark,width=30)
  for x in (360,455): d.line([(x,330),(x+90,430)],fill=des,width=42)
 elif nome=='verdadeiro':
  poly(d,[(512,70),(850,512),(512,954),(174,512)],cor,w=42); poly(d,[(512,240),(680,512),(512,784),(344,512)],des,w=26)
 elif nome=='check': d.line([(170,560),(410,800),(860,220)],fill=cor,width=150,joint='curve'); d.line([(205,555),(410,745),(810,255)],fill=des,width=58,joint='curve')
 elif nome in ('estrela','estrela_vazia'):
  pts=[]
  for i in range(10):
   a=-math.pi/2+i*math.pi/5; r=430 if i%2==0 else 185; pts.append((512+math.cos(a)*r,512+math.sin(a)*r))
  if nome=='estrela': poly(d,pts,cor,w=38)
  else: d.line(pts+[pts[0]],fill=cor,width=76,joint='curve')
 elif nome=='cadeado':
  d.arc([275,90,749,610],180,360,fill=cor,width=105); d.rounded_rectangle([205,430,819,920],radius=80,fill=cor,outline=dark,width=40); d.ellipse([450,560,574,684],fill=dark); d.rectangle([488,640,536,790],fill=dark)
 elif nome=='robo':
  d.line([(512,100),(512,245)],fill=cor,width=48); d.ellipse([455,55,569,169],fill=des,outline=dark,width=28)
  d.rounded_rectangle([190,245,834,850],radius=120,fill=cor,outline=dark,width=42); d.ellipse([320,430,450,560],fill=dark); d.ellipse([574,430,704,560],fill=dark); d.rounded_rectangle([390,680,634,745],radius=30,fill=dark)
 save(im,nome)
