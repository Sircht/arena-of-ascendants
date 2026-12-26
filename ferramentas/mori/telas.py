"""Telas do Mori a partir da arte aprovada: recorte de corpo inteiro (seleção e splash), retrato e avatar.
Uso: python ferramentas/mori/telas.py <arte de frente> <arte do cemitério>   (numpy, opencv e pillow)
A arte original não fica no repositório; só o resultado em assets/mori e assets/colecao/avatares."""
import os
import sys
import cv2
import numpy as np
from PIL import Image, ImageFilter
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../..")


def recorte(im):
    """tira o fundo cinza liso e a sombra do chão; o vão entre braço, pernas e pano também"""
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    lum, sat = a.mean(2), a.max(2) - a.min(2)
    borda = np.concatenate([lum[:200, :60], lum[:200, -60:]], 1).mean()
    liso = cv2.GaussianBlur((a - cv2.GaussianBlur(a, (0, 0), 3)) ** 2, (0, 0), 3).mean(2)
    fundo = (sat < 14) & (np.abs(lum - borda) < 26) & (liso < 14)
    # em volta da vela o cinza é morno, e atrás das flores do ombro ele aparece em retalhos
    L = a.shape[1] / 724
    y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]] / L
    fundo |= (liso < 26) & (sat < 74) & (lum < 176) & (np.hypot(x - 210, (y - 112) * .8) < 46)
    ombro = (x > 398) & (x < 640) & (y > 60) & (y < 330)
    fundo |= ombro & (sat < 20) & (np.abs(lum - borda) < 24) & (liso < 60)
    m = np.full(lum.shape, cv2.GC_PR_FGD, np.uint8)
    n, marca, est, _ = cv2.connectedComponentsWithStats(cv2.erode(fundo.astype(np.uint8), np.ones((3, 3))))
    for i in range(1, n):
        if est[i, 4] > (40 if ombro[marca == i].any() else 260):
            m[marca == i] = cv2.GC_BGD
    chao = (sat < 16) & (np.arange(len(lum))[:, None] > len(lum) * .90) & (liso < 30)
    m[chao & (m != cv2.GC_BGD)] = cv2.GC_PR_BGD
    m[(sat > 40) | (lum < 34)] = cv2.GC_FGD
    m[:8], m[-8:], m[:, :6], m[:, -6:] = 0, 0, 0, 0
    cv2.grabCut(np.asarray(im.convert("RGB"))[..., ::-1].copy(), m, None, np.zeros((1, 65)), np.zeros((1, 65)), 4, cv2.GC_INIT_WITH_MASK)
    f = ((m == 1) | (m == 3)).astype(np.uint8)
    n, marca, est, _ = cv2.connectedComponentsWithStats(f)
    f = np.isin(marca, [i for i in range(1, n) if est[i, 4] > 500]).astype(np.float32)
    al = np.clip(cv2.GaussianBlur(f, (0, 0), 1.1) * 1.9 - .75, 0, 1)
    dentro = cv2.erode(f, np.ones((5, 5)))                                # beira sem o cinza: puxa a cor de dentro
    peso = cv2.GaussianBlur(dentro, (0, 0), 3) + 1e-4
    puxa = np.dstack([cv2.GaussianBlur(a[..., k] * dentro, (0, 0), 3) / peso for k in range(3)])
    k = ((1 - dentro) * (peso > .02))[..., None] * .85
    return Image.fromarray(np.dstack([np.clip(a * (1 - k) + puxa * k, 0, 255), al * 255]).astype(np.uint8), "RGBA")


def quadro(im, larg, alt, margem):
    c = im.crop(im.getbbox())
    k = min((larg - margem * 2) / c.width, (alt - margem * 2) / c.height)
    c = c.resize((round(c.width * k), round(c.height * k)), Image.LANCZOS)
    o = Image.new("RGBA", (larg, alt), (0, 0, 0, 0))
    o.paste(c, ((larg - c.width) // 2, alt - margem - c.height))
    return o


if __name__ == "__main__":
    frente, cena = (Image.open(p).convert("RGB") for p in sys.argv[1:3])
    r = recorte(frente)
    sel = quadro(r, 1024, 1536, 24)
    for n in ("selecao", "splash_padronizada"):
        sel.save(os.path.join(RAIZ, f"assets/mori/{n}.png"))
    L = frente.width / 724                                                # coordenadas medidas na arte com 724 de largura
    cx, cy, m = 322 * L, 172 * L, 142 * L
    rosto = r.crop([round(v) for v in (cx - m, cy - m, cx + m, cy + m)]).resize((1024, 1024), Image.LANCZOS)
    rosto = Image.merge("RGBA", (*rosto.convert("RGB").filter(ImageFilter.UnsharpMask(3, 60, 2)).split(), rosto.getchannel("A")))
    y, x = np.mgrid[0:1024, 0:1024]
    disco = np.clip(505 - np.hypot(x - 511.5, y - 511.5), 0, 1)
    ret = np.asarray(rosto).copy()
    ret[..., 3] = ret[..., 3] * disco
    for n in ("retrato", "retrato_padronizado"):
        Image.fromarray(ret).save(os.path.join(RAIZ, f"assets/mori/{n}.png"))
    w = cena.width
    ceu = cena.crop([round(v * w) for v in (.62, .0, .92, .30)]).resize((1024, 1024), Image.LANCZOS).filter(ImageFilter.GaussianBlur(5)).convert("RGBA")
    ceu.alpha_composite(rosto)
    ceu.convert("RGB").resize((512, 512), Image.LANCZOS).save(os.path.join(RAIZ, "assets/colecao/avatares/mori.webp"), quality=90)
