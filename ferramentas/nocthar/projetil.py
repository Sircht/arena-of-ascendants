"""Pinta o projetil do Q do Nocthar: orbe do eclipse com ponta, SEM corrente (ela so aparece no acerto).

Uso, na raiz do repo: python ferramentas/nocthar/projetil.py
Saida: assets/vfx/projeteis/dk_q_aliado.png e dk_q_inimigo.png, 8 celulas de 128 x 72:
4 de voo e 4 de erosao, no mesmo formato e pivo (0,72 da largura) que nucleo/projeteis.gd le.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

W, H, S = 128, 72, 4
CX, CY = .72 * W - 6, H / 2
SAIDA = Path(__file__).resolve().parents[2] / "assets/vfx/projeteis"
TIME = {"aliado": (64, 220, 255), "inimigo": (255, 84, 72)}


def celula(i, time):
    y, x = np.mgrid[0:H * S, 0:W * S] / S
    dx, dy = x - CX, y - CY
    r = np.hypot(dx, dy)
    fase = i % 4 * np.pi / 2
    img = np.zeros((H * S, W * S, 4))
    def por(m, cor, a=1.0):
        m = np.clip(m, 0, 1)[..., None] * a
        c = np.array(cor) / 255
        img[..., :3] = img[..., :3] * (1 - m) + c * m
        img[..., 3:] = np.maximum(img[..., 3:], m)
    lim = lambda d: np.clip(d * S + .5, 0, 1)
    # cauda curta de sombra: tres linguas largas, soltas, nada que pareca elo
    for k, (alt, comp, gros) in enumerate(((0, 50, 9), (-8, 34, 6), (8, 34, 6))):
        t = np.clip(-dx / (comp + 3 * np.sin(fase + k * 2)), 0, 1)
        meio = alt * (1 - .5 * t) + 2.6 * np.sin(t * 5 - fase + k) * t
        m = lim(gros * (1 - t) ** .8 - np.abs(dy - meio)) * (dx < 0) * (t < 1)
        por(m, (66, 24, 132))
        por(lim(gros * .5 * (1 - t * 1.25) - np.abs(dy - meio)) * (dx < 0) * (t < .8), (160, 92, 255))
    # ponta de lanca: a lua dourada abracando a frente do orbe
    lua = np.minimum(18.5 - r, np.hypot(dx + 7, dy) - 17.5)
    ponta = np.minimum(lim(5.2 * (1 - (dx - 13) / 19) - np.abs(dy)), (dx > 11))
    por(np.maximum(lim(lua), ponta), (226, 160, 62))
    por(np.maximum(lim(np.minimum(lua, -dy - 1)), ponta * (dy < 0)), (255, 224, 140))
    # orbe negro com brilho violeta na borda
    por(lim(13.5 - r), (176, 104, 255))
    por(lim(11.6 - np.hypot(dx + .8, dy - .6)), (22, 9, 44))
    por(lim(2.4 - np.hypot(dx + 4, dy + 5)), (214, 170, 255))
    por(lim(1.5 - np.abs(dy - 3 * np.sin(dx * .45 + fase))) * (r < 9), (138, 60, 240))
    if i >= 4:                                                 # erosao: buracos crescem ate sumir
        rng = np.random.default_rng(7)
        ru = ndimage.gaussian_filter(rng.random((H, W)), 2.6)
        ru = ndimage.zoom((ru - ru.min()) / (ru.max() - ru.min()), S, order=1)
        img[..., 3] *= ru > (.34, .50, .64, .80)[i - 4]
    a = img[..., 3]
    # contorno de time por fora e linha escura entre os dois
    so = a > .5
    fora = ndimage.distance_transform_edt(~so) / S
    k = np.array(TIME[time]) / 255
    out = np.zeros_like(img)
    m2 = np.clip((3.4 - fora) * S, 0, 1)[..., None]
    out[..., :3], out[..., 3:] = k, m2
    m1 = np.clip((1.3 - fora) * S, 0, 1)[..., None]
    out[..., :3] = out[..., :3] * (1 - m1) + np.array((.05, .02, .10)) * m1
    out[..., :3] = out[..., :3] * (1 - a[..., None]) + img[..., :3] * a[..., None]
    if not so.any():
        out[:] = 0
    # reduz com alfa premultiplicado
    pm = np.concatenate([out[..., :3] * out[..., 3:], out[..., 3:]], 2).reshape(H, S, W, S, 4).mean((1, 3))
    pm[..., :3] /= np.maximum(pm[..., 3:], 1e-6)
    return pm


for time in TIME:
    folha = np.concatenate([celula(i, time) for i in range(8)], 1)
    Image.fromarray((np.clip(folha, 0, 1) * 255 + .5).astype("uint8"), "RGBA").save(SAIDA / ("dk_q_%s.png" % time))
