"""Monta provas a partir dos quadros do Godot. Uso: python ferramentas/pranchas_valeron.py pasta destino"""
from pathlib import Path
from sys import argv
from shutil import copyfile
from PIL import Image, ImageDraw, ImageFont

pasta,saida=map(Path,argv[1:])
saida.mkdir(exist_ok=True,parents=True)
def abrir(nome):
    return Image.open(pasta/(nome+'.png')).convert('RGB')
def legenda(im,x,y,t,tamanho=20,cor='#ffe1a4'):
    fonte=ImageFont.truetype('DejaVuSans-Bold.ttf',tamanho)
    ImageDraw.Draw(im).text((x,y),t,fill=cor,font=fonte)

for i,vista in enumerate(['frente','lado','costas','azimute60']):
    copyfile(pasta/f'{i:02}.png',saida/(vista+'.png'))
for vista in ['elevacao60','ffa','treino']:
    if (pasta/(vista+'.png')).exists():
        copyfile(pasta/(vista+'.png'),saida/(vista+'.png'))
frames=[abrir(f'{i:02}').resize((540,540),Image.Resampling.LANCZOS) for i in range(4,52)]
frames[0].save(saida/'Valeron.gif',save_all=True,append_images=frames[1:],duration=40,loop=0)
grupos=[['idle','walk','run','dash','hurt','die','kaykit_hurt','kaykit_die'],
        ['attack','attack2','attack3final','q_sismico','guarda','ult_quebra']]
for grupo,nome in zip(grupos,['Estados','Combate']):
    im=Image.new('RGB',(1992,98+len(grupo)*216),'#221c2a')
    legenda(im,22,20,'VALERON   /   '+nome.upper(),27)
    legenda(im,22,58,'GODOT   4.7.2',14,'#d0bdce')
    for i in range(9):
        legenda(im,208+i*198,51,('%g%%'%(i*12.5)).replace('.',','),17)
    for j,clip in enumerate(grupo):
        y=88+j*216
        legenda(im,14,y+90,clip.replace('kaykit_','kaykit/'),18)
        for i in range(9):
            foto=abrir(clip+str(i))
            im.paste(foto.resize((196,196),Image.Resampling.LANCZOS),(202+i*198,y))
    im.save(saida/(nome+'.png'))
