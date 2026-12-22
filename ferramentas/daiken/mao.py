"""Mão espiritual: mão grande e simples, de quatro dedos grossos e polegar, numa malha só.
Modelada aberta, no espaço da mão: x = para o lado do mindinho, y = para a ponta dos dedos, z = para fora da palma
(a palma olha para +z). Onde mudar: DEDO (posição, comprimento, grossura) e PALMA. Precisa de scikit-image."""
import numpy as np
from skimage.measure import marching_cubes

v = lambda *a: np.array(a, float)
# raiz (x, y, z), abertura em graus no plano da palma, três falanges, raio na base e na ponta
DEDO = {
    "Indicador": (v(-.118, .250, .0), -9, (.115, .090, .075), .050, .036),
    "Medio": (v(-.040, .272, .0), -2, (.125, .100, .080), .053, .038),
    "Anelar": (v(.040, .264, .0), 4, (.118, .092, .075), .050, .036),
    "Minimo": (v(.116, .232, .0), 12, (.095, .072, .062), .044, .032),
    "Polegar": (v(-.120, .085, .018), -52, (.105, .085, .070), .056, .040),
}
PALMA = (v(0, .150, 0), v(.130, .112, .040), .040)      # centro, meia-caixa, arredondado
PUNHO = (v(0, -.02, 0), v(0, .10, 0), .085, .105)


def juntas():
    """posição de cada junta dos dedos no espaço da mão (Meta fica no centro da palma)."""
    J = {}
    for d, (r, g, f, a, b) in DEDO.items():
        dr = v(np.sin(np.radians(g)), np.cos(np.radians(g)), .10 if d == "Polegar" else 0)
        dr /= np.linalg.norm(dr)
        p = [r]
        for c in f:
            p.append(p[-1] + dr * c)
        J[d] = p
    return J


def capsula(X, a, b, ra, rb):
    h = np.clip((X - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
    return np.linalg.norm(X - a - h[..., None] * (b - a), axis=-1) - (ra + (rb - ra) * h)


def suave(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def malha(passo=.0185):
    J = juntas()
    ei = [np.arange(a, b, passo) for a, b in ((-.40, .32), (-.14, .72), (-.14, .18))]
    X = np.stack(np.meshgrid(*ei, indexing="ij"), -1)
    c, m, r = PALMA
    q = np.abs(X - c) - (m - r)
    d = np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
    d = suave(d, capsula(X, *PUNHO), .06)
    d = suave(d, capsula(X, v(-.10, .07, .02), v(-.05, .15, .035), .060, .045), .05)     # base do polegar
    d = suave(d, capsula(X, v(.095, .07, .015), v(.095, .15, .02), .050, .045), .05)    # base do mindinho
    for nome, p in J.items():
        _, _, _, ra, rb = DEDO[nome]
        s = np.minimum(capsula(X, p[0], p[2], ra, ra * .95), capsula(X, p[2], p[3], ra * .95, rb))
        for k in (1, 2):                                                                  # nó dos dedos
            s = suave(s, np.linalg.norm(X - p[k] - v(0, 0, -.006), axis=-1) - ra * 1.04, .02)
        d = suave(d, s, .030 if nome != "Polegar" else .045)
    V, T, N, _ = marching_cubes(d, 0, spacing=(passo,) * 3)
    V = V + v(ei[0][0], ei[1][0], ei[2][0])
    N = -N if np.einsum("ij,ij->", N, V - V.mean(0)) < 0 else N
    # pesos: cada vértice segue as duas juntas mais perto ao longo do dedo
    W, nomes = [], []
    for x in V:
        dist = {n: min(capsula(x[None], p[k], p[k + 1], DEDO[n][3], DEDO[n][3])[0] for k in range(3)) for n, p in J.items()}
        n = min(dist, key=dist.get)
        p = J[n]
        dr = (p[1] - p[0]) / np.linalg.norm(p[1] - p[0])
        s = (x - p[0]) @ dr
        cp = np.cumsum([0] + [np.linalg.norm(p[k + 1] - p[k]) for k in range(3)])
        if dist[n] > .03 or s < -.03:
            nomes.append(["Palma"] * 4)
            W.append([1, 0, 0, 0])
            continue
        suav = lambda c: np.clip((s - c) / .05 + .5, 0, 1)
        w = [1 - suav(cp[0]), suav(cp[0]) - suav(cp[1]), suav(cp[1]) - suav(cp[2]), suav(cp[2])]
        nomes.append(["Palma", n + ".1", n + ".2", n + ".3"])
        W.append(np.maximum(w, 0))
    return V, N, T, nomes, np.array(W), J
