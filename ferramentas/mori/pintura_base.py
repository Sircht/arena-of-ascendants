"""Contas de base da pintura dos heróis (Mori e Aurelia): leva cada triângulo para a textura, ruído, mistura e linhas."""
import numpy as np
from scipy import ndimage
from geometria import TAM

HEX = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def rasterizar(G, MATS):
    uv = G["uvpx"]
    mi = np.array([MATS.index(m) for m in G["mat"]])
    A = np.concatenate([G["pos"], G["nor"], G["ao"][:, None], G["borda"][:, None], G["uv"][:, :2]], 1).astype(np.float32)
    B = np.zeros((TAM, TAM, A.shape[1]), np.float32)
    ID, PC = -np.ones((TAM, TAM), np.int16), -np.ones((TAM, TAM), np.int16)
    for t in G["idx"]:
        if G["copia"][G["peca"][t[0]]]:
            continue            # espelhadas e flores repetidas usam a mesma ilha: só a peça original pinta
        p = uv[t]
        x0, y0 = np.maximum(0, np.floor(p.min(0) - 1).astype(int))
        x1, y1 = np.minimum(TAM - 1, np.ceil(p.max(0) + 1).astype(int))
        d = (p[1, 0] - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (p[1, 1] - p[0, 1])
        if abs(d) < 1e-6:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        px, py = xs + .5, ys + .5
        l1 = ((px - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (py - p[0, 1])) / d
        l2 = ((p[1, 0] - p[0, 0]) * (py - p[0, 1]) - (px - p[0, 0]) * (p[1, 1] - p[0, 1])) / d
        m = (l1 + l2 < 1.02) & (l1 > -.02) & (l2 > -.02)
        L = np.stack([1 - l1[m] - l2[m], l1[m], l2[m]], 1).astype(np.float32)
        B[ys[m], xs[m]] = L @ A[t]
        ID[ys[m], xs[m]], PC[ys[m], xs[m]] = mi[t[0]], G["peca"][t[0]]
    return B, ID, PC


class Ruido:
    def __init__(self, seed):
        self.g = np.random.default_rng(seed).random((32, 32, 32)).astype(np.float32)

    def __call__(self, P, freq):
        return ndimage.map_coordinates(self.g, np.asarray(P * freq + 100.0, np.float32).T, order=1, mode="grid-wrap")


def mistura(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[:, None]


def risco(x, y, pts):
    """distância de cada ponto (x, y) até a linha quebrada pts, e quanto da linha já passou (0 a 1)."""
    P = np.array(pts, float)
    m, onde = np.full(len(x), 9.0), np.zeros(len(x))
    for i in range(len(P) - 1):
        d = P[i + 1] - P[i]
        k = np.clip(((x - P[i, 0]) * d[0] + (y - P[i, 1]) * d[1]) / (d @ d), 0, 1)
        r = np.hypot(x - P[i, 0] - d[0] * k, y - P[i, 1] - d[1] * k)
        onde = np.where(r < m, (i + k) / (len(P) - 1), onde)
        m = np.minimum(m, r)
    return m, onde
