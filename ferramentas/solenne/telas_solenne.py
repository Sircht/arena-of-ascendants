"""Telas da Solenne a partir da arte pintada: seleção, splash, retrato redondo e avatar.
Uso: python ferramentas/solenne/telas_solenne.py <corpo.png em fundo cinza liso> [avatar.png quadrado]   (numpy, pillow e scipy)"""
import os
import sys
import tempfile
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori"))
from telas import montar  # noqa: E402


def fundo_nascer(n):
    """fundo do avatar: raios facetados de sol nascendo no verde escuro, em tons chapados"""
    k = n * 2
    im = Image.new("RGB", (k, k), (10, 52, 58))
    d = ImageDraw.Draw(im)
    cx, cy = k * .62, k * .66
    for i in range(18):
        a, b = 2 * np.pi * i / 18, 2 * np.pi * (i + (.62 if i % 2 else .4)) / 18
        meio = (a + b) / 2
        r = k * (1.3 if i % 2 else .62)
        ponta = lambda ang, raio: (cx + np.cos(ang) * raio, cy + np.sin(ang) * raio)
        if i % 2:
            d.polygon([(cx, cy), ponta(a, r), ponta(meio, r)], fill=(24, 92, 92))
            d.polygon([(cx, cy), ponta(meio, r), ponta(b, r)], fill=(17, 73, 76))
        else:
            d.polygon([(cx, cy), ponta(a, r * .8), ponta(meio, r)], fill=(255, 196, 84))
            d.polygon([(cx, cy), ponta(meio, r), ponta(b, r * .8)], fill=(222, 146, 44))
    return im.resize((n, n), Image.LANCZOS).convert("RGBA")


def avatar_do_corpo(corpo, rosto, saida):
    """avatar montado com o busto do corpo inteiro, para sair no mesmo traço"""
    x, y, m = rosto
    fundo = fundo_nascer(1024)
    fundo.alpha_composite(corpo.crop((x - m, y - m, x + m, y + m)).resize((1024, 1024), Image.LANCZOS))
    fundo.convert("RGB").save(saida)


def recortar(arq):
    """tira o fundo cinza liso ligado à beira e os vãos fechados (entre tranças, braço e capa)"""
    c = np.asarray(Image.open(arq).convert("RGB")).astype(np.float32)
    fundo = np.median(np.concatenate([c[:20].reshape(-1, 3), c[-20:].reshape(-1, 3)]), axis=0)
    base = np.broadcast_to(fundo, c.shape)
    d = np.abs(c - base).max(2)
    d = np.maximum(d, 3 * np.abs((c[..., 1] - c[..., 0]) - (base[..., 1] - base[..., 0])))    # o verde da capa é quase da altura do cinza
    lab, _ = ndimage.label(d < 14)
    beira = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    tam = np.bincount(lab.ravel())
    fora = np.isin(lab, [i for i in range(1, len(tam)) if i in beira or tam[i] > 150])
    perto = ndimage.binary_dilation(fora, iterations=3)
    a = np.where(perto, np.clip((d - 9) / 46, 0, 1), 1.0)
    a[fora] = 0
    cor = np.clip((c - base * (1 - a[..., None])) / np.maximum(a[..., None], .05), 0, 255)
    return Image.fromarray(np.dstack([cor, a * 255]).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as pasta:
        corpo, avatar = os.path.join(pasta, "corpo.png"), os.path.join(pasta, "avatar.png")
        im = recortar(sys.argv[1])
        im.save(corpo)
        avatar_do_corpo(im, (430, 215, 205), avatar)
        montar("solenne", corpo, sys.argv[2] if len(sys.argv) > 2 else avatar, (425, 190, 185))
