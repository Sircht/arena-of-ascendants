"""Telas do Mori a partir da arte pintada: corpo inteiro (seleção e splash), retrato redondo e avatar.
Uso: python ferramentas/mori/telas.py <corpo.png com fundo transparente> [avatar.png quadrado]   (numpy e pillow)
Sem o avatar pintado, ele é montado com o busto sobre um brilho de vela. A arte grande não fica no repositório."""
import os
import sys
import numpy as np
from PIL import Image, ImageFilter
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")


def limpar(im):
    """tira a névoa quase invisível em volta do recorte, que na tela vira um retângulo claro"""
    a = np.asarray(im.convert("RGBA")).copy()
    al = a[..., 3].astype(np.float32)
    a[..., 3] = np.clip((al - 90) / 150, 0, 1) * 255
    return Image.fromarray(a)


def quadro(im, larg, alt, margem):
    c = im.crop(im.getbbox())
    k = min((larg - margem * 2) / c.width, (alt - margem * 2) / c.height)
    c = c.resize((round(c.width * k), round(c.height * k)), Image.LANCZOS)
    o = Image.new("RGBA", (larg, alt), (0, 0, 0, 0))
    o.paste(c, ((larg - c.width) // 2, alt - margem - c.height))
    return o


def fundo_vela(n):
    y, x = np.mgrid[0:n, 0:n] / n
    d = np.hypot(x - .5, y - .42)
    noite, brilho = np.array([10, 18, 52.]), np.array([255, 176, 74.])
    k = np.clip(1 - d / .62, 0, 1)[..., None] ** 1.7
    return Image.fromarray(np.clip(noite * (1.15 - d[..., None] * .6) + brilho * k * .8, 0, 255).astype(np.uint8)).convert("RGBA")


if __name__ == "__main__":
    r = limpar(Image.open(sys.argv[1]))
    sel = quadro(r, 1024, 1536, 24)
    for n in ("selecao", "splash_padronizada"):
        sel.save(os.path.join(RAIZ, f"assets/mori/{n}.png"))
    cx, cy, m = 494, 330, 232                                             # rosto na arte de 1024 x 1536
    rosto = r.crop((cx - m, cy - m, cx + m, cy + m)).resize((1024, 1024), Image.LANCZOS)
    rosto = Image.merge("RGBA", (*rosto.convert("RGB").filter(ImageFilter.UnsharpMask(3, 60, 2)).split(), rosto.getchannel("A")))
    y, x = np.mgrid[0:1024, 0:1024]
    ret = np.asarray(rosto).copy()
    ret[..., 3] = ret[..., 3] * np.clip(505 - np.hypot(x - 511.5, y - 511.5), 0, 1)
    for n in ("retrato", "retrato_padronizado"):
        Image.fromarray(ret).save(os.path.join(RAIZ, f"assets/mori/{n}.png"))
    if len(sys.argv) > 2:
        av = Image.open(sys.argv[2]).convert("RGB")
    else:
        av = fundo_vela(1024)
        av.alpha_composite(rosto)
    av.convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(RAIZ, "assets/colecao/avatares/mori.webp"), quality=92)
