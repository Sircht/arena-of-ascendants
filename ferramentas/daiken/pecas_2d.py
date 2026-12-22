"""Desenhos 2D do Daiken (assets/vfx/daiken/), no mesmo formato das peças comuns de ferramentas/gerar_pecas_2d.py:
tira 4 x 2 de quadros de 256 px em três tons (escuro contorno, médio cor, claro núcleo). A frente do golpe é a direita.
  palma   = mão de energia que sai voando (Q1)        ondas  = três arcos de som andando para a frente (básico e R)
  volta   = pincelada que dá a volta inteira (Q2)     carimbo = mão marcada no chão com ondas de gongo (Q3)
ATENÇÃO: o jogo usa as imagens do Codex (docs/PECAS_2D_CODEX.md). Este script guarda o desenho antigo: não aponte para assets/.
Uso (na raiz): python3 ferramentas/daiken/pecas_2d.py _arquivo/pecas_2d_script/daiken"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

N, SS = 256, 2
e = (np.arange(N * SS, dtype=np.float32) + .5) / (N * SS) * 2 - 1
X, Y = np.meshgrid(e, e)
R, A = np.hypot(X, Y), np.arctan2(Y, X)


def quadro(d):
    grau = lambda lim: np.clip((d - lim) / .012, 0, 1)
    return np.stack([.22 + .33 * grau(.026) + .45 * grau(.085), grau(0)], -1)


def capsula(x, y, x0, y0, x1, y1, r0, r1):
    dx, dy = x1 - x0, y1 - y0
    h = np.clip(((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy), 0, 1)
    return r0 + (r1 - r0) * h - np.hypot(x - x0 - h * dx, y - y0 - h * dy)


def mao(cx, cy, s, abre=1.0):
    """mão aberta vista por trás, dedos para a direita; positivo dentro"""
    x, y = (X - cx) / s, (Y - cy) / s
    d = np.minimum(.30 - np.abs(x + .05), .33 - np.abs(y)) - .0
    d = np.maximum(np.where(d > 0, d, -1), .36 - np.hypot(x + .04, y * .95))
    for y0, ang, comp, r in ((-.27, -20, .50, .118), (-.09, -6, .62, .128), (.11, 6, .58, .124), (.28, 21, .42, .108)):
        a = np.radians(ang * abre)
        d = np.maximum(d, capsula(x, y, .20, y0, .20 + comp * np.cos(a), y0 + comp * np.sin(a), r, r * .82))
    a = np.radians(-62 * abre)
    d = np.maximum(d, capsula(x, y, -.12, -.24, -.12 + .50 * np.cos(a), -.24 + .50 * np.sin(a), .150, .115))
    return d * s


def fura(d, t, ini, freq=17.0):
    """o desenho se parte em fios que correm para a frente conforme acaba"""
    k = max(0., (t - ini) / (1 - ini))
    if k <= 0:
        return d
    fio = np.sin(Y * freq + np.sin(X * 5) * 1.3) * .5 + .5
    return np.minimum(d, (fio - k * 1.15) * .22)


def palma(t):
    cresce = 1 - (1 - min(1, t / .35)) ** 2
    d = mao(-.08 + .22 * t, 0, .52 + .34 * cresce)
    # riscos de ar que ficam para trás do pulso
    for y0, c, r in ((-.24, .7, .045), (0, .95, .06), (.24, .65, .042)):
        x1 = -.30 + .2 * t
        x0 = max(-.97, x1 - c * cresce)
        d = np.maximum(d, capsula(X, Y, x0, y0, x1, y0 * .9, .002, r * (1 - .7 * t)))
    return quadro(fura(d, t, .42))


def ondas(t):
    """)))  cada arco nasce atrás do outro, abre e afina"""
    d = np.full_like(X, -1)
    r, a = np.hypot(X + 1.05, Y), np.arctan2(Y, X + 1.05)
    for i in range(3):
        u = t * 1.25 - i * .16
        if 0 < u < 1:
            raio, meia = .45 + 1.35 * u ** .7, .50 + .12 * u
            larg = (.115 - .02 * i) * (1 - u) ** .6 * np.sqrt(np.clip(1 - (a / meia) ** 2, 0, 1))
            d = np.maximum(d, np.where(np.abs(a) < meia, larg - np.abs(r - raio), -1))
    return quadro(d * 1.15)


def volta(t):
    """pincelada: a cabeça corre 360 graus e a cauda afina e se abre em cerdas"""
    cab = 2 * np.pi * 1.02 * min(1, t / .62) ** .8
    cauda = 2 * np.pi * .98 * max(0, (t - .30) / .70) ** 1.5
    a = (A + 2.4) % (2 * np.pi)
    p = np.clip((a - cauda) / max(cab - cauda, .05), 0, 1)
    raio = .74 + .06 * np.sin(a * 3 + 1)
    larg = .20 * np.sin(np.pi * p ** 1.9) * (1 - .45 * t) + .004
    d = np.where((a < cauda) | (a > cab), -1, larg - np.abs(R - raio))
    cerda = np.sin(R * 78 + np.sin(a * 2) * 2) * .5 + .5
    return quadro(np.minimum(d, (cerda + p * 1.7 - .35 - .75 * t) * .16))


def carimbo(t):
    abre = 1 - (1 - t) ** 2.2
    d = fura(mao(-.08, 0, .60 + .05 * min(1, t * 6)), t, .50, 23)
    for i, (r1, g) in enumerate(((.93, .095), (.74, .055))):
        raio = .30 + (r1 - .30) * min(1, abre * 1.12)
        onda = raio + .018 * np.sin(A * (9 + 4 * i) + i) + .012 * np.sin(A * 23)
        corta = np.sin(A * 5 + i * 2.1) * .5 + .5
        larg = g * (1 - t) ** .55 * np.clip(corta * 2.2 - max(0, t - .35) * 2.4, 0, 1)
        d = np.maximum(d, larg - np.abs(R - onda))
    return quadro(d)


def main(pasta):
    pasta = Path(pasta)
    pasta.mkdir(parents=True, exist_ok=True)
    for f in (palma, ondas, volta, carimbo):
        folha = np.zeros((2 * N, 4 * N, 4), np.uint8)
        for i in range(8):
            q = f((i + .6) / 8.2).reshape(N, SS, N, SS, 2)
            a = q[..., 1].mean((1, 3))
            t = (q[..., 0] * q[..., 1]).mean((1, 3)) / np.maximum(a, 1e-4)
            y, x = i // 4 * N, i % 4 * N
            folha[y:y + N, x:x + N, :3] = (np.clip(t, 0, 1) * 255)[..., None]
            folha[y:y + N, x:x + N, 3] = a * 255
        Image.fromarray(folha).save(pasta / (f.__name__ + ".png"))


if __name__ == "__main__":
    main(sys.argv[1])
