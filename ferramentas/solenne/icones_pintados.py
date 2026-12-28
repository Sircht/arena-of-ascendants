"""Ícones das skills da Solenne, recortados da folha pintada 3 x 2 (básico, Q, E / Shift, R, passiva).
Uso: python ferramentas/solenne/icones_pintados.py <folha.png>   (numpy, pillow e scipy)
Saída: assets/ui/icones_skill_pintados/solenne/solenne_<skill>.png e _pb.png (cinza = em recarga)."""
import os
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

N = 256
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ui/icones_skill_pintados/solenne")
NOMES = ("basico", "q", "e", "shift", "r", "passiva")


def tirar_nevoa(a):
    """a folha veio com névoa cinza nas beiras: o que não tem cor vira o verde escuro do fundo. O ouro e o menta têm cor e ficam."""
    f = ndimage.gaussian_filter(a, (5, 5, 0))
    cinza = np.clip(1.25 - (f.max(2) - f.min(2)) / 34, 0, 1) * np.clip((f.min(2) - 14) / 16, 0, 1)
    largo = ndimage.gaussian_filter(a, (12, 12, 0))
    cinza *= np.clip((38 - (largo[..., 0] - largo[..., 2])) / 20, 0, 1)      # o miolo branco do raio dourado não é névoa
    lab, _ = ndimage.label(cinza > .25)
    beira = set(np.unique(np.concatenate([lab[:6].ravel(), lab[-6:].ravel(), lab[:, :6].ravel(), lab[:, -6:].ravel()]))) - {0}
    k = np.clip(ndimage.gaussian_filter(ndimage.binary_dilation(np.isin(lab, list(beira)), iterations=5).astype(float), 5) * 1.2, 0, 1)[..., None]
    return a * (1 - k) + np.array([4., 22, 24]) * k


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
        c.save(os.path.join(SAIDA, "solenne_%s.png" % nome))
        b = np.asarray(c).astype(float)
        g = b[..., :3] @ [.30, .59, .11] * .62
        Image.fromarray(np.dstack([g, g, g, b[..., 3]]).astype(np.uint8)).save(os.path.join(SAIDA, "solenne_%s_pb.png" % nome))
