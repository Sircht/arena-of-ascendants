"""Telas da Solenne a partir da arte pintada: seleção, splash, retrato redondo e avatar.
Uso: python ferramentas/solenne/telas_solenne.py <corpo.png em fundo cinza liso> <avatar.png quadrado>   (numpy, pillow e scipy)"""
import os
import sys
import tempfile
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori"))
from telas import montar  # noqa: E402


def recortar(arq):
    """tira o fundo cinza liso ligado à beira e os vãos fechados (entre tranças, braço e capa), sem comer a armadura clara"""
    c = np.asarray(Image.open(arq).convert("RGB")).astype(np.float32)
    fundo = np.median(np.concatenate([c[:20].reshape(-1, 3), c[-20:].reshape(-1, 3)]), axis=0)
    base = ndimage.gaussian_filter(np.where((np.abs(c - fundo).max(2) < 30)[..., None], c, fundo), (40, 40, 0))   # a luz do fundo varia de leve
    d = np.abs(c - base).max(2)
    corte = np.full(d.shape, 12.)
    corte[:540, :400] = corte[540:640, :265] = 26                                              # tranças: claras e longe do cinza, dá para cortar fundo nos vãos
    lab, _ = ndimage.label(d < corte)
    beira = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    tam = np.bincount(lab.ravel())
    fora = np.isin(lab, [i for i in range(1, len(tam)) if i in beira or tam[i] > 260])
    fora[:540, :400] |= np.isin(lab, [i for i in range(1, len(tam)) if tam[i] > 40])[:540, :400]
    perto = ndimage.binary_dilation(fora, iterations=3)
    a = np.where(perto, np.clip((d - 9) / 46, 0, 1), 1.0)
    a[fora] = 0
    brilho = np.zeros_like(fora)
    brilho[260:440, 850:] = True                                        # clarão da boca da arma: some aos poucos, sem recorte
    cano = Image.new("L", (c.shape[1], c.shape[0]))
    ImageDraw.Draw(cano).polygon([(821, 301), (853, 291), (874, 292), (888, 309), (892, 343), (886, 373), (873, 378), (853, 377), (839, 381), (821, 386)], fill=1)
    brilho &= np.asarray(cano) == 0
    a = np.where(brilho & (np.abs(c - base).max(2) < 110), np.maximum(np.clip((c[..., 0] - c[..., 2] - 25) / 120, 0, 1), np.clip((c[..., 2] - 145) / 25, 0, 1)), a)
    cor = np.clip((c - base * (1 - a[..., None])) / np.maximum(a[..., None], .05), 0, 255)
    return Image.fromarray(np.dstack([cor, a * 255]).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    with tempfile.NamedTemporaryFile(suffix=".png") as f:
        recortar(sys.argv[1]).save(f.name)
        montar("solenne", f.name, sys.argv[2], (455, 190, 190))
