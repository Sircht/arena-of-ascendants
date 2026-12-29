"""Formas facetadas da Guardiã Lunar: pele entre contornos, crescente por estações, estrela e chapa recortada.
Tudo sai com quina viva (`liso` baixo) e o UV em metros que geometria.py espera."""
import numpy as np
from malha import Peca, v3, unit

Z = v3(0, 0, 1)


def fecha(p, liso=8):
    p.fechar()
    c, vol = p.V.mean(0), 0.0
    for q in p.F:
        for i in range(1, len(q) - 1):
            vol += np.dot(p.V[q[0]] - c, np.cross(p.V[q[i]] - c, p.V[q[i + 1]] - c))
    if vol < 0:
        p.F = [q[::-1] for q in p.F]
    p.liso = liso
    return p


def pele(nome, voltas, mats, pesos, fechada=True):
    """Liga contornos com o mesmo número de pontos. fechada = o contorno dá a volta."""
    p = Peca(nome)
    L = [np.array(v, float) for v in voltas]
    if fechada:
        L = [np.vstack([v, v[:1]]) for v in L]
    n, mats = len(L[0]), [mats] * (len(L) - 1) if isinstance(mats, str) else mats
    per = max(L, key=lambda v: np.linalg.norm(np.diff(v, axis=0), axis=1).sum())
    U = np.concatenate([[0], np.cumsum(np.maximum(.002, np.linalg.norm(np.diff(per, axis=0), axis=1)))])
    comp = 0.0
    for i, v in enumerate(L):
        comp += max(.004, np.linalg.norm(v - L[i - 1], axis=1).mean()) if i else 0
        for k in range(n):
            p.V.append(v[k])
            p.UV.append((U[k], comp))
            p.W.append(pesos)
            p.C.append(0)
    for i in range(len(L) - 1):
        for k in range(n - 1):
            p.F.append((i * n + k, (i + 1) * n + k, (i + 1) * n + k + 1, i * n + k + 1))
            p.M.append(mats[i])
    return fecha(p)


def crescente(nome, fora, dentro, esp, z, mats, pesos, quina=.60):
    """Lua ou chifre: em cada estação, ponto de fora, ponto de dentro, meia espessura e profundidade.
    A quina corre mais perto da beira de dentro: face larga por fora, chanfro estreito por dentro."""
    v = []
    for o, i, e, d in zip(fora, dentro, esp, z):
        o, i = v3(*o, d), v3(*i, d)
        m = o + (i - o) * quina
        v.append([o, m + Z * e, i, m - Z * e])
    return pele(nome, v, mats, pesos)


def chapa(nome, contorno, prof, esp, mats, pesos, centro=None, alto=1.0):
    """Lâmina recortada por um contorno em (x, y), com um vinco que sobe até `centro`. prof(x, y) -> z."""
    p = Peca(nome)
    C = np.array(contorno, float)
    c = np.array(centro if centro is not None else C.mean(0), float)
    n = len(C)
    for lado, s in enumerate((1, -1)):
        for x, y in C:
            p.V.append(v3(x, y, prof(x, y) + s * esp * .22))
            p.UV.append((x, y))
        p.V.append(v3(c[0], c[1], prof(*c) + s * esp * alto))
        p.UV.append(tuple(c))
        p.C += [lado] * (n + 1)
        p.W += [pesos] * (n + 1)
        for k in range(n):
            a, b, m = lado * (n + 1) + k, lado * (n + 1) + (k + 1) % n, lado * (n + 1) + n
            p.F.append((a, b, m) if s > 0 else (b, a, m))
            p.M.append(mats)
    # parede: vértices próprios, para a beira ter a sua faixa na textura
    base, per = len(p.V), np.concatenate([[0], np.cumsum(np.linalg.norm(np.roll(C, -1, 0) - C, axis=1))])
    for k in range(n + 1):
        for lado in (0, 1):
            p.V.append(p.V[lado * (n + 1) + k % n])
            p.UV.append((per[k], lado * max(.006, esp * .44)))
            p.C.append(2)
            p.W.append(pesos)
    for k in range(n):
        a = base + 2 * k
        p.F.append((a + 2, a, a + 1, a + 3))
        p.M.append(mats)
    return fecha(p)


def estrela(nome, c, alt, larg, esp, mats, pesos, miolo=.20):
    """Estrela de quatro pontas em relevo, comprida na vertical."""
    c = np.asarray(c, float)
    k = min(alt, larg) * miolo * 1.9
    pts = [(0, alt), (k, k), (larg, 0), (k, -k), (0, -alt), (-k, -k), (-larg, 0), (-k, k)]
    return chapa(nome, [(c[0] + x, c[1] + y) for x, y in pts], lambda x, y: c[2], esp, mats, pesos, c[:2])


def recuo(C, d):
    """Contorno (anti-horário ou horário) puxado d para dentro."""
    C = np.array(C, float)
    a, b = C - np.roll(C, 1, 0), np.roll(C, -1, 0) - C
    s = np.sign((C[:, 0] * np.roll(C, -1, 0)[:, 1] - np.roll(C, -1, 0)[:, 0] * C[:, 1]).sum())
    na, nb = (np.stack([-e[:, 1], e[:, 0]], 1) * s / np.linalg.norm(e, axis=1)[:, None] for e in (a, b))
    m = na + nb
    m /= np.linalg.norm(m, axis=1)[:, None]
    return C + m * (d / np.maximum(.45, (m * na).sum(1)))[:, None]
