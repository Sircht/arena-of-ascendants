"""M1 da Ember. Gera o voo dos dois times e o impacto com NumPy, Pillow e SciPy."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

VFX = Path(__file__).resolve().parents[2] / "assets/vfx"
PALETA_IMPACTO = ["90152a", "ee3512", "ff8916", "ffdf57", "fffaca", "ffffff"]
# Halo, borda luminosa e núcleo. O vermelho identifica o disparo adversário.
PALETAS_VOO = {
    "aliado": ((255, 102, 12), (255, 181, 53), (255, 252, 124)),
    "inimigo": ((255, 23, 42), (255, 94, 57), (255, 221, 145)),
}
AA = 3


def plano(w, h, pivo):
    y, x = (np.mgrid[:h*AA, :w*AA] + .5) / AA
    return x - w*pivo, y - h/2


def suave(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def pintar_impacto(calor, opacidade, raio):
    # O halo acompanha a silhueta e é assado no atlas, sem luz ou passe extra.
    mascara = suave(0, .10, calor)
    halo = gaussian_filter(np.clip(calor*2, 0, 1), raio*AA)
    paleta = np.array([list(bytes.fromhex(c)) for c in PALETA_IMPACTO])
    t = np.where(mascara > 0, calor, .32)
    rgb = [np.interp(t, [0, .18, .38, .6, .84, 1], canal) for canal in paleta.T]
    alfa = np.maximum(mascara, .82*halo) * opacidade
    h, w = calor.shape
    rgba = np.stack([*rgb, 255*alfa], axis=-1).astype(np.uint8)
    return Image.fromarray(rgba).resize((w//AA, h//AA), Image.Resampling.LANCZOS)


def voo(i, lado):
    # Projétil em +X. O pivô (72%, 50%) coincide com o ponto da simulação.
    x, y = plano(128, 72, .72)
    fase = min(i, 3)*np.pi/2
    perda = max(0, i-3)/4
    halo, ouro, luz = PALETAS_VOO[lado]
    rgb = np.zeros((*x.shape, 3))
    alfa = np.zeros(x.shape)

    def camada(cor, a):
        # Composição pré-multiplicada. O atlas volta a alfa reto ao salvar.
        peso = np.clip(a, 0, 1)
        rgb[:] += (cor-rgb)*peso[..., None]
        alfa[:] += (1-alfa)*peso

    # Só o núcleo e o halo local. Depois do contato, o brilho apaga no pivô.
    if i < 4:
        r = np.hypot((x+2)/20.5, y/(6.6-1.7*suave(-7, 19, x)))
        camada(halo, .57*np.exp(-((x+2)/24)**2-(y/14)**2))
        camada(halo, .93*np.exp(-.57*r*r))
        camada(ouro, .95*suave(1.44, .88, r))
        boca = suave(-27, -12, x+1.7*np.sin(1.3*y+fase))
        camada(luz, suave(1.07, .88, r)*boca)
    else:
        camada(halo, .48*(1-perda)**2*np.exp(-(x*x+y*y)/100))

    borda = suave(0, 9, 36-abs(y))*suave(36, 26, abs(x))
    cor = rgb / np.maximum(.0001, alfa)[..., None]
    rgba = np.dstack((cor, 255*alfa*borda)).clip(0, 255).astype(np.uint8)
    return Image.fromarray(rgba).resize((128, 72), Image.Resampling.LANCZOS)


def impacto(i):
    # +X segue o disparo. O centro abre antes de os fragmentos desacelerarem.
    x, y = plano(192, 192, .5)
    t = i/12
    abre = 1-(1-t)**3
    pulso = max(0, 1-abs(i-1)/3.25)
    r = np.hypot(x, y)
    ang = np.arctan2(y, x)
    borda = 1+.10*np.sin(5*ang+3*t)+.08*np.cos(9*ang-6*t)
    fogo = 1.65*pulso - r/(18*borda)
    # Reflexo muito breve, seguido por duas cristas de fogo interrompidas.
    fogo = np.maximum(fogo, 1.4*pulso - np.sqrt(abs(x)/37) - np.sqrt(abs(y)/6))
    for sinal in [-1, 1]:
        a = np.arctan2(sinal*y, x)
        onda = 14+34*abre + 5*np.sin(3*a+5*t) + 1.8*np.cos(7*a)
        faixa = (1-.89*t) - abs(r-onda)/(9-6*t) - ((a-1.7-.55*t)/1.45)**2
        fogo = np.maximum(fogo, faixa - 1.4*t)
    # Ângulo, alcance, meia largura e curvatura de cada estilhaço.
    for j, (graus, alcance, largura, curva) in enumerate([
        (-72, 75, 6, -8), (-39, 91, 11, 10), (-23, 68, 4, 6),
        (-4, 86, 8, 4), (17, 63, 6, -4), (37, 95, 10, -12),
        (68, 72, 5, -4), (104, 55, 4, 6), (141, 75, 6, 8),
        (164, 53, 4, -2), (208, 72, 5, -5), (238, 57, 4, 4),
    ]):
        a = np.deg2rad(graus)
        u = x*np.cos(a) + y*np.sin(a)
        v = y*np.cos(a) - x*np.sin(a) - curva*(u/alcance)**2
        ponta = alcance*(.44+.56*abre)
        comprimento = alcance*(.68*(1-t)**2 + .065 + .09*(j % 3))
        k = (ponta-u)/comprimento
        perfil = np.minimum(k*1.65, (1-k)*3.2)
        lasca = perfil - abs(v)/(largura*(.74-.66*t))
        fogo = np.maximum(fogo, lasca*(1-.53*t))
        # Faísca destacada, com queda discreta ao esfriar.
        brasa = .82-.42*t - abs(u-ponta*(.72+.09*(j % 4)))/6 - abs(v-(-1)**j*8-6*t*t)/2.8
        fogo = np.maximum(fogo, brasa)
    return pintar_impacto(fogo, 1-suave(.53, 1, t), 5)


if __name__ == "__main__":
    for lado in PALETAS_VOO:
        atlas = Image.new("RGBA", (1024, 72))
        for i in range(8):
            atlas.paste(voo(i, lado), (128*i, 0))
        atlas.save(VFX / f"projeteis/vorana_{lado}.png")
    atlas = Image.new("RGBA", (768, 576))
    for i in range(12):
        atlas.paste(impacto(i), (192*(i % 4), 192*(i//4)))
    atlas.save(VFX / "vorana/impacto_m1.png")
