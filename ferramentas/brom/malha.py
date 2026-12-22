"""Peças de modelagem do Brom: cada peça é construída duas vezes com a MESMA topologia,
uma no corpo do Brom e outra no corpo do Colosso. A diferença entre as duas vira morph
no GLB, por isso a transformação cresce de verdade, sem trocar de malha.

Coordenadas do jogo: Y para cima, frente em +Z, lado ".R" em +X (convenção do repositório).
"""
import numpy as np


def v3(*a):
    return np.array(a, float)


def unit(v):
    v = np.asarray(v, float)
    return v / max(1e-9, np.linalg.norm(v))


class Peca:
    """Vértices nas duas formas, faces (3 ou 4 índices), UV em metros, material e pesos."""

    def __init__(self, nome):
        self.nome = nome
        self.V = [[], []]
        self.F, self.M, self.UV, self.W, self.C = [], [], [], [], []
        self.grupo = "corpo"

    def fechar(self):
        self.V = [np.array(v, float) for v in self.V]
        self.UV = np.array(self.UV, float)
        self.C = np.array(self.C, int)
        assert len(self.V[0]) == len(self.V[1]) == len(self.UV) == len(self.W) == len(self.C), self.nome
        return self


def superelipse(n_seg, expo, fase=0.0):
    a = np.linspace(0, 2 * np.pi, n_seg + 1) + fase
    c, s = np.cos(a), np.sin(a)
    e = 2.0 / expo
    return np.sign(c) * np.abs(c) ** e, np.sign(s) * np.abs(s) ** e


def loft(nome, aneis, n_seg=12, mats="pedra", pesos=None, tampa=(True, True), expo=2.4, fase=0.0):
    """aneis = [forma0, forma1]; cada forma é lista de (centro, eixo_a, eixo_b[, expoente]).
    mats: um material ou um por faixa. pesos: um dict de ossos ou um por anel."""
    p = Peca(nome)
    na = len(aneis[0])
    assert na == len(aneis[1]), nome
    mats = [mats] * (na - 1) if isinstance(mats, str) else mats
    pesos = [pesos] * na if isinstance(pesos, dict) else pesos
    per, comp = 0.0, [0.0]
    for f in range(2):
        for i, an in enumerate(aneis[f]):
            c, a, b = (np.asarray(x, float) for x in an[:3])
            ce, se = superelipse(n_seg, an[3] if len(an) > 3 else expo, fase)
            pts = c + ce[:, None] * a + se[:, None] * b
            p.V[f].extend(pts)
            if f == 0:
                per = max(per, np.linalg.norm(np.diff(pts, axis=0), axis=1).sum())
                if i:
                    ant = np.array(p.V[0][(i - 1) * (n_seg + 1):i * (n_seg + 1)])
                    comp.append(comp[-1] + max(0.004, np.linalg.norm(pts - ant, axis=1).mean()))
    for i in range(na):
        for k in range(n_seg + 1):
            p.UV.append((per * k / n_seg, comp[i]))
            p.W.append(pesos[i])
            p.C.append(0)
    L = n_seg + 1
    for i in range(na - 1):
        for k in range(n_seg):
            p.F.append((i * L + k, (i + 1) * L + k, (i + 1) * L + k + 1, i * L + k + 1))
            p.M.append(mats[i])
    for lado, ring in enumerate((0, na - 1)):
        if not tampa[lado]:
            continue
        base = len(p.UV)
        for f in range(2):
            pts = np.array(p.V[f][ring * L:ring * L + n_seg])
            p.V[f].extend(pts)
            p.V[f].append(pts.mean(0))
        a, b = np.asarray(aneis[0][ring][1], float), np.asarray(aneis[0][ring][2], float)
        ce, se = superelipse(n_seg, aneis[0][ring][3] if len(aneis[0][ring]) > 3 else expo, fase)
        for k in range(n_seg):
            p.UV.append((ce[k] * np.linalg.norm(a), se[k] * np.linalg.norm(b)))
        p.UV.append((0, 0))
        for k in range(n_seg + 1):
            p.W.append(pesos[ring])
            p.C.append(1 + lado)
        for k in range(n_seg):
            q = (base + k, base + (k + 1) % n_seg, base + n_seg)
            p.F.append(q if lado == 0 else q[::-1])
            p.M.append(mats[0 if lado == 0 else -1])
    return orientar(p.fechar())


def orientar(p):
    """Peça fechada: volume com sinal positivo = faces para fora."""
    V = p.V[0] if np.ptp(p.V[0], axis=0).max() > 0.05 else p.V[1]
    c = V.mean(0)
    vol = 0.0
    for q in p.F:
        for i in range(1, len(q) - 1):
            vol += np.dot(V[q[0]] - c, np.cross(V[q[i]] - c, V[q[i + 1]] - c))
    if vol < 0:
        p.F = [q[::-1] for q in p.F]
    return p


def eixos(A, B, frente=(0, 0, 1)):
    d = unit(np.asarray(B, float) - A)
    f = np.asarray(frente, float)
    a = unit(np.cross(f, d))
    return a, unit(np.cross(d, a)), d


def membro(nome, pontas, perfis, **kw):
    """Loft reto de A a B. perfil = lista de (t, raio_a, raio_b, desvio_a, desvio_b)."""
    an = []
    for f in range(2):
        A, B = (np.asarray(x, float) for x in pontas[f])
        a, b, _ = eixos(A, B)
        lst = []
        for t, ra, rb, *d in perfis[f]:
            da, db = d if d else (0, 0)
            lst.append((A + (B - A) * t + a * da + b * db, a * ra, b * rb))
        an.append(lst)
    return loft(nome, an, **kw)


def tubo(nome, curvas, raios, n_seg=8, achata=(1.0, 1.0), cima=(0, 0, 1), **kw):
    """Loft ao longo de uma curva (chifre, bigode, dedo). curvas/raios por forma."""
    an = []
    for f in range(2):
        P = np.array(curvas[f], float)
        T = np.gradient(P, axis=0)
        lst = []
        ref = np.asarray(cima, float)
        for i in range(len(P)):
            t = unit(T[i])
            a = unit(np.cross(ref, t))
            b = np.cross(t, a)
            r = raios[f][i]
            lst.append((P[i], a * r * achata[0], b * r * achata[1]))
        an.append(lst)
    return loft(nome, an, n_seg=n_seg, **kw)


def casca(nome, sup, ns, nt, mats=("pedra", "ouro"), pesos=None, borda=0.12, relevo=0.02, aba=0.05, lados="iftb"):
    """Placa curva com moldura de ouro em relevo. sup[f](s, t, h) -> ponto, h = afastamento.
    borda = largura da moldura em fração; lados = quais lados têm moldura (i, f em s; t, b em t)."""
    p = Peca(nome)
    b = borda if isinstance(borda, tuple) else (borda, borda)

    def eixo(n, ini, fim, larg):
        # posições com degrau duplo na divisa moldura/miolo
        pos, alt = [], []
        if ini:
            pos += [0.0, larg, larg * 1.25]
            alt += [1, 1, 0]
        else:
            pos += [0.0]
            alt += [0]
        i0, i1 = (larg * 1.25 if ini else 0.0), (1 - larg * 1.25 if fim else 1.0)
        for k in range(1, n):
            pos.append(i0 + (i1 - i0) * k / n)
            alt.append(0)
        if fim:
            pos += [1 - larg * 1.25, 1 - larg, 1.0]
            alt += [0, 1, 1]
        else:
            pos += [1.0]
            alt += [0]
        return np.array(pos), np.array(alt)
    S, As = eixo(ns, "i" in lados, "f" in lados, b[0])
    T, At = eixo(nt, "t" in lados, "b" in lados, b[1])
    nS, nT = len(S), len(T)
    idx = -np.ones((nS + 2, nT + 2), int)
    esc = np.zeros((2, 2))
    for i in range(-1, nS + 1):
        for j in range(-1, nT + 1):
            ii, jj = min(max(i, 0), nS - 1), min(max(j, 0), nT - 1)
            fora = i != ii or j != jj
            h = relevo if (As[ii] or At[jj]) else 0.0
            if fora:
                h = -aba
            idx[i + 1, j + 1] = len(p.UV)
            for f in range(2):
                p.V[f].append(sup[f](S[ii], T[jj], h * (1.0 if f == 0 else 1.7)))
            p.UV.append((i, j))
            p.W.append(pesos if isinstance(pesos, dict) else pesos(S[ii], T[jj]))
            p.C.append(0)
    G = np.array(p.V[0])[idx]
    larg = np.concatenate([[0], np.cumsum(np.maximum(0.004, np.linalg.norm(np.diff(G, axis=0), axis=2).max(1)))])
    altu = np.concatenate([[0], np.cumsum(np.maximum(0.004, np.linalg.norm(np.diff(G, axis=1), axis=2).max(0)))])
    p.UV = [(larg[int(u) + 1], altu[int(v) + 1]) for u, v in p.UV]
    for i in range(nS + 1):
        for j in range(nT + 1):
            q = (idx[i, j], idx[i + 1, j], idx[i + 1, j + 1], idx[i, j + 1])
            si, sj = min(max(i - 1, 0), nS - 2), min(max(j - 1, 0), nT - 2)
            ouro = (As[si] and As[si + 1]) or (At[sj] and At[sj + 1])
            ouro = ouro or (As[si] or As[si + 1]) or (At[sj] or At[sj + 1])
            p.F.append(q)
            p.M.append(mats[1] if ouro else mats[0])
    p.fechar()
    # orienta: normal média deve apontar para h positivo
    i = nS // 2
    q = p.F[(nS // 2) * (nT + 1) + nT // 2]
    V = p.V[0]
    n = np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]])
    fora = np.asarray(sup[0](0.5, 0.5, 0.1)) - np.asarray(sup[0](0.5, 0.5, 0.0))
    if np.dot(n, fora) < 0:
        p.F = [x[::-1] for x in p.F]
    return p


def forro(nome, sup, ns=4, nt=5, fundo=0.05, mats="couro", pesos=None):
    """Lado de dentro de uma casca: mesma curva, virada para o corpo. Sem isto a placa é oca por trás."""
    p = Peca(nome)
    for i in range(ns + 1):
        for j in range(nt + 1):
            for f in range(2):
                p.V[f].append(sup[f](i / ns, j / nt, -fundo * (1.0, 1.7)[f]))
            p.UV.append((0, 0))
            p.W.append(pesos)
            p.C.append(0)
    G = np.array(p.V[0]).reshape(ns + 1, nt + 1, 3)
    a = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2).max(1))])
    b = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(G, axis=1), axis=2).max(0))])
    p.UV = [(a[i] * .5, b[j] * .5) for i in range(ns + 1) for j in range(nt + 1)]   # meia resolução: quase não aparece
    k = lambda i, j: i * (nt + 1) + j
    for i in range(ns):
        for j in range(nt):
            p.F.append((k(i, j), k(i + 1, j), k(i + 1, j + 1), k(i, j + 1)))
            p.M.append(mats)
    p.fechar()
    q = p.F[k(ns // 2, 0) - ns // 2 + nt // 2]
    V = p.V[0]
    n = np.cross(V[q[1]] - V[q[0]], V[q[2]] - V[q[0]])
    fora = np.asarray(sup[0](0.5, 0.5, 0.1)) - np.asarray(sup[0](0.5, 0.5, 0.0))
    if np.dot(n, fora) > 0:
        p.F = [x[::-1] for x in p.F]
    return p


def painel(nome, contorno, sup, mats=("tecido", "ouro"), pesos=None, moldura=0.18, relevo=0.018, fundo=0.02, pico=0.0):
    """Placa recortada por um contorno 2D (fivela, saiote, joelheira) com moldura em relevo.
    contorno em (u, v) de -1 a 1; sup[f](u, v, h) -> ponto. pico levanta o centro."""
    p = Peca(nome)
    _s = sup
    sup = [lambda u, v, h: _s(0, u, v, h), lambda u, v, h: _s(1, u, v, h)]
    C = np.array(contorno, float)
    n = len(C)
    cen = C.mean(0)
    dentro = cen + (C - cen) * (1 - moldura)
    dentro2 = cen + (C - cen) * (1 - moldura * 1.3)
    camadas = [(C, -fundo), (C * 1.0, relevo * 0.6), (cen + (C - cen) * (1 - moldura * 0.22), relevo),
               (dentro, relevo), (dentro2, 0.0)]
    for uv, h in camadas:
        for f in range(2):
            for u, v in uv:
                p.V[f].append(sup[f](u, v, h * (1.0 if f == 0 else 1.6)))
        for u, v in uv:
            p.UV.append((u, v))
    meio = cen + (C - cen) * 0.42
    for f in range(2):
        for u, v in meio:
            p.V[f].append(sup[f](u, v, pico * 0.62 * (1 if f == 0 else 1.6)))
        p.V[f].append(sup[f](cen[0], cen[1], pico * (1 if f == 0 else 1.6)))
    p.UV += [tuple(x) for x in meio] + [tuple(cen)]
    G = np.array(p.V[0])
    # escala do UV em metros
    su = np.linalg.norm(np.asarray(sup[0](1, 0, 0)) - np.asarray(sup[0](-1, 0, 0))) / 2
    sv = np.linalg.norm(np.asarray(sup[0](0, 1, 0)) - np.asarray(sup[0](0, -1, 0))) / 2
    uv = np.array(p.UV) * (su, sv)
    # a lateral abre para fora no UV para não esticar
    uv[:n] += (uv[:n] - uv[:n].mean(0)) * 0.12
    p.UV = [tuple(x) for x in uv]
    p.W = [pesos if isinstance(pesos, dict) else pesos(x) for x in range(len(p.UV))]
    p.C = [0] * len(p.UV)
    for a in range(5):
        for k in range(n):
            q = (a * n + k, a * n + (k + 1) % n, (a + 1) * n + (k + 1) % n, (a + 1) * n + k)
            p.F.append(q)
            p.M.append(mats[1] if a < 4 else mats[0])
    for k in range(n):
        p.F.append((5 * n + k, 5 * n + (k + 1) % n, 6 * n))
        p.M.append(mats[0])
    p.fechar()
    q = p.F[-1]
    nrm = np.zeros(3)
    for q in p.F[-n:]:
        nrm += np.cross(G[q[1]] - G[q[0]], G[q[2]] - G[q[0]])
    fora = np.asarray(sup[0](0, 0, 0.1)) - np.asarray(sup[0](0, 0, 0.0))
    if np.dot(nrm, fora) < 0:
        p.F = [x[::-1] for x in p.F]
    return p


def bulbo(nome, centros, raios, n_seg=8, n_an=5, eixo=(0, 1, 0), giro=(0, 0), **kw):
    """Elipsoide simples (gomo de trança, nariz, olho). raios por forma: (rx, ry, rz)."""
    an = []
    for f in range(2):
        c = np.asarray(centros[f], float)
        rx, ry, rz = raios[f]
        ca, sa = np.cos(giro[f]), np.sin(giro[f])
        X, Y, Z = v3(ca, sa, 0), v3(-sa, ca, 0), v3(0, 0, 1)
        lst = []
        for k in range(n_an + 1):
            t = -np.cos(np.pi * (0.06 + 0.88 * k / n_an))
            r = np.sqrt(max(0.0, 1 - t * t))
            lst.append((c + Y * ry * t, X * rx * r, Z * rz * r, 2.0))
        an.append(lst)
    return loft(nome, an, n_seg=n_seg, **kw)


def lasca(nome, bases, pontas, raios, n_seg=5, curva=((0, 0, 0), (0, 0, 0)), mats="lava", pesos=None):
    """Lasca de rocha/cristal de lava facetada. Some dentro do corpo na forma Brom."""
    an = []
    for f in range(2):
        A, B = np.asarray(bases[f], float), np.asarray(pontas[f], float)
        a, b, _ = eixos(A, B, (0.13, 0.2, 1))
        lst = []
        for t, r in ((0, 0.8), (0.3, 1.0), (0.68, 0.62), (1.0, 0.04)):
            c = A + (B - A) * t + np.asarray(curva[f], float) * t * t
            lst.append((c, a * raios[f] * r, b * raios[f] * r * 0.8, 2.0))
        an.append(lst)
    return loft(nome, an, n_seg=n_seg, mats=mats, pesos=pesos, tampa=(False, False))


def espelhar(p, troca):
    q = Peca(p.nome + "_L")
    q.V = [v * (-1, 1, 1) for v in p.V]
    q.F = [f[::-1] for f in p.F]
    q.M, q.UV, q.C, q.grupo = list(p.M), p.UV.copy(), p.C.copy(), p.grupo
    q.W = [{troca(b): w for b, w in d.items()} for d in p.W]
    q.espelho_de = p
    return q
