"""Construtores de malha da Lyra: poucos loops, planos grandes e bordas chanfradas.

Tudo aqui trabalha em metros, no espaço do Blender: +X lado .R do rig, -Y frente, +Z cima.
Cada face guarda: chave de cor (ver paleta em pintura.py), parte (padrão pintado) e UV
planificada em metros. A UV segue o desenvolvimento real da peça (a manga abre e fecha como
molde de costura), por isso as ilhas saem orgânicas e não retângulos.
"""
import numpy as np

V3 = lambda *a: np.array(a, float)


def norm(v):
    v = np.asarray(v, float)
    n = np.linalg.norm(v, axis=-1, keepdims=True)
    return v / np.maximum(n, 1e-9)


class Malha:
    def __init__(self):
        self.V, self.W = [], []
        self.F, self.chave, self.parte = [], [], []
        self.UV, self.ST, self.dens = [], [], []
        self.comp = []          # número da peça solta, para recalcular normais por peça
        self.n = 0

    def vert(self, p, w):
        self.V.append(np.asarray(p, float))
        self.W.append(w)
        return len(self.V) - 1

    def face(self, idx, uv, st, chave, parte, dens):
        # descarta cantos repetidos (pontas que fecham num vértice só)
        lim, u2, s2 = [], [], []
        for a, b, c in zip(idx, uv, st):
            if a not in lim:
                lim.append(a), u2.append(tuple(b)), s2.append(tuple(c))
        if len(lim) < 3:
            return
        p = [self.V[i] for i in lim]
        area = sum(np.linalg.norm(np.cross(p[i] - p[0], p[i + 1] - p[0])) for i in range(1, len(p) - 1))
        if area < 1e-8:
            return
        self.F.append(lim), self.UV.append(u2), self.ST.append(s2)
        self.chave.append(chave), self.parte.append(parte), self.dens.append(dens)
        self.comp.append(self.n)


def _peso(peso, p, t, s):
    return dict(peso) if isinstance(peso, dict) else peso(p, t, s)


def loft(m, aneis, chave, peso, parte="", tampas=(True, True), dens=1.0, chave_tampa=None):
    """Tubo fechado por anéis. aneis: (R, N, 3). chave: texto ou f(i, j)."""
    A = np.asarray(aneis, float)
    R, N, _ = A.shape
    m.n += 1
    ids = []
    for i in range(R):
        junto = np.ptp(A[i], axis=0).max() < 1e-6
        if junto:
            k = m.vert(A[i, 0], _peso(peso, A[i, 0], i / (R - 1), 0.5))
            ids.append([k] * N)
        else:
            ids.append([m.vert(A[i, j], _peso(peso, A[i, j], i / (R - 1), j / N)) for j in range(N)])
    seg = np.linalg.norm(np.roll(A, -1, 1) - A, axis=2)
    u = np.concatenate([np.zeros((R, 1)), np.cumsum(seg, 1)], 1)
    u -= u[:, -1:] / 2                                    # molde centrado: ilha abre e fecha
    passo = np.linalg.norm(A[1:] - A[:-1], axis=2).mean(1)
    v = np.concatenate([[0], np.cumsum(passo)])
    for i in range(R - 1):
        for j in range(N):
            k = (j + 1) % N
            c = chave(i, j) if callable(chave) else chave
            m.face([ids[i][j], ids[i][k], ids[i + 1][k], ids[i + 1][j]],
                   [(u[i, j], v[i]), (u[i, j + 1], v[i]), (u[i + 1, j + 1], v[i + 1]), (u[i + 1, j], v[i + 1])],
                   [(j / N, i / (R - 1)), ((j + 1) / N, i / (R - 1)),
                    ((j + 1) / N, (i + 1) / (R - 1)), (j / N, (i + 1) / (R - 1))], c, parte, dens)
    for liga, i in ((tampas[0], 0), (tampas[1], R - 1)):
        if not liga or ids[i][0] == ids[i][1]:
            continue
        c = A[i].mean(0)
        e1 = norm(A[i, 0] - c)
        n = norm(np.cross(A[i, 0] - c, A[i, N // 4] - c))
        e2 = np.cross(n, e1)
        uv = [((p - c) @ e1, (p - c) @ e2) for p in A[i]]
        k = chave_tampa or (chave(min(i, R - 2), 0) if callable(chave) else chave)
        m.face(ids[i], uv, [(0.5, float(i > 0))] * N, k, parte, dens)
    return ids


def anel(c, e1, e2, r1, r2, n=8, quad=0.0, giro=0.0):
    """Anel elíptico; quad 0 = redondo, 1 = quase caixa (plano grande com quina chanfrada)."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False) + giro
    co, si = np.cos(a), np.sin(a)
    ex = 2 / (2 + 6 * quad)
    x = np.sign(co) * np.abs(co) ** ex
    y = np.sign(si) * np.abs(si) ** ex
    return np.asarray(c, float) + np.outer(x * r1, e1) + np.outer(y * r2, e2)


def curva(pts, n):
    """Catmull-Rom pelos pontos, n amostras por comprimento de parâmetro."""
    P = np.asarray(pts, float)
    P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    k = len(P) - 3
    out = []
    for t in np.linspace(0, k, n):
        i = min(int(t), k - 1)
        f = t - i
        a, b, c, d = P[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)


def quadros(eixo, lado):
    """Para cada ponto do eixo devolve (lado, normal) ortogonais ao eixo."""
    E = np.asarray(eixo, float)
    T = norm(np.gradient(E, axis=0))
    L = np.broadcast_to(np.asarray(lado, float), E.shape)
    L = norm(L - (L * T).sum(1, keepdims=True) * T)
    return L, np.cross(L, T)


def petala(m, eixo, larg, lado, peso, esp=0.012, borda=0.012, nerv=0.0, kf="branco", kb=None, kr=None,
           parte="", dens=1.0, fora=None, concha=0.0):
    """Pétala, pena, folha ou placa: lente chanfrada com nervura e borda própria.

    larg = meia largura em cada ponto; borda = faixa de acabamento em metros; nerv = altura da
    nervura central (o vinco esculpido); concha = quanto as bordas dobram para dentro.
    fora = vetor que aponta para o lado visto (kf).
    """
    E = np.asarray(eixo, float)
    R = len(E)
    L, N = quadros(E, lado)
    if fora is not None and ((N * np.asarray(fora, float)).sum() < 0):
        N = -N
    w = np.asarray(larg, float)
    wi = np.maximum(0, w - borda)
    kb, kr = kb or kf, kr or kf
    m.n += 1
    cache = {}

    def v(i, x, h, cam):
        p = E[i] + L[i] * x + N[i] * (h - concha * (x * x) / max(w.max(), 1e-6))
        q = (cam if abs(abs(x) - w[i]) > 1e-7 else 0,) + tuple(np.round(p, 6))
        if q not in cache:
            cache[q] = m.vert(p, _peso(peso, p, i / (R - 1), 0.5 + 0.5 * x / max(w.max(), 1e-6)))
        return cache[q]

    comp = np.concatenate([[0], np.cumsum(np.linalg.norm(E[1:] - E[:-1], axis=1))])
    for lado_, k0, sinal in ((1, kf, 1), (-1, kb, -1)):
        linhas = []
        for i in range(R):
            f = min(1, wi[i] / max(wi.max(), 1e-6))
            hb = sinal * esp / 2 * min(1, w[i] / max(borda, 1e-6))
            hc = hb + nerv * f
            xs = [-w[i], -wi[i], 0, wi[i], w[i]]
            hs = [0, hb, hc, hb, 0]
            # avesso espelhado e deslocado: ilha própria, sem dividir tinta com a frente
            linhas.append([(v(i, x, h, lado_), (x if sinal > 0 else 9 - x, comp[i]), (0.5 + 0.5 * x / max(w.max(), 1e-6), i / (R - 1)))
                           for x, h in zip(xs, hs)])
        for i in range(R - 1):
            for j in range(4):
                q = [linhas[i][j], linhas[i][j + 1], linhas[i + 1][j + 1], linhas[i + 1][j]]
                if sinal < 0:
                    q = q[::-1]
                m.face([a[0] for a in q], [a[1] for a in q], [a[2] for a in q],
                       kr if j in (0, 3) and borda > 0 else k0, parte, dens)


PERFIL_MECHA = np.array([(-1, 0), (-0.62, 0.72), (0.0, 1.0), (0.62, 0.72), (1, 0), (0.45, -0.55), (-0.45, -0.55)])


def mecha(m, eixo, larg, alt, lado, peso, fora, kf="cabelo", ks="cabelo_s", parte="cabelo", dens=1.0, vinco=0.0):
    """Mecha de cabelo como massa esculpida: crista central, dois planos largos e avesso fechado."""
    E = np.asarray(eixo, float)
    L, N = quadros(E, lado)
    s = np.sign((N * np.asarray(fora, float)).sum(1))
    N = N * np.where(s == 0, 1, s)[:, None]
    perf = PERFIL_MECHA.copy()
    if vinco:
        perf = np.array([(-1, 0), (-0.72, 0.66), (-0.34, 1.0), (0.05, 1.0 - vinco), (0.42, 1.0), (0.76, 0.62), (1, 0),
                         (0.45, -0.55), (-0.45, -0.55)])
    A = [E[i] + np.outer(perf[:, 0] * larg[i], L[i]) + np.outer(perf[:, 1] * alt[i], N[i]) for i in range(len(E))]
    n = len(perf)
    loft(m, np.array(A), lambda i, j: ks if j >= n - 3 else kf, peso, parte, (True, True), dens)


def gema(m, c, frente, cima, r, alt, peso, prof=0.4, moldura=0.0, k="gema", kr="ouro", dens=1.6):
    """Losango lapidado (assinatura da Lyra) com moldura dourada chanfrada opcional."""
    f, u = norm(frente), norm(cima)
    u = norm(u - (u @ f) * f)
    l = np.cross(u, f)
    c = np.asarray(c, float)

    def los(a, b, h):
        return np.array([c + l * a + f * h, c + u * b + f * h, c - l * a + f * h, c - u * b + f * h])
    if moldura:
        a, b = r + moldura, alt + moldura * alt / r
        loft(m, [los(a, b, -r * prof * 0.6), los(a, b, r * prof * 0.25), los(r, alt, r * prof * 0.7)], kr, peso,
             "ouro", (True, True), dens)
    h0 = r * prof * (0.55 if moldura else -0.5)
    loft(m, [los(r * 0.98, alt * 0.98, h0), los(r * 0.5, alt * 0.5, h0 + r * prof * 1.1)], k, peso, "gema",
         (not moldura, True), dens)
