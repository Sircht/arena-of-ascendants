"""Telas do Anthares a partir da arte pintada: seleção, splash, retrato redondo e avatar.
Uso: python ferramentas/anthares/telas_anthares.py <corpo.png em fundo cinza liso> <avatar.png quadrado>   (numpy, pillow e scipy)"""
import os
import sys
import tempfile
import numpy as np
from PIL import Image
from scipy import ndimage
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori"))
from telas import montar  # noqa: E402


def recortar(arq):
    """tira o fundo cinza liso ligado à beira e descola o cinza da borda e do brilho do fogo"""
    c = np.asarray(Image.open(arq).convert("RGB")).astype(np.float32)
    fundo = np.median(np.concatenate([c[:20].reshape(-1, 3), c[-20:].reshape(-1, 3)]), axis=0)
    d = np.abs(c - fundo).max(2)
    lab, _ = ndimage.label(d < 26)
    beira = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    tam = np.bincount(lab.ravel())
    fora = np.isin(lab, [i for i in range(1, len(tam)) if i in beira or tam[i] > 150])
    perto = ndimage.binary_dilation(fora, iterations=14)
    a = np.where(perto, np.clip((d - 10) / 95, 0, 1), 1.0)
    a[fora] *= np.clip((d[fora] - 10) / 16, 0, 1)
    cor = np.clip((c - fundo * (1 - a[..., None])) / np.maximum(a[..., None], .05), 0, 255)
    return Image.fromarray(np.dstack([cor, a * 255]).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    with tempfile.NamedTemporaryFile(suffix=".png") as f:
        recortar(sys.argv[1]).save(f.name)
        montar("anthares", f.name, sys.argv[2], (572, 178, 158))
