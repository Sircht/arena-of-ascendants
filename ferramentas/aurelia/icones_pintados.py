"""Ícones pintados das skills da Aurelia, montados com as peças do próprio modelo (maça, escudo, elmo, asas).
Uso: python ferramentas/aurelia/icones_pintados.py [q e r shift basico passiva]   (precisa de bpy, numpy, pillow e scipy)
Saída: assets/ui/icones_skill_pintados/aurelia/aurelia_<skill>.png e _pb.png (cinza = em recarga). Contas e luz: as do Mori."""
import importlib.util
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import gerar  # noqa: F401  (modelo, pintura e prioridades de textura daqui, antes dos do Mori)
from modelo import J, PA

_s = importlib.util.spec_from_file_location("icones_mori", os.path.join(AQUI, "../mori/icones_pintados.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
peca, luz, render, rot, fundo, halo, fita, junta, vazio, N = (getattr(_m, k) for k in ("peca", "luz", "render", "rot", "fundo", "halo", "fita", "junta", "vazio", "N"))
OURO, CLARO, FUNDO, BORDA, VERDE = (255, 201, 60), (255, 248, 220), (120, 104, 96), (138, 84, 24), (120, 240, 130)
MACA, ESC = J["maca"] - (0, PA["centro"], 0), J["escudo"] + (0, 0, .10)


def raios(im, x, y, r0, r1, n, larg, giro=0.0, cor=OURO, achata=1.0, forca=210, menor=.7):
    """raios de sol 2D, borrados na ponta"""
    c = Image.new("RGBA", (N, N), (*cor, 0))
    d = ImageDraw.Draw(c)
    for k in range(n):
        a = np.radians(360 / n * k + giro)
        q = 1 if k % 2 == 0 else menor
        u, v = np.array([np.cos(a), np.sin(a) * achata]), np.array([-np.sin(a), np.cos(a) * achata])
        p = np.array([x, y])
        d.polygon([tuple(z * N) for z in (p + u * r0 - v * larg * .35, p + u * r1 * q - v * larg, p + u * r1 * q + v * larg, p + u * r0 + v * larg * .35)], fill=(*cor, int(forca * (1 if q == 1 else .7))))
    a = np.asarray(c.filter(ImageFilter.GaussianBlur(5))).astype(float)
    yy, xx = np.mgrid[0:N, 0:N] / N
    a[..., 3] *= np.clip(1.15 - np.hypot(xx - x, (yy - y) / achata) / r1, 0, 1)
    return Image.alpha_composite(im.convert("RGBA"), Image.fromarray(a.astype(np.uint8)))


def aro(im, x, y, rx, ry, larg):
    a = np.linspace(0, 2 * np.pi, 13)
    return fita(im, [(x + np.cos(t) * rx, y + np.sin(t) * ry) for t in a], [larg] * 13, OURO, CLARO, BORDA)


def basico():
    peca(["mc_"], MACA + (0, .16, 0), rot(-14, -24, 138), (.10, .02, 0), 1.75)
    im = render(.86)
    b = halo(fundo(cor=FUNDO), .62, .38, .55, OURO, .55)
    b = fita(b, [(.08, .52), (.12, .80), (.40, .95), (.74, .86), (.94, .60), (.93, .32)], [0, .05, .11, .15, .16, .10, 0], OURO, CLARO, BORDA)
    return halo(junta(b, im), .68, .33, .26, OURO, .55)


def q():
    peca(["mc_"], MACA + (0, .05, 0), rot(8, 14, 180), (0, .22, 0), 1.35)
    im = render(.92)
    b = halo(fundo(cor=FUNDO, cy=.7), .5, .74, .60, OURO, .8)
    b = raios(b, .5, .82, .0, .95, 22, .040, 4, (255, 224, 130), forca=190)
    b = aro(b, .5, .80, .43, .135, .045)
    b = aro(b, .5, .80, .28, .080, .026)
    return halo(halo(junta(b, im), .5, .80, .30, CLARO, .95), .5, .35, .24, OURO, .5)


def e():
    peca(["es_"], ESC, rot(4, -16, 5), (0, 0, 0), 1.34)
    im = render(.90)
    b = halo(fundo(cor=FUNDO), .5, .5, .60, OURO, .75)
    p = [(.5 + .43 * np.sin(np.radians(45 * k + 22.5)), .5 + .43 * np.cos(np.radians(45 * k + 22.5))) for k in range(9)]
    for x, y in zip(p, p[1:]):
        m = tuple((np.array(x) + y) / 2)
        b = fita(b, [x, m, y], [.040, .046, .040], OURO, CLARO, BORDA)
    return halo(junta(b, im), .5, .455, .24, VERDE, .75)


def r():
    peca(["asa_"], (0, 1.62, -.30), np.eye(3), (0, .02, -.6), .60)
    peca(["elmo", "viseira", "fresta", "gorjal", "ombreira", "couraca", "busto", "sol_peito", "mecha"], (0, 1.62, 0), rot(6), (0, -.38, .2), 1.70)
    peca(["halo"], (0, 2.15, -.02), rot(16), (0, .62, .2), 1.35)
    luz("POINT", (0, .3, 1.8), 26, (1, .86, .5), .4)
    im = render(.90)
    b = halo(fundo(cor=(150, 116, 70)), .5, .46, .66, OURO, .95)
    b = raios(b, .5, .46, .1, .75, 24, .030, 0, (255, 232, 150))
    return halo(junta(b, im), .5, .20, .26, OURO, .65)


def shift():
    peca(["mc_"], MACA + (0, .10, 0), rot(10, -20, 28), (.02, .04, 0), 1.62)
    im = render(.92)
    b = halo(fundo(cor=FUNDO, cy=.7), .46, .72, .60, OURO, .9)
    b = raios(b, .44, .74, .0, .85, 18, .045, 8, (255, 220, 120), .8)
    b = aro(b, .46, .82, .44, .11, .040)
    d = ImageDraw.Draw(b)
    for x, y, t, g in ((.12, .56, .055, 20), (.86, .60, .060, 60), (.22, .40, .035, 10), (.80, .42, .038, 35), (.93, .74, .040, 0), (.06, .72, .038, 45)):      # lascas do chão
        for k, c in ((1.25, (30, 24, 30)), (1, (112, 98, 92)), (.55, (166, 146, 126))):
            d.polygon([((x + np.cos(np.radians(g + a)) * t * k * f) * N, (y + np.sin(np.radians(g + a)) * t * k * f) * N) for a, f in ((0, 1), (70, .8), (150, 1.1), (230, .8), (300, 1))], fill=(*c, 255))
    return halo(junta(b, im), .42, .66, .30, OURO, .6)


def passiva():
    peca(["elmo", "viseira", "fresta", "gorjal", "mecha"], (0, 1.78, 0), rot(8, 26, 0), (-.02, -.02, 0), 2.7)
    im = render(.86)
    b = halo(fundo(cor=FUNDO), .5, .5, .62, OURO, .9)
    b = raios(b, .5, .5, .2, .62, 16, .050, 11.25, (255, 226, 130))
    return halo(junta(b, im), .5, .92, .34, VERDE, .5)


if __name__ == "__main__":
    os.makedirs(_m.SAIDA, exist_ok=True)
    _m.limpar()
    _m.MAT = _m.material()
    for nome, f in (("basico", basico), ("q", q), ("e", e), ("r", r), ("shift", shift), ("passiva", passiva)):
        if len(sys.argv) < 2 or nome in sys.argv[1:]:
            _m.gravar(nome, f())
            print("ícone", nome)
