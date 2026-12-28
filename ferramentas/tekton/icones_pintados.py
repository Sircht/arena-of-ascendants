"""Ícones das skills do Tekton, recortados da folha pintada 3 x 2 (passiva, básico, Q / E, Shift, R).
Uso: python ferramentas/tekton/icones_pintados.py <folha.png>   (numpy, pillow e scipy)
Na folha, o E tinha uma cruz verde e o Q um círculo no chão: aqui viram a linha acesa e o chão rachado do kit.
Saída: assets/ui/icones_skill_pintados/tekton/tekton_<skill>.png e _pb.png (cinza = em recarga)."""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

N = 256
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ui/icones_skill_pintados/tekton")
NOMES = ("passiva", "basico", "q", "e", "shift", "r")
FOLGA = {"passiva": .10, "e": .13, "r": .12, "shift": .04, "q": .04}   # o recorte é redondo: afasta das quinas
CIANO, CLARO, OURO = (30, 178, 255), (205, 248, 255), (255, 190, 62)


def luz(im, formas, brilho):
    """polígonos de corte seco com um clarão por baixo"""
    c = Image.new("RGB", im.size)
    d = ImageDraw.Draw(c)
    for p, cor in formas:
        d.polygon(p, fill=cor)
    a = np.asarray(im).astype(float) + np.asarray(c.filter(ImageFilter.GaussianBlur(brilho))).astype(float) * 1.1
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    for p, cor in formas:
        d.polygon(p, fill=cor)
    return im


def noite(im, dentro):
    """apaga a parte marcada (0 a 1) com o azul da noite"""
    k = ndimage.gaussian_filter(dentro.astype(float), 5)[..., None]
    return Image.fromarray((np.asarray(im) * (1 - k) + np.array([6, 10, 40.]) * k).astype(np.uint8))


def linha_acesa(im):
    y, x = np.mgrid[0:512, 0:512]
    im = noite(im, (x > 138) & (x < 366) | (y < 130) | (y > 352))
    faixa = lambda h, cor: ([(118, 256 - h), (394, 256 - h), (394, 256 + h), (118, 256 + h)], cor)
    im = luz(im, [faixa(30, (16, 92, 214)), faixa(19, CIANO), faixa(8, CLARO)], 16)
    s = [(256, 172), (270, 242), (330, 256), (270, 270), (256, 340), (242, 270), (182, 256), (242, 242)]
    return luz(im, [(s, OURO), ([(256 + (a - 256) * .55, 256 + (b - 256) * .55) for a, b in s], (255, 246, 206))], 12)


def chao_rachado(im):
    y, x = np.mgrid[0:512, 0:512]
    obelisco = (y < 318) & (np.abs(x - 262) < 100)
    im = noite(im, (y > 292) & ~obelisco | (np.abs(x - 262) >= 118) & (y > 250))
    r = np.random.default_rng(7)
    formas = []
    for i in range(9):   # rachaduras: pontas tortas saindo do pé, mais largas para os lados
        a = np.pi * (.04 + .92 * i / 8) + r.uniform(-.06, .06)
        L = r.uniform(.8, 1.1) * (215 - 95 * np.sin(a))
        ponta = np.array([262 + np.cos(a) * L, 352 + np.sin(a) * L * .62])
        n = np.array([-np.sin(a), np.cos(a)])
        meio = np.array([262, 352]) * .5 + ponta * .5 + n * r.uniform(-12, 12)
        for g, cor in ((17, CIANO), (8, CLARO)):
            formas.append(([(262, 340), tuple(meio + n * g), tuple(ponta), tuple(meio - n * g)], cor))
    im = luz(im, sorted(formas, key=lambda f: f[1][0]), 14)
    pedras = []
    for cx, cy, t in ((120, 318, 24), (400, 312, 28), (74, 372, 17), (446, 366, 18), (164, 280, 13), (366, 274, 14)):
        pedras += [([(cx - t, cy + t * .4), (cx - t * .2, cy - t), (cx + t, cy - t * .1), (cx + t * .3, cy + t * .8)], (46, 40, 122)),
                   ([(cx - t, cy + t * .4), (cx - t * .2, cy - t), (cx + t * .1, cy)], (104, 96, 212))]
    d = ImageDraw.Draw(im)
    for p, cor in pedras:
        d.polygon(p, fill=cor)
    return im


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    folha = Image.open(sys.argv[1]).convert("RGB")
    for i, nome in enumerate(NOMES):
        x, y = i % 3 * 512, i // 3 * 512
        im = folha.crop((x + 3, y + 3, x + 509, y + 509)).resize((512, 512), Image.LANCZOS)
        im = {"e": linha_acesa, "q": chao_rachado}.get(nome, lambda v: v)(im)
        f = int(512 * FOLGA.get(nome, 0))
        im = Image.fromarray(np.pad(np.asarray(im), ((f, f), (f, f), (0, 0)), "edge")).resize((512, 512), Image.LANCZOS)
        yy, xx = np.mgrid[0:512, 0:512]
        redondo = np.clip(254.5 - np.hypot(xx - 255.5, yy - 255.5), 0, 1) * 255
        c = Image.fromarray(np.dstack([np.asarray(im), redondo]).astype(np.uint8)).resize((N, N), Image.LANCZOS)
        c.save(os.path.join(SAIDA, "tekton_%s.png" % nome))
        b = np.asarray(c).astype(float)
        g = b[..., :3] @ [.30, .59, .11] * .62
        Image.fromarray(np.dstack([g, g, g, b[..., 3]]).astype(np.uint8)).save(os.path.join(SAIDA, "tekton_%s_pb.png" % nome))
