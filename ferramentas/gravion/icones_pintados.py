"""Ícones das skills do Gravion, recortados da folha pintada 3 x 2 (básico, Q, E / Shift, R, passiva).
Uso: python ferramentas/gravion/icones_pintados.py <folha.png>   (numpy, pillow e scipy)
Saída: assets/ui/icones_skill_pintados/gravion/gravion_<skill>.png e _pb.png (cinza = em recarga)."""
import os
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

N = 256
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ui/icones_skill_pintados/gravion")
NOMES = ("basico", "q", "e", "shift", "r", "passiva")


def tirar_nevoa(a):
    """a folha tem manchas claras de névoa nas beiras: viram o azul da noite. Lâmina não entra, porque tem quina e cor."""
    f = ndimage.gaussian_filter(a, (6, 6, 0))
    claro = f.min(2) > 44
    m = claro & (f.max(2) - f.min(2) < 74) & (ndimage.gaussian_gradient_magnitude(a.mean(2), 1.5) < 5)
    m = ndimage.binary_opening(m, iterations=6)
    lab, n = ndimage.label(m)
    beira = set(np.unique(np.concatenate([lab[:14].ravel(), lab[-14:].ravel(), lab[:, :14].ravel(), lab[:, -14:].ravel()]))) - {0}
    m = np.isin(lab, [i for i in beira if (lab == i).sum() > 900])
    k = np.clip(ndimage.gaussian_filter(ndimage.binary_dilation(m, iterations=16).astype(float), 7) * 1.25, 0, 1)[..., None]
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w] / h
    noite = np.array([8, 16, 58.]) + np.array([6, 14, 40.]) * np.clip(1 - np.hypot(x - .5, y - .5) / .7, 0, 1)[..., None]
    return a * (1 - k) + noite * k


if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    folha = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(float)
    L = folha.shape[0] // 2
    for i, nome in enumerate(NOMES):
        y, x = i // 3 * L, i % 3 * L
        a = np.clip(tirar_nevoa(folha[y + 6:y + L - 6, x + 6:x + L - 6]), 0, 255)
        im = Image.fromarray(a.astype(np.uint8)).resize((512, 512), Image.LANCZOS).filter(ImageFilter.UnsharpMask(2, 60, 2))
        yy, xx = np.mgrid[0:512, 0:512]
        redondo = np.clip(254.5 - np.hypot(xx - 255.5, yy - 255.5), 0, 1) * 255
        c = Image.fromarray(np.dstack([np.asarray(im), redondo]).astype(np.uint8)).resize((N, N), Image.LANCZOS)
        c.save(os.path.join(SAIDA, "gravion_%s.png" % nome))
        b = np.asarray(c).astype(float)
        g = b[..., :3] @ [.30, .59, .11] * .62
        Image.fromarray(np.dstack([g, g, g, b[..., 3]]).astype(np.uint8)).save(os.path.join(SAIDA, "gravion_%s_pb.png" % nome))
