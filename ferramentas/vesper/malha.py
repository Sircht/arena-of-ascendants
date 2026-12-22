"""Peças de modelagem da Vesper: tubo, placa com moldura, pano grosso e lasca.
Coordenadas do jogo: Y para cima, frente em +Z, lado ".R" em +X (convenção do repositório).
Cada peça guarda vértices, faces, UV em metros, material e pesos de osso."""
import numpy as np


def v3(*a):
    return np.array(a, float)


def unit(v):
    v = np.asarray(v, float)
    return v / max(1e-9, np.linalg.norm(v))


class Peca:
    def __init__(self, nome):
        self.nome = nome
        self.V, self.F, self.M, self.UV, self.W, self.C = [], [], [], [], [], []

    def fechar(self):
        self.V, self.UV, self.C = np.array(self.V, float), np.array(self.UV, float), np.array(self.C, int)
        assert len(self.V) == len(self.UV) == len(self.W) == len(self.C), self.nome
        return self


def volta(n, expo, fase=0.0, pico=0.0):
    """Contorno arredondado (superelipse). pico > 0 afina a parte de cima, como um capuz."""
    a = np.linspace(0, 2 * np.pi, n + 1) + fase
    c, s = np.cos(a), np.sin(a)
    x, y = np.sign(c) * np.abs(c) ** (2 / expo), np.sign(s) * np.abs(s) ** (2 / expo)
    return x * (1 - pico * np.clip(y, 0, 1) ** 1.5), y


def loft(nome, aneis, n_seg=12, mats="couro", pesos=None, tampa=(True, True), expo=2.3, fase=0.0, pico=0.0, fora=1):
    """Pele por cima de anéis (centro, eixo_a, eixo_b[, expoente]). fora=-1 vira do avesso (forro)."""
    p = Peca(nome)
    na, L = len(aneis), n_seg + 1
    mats = [mats] * (na - 1) if isinstance(mats, str) else mats
    pesos = [pesos] * na if isinstance(pesos, dict) else pesos
    per, comp, ant = 0.0, [0.0], None
    for i, an in enumerate(aneis):
        c, a, b = (np.asarray(x, float) for x in an[:3])
        ce, se = volta(n_seg, an[3] if len(an) > 3 else expo, fase, pico)
        pts = c + ce[:, None] * a + se[:, None] * b
        p.V.extend(pts)
        per = max(per, np.linalg.norm(np.diff(pts, axis=0), axis=1).sum())
        if i:
            comp.append(comp[-1] + max(.003, np.linalg.norm(pts - ant, axis=1).mean()))
        ant = pts
    for i in range(na):
        for k in range(L):
            p.UV.append((per * k / n_seg, comp[i]))
            p.W.append(pesos[i])
            p.C.append(0)
    for i in range(na - 1):
        for k in range(n_seg):
            p.F.append((i * L + k, (i + 1) * L + k, (i + 1) * L + k + 1, i * L + k + 1))
            p.M.append(mats[i])
    for lado, r in enumerate((0, na - 1)):
        if not tampa[lado]:
            continue
        base = len(p.UV)
        pts = np.array(p.V[r * L:r * L + n_seg])
        p.V.extend(pts)
        p.V.append(pts.mean(0))
        a, b = np.linalg.norm(aneis[r][1]), np.linalg.norm(aneis[r][2])
        ce, se = volta(n_seg, aneis[r][3] if len(aneis[r]) > 3 else expo, fase, pico)
        p.UV.extend([(ce[k] * a, se[k] * b) for k in range(n_seg)] + [(0, 0)])
        p.W.extend([pesos[r]] * L)
        p.C.extend([1 + lado] * L)
        for k in range(n_seg):
            q = (base + k, base + (k + 1) % n_seg, base + n_seg)
            p.F.append(q if lado == 0 else q[::-1])
            p.M.append(mats[0 if lado == 0 else -1])
    p.fechar()
    c, vol = p.V.mean(0), 0.0
    for q in p.F:
        for i in range(1, len(q) - 1):
            vol += np.dot(p.V[q[0]] - c, np.cross(p.V[q[i]] - c, p.V[q[i + 1]] - c))
    if vol * fora < 0:
        p.F = [q[::-1] for q in p.F]
    return p


def eixos(A, B, frente=(0, 0, 1)):
    d = unit(np.asarray(B, float) - A)
    a = unit(np.cross(np.asarray(frente, float), d))
    return a, unit(np.cross(d, a)), d


def membro(nome, A, B, perfil, **kw):
    """Braço, perna, manga: perfil = lista de (t, raio_a, raio_b[, desvio_a, desvio_b])."""
    A, B = np.asarray(A, float), np.asarray(B, float)
    a, b, _ = eixos(A, B)
    an = []
    for t, ra, rb, *d in perfil:
        da, db = d if d else (0, 0)
        an.append((A + (B - A) * t + a * da + b * db, a * ra, b * rb))
    return loft(nome, an, **kw)


def tubo(nome, curva, raios, n_seg=8, achata=(1.0, 1.0), cima=(0, 0, 1), **kw):
    P = np.array(curva, float)
    T = np.gradient(P, axis=0)
    an = []
    for i in range(len(P)):
        t = unit(T[i])
        a = unit(np.cross(np.asarray(cima, float), t))
        an.append((P[i], a * raios[i] * achata[0], np.cross(t, a) * raios[i] * achata[1]))
    return loft(nome, an, n_seg=n_seg, **kw)


def bulbo(nome, c, r, n_seg=8, n_an=4, **kw):
    an = []
    for k in range(n_an + 1):
        t = -np.cos(np.pi * (.06 + .88 * k / n_an))
        q = np.sqrt(max(0.0, 1 - t * t))
        an.append((np.asarray(c, float) + v3(0, r[1] * t, 0), v3(r[0] * q, 0, 0), v3(0, 0, r[2] * q), 2.0))
    return loft(nome, an, n_seg=n_seg, **kw)


def pena(nome, base, ponta, larg, normal, curva=0.0, mats="pluma", pesos=None):
    """Tufo de pele: folha grossa e pontuda, três cortes, dobrando para fora na ponta."""
    A, B, n = np.asarray(base, float), np.asarray(ponta, float), unit(normal)
    d = unit(B - A)
    a = unit(np.cross(n, d))
    n = np.cross(d, a)
    an = []
    for t, l, g in ((0, .75, .5), (.38, 1.0, .55), (.75, .55, .35), (1, .03, .03)):
        an.append((A + (B - A) * t + n * curva * t * t, a * larg * l, n * larg * g, 2.0))
    return loft(nome, an, n_seg=4, mats=mats, pesos=pesos, tampa=(False, False))


def painel(nome, contorno, sup, mats=("couro", "prata"), pesos=None, moldura=.18, relevo=.012, fundo=.016, pico=0.0, forro=None):
    """Placa recortada por um contorno (joelheira, saiote, manopla) com moldura em relevo.
    contorno em (u, v) de -1 a 1; sup(u, v, h) -> ponto. pico levanta o centro. forro = material das costas."""
    p = Peca(nome)
    C = np.array(contorno, float)
    n, cen = len(C), np.array(contorno, float).mean(0)
    for uv, h in ((C, -fundo), (C, relevo * .6), (cen + (C - cen) * (1 - moldura * .22), relevo),
                  (cen + (C - cen) * (1 - moldura), relevo), (cen + (C - cen) * (1 - moldura * 1.35), 0.0)):
        for u, v in uv:
            p.V.append(sup(u, v, h))
            p.UV.append((u, v))
    for u, v in cen + (C - cen) * .42:
        p.V.append(sup(u, v, pico * .62))
        p.UV.append((u, v))
    p.V.append(sup(cen[0], cen[1], pico))
    p.UV.append(tuple(cen))
    su = np.linalg.norm(np.asarray(sup(1, 0, 0)) - sup(-1, 0, 0)) / 2
    sv = np.linalg.norm(np.asarray(sup(0, 1, 0)) - sup(0, -1, 0)) / 2
    uv = np.array(p.UV) * (su, sv)
    uv[:n] += (uv[:n] - uv[:n].mean(0)) * .12
    p.UV = [tuple(x) for x in uv]
    p.C = [0] * len(p.UV)
    for a in range(5):
        for k in range(n):
            p.F.append((a * n + k, a * n + (k + 1) % n, (a + 1) * n + (k + 1) % n, (a + 1) * n + k))
            p.M.append(mats[1] if a < 4 else mats[0])
    for k in range(n):
        p.F.append((5 * n + k, 5 * n + (k + 1) % n, 6 * n))
        p.M.append(mats[0])
    if forro:
        base = len(p.V)
        for u, v in list(C) + [cen]:
            p.V.append(sup(u, v, -fundo))
            p.UV.append((u * su, v * sv))
            p.C.append(1)
        for k in range(n):
            p.F.append((base + (k + 1) % n, base + k, base + n))
            p.M.append(forro)
    p.W = [pesos if isinstance(pesos, dict) else pesos(u / su, v / sv) for u, v in p.UV]
    p.fechar()
    nrm = np.zeros(3)
    for q in p.F[5 * n:6 * n]:
        nrm += np.cross(p.V[q[1]] - p.V[q[0]], p.V[q[2]] - p.V[q[0]])
    if np.dot(nrm, np.asarray(sup(0, 0, .1)) - sup(0, 0, 0.0)) < 0:
        p.F = [x[::-1] for x in p.F]
    return p


def pano(nome, P, esp, mats, pesos):
    """Pano grosso a partir de uma grade de pontos P[i, j]: frente, avesso e barra fechada.
    mats = (fora, dentro). A grade da frente e a do avesso têm normais próprias: não vira papel."""
    p = Peca(nome)
    P = np.asarray(P, float)
    nu, nv = P.shape[:2]
    N = np.cross(np.gradient(P, axis=0), np.gradient(P, axis=1))
    N /= np.maximum(1e-9, np.linalg.norm(N, axis=2))[..., None]
    a = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=2).mean(1))])
    b = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=1), axis=2).mean(0))])
    for lado in range(2):
        for i in range(nu):
            for j in range(nv):
                p.V.append(P[i, j] + N[i, j] * (0 if lado == 0 else -esp))
                p.UV.append((a[i], b[j]))
                p.W.append(pesos(i, j))
                p.C.append(lado)
    k = lambda l, i, j: l * nu * nv + i * nv + j
    for i in range(nu - 1):
        for j in range(nv - 1):
            q = (k(0, i, j), k(0, i + 1, j), k(0, i + 1, j + 1), k(0, i, j + 1))
            p.F.append(q)
            p.M.append(mats[0])
            p.F.append(tuple(x + nu * nv for x in q[::-1]))
            p.M.append(mats[1])
    beira = [(i, 0) for i in range(nu)] + [(nu - 1, j) for j in range(1, nv)] + [(i, nv - 1) for i in range(nu - 2, -1, -1)] + [(0, j) for j in range(nv - 2, 0, -1)]
    comp, base, ant = 0.0, len(p.V), None
    for i, j in beira + beira[:1]:
        comp += np.linalg.norm(P[i, j] - ant) if ant is not None else 0
        ant = P[i, j]
        for lado in range(2):
            p.V.append(P[i, j] - N[i, j] * esp * lado)
            p.UV.append((comp, esp * lado))
            p.W.append(pesos(i, j))
            p.C.append(2)
    for q in range(len(beira)):
        b0 = base + 2 * q
        p.F.append((b0 + 2, b0, b0 + 1, b0 + 3))
        p.M.append(mats[0])
    return p.fechar()


def espelhar(p, troca):
    q = Peca(p.nome + "_L")
    q.V = p.V * (-1, 1, 1)
    q.F = [f[::-1] for f in p.F]
    q.M, q.UV, q.C = list(p.M), p.UV.copy(), p.C.copy()
    q.W = [{troca(b): w for b, w in d.items()} for d in p.W]
    q.espelho_de = p
    return q
