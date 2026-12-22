"""Peças de modelagem do Atlas.
Pedra: poliedro cortado por planos (bloco com quinas quebradas), com chanfro em toda aresta.
Metal e tecido: aros, barras, faixas e panos com espessura.
Coordenadas do jogo: Y para cima, frente em +Z, chão em Y = 0, "dir" em +X (como no rig antigo)."""
import numpy as np
from scipy.spatial import ConvexHull, HalfspaceIntersection

v3 = lambda *a: np.array(a, float)


def unit(a):
    a = np.asarray(a, float)
    return a / max(1e-9, np.linalg.norm(a))


def rot(eixo, g):
    a = np.radians(g)
    x, y, z = unit(eixo)
    c, s, C = np.cos(a), np.sin(a), 1 - np.cos(a)
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s],
                     [y * x * C + z * s, c + y * y * C, y * z * C - x * s],
                     [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def euler(rx, ry, rz):
    return rot((0, 1, 0), ry) @ rot((1, 0, 0), rx) @ rot((0, 0, 1), rz)


class Peca:
    """V, N, UV (metros), carta (ilha do UV), T (triângulos), mat e tom por vértice, W = {osso: peso} por vértice.
    chanfro por vértice: 1 nas faces de quina (a pintura clareia)."""

    def __init__(self, nome, mat):
        self.nome, self.mat = nome, mat
        self.V, self.N, self.UV, self.carta, self.T = [], [], [], [], []
        self.tom, self.chanfro, self.W, self.faceta = [], [], [], []
        self.planos = None
        self.folha = "corpo"

    def fechar(self):
        for k in ("V", "N", "UV", "tom", "chanfro"):
            setattr(self, k, np.array(getattr(self, k), float))
        self.carta, self.T = np.array(self.carta, int), np.array(self.T, int)
        self.faceta = np.array(self.faceta, int)
        return self


# ------------------------------------------------------------------ poliedro
def poliedro(nome, planos, dentro, osso, mat, quina, seed, eixo_uv=(0, 0, 1), achata=None):
    """planos = [(normal, distância)] no mundo; dentro = ponto interno."""
    r = np.random.default_rng(seed + 999)
    N = np.array([unit(n) for n, _ in planos])
    D = np.array([d / max(1e-9, np.linalg.norm(n)) for n, d in planos])
    P = HalfspaceIntersection(np.c_[N, -D], dentro).intersections
    P = P[ConvexHull(P).vertices]
    # junta vértices colados: aresta minúscula vira sujeira na quina
    ok = []
    for p in P:
        if all(np.linalg.norm(p - q) > quina * .9 for q in ok):
            ok.append(p)
    P = np.array(ok)
    c = P.mean(0)
    H = ConvexHull(P)
    # agrupa triângulos coplanares
    grupos = []
    for s, eq in zip(H.simplices, H.equations):
        for g in grupos:
            if g[0] @ eq[:3] > .9986 and abs(g[1] - eq[3]) < .004:
                g[2].update(s.tolist())
                break
        else:
            grupos.append([eq[:3].copy(), eq[3], set(s.tolist())])
    fac = []
    for n, _, idx in grupos:
        idx = np.array(sorted(idx))
        q = P[idx]
        m = q.mean(0)
        a = unit(np.cross(n, (0.31, .9, .2)))
        b = np.cross(n, a)
        o = np.argsort(np.arctan2((q - m) @ b, (q - m) @ a))
        fac.append((n, idx[o]))
    p = Peca(nome, mat)
    p.planos = (N, D)
    novo = {}
    # duas ilhas (frente e costas do eixo), projeção azimutal: segue a forma da pedra
    ez = unit(eixo_uv)
    ex = unit(np.cross((0, 1, 0), ez)) if abs(ez[1]) < .9 else v3(1, 0, 0)
    ey = np.cross(ez, ex)
    B = np.stack([ex, ey, ez], 1)
    meia = np.maximum(.01, np.ptp((P - c) @ B, axis=0) / 2)

    def uv(x, carta):
        q = (x - c) @ B / meia
        s = 1 if carta == 0 else -1
        th = np.arctan2(np.hypot(q[0], q[1]), q[2] * s)
        f = np.arctan2(q[1], q[0] * s)
        k = th / (np.pi / 2) * 1.22
        return np.cos(f) * k * meia[0], np.sin(f) * k * meia[1]

    def vert(chave, x, n, tom, ch, fi, carta):
        k = (chave, ch, carta, fi)
        if k not in novo:
            novo[k] = len(p.V)
            p.V.append(x)
            p.N.append(n)
            p.UV.append(uv(x, carta))
            p.carta.append(carta)
            p.tom.append(tom)
            p.chanfro.append(ch)
            p.faceta.append(fi)
            p.W.append(osso if isinstance(osso, dict) else {osso: 1.0})
        return novo[k]
    ins, arestas, cantos = {}, {}, {}
    for fi, (n, idx) in enumerate(fac):
        q = P[idx]
        m = q.mean(0)
        k = len(idx)
        tom = r.uniform(-1, 1)
        carta = 0 if n @ ez >= -.02 else 1
        ids = []
        for j, i in enumerate(idx):
            d = m - P[i]
            x = P[i] + unit(d) * min(quina * 1.35, np.linalg.norm(d) * .4)
            ins[(fi, i)] = (x, n, tom)
            ids.append(vert((fi, i), x, n, tom, 0, fi, carta))
            cantos.setdefault(i, []).append(fi)
        for j in range(1, k - 1):
            p.T.append((ids[0], ids[j], ids[j + 1]))
        for j in range(k):
            a, b = idx[j], idx[(j + 1) % k]
            arestas.setdefault((min(a, b), max(a, b)), []).append((fi, a, b))
    nf = len(fac)

    def tira(lista, fi):
        """lista de chaves (faceta, vértice) em ordem; vira leque de quina."""
        nm = unit(sum(ins[k][1] for k in lista))
        carta = 0 if nm @ ez >= -.02 else 1
        ids = [vert(k, ins[k][0], ins[k][1], ins[k][2], 1, fi, carta) for k in lista]
        for j in range(1, len(ids) - 1):
            t = (ids[0], ids[j], ids[j + 1])
            A, B_, C = (np.asarray(p.V[z]) for z in t)
            nn = np.cross(B_ - A, C - A)
            if np.linalg.norm(nn) < 1e-10:
                continue
            p.T.append(t if nn @ nm > 0 else t[::-1])
    for (a, b), ls in arestas.items():
        if len(ls) == 2:
            f0, f1 = ls[0][0], ls[1][0]
            tira([(f0, a), (f0, b), (f1, b), (f1, a)], nf)
    for i, fs in cantos.items():
        if len(fs) < 3:
            continue
        nm = unit(sum(fac[f][0] for f in fs))
        a = unit(np.cross(nm, (0.31, .9, .2)))
        b = np.cross(nm, a)
        pts = [ins[(f, i)][0] - P[i] for f in fs]
        o = np.argsort([np.arctan2(x @ b, x @ a) for x in pts])
        tira([(fs[j], i) for j in o], nf)
    return p.fechar()


def pedra(nome, centro, meia, osso, giro=(0, 0, 0), seed=0, afina=0.0, afina_z=0.0, corte=(.22, .46), canto=(.30, .75),
          inclina=7.0, quina=.013, mat="pedra", fundo_reto=False):
    """Bloco de pedra: caixa com seis faces tortas, doze arestas cortadas e oito cantos quebrados.
    meia = meia largura (x, y, z). afina > 0 deixa o topo mais estreito que a base."""
    r = np.random.default_rng(seed)
    R = euler(*giro)
    meia, centro = np.array(meia, float), np.array(centro, float)
    pl = []
    t = np.tan(np.radians(inclina))
    for e in range(3):
        for s in (-1, 1):
            n = np.zeros(3)
            n[e] = s
            for o in range(3):
                if o != e:
                    n[o] += r.uniform(-t, t) * (.5 if e == 1 else 1)
            if e == 0:
                n[1] += afina
            if e == 2:
                n[1] += afina_z
            if fundo_reto and e == 1 and s < 0:
                n = v3(0, -1, 0)
            pl.append((n, 1.0))
    for a, b in ((0, 1), (0, 2), (1, 2)):
        for sa in (-1, 1):
            for sb in (-1, 1):
                n = np.zeros(3)
                n[a], n[b] = sa * r.uniform(.8, 1.2), sb * r.uniform(.8, 1.2)
                n[3 - a - b] = r.uniform(-.22, .22)
                if a == 0:
                    n[1] += afina * .6
                k = r.uniform(*corte) * (.35 if fundo_reto and (a == 1 or b == 1) and (sa if a == 1 else sb) < 0 else 1)
                pl.append((n, abs(n[a]) + abs(n[b]) - k))
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                n = v3(sx * r.uniform(.75, 1.2), sy * r.uniform(.75, 1.2), sz * r.uniform(.75, 1.2))
                k = r.uniform(*canto) + corte[1] * .9
                pl.append((n, np.abs(n).sum() - k * (.5 if fundo_reto and sy < 0 else 1)))
    # do espaço unitário para o mundo
    M = []
    for n, d in pl:
        nw = R @ (n / meia)
        M.append((nw, d + nw @ centro))
    return poliedro(nome, M, centro, osso, mat, min(quina, meia.min() * .22), seed)


def bloco(nome, centro, meia, osso, giro=(0, 0, 0), chanfro=.25, mat="ouro", quina=.008, seed=0, R=None):
    """Caixa limpa com arestas cortadas (fivela, braçadeira, haste)."""
    R = euler(*giro) if R is None else R
    meia, centro = np.array(meia, float), np.array(centro, float)
    pl = []
    for e in range(3):
        for s in (-1, 1):
            n = np.zeros(3)
            n[e] = s
            pl.append((n / meia, 1.0))
    c = chanfro * meia.min()
    for a, b in ((0, 1), (0, 2), (1, 2)):
        for sa in (-1, 1):
            for sb in (-1, 1):
                n = np.zeros(3)
                n[a], n[b] = sa, sb
                pl.append((n, meia[a] + meia[b] - c))
    return poliedro(nome, [(R @ n, d + (R @ n) @ centro) for n, d in pl], centro, osso, mat, quina, seed)


def prisma(nome, centro, raio, meia_alt, eixo, osso, lados=8, chanfro=.25, mat="ouro", quina=.008, fase=0.0, raios=None, seed=0):
    """Disco ou gema: prisma de n lados ao longo do eixo, bordas cortadas."""
    z = unit(eixo)
    x = unit(np.cross((0, 1, 0.01), z)) if abs(z[1]) < .95 else v3(1, 0, 0)
    y = np.cross(z, x)
    centro = np.asarray(centro, float)
    pl = [(z, meia_alt), (-z, meia_alt)]
    for i in range(lados):
        a = 2 * np.pi * (i + .5) / lados + fase
        d = x * np.cos(a) + y * np.sin(a)
        rr = raio * (raios[i % len(raios)] if raios else 1)
        pl.append((d, rr))
        for s in (-1, 1):
            pl.append((d + z * s, rr + meia_alt - chanfro * min(raio, meia_alt * 2)))
    return poliedro(nome, [(n, d + n @ centro) for n, d in pl], centro, osso, mat, quina, seed, eixo_uv=z)


# ------------------------------------------------------------------ aro e faixa
def varre(nome, pts, lados, larg, alt, osso, mat="ouro", fechado=False, perfil=None, tom=0.0, pesos=None):
    """Passa um perfil facetado (hexágono achatado) por uma curva. lados[i] = eixo da largura em cada ponto."""
    perfil = perfil or [(-1, -.45), (-.55, -1), (.55, -1), (1, -.45), (1, .45), (.55, 1), (-.55, 1), (-1, .45)]
    perfil = np.array(perfil, float)
    p = Peca(nome, mat)
    n = len(pts)
    pts = np.asarray(pts, float)
    larg, alt = np.broadcast_to(larg, n), np.broadcast_to(alt, n)
    voltas = n + 1 if fechado else n
    T = np.roll(pts, -1, 0) - np.roll(pts, 1, 0) if fechado else np.gradient(pts, axis=0)
    comp = [0.0]
    for i in range(1, voltas):
        comp.append(comp[-1] + np.linalg.norm(pts[i % n] - pts[i - 1]))
    per = [0.0]
    esc = v3(np.mean(larg), np.mean(alt))
    k = len(perfil)
    for j in range(k):
        per.append(per[-1] + np.linalg.norm((perfil[(j + 1) % k] - perfil[j]) * esc))
    W = lambda i: (pesos[i] if pesos else (osso if isinstance(osso, dict) else {osso: 1.0}))
    for i in range(voltas):
        ii = i % n
        t = unit(T[ii])
        a = unit(lados[ii] - t * (lados[ii] @ t))
        b = np.cross(t, a)
        for j in range(k):
            q0, q1 = perfil[j], perfil[(j + 1) % k]
            e = (q1 - q0) * (larg[ii], alt[ii])
            nn = unit(a * e[1] - b * e[0])
            for q, u in ((q0, per[j]), (q1, per[j + 1])):
                p.V.append(pts[ii] + a * q[0] * larg[ii] + b * q[1] * alt[ii])
                p.N.append(nn)
                p.UV.append((comp[i], u))
                p.carta.append(0)
                p.tom.append(tom)
                p.chanfro.append(1.0 if np.linalg.norm(e) < .75 * max(larg[ii], alt[ii]) else 0.0)
                p.faceta.append(j)
                p.W.append(W(ii))
    L = 2 * k
    for i in range(voltas - 1):
        for j in range(k):
            a, b = i * L + 2 * j, i * L + 2 * j + 1
            p.T += [(a, a + L, b + L), (a, b + L, b)]
    if not fechado:
        for i, s in ((0, -1), (n - 1, 1)):
            t = unit(T[i]) * s
            base = len(p.V)
            for j in range(k):
                x = p.V[i * L + 2 * j]
                p.V.append(x)
                p.N.append(t)
                p.UV.append((perfil[j][0] * esc[0], perfil[j][1] * esc[1]))
                p.carta.append(1 if s < 0 else 2)
                p.tom.append(tom)
                p.chanfro.append(0.0)
                p.faceta.append(k)
                p.W.append(W(i))
            p.T += [(base, base + j, base + j + 1) for j in range(1, k - 1)]
    # orienta cada triângulo pela normal
    T_ = []
    for t in p.T:
        A, B, C = (np.asarray(p.V[z]) for z in t)
        nn = np.cross(B - A, C - A)
        if np.linalg.norm(nn) > 1e-12:
            T_.append(t if nn @ p.N[t[0]] > 0 else t[::-1])
    p.T = T_
    return p.fechar()


def aro(nome, centro, raio, normal, larg, alt, osso, n=40, mat="ouro", ini=0, fim=360, cima=(0, 1, 0)):
    z = unit(normal)
    x = unit(np.cross(cima, z)) if abs(unit(cima) @ z) < .95 else v3(1, 0, 0)
    y = np.cross(z, x)
    fechado = fim - ini >= 360
    a = np.radians(np.linspace(ini, fim, n + 1)[:-1] if fechado else np.linspace(ini, fim, n))
    pts = [np.asarray(centro) + raio * (x * np.cos(t) + y * np.sin(t)) for t in a]
    return varre(nome, pts, [z] * len(pts), larg, alt, osso, mat, fechado)


# ------------------------------------------------------------------ pano
def pano(nome, S, nu, nv, esp, pesos, mat="tecido", folha="toga"):
    """Pano com frente, verso e borda. S(u, v) -> ponto (u de lado, v para baixo). pesos(u, v) -> {osso: peso}."""
    p = Peca(nome, mat)
    p.folha = folha
    U, Vv = np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1)
    G = np.array([[S(u, v) for v in Vv] for u in U])
    du = np.gradient(G, axis=0)
    dv = np.gradient(G, axis=1)
    N = np.cross(du, dv)
    N /= np.maximum(1e-9, np.linalg.norm(N, axis=2))[..., None]
    cu = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2).max(1))]
    cv = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G, axis=1), axis=2).max(0))]
    idx = {}
    for lado in (0, 1):
        s = 1 if lado == 0 else -1
        for i in range(nu + 1):
            for j in range(nv + 1):
                idx[(lado, i, j)] = len(p.V)
                p.V.append(G[i, j] + N[i, j] * s * esp / 2)
                p.N.append(N[i, j] * s)
                p.UV.append((cu[i], cv[j]) if lado == 0 else (cu[i] * .6, cv[j] * .6))
                p.carta.append(lado)
                p.tom.append(0)
                p.chanfro.append(0)
                p.faceta.append(lado)
                p.W.append(pesos(U[i], Vv[j]))
        for i in range(nu):
            for j in range(nv):
                a, b, c, d = (idx[(lado, i, j)], idx[(lado, i + 1, j)], idx[(lado, i + 1, j + 1)], idx[(lado, i, j + 1)])
                p.T += [(a, b, c), (a, c, d)] if lado == 0 else [(a, c, b), (a, d, c)]
    # borda: fecha a espessura
    volta = [(i, 0) for i in range(nu)] + [(nu, j) for j in range(nv)] + [(i, nv) for i in range(nu, 0, -1)] + [(0, j) for j in range(nv, 0, -1)]
    c = G.mean((0, 1))
    for k in range(len(volta)):
        a, b = volta[k], volta[(k + 1) % len(volta)]
        ids = []
        A, B_ = G[a], G[b]
        n = unit(np.cross(B_ - A, N[a]))
        if n @ (A - G[min(max(a[0], 1), nu - 1), min(max(a[1], 1), nv - 1)]) < 0:
            n = -n
        for (i, j) in (a, b):
            for lado in (0, 1):
                o = idx[(lado, i, j)]
                ids.append(len(p.V))
                p.V.append(p.V[o])
                p.N.append(n)
                p.UV.append(p.UV[idx[(0, i, j)]])
                p.carta.append(0)
                p.tom.append(0)
                p.chanfro.append(1)
                p.faceta.append(2)
                p.W.append(p.W[o])
        for t in ((ids[0], ids[2], ids[3]), (ids[0], ids[3], ids[1])):
            q = [np.asarray(p.V[z]) for z in t]
            nn = np.cross(q[1] - q[0], q[2] - q[0])
            p.T.append(t if nn @ n > 0 else t[::-1])
    p.G = G
    # coordenada do pano para a estampa
    p.st = np.array([(U[i], Vv[j]) for _ in (0, 1) for i in range(nu + 1) for j in range(nv + 1)] +
                    [(U[q[0]], Vv[q[1]]) for k in range(len(volta)) for q in (volta[k], volta[k], volta[(k + 1) % len(volta)], volta[(k + 1) % len(volta)])])
    p.tam = (cu[-1], cv[-1])
    return p.fechar()
