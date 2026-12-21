"""Gera splash_alpha/beta do Atlas a partir da arte base aprovada.
Alpha: pedra branca, ouro e azul. Beta: pedra preta, prata e vermelho.
Nao altera splash_rework.jpg. Paleta 3D em data/skins_atlas.json."""
from PIL import Image

BASE = "assets/atlas/splash_rework.jpg"


def gerar(nome, fn):
    im = Image.open(BASE).convert("HSV")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            px[x, y] = fn(*px[x, y])
    im.convert("RGB").save("assets/atlas/splash_%s.jpg" % nome, quality=90)
    print("splash_" + nome, im.size)


def alpha(hh, ss, vv):
    if ss < 90:
        return (28, int(ss * 0.55), min(255, int(vv * 1.38) + 28))
    if 105 <= hh <= 180:
        return (hh, min(255, int(ss * 1.18)), min(255, int(vv * 1.12)))
    return (hh, min(255, int(ss * 1.1)), vv)


def beta(hh, ss, vv):
    if ss < 90:
        return (hh, ss, int(vv * 0.36))
    if 105 <= hh <= 180:
        return (4, min(255, int(ss * 1.15)), vv)
    if 15 <= hh <= 60:
        return (hh, int(ss * 0.18), min(255, int(vv * 1.08)))
    return (hh, ss, vv)


if __name__ == "__main__":
    gerar("alpha", alpha)
    gerar("beta", beta)
