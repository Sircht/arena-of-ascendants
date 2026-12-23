"""Monta as duas artes do Valeron Alpha a partir do modelo do jogo.
1) xvfb-run -a godot --path . --rendering-driver opengl3 -s res://ferramentas/prova_valeron.gd -- <pasta> - skin=alpha splash:guarda:.6 splash:idle:0
2) python3 ferramentas/valeron/arte_alpha.py <pasta>
As artes em uso no jogo agora são pintadas (key art aprovada em 22/12/2026); este script só monta a
versão 3D para comparar e não escreve mais em assets/war.
Sai na própria <pasta>: splash_valeron_alpha.webp (figura solta da seleção, 768 x 1152) e
arte_valeron_alpha.webp (tela cheia da Coleção, 1824 x 1088). Precisa de numpy e pillow."""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from pintura import LEAO, LEAO_LINHAS
SAIDA = sys.argv[1] if len(sys.argv) > 1 else "."


def figura(arq, larg, alt):
    i = Image.open(arq)
    i = i.crop(i.getbbox())
    k = min(larg / i.width, alt / i.height)
    return i.resize((round(i.width * k), round(i.height * k)), Image.LANCZOS)


def selecao(pasta):
    f = figura(os.path.join(pasta, "splash_guarda.png"), 720, 1110)
    c = Image.new("RGBA", (768, 1152))
    c.paste(f, ((768 - f.width) // 2, 1125 - f.height))
    c.save(os.path.join(SAIDA, "splash_valeron_alpha.webp"), quality=92, method=6)


def tela(pasta):
    """Céu azul com a constelação de Leão atrás dele, a mesma desenhada na capa."""
    L, A = 1824, 1088
    y, x = np.mgrid[0:A, 0:L] / np.array([A, L]).reshape(2, 1, 1)
    luz = np.exp(-(((x - .5) / .34) ** 2 + ((y - .42) / .5) ** 2))[..., None]
    fundo = np.array([8, 13, 34]) + luz * np.array([42, 92, 168])
    c = Image.fromarray(np.clip(fundo, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(c)
    rnd = np.random.default_rng(5)
    for px, py, r in zip(rnd.uniform(0, L, 240), rnd.uniform(0, A, 240), rnd.uniform(.6, 2.2, 240)):
        d.ellipse((px - r, py - r, px + r, py + r), fill=(150, 200, 255))
    P = np.array([p[:2] for p in LEAO], float)
    P = (P - P.min(0)) / np.ptp(P, axis=0)
    # deitada no céu: o lado comprido da constelação vai na largura da tela
    P = np.stack([.06 + .88 * P[:, 1], .10 + .62 * P[:, 0]], 1) * (L, A)
    for a, b in LEAO_LINHAS:
        d.line((*P[a], *P[b]), fill=(70, 150, 225), width=4)
    brilho = Image.new("RGB", (L, A))
    b = ImageDraw.Draw(brilho)
    for px, py in P:
        b.ellipse((px - 26, py - 26, px + 26, py + 26), fill=(60, 160, 255))
        for r1, r2 in ((22, 4), (4, 22)):
            d.polygon([(px - r1, py), (px, py - r2), (px + r1, py), (px, py + r2)], fill=(225, 248, 255))
    c = Image.fromarray(np.clip(np.asarray(c, int) + np.asarray(brilho.filter(ImageFilter.GaussianBlur(18)), int), 0, 255).astype(np.uint8))
    f = figura(os.path.join(pasta, "splash_idle.png"), 1300, 1010)
    c.paste(f, (L // 2 - round(f.width * .43), 1060 - f.height), f)
    c.save(os.path.join(SAIDA, "arte_valeron_alpha.webp"), quality=88, method=6)


if __name__ == "__main__":
    selecao(sys.argv[1])
    tela(sys.argv[1])
