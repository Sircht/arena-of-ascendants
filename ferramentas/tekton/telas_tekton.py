"""Telas do Tekton a partir da arte pintada de corpo inteiro, com o mesmo corte das telas do Mori.
Uso: python ferramentas/tekton/telas_tekton.py <corpo.png transparente> [avatar.png quadrado]   (numpy e pillow)
Sem o avatar pintado, ele é o busto sobre a noite estrelada. A arte grande não fica no repositório."""
import os
import sys
import tempfile
import numpy as np
from PIL import Image, ImageDraw
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "../mori"))
import telas


def noite(n):
    """índigo com constelação dourada: linhas retas, sem círculo"""
    y, x = np.mgrid[0:n, 0:n] / n
    k = np.clip(1 - np.hypot(x - .5, y - .4) / .75, 0, 1)[..., None]
    im = Image.fromarray((np.array([16, 13, 48.]) + np.array([52, 44, 108.]) * k).astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(im)
    r = np.random.default_rng(4)
    for grupo in (((.06, .30), (.17, .12), (.33, .07), (.22, .33)), ((.94, .34), (.86, .13), (.70, .06), (.80, .30))):
        p = [(a * n, b * n) for a, b in grupo]
        d.line(p + p[:1], fill=(222, 170, 84, 255), width=max(2, n // 220))
        for a, b in p:
            s = n / 62
            d.polygon([(a, b - s), (a + s * .6, b), (a, b + s), (a - s * .6, b)], fill=(255, 220, 140, 255))
    for a, b in r.random((40, 2)):
        s = n * (.002 + .003 * r.random())
        d.polygon([(a * n, b * n - s), (a * n + s, b * n), (a * n, b * n + s), (a * n - s, b * n)], fill=(236, 226, 255, 255))
    return im


if __name__ == "__main__":
    telas.fundo_vela = noite
    corpo = telas.quadro(telas.limpar(Image.open(sys.argv[1])), 1024, 1536, 24)
    with tempfile.TemporaryDirectory() as pasta:
        corpo.save(pasta + "/corpo.png")
        telas.montar("tekton", pasta + "/corpo.png", sys.argv[2] if len(sys.argv) > 2 else None, (512, 330, 250))
