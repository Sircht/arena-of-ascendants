"""Acrobata fantasma da skin Grand Circus do Mori: recorta a figura que voa na folha de modelo do Christopher e monta
assets/vfx/mori/fantasma.png (256 x 512, branco com transparência: a cor vem do shader). Uso: python ferramentas/mori/fantasmas_circo.py <folha.png>"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/vfx/mori/fantasma.png")
im = np.asarray(Image.open(sys.argv[1]).convert("RGB")).astype(np.float32)
c = im[1020:1402, 1985:2150]
fundo = np.median(c[:, :6].reshape(-1, 3), 0)
a = np.clip(((c[..., 2] - c[..., 0]) - (fundo[2] - fundo[0]) - 7) / 34, 0, 1)      # o fundo é cinza quente e o fantasma é azul
a = ndimage.gaussian_filter(a, .6)
ilha, n = ndimage.label(a > .12)
a *= ndimage.binary_dilation(ilha == 1 + np.argmax(ndimage.sum(a, ilha, range(1, n + 1))), iterations=3)
lado = [np.minimum(np.arange(n), np.arange(n)[::-1]) for n in a.shape]
a *= np.clip(np.minimum(lado[0][:, None], lado[1][None]) / 8, 0, 1)
tom = np.clip(.70 + (c.mean(2) - fundo.mean()) / 90, .5, 1)
q = Image.fromarray((np.dstack([tom, tom, tom, a]) * 255).astype(np.uint8))
k = min(248 / q.width, 504 / q.height)
q = q.resize((round(q.width * k), round(q.height * k)), Image.LANCZOS)
folha = Image.new("RGBA", (256, 512), (255, 255, 255, 0))
folha.paste(q, ((256 - q.width) // 2, (512 - q.height) // 2))
folha.save(SAIDA, optimize=True)
