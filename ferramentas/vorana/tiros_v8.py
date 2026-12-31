"""Gera os dois atlas do M1 da Ember. Requer NumPy, Pillow e SciPy."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import maximum_filter

DESTINO = Path(__file__).resolve().parents[2] / "assets/vfx/projeteis"
EQUIPES = {"aliado": (255, 147, 32), "inimigo": (255, 105, 96)}
Y, X = np.mgrid[:288, :512] / 4
X = (X - 128 * .72) / 32  # pivô de nucleo/projeteis.gd
Y = (Y - 36) / 32


def suave(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def ruido(x, y):
    def amostra(i, j):
        return (np.sin(i*127.1+j*311.7)*43758.5453) % 1
    i, j = np.floor(x), np.floor(y)
    u, v = suave(0, 1, x-i), suave(0, 1, y-j)
    return ((1-u)*amostra(i,j)+u*amostra(i+1,j))*(1-v) + ((1-u)*amostra(i,j+1)+u*amostra(i+1,j+1))*v


def quadro(indice, equipe):
    # Mesmo perfil quente e cauda turbulenta da rajada do R.
    t = min(indice, 3)*.63
    u = np.clip(-X/2.8, 0, 1)
    v = Y + .24*u*np.sin(u*6-t)
    n = .7*ruido(u*7-t, v*5) + .3*ruido(u*13-1.8*t, v*9)
    corpo = 1.34-abs(v)*3.65-1.21*u+(n-.5)*(.45+1.2*u)-np.maximum(X,0)*3
    r = np.hypot(X,Y)
    fogo = np.maximum(corpo, 1.46-3.65*r)
    perda = max(0, indice-3)/4
    campo = .52*ruido(X*3,Y*4)+.48*n
    fogo -= perda*(.83*u+.35)+1.7*suave(-.08,.08,perda*.92-campo-.35+.45*u+.4*r)
    alpha = suave(.42,.5,fogo)*(1-suave(.87,1,u))
    borda = maximum_filter(alpha, 7 if equipe == EQUIPES["aliado"] else 13)*(1-suave(.35,.62,r))
    rgb = np.zeros((*X.shape,3))
    for cor, k in [((186,37,4),1), ((255,116,16),suave(.54,.75,fogo)), ((255,241,160),suave(.88,1.09,fogo))]:
        rgb += (cor-rgb)*np.asarray(k)[...,None]
    rgb = rgb*alpha[...,None]+np.array(equipe)*(1-alpha[...,None])
    a = np.maximum(alpha, borda*(.42 if equipe == EQUIPES["aliado"] else .88))
    return Image.fromarray(np.dstack((rgb,255*a)).astype('uint8')).resize((128,72),Image.Resampling.LANCZOS)


if __name__ == "__main__":
    for lado, equipe in EQUIPES.items():
        atlas = Image.new("RGBA",(1024,72))
        for i in range(8):
            atlas.paste(quadro(i,equipe),(128*i,0))
        atlas.save(DESTINO / f"vorana_{lado}.png")
