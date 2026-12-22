"""BOREAS - malha. Volumes grandes e limpos, lidos de costas a 60 graus (camera do jogo).

Espaco do Blender: heroi olha para -Y, Z para cima, .R no lado +X (convencao dos rigs do jogo).
Repouso em pose A: os bracos descem 50 graus da horizontal, para capa curta e ombro
deformarem pouco. Cada Peca guarda vertices, faces, UV por canto, pesos e o nome da tinta;
quem pinta e pintura.py.
"""
import math
import random

import numpy as np

V = np.array
pi = math.pi


def norm(a):
    a = np.asarray(a, float)
    return a / max(1e-9, np.linalg.norm(a))


def dir_az(g):
    """Direcao no chao pelo azimute em graus: 0 = frente (-Y), 90 = +X, 180 = costas."""
    a = math.radians(g)
    return V([math.sin(a), -math.cos(a), 0.0])


def rampa(x, a, b):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ esqueleto (metros)
OMBRO = V([0.205, 0.0, 1.475])
DB = norm([0.64, 0.0, -0.77])            # direcao do braco no repouso
COTOVELO = OMBRO + DB * 0.275
PUNHO = COTOVELO + DB * 0.255
# base da mao: F para os dedos, S eixo do cabo (cabeca do cajado), N para a palma
MAO_F = DB
MAO_S = V([0.0, -1.0, 0.0])
MAO_N = norm(np.cross(MAO_S, MAO_F))
if MAO_N[0] > 0:
    MAO_N = -MAO_N
PEGA_F, PEGA_N, RAIO_CABO = 0.094, 0.034, 0.0245
PEGA = PUNHO + MAO_F * PEGA_F + MAO_N * PEGA_N

QUADRIL = V([0.098, 0.0, 0.965])
JOELHO = V([0.108, -0.015, 0.535])
TORNOZELO = V([0.115, 0.012, 0.115])
Z_SAIA = 1.10
CADEIAS = {  # azimute, profundidade dos elos (z)
    "coatF.R": 30, "coatS.R": 86, "coatB.R": 136, "cape": 180,
    "coatB.L": 224, "coatS.L": 274, "coatF.L": 330}
ELO_Z = [Z_SAIA, 0.76, 0.40]
ELO_CAPA = [Z_SAIA, 0.86, 0.61, 0.32]


def esp(p, s):
    return V([p[0] * s, p[1], p[2]])


def raio_saia(az, z):
    """Raio da saia no azimute e altura: sino, mais aberto atras."""
    a = math.radians(az)
    t = np.clip((Z_SAIA - z) / 0.74, 0, 1.15)
    ab = t ** 0.86
    rx = 0.166 + 0.235 * ab
    ry = 0.137 + (0.205 if math.cos(a) > 0 else 0.255) * ab
    return 1.0 / math.sqrt((math.sin(a) / rx) ** 2 + (math.cos(a) / ry) ** 2)


def ponto_saia(az, z, extra=0.0):
    p = dir_az(az) * (raio_saia(az, z) + extra)
    p[2] = z
    return p


def ossos():
    o = [("Root", (0, 0, 0), (0, 0, 0.12), None),
         ("hips", (0, 0, 1.0), (0, 0, 1.12), "Root"),
         ("spine", (0, 0, 1.12), (0, 0, 1.29), "hips"),
         ("chest", (0, 0, 1.29), (0, 0, 1.53), "spine"),
         ("neck", (0, 0.01, 1.53), (0, 0.005, 1.62), "chest"),
         ("head", (0, 0.005, 1.62), (0, 0.005, 1.90), "neck"),
         ("hair_1", (0, 0.03, 1.93), (0, 0.06, 2.03), "head")]
    for n, s in (("R", 1), ("L", -1)):
        o += [("upper_arm." + n, esp(OMBRO, s), esp(COTOVELO, s), "chest"),
              ("forearm." + n, esp(COTOVELO, s), esp(PUNHO, s), "upper_arm." + n),
              ("hand." + n, esp(PUNHO, s), esp(PUNHO + MAO_F * 0.10, s), "forearm." + n),
              ("thigh." + n, esp(QUADRIL, s), esp(JOELHO, s), "hips"),
              ("shin." + n, esp(JOELHO, s), esp(TORNOZELO, s), "thigh." + n),
              ("foot." + n, esp(TORNOZELO, s), esp(TORNOZELO + V([0.01, -0.15, -0.07]), s), "shin." + n)]
    k = PUNHO + MAO_F * 0.098
    m = k + MAO_F * 0.042 + MAO_N * 0.006
    f = m + MAO_F * 0.04 + MAO_N * 0.012
    o += [("fingers_a.L", esp(k, -1), esp(m, -1), "hand.L"), ("fingers_b.L", esp(m, -1), esp(f, -1), "fingers_a.L"),
          ("thumb.L", esp(PUNHO + MAO_F * 0.035 + MAO_S * 0.035, -1), esp(PUNHO + MAO_F * 0.085 + MAO_S * 0.07, -1), "hand.L"),
          # socket do cajado: eixo do osso = eixo do cabo, origem no centro da pegada
          ("staff", PEGA, PEGA + MAO_S * 0.25, "hand.R")]
    for n, az in CADEIAS.items():
        zs = ELO_CAPA if n == "cape" else ELO_Z
        pai = "hips"
        base, lado = (n.split(".") + [""])[:2]
        for i in range(len(zs) - 1):
            nome = f"{base}_{i + 1}" if not lado else f"{base}{lado}_{i + 1}"
            o.append((nome, ponto_saia(az, zs[i]), ponto_saia(az, zs[i + 1]), pai))
            pai = nome
    return o


def nome_elo(cadeia, i):
    b, l = (cadeia.split(".") + [""])[:2]
    return f"{b}{l}_{i}"


# ------------------------------------------------------------------ pecas
class Peca:
    def __init__(s, nome, tinta, P, F, UV, larg, alt, pesos, malha="corpo", material=0, chapada=False,
                 dens=1.0, ilha=None, extra=None):
        s.nome, s.tinta, s.P, s.F, s.UV = nome, tinta, np.asarray(P, float), F, UV
        s.larg, s.alt, s.pesos, s.malha, s.material = larg, alt, pesos, malha, material
        s.chapada, s.dens, s.ilha, s.extra = chapada, dens, ilha or nome, extra or {}


PECAS = []


def so(o):
    return lambda p, u=0, v=0: {o: 1.0}


def larguras(G, fechada):
    g = np.concatenate([G, G[:, :1]], 1) if fechada else G
    l = np.linalg.norm(np.diff(g, axis=1), axis=2).sum(1)
    return np.maximum(l / max(1e-6, l.max()), .04)


def grade(nome, tinta, G, fechada, pesos, ponta0=False, ponta1=False, **k):
    """G[i][j]: aneis i ao longo do comprimento, j em volta. ponta = fecha o anel num ponto."""
    G = np.asarray(G, float)
    ni, nj = G.shape[:2]
    larg = np.linalg.norm(np.diff(np.concatenate([G, G[:, :1]], 1) if fechada else G, axis=1), axis=2).sum(1).max()
    passo = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=2).mean(1))]
    vv = passo / max(1e-6, passo[-1])
    P = [p for p in G.reshape(-1, 3)]
    F, UV = [], []
    m = nj if fechada else nj - 1
    for i in range(ni - 1):
        for j in range(m):
            j2 = (j + 1) % nj
            F.append((i * nj + j, i * nj + j2, (i + 1) * nj + j2, (i + 1) * nj + j))
            UV.append(((j / m, vv[i]), ((j + 1) / m, vv[i]), ((j + 1) / m, vv[i + 1]), (j / m, vv[i + 1])))
    for lig, i in ((ponta0, 0), (ponta1, ni - 1)):
        if lig is not False:
            c = G[i].mean(0) + (np.asarray(lig, float) if not isinstance(lig, bool) else 0)
            P.append(c)
            q = len(P) - 1
            for j in range(m):
                F.append((i * nj + j, i * nj + (j + 1) % nj, q))
                UV.append(((j / m, vv[i]), ((j + 1) / m, vv[i]), ((j + .5) / m, vv[i])))
    p = Peca(nome, tinta, P, F, UV, larg, passo[-1], pesos, **k)
    p.linhas = (vv, larguras(G, fechada))      # contorno da ilha acompanha a forma da peca
    PECAS.append(p)
    return p


def base_de(d, ref=(0, 0, 1)):
    d = norm(d)
    a = np.cross(d, ref)
    if np.linalg.norm(a) < 1e-3:
        a = np.cross(d, (0, 1, 0))
    a = norm(a)
    return d, a, norm(np.cross(a, d))


def tubo(nome, tinta, C, R, pesos, n=10, ref=(0, 1, 0), p0=True, p1=True, exp=1.0, **k):
    """Tubo por uma linha de centros C com raios R (r ou (ra, rb))."""
    C = np.asarray(C, float)
    G = []
    for i, c in enumerate(C):
        d = C[min(i + 1, len(C) - 1)] - C[max(i - 1, 0)]
        _, a, b = base_de(d, ref)
        ra, rb = R[i] if isinstance(R[i], (tuple, list)) else (R[i], R[i])
        an = []
        for j in range(n):
            t = 2 * pi * j / n + pi / 2
            ct, st = math.cos(t), math.sin(t)
            if exp != 1.0:
                ct, st = math.copysign(abs(ct) ** exp, ct), math.copysign(abs(st) ** exp, st)
            an.append(c + a * ra * ct + b * rb * st)
        G.append(an)
    return grade(nome, tinta, G, True, pesos, p0, p1, **k)


def pano(nome, tinta, G, espessura, pesos, forro="forro", **k):
    """Tecido com volume: face de fora, forro e borda. G[i][j] de cima para baixo."""
    G = np.asarray(G, float)
    ni, nj = G.shape[:2]
    N = np.zeros_like(G)
    for i in range(ni):
        for j in range(nj):
            di = G[min(i + 1, ni - 1), j] - G[max(i - 1, 0), j]
            dj = G[i, min(j + 1, nj - 1)] - G[i, max(j - 1, 0)]
            n = norm(np.cross(dj, di))
            c = V([G[i, j, 0], G[i, j, 1], 0])
            if np.dot(n, c) < 0:
                n = -n
            N[i, j] = n
    D = G - N * espessura
    fora = grade(nome, tinta, G, False, pesos, **k)
    # borda dobrada: usa a cor da beirada da face de fora
    vv = [fora.UV[i * (nj - 1)][0][1] for i in range(ni - 1)] + [1.0]
    borda = [(i, 0) for i in range(ni)] + [(ni - 1, j) for j in range(1, nj)] + [(i, nj - 1) for i in range(ni - 2, -1, -1)]
    P, F, UV = [], [], []
    for (i, j) in borda:
        P += [G[i, j], D[i, j]]
    for q in range(len(borda) - 1):
        (i, j), (i2, j2) = borda[q], borda[q + 1]
        F.append((2 * q, 2 * q + 2, 2 * q + 3, 2 * q + 1))
        a, b = (j / (nj - 1), vv[i]), (j2 / (nj - 1), vv[i2])
        UV.append((a, b, b, a))
    k2 = {x: y for x, y in k.items() if x in ("malha",)}
    b = Peca(nome + "_borda", tinta, P, F, UV, fora.larg, fora.alt, pesos, ilha=nome, **k2)
    b.linhas = fora.linhas
    PECAS.append(b)
    grade(nome + "_forro", forro, D, False, pesos, dens=0.35, extra={"dentro": True}, **k2)
    return fora


def mecha(nome, tinta, C, L, E, cima, pesos, ilha, malha="cabelo", n=6, dens=1.0):
    """Tufo de cabelo ou pele: folha gordinha que afina ate a ponta. L largura, E espessura."""
    C = np.asarray(C, float)
    G = []
    for i, c in enumerate(C):
        d = norm(C[min(i + 1, len(C) - 1)] - C[max(i - 1, 0)])
        a = norm(np.cross(d, cima))
        b = norm(np.cross(a, d))
        perfil = [(-1, 0), (-.5, .8), (.5, .8), (1, 0), (.45, -.55), (-.45, -.55)]
        G.append([c + a * L[i] * x + b * E[i] * y for x, y in perfil])
    return grade(nome, tinta, G, True, pesos, True, True, malha=malha, ilha=ilha, dens=dens)


def caixa(nome, tinta, c, eixos, t, pesos, ch=0.2, **k):
    """Bloco chanfrado: 3 eixos ortogonais e meias medidas."""
    X, Y, Z = [norm(e) for e in eixos]
    G = []
    for z, s in ((-1, 1 - ch), (-1 + ch, 1), (1 - ch, 1), (1, 1 - ch)):
        an = []
        for x, y in ((-1, -1 + ch), (-1 + ch, -1), (1 - ch, -1), (1, -1 + ch), (1, 1 - ch), (1 - ch, 1), (-1 + ch, 1), (-1, 1 - ch)):
            an.append(V(c) + X * x * t[0] * s + Y * y * t[1] * s + Z * z * t[2])
        G.append(an)
    return grade(nome, tinta, G, True, pesos, True, True, **k)


def cristal(nome, base, d, comp, larg, pesos, ref=(1, 0, 0), meio=0.32, tinta="gelo", n=6, achat=0.75, malha="cajado"):
    d, a, b = base_de(d, ref)
    b0 = V(base)
    G = []
    for t, r in ((0.0, .42), (meio, 1.0), (meio + .22, .86)):
        G.append([b0 + d * comp * t + (a * math.cos(2 * pi * j / n) + b * math.sin(2 * pi * j / n) * achat) * larg * r for j in range(n)])
    return grade(nome, tinta, G, True, pesos, tuple(-d * comp * .06), tuple(d * comp * (1 - meio - .22)), malha=malha, material=1, chapada=True, dens=0.7)


def gema(nome, c, d, r, h, pesos, malha="corpo", prof=.45, ref=(0, 0, 1)):
    """Losango lapidado: engaste de prata e pedra de gelo. d = para fora do corpo."""
    d, a, b = base_de(d, ref)
    c = V(c)
    for (tt, mat, k, sai) in (("prata", 0, 1.35, 0.0), ("gelo", 1, 1.0, 0.012)):
        R = [c + d * sai + a * r * k * x + b * h * k * y for x, y in ((0, 1), (.55, .42), (1, 0), (.55, -.42), (0, -1), (-.55, -.42), (-1, 0), (-.55, .42))]
        G = [[p - d * r * .25 for p in R], R]
        grade(f"{nome}_{tt}", tt, G, True, pesos, True, tuple(d * r * prof * k), malha=malha, material=mat, chapada=True, dens=1.2)


# ------------------------------------------------------------------ pesos
def misto(pares):
    t = sum(w for _, w in pares)
    out = {}
    for o, w in pares:
        if w > 1e-3:
            out[o] = out.get(o, 0) + w / t
    return out


def p_tronco(p, u=0, v=0):
    z = p[2]
    a, b = rampa(z, 1.05, 1.17), rampa(z, 1.22, 1.36)
    return misto([("hips", 1 - a), ("spine", a * (1 - b)), ("chest", a * b)])


def p_saia(p, u=0, v=0):
    az = math.degrees(math.atan2(p[0], -p[1])) % 360
    cs = sorted((a, n) for n, a in CADEIAS.items())
    for i in range(len(cs)):
        a0, n0 = cs[i]
        a1, n1 = cs[(i + 1) % len(cs)]
        d = (a1 - a0) % 360
        x = (az - a0) % 360
        if x <= d:
            w = float(rampa(x / d, 0.12, 0.88))
            break
    z = p[2]
    fixo = float(rampa(z, Z_SAIA - 0.09, Z_SAIA - 0.005))
    pares = [("hips", fixo)]
    for n, wn in ((n0, 1 - w), (n1, w)):
        zs = ELO_CAPA if n == "cape" else ELO_Z
        cortes = [1.0]
        for zc in zs[1:-1]:
            cortes.append(float(rampa(z, zc + 0.075, zc - 0.075)))
        cortes.append(0.0)
        for i in range(len(zs) - 1):
            ww = cortes[i] * (1 - cortes[i + 1]) if i + 1 < len(zs) - 1 else cortes[i]
            pares.append((nome_elo(n, i + 1), (1 - fixo) * wn * ww))
    pares = sorted(pares, key=lambda q: -q[1])[:4]
    return misto(pares)


def p_capelet(p, u=0, v=0):
    x = abs(p[0])
    w = float(rampa(x, 0.15, 0.36)) * float(rampa(p[2], 1.54, 1.42)) * 0.80
    lado = "R" if p[0] > 0 else "L"
    baixo = float(rampa(p[2], 1.30, 1.10)) * 0.45
    return misto([("chest", (1 - w) * (1 - baixo)), ("spine", (1 - w) * baixo), ("upper_arm." + lado, w)])


def p_braco(lado):
    s = 1 if lado == "R" else -1

    def f(p, u=0, v=0):
        t = np.dot(esp(p, s) - OMBRO, DB)
        a = float(rampa(t, -0.06, 0.05))
        b = float(rampa(t, 0.215, 0.335))
        return misto([("chest", 1 - a), ("upper_arm." + lado, a * (1 - b)), ("forearm." + lado, a * b)])
    return f


def p_perna(lado):
    def f(p, u=0, v=0):
        z = p[2]
        a = float(rampa(z, 1.02, 0.90))
        b = float(rampa(z, JOELHO[2] + .07, JOELHO[2] - .07))
        c = float(rampa(z, 0.17, 0.10))
        return misto([("hips", 1 - a), ("thigh." + lado, a * (1 - b)), ("shin." + lado, a * b * (1 - c)), ("foot." + lado, a * b * c)])
    return f


def p_cabeca(p, u=0, v=0):
    a, b = float(rampa(p[2], 1.52, 1.58)), float(rampa(p[2], 1.59, 1.66))
    return misto([("chest", 1 - a), ("neck", a * (1 - b)), ("head", a * b)])


# ------------------------------------------------------------------ montagem
def anel(z, rx, yf, yb, n, e=1.0, x0=0.0, a0=180.0, a1=540.0, fech=True):
    """Anel de perfil: rx meia largura, yf frente, yb costas. Costura atras (180 graus)."""
    out = []
    for j in range(n):
        g = a0 + (a1 - a0) * j / (n if fech else n - 1)
        a = math.radians(g)
        s, c = math.sin(a), math.cos(a)
        s2, c2 = math.copysign(abs(s) ** e, s), math.copysign(abs(c) ** e, c)
        out.append((x0 + rx * s2, -(yf if c > 0 else yb) * c2, z))
    return out


def tronco():
    G = [anel(z, rx, yf, yb, 18, .9) for z, rx, yf, yb in
         [(1.00, .158, .118, .118), (1.09, .148, .114, .112), (1.17, .150, .118, .112), (1.27, .172, .134, .122),
          (1.38, .196, .142, .128), (1.46, .188, .128, .122), (1.52, .128, .092, .096), (1.555, .082, .068, .078)]]
    grade("tronco", "colete", G, True, p_tronco, True, True)
    # gola alta azul-noite
    G = [anel(z, r, yf, yb, 16) for z, r, yf, yb in [(1.52, .098, .080, .092), (1.58, .083, .076, .082), (1.645, .088, .072, .090), (1.64, .074, .060, .076), (1.57, .066, .056, .062)]]
    grade("gola", "gola", G, True, lambda p, u=0, v=0: misto([("chest", 1 - float(rampa(p[2], 1.53, 1.62)) * .6), ("neck", float(rampa(p[2], 1.53, 1.62)) * .6)]))


def cinto():
    G = [anel(z, r + .148, r + .114, r + .112, 20, .9) for z, r in [(1.062, .022), (1.070, .034), (1.125, .034), (1.133, .022)]]
    grade("cinto", "cinto", G, True, so("hips"))
    # faixa branca caida, cruzando na frente
    G = []
    for dz, r in [(.0, .036), (.008, .045), (.050, .045), (.058, .034)]:
        an = []
        for q in anel(0, r + .150, r + .118, r + .116, 20, .9):
            an.append((q[0], q[1], 1.035 + dz + q[0] * -.16 - max(0, -q[1]) * .12))
        G.append(an)
    grade("faixa", "faixa", G, True, so("hips"))
    gema("fivela", (-.045, -.158, 1.098), (-.18, -1, 0), .040, .050, so("hips"))
    # bolsa com floco, lado -X como no sheet
    d = norm([-.62, -.78, 0])
    c = V([-.150, -.196, .930])
    lado = norm(np.cross((0, 0, 1), d))
    caixa("bolsa", "bolsa", c, (lado, d, (0, 0, 1)), (.068, .034, .082), so("hips"), .22, dens=1.3)
    caixa("bolsa_aba", "bolsa_aba", c + d * .008 + V([0, 0, .052]), (lado, d, (0, 0, 1)), (.074, .036, .034), so("hips"), .25)
    gema("bolsa_fecho", c + d * .045 + V([0, 0, .026]), d, .013, .017, so("hips"))
    tubo("bolsa_alca", "couro", [c + V([0, 0, .07]), c + V([.02, .03, .13]), c + V([.03, .06, .175])], [(.022, .010)] * 3, so("hips"), 6)


def saia():
    ks = {"malha": "tecido"}

    def painel(nome, tinta, a0, a1, z0, z1, fora, nu=7, ponta=None, topo=Z_SAIA):
        ni = 8
        G = []
        for i in range(ni):
            t = i / (ni - 1)
            ln = []
            for j in range(nu):
                x = j / (nu - 1)
                hem = z0 + (z1 - z0) * x
                if ponta:
                    hem -= ponta * (1 - abs(2 * x - 1))
                z = topo + (hem - topo) * t
                # prega: o meio do painel estufa, as beiradas entram
                prega = math.sin(pi * x) * .020 * t
                az = a0 + (a1 - a0) * x
                ln.append(ponto_saia(az, z, fora * (.35 + .65 * t) + prega))
            G.append(ln)
        pano(nome, tinta, G, .013, p_saia, **ks)

    painel("costas", "costas", 145, 215, .395, .395, .022, 11, .095)
    for n, s in (("R", 1), ("L", -1)):
        def az(g):
            return g if s > 0 else 360 - g
        painel("frente_" + n, "branco_barra", az(15), az(46), .50, .40, .014)
        painel("azul_f_" + n, "azul_painel", az(42), az(74), .47, .50, -.006)
        painel("lado_" + n, "branco_barra", az(69), az(106), .45, .36, .014)
        painel("azul_t_" + n, "azul_claro", az(101), az(130), .48, .46, -.006, 6)
        painel("tras_" + n, "branco_barra", az(125), az(150), .44, .37, .010, 6)
    # tabardo central com losangos
    G = []
    for i in range(8):
        t = i / 7
        ln = []
        for j in range(5):
            x = j / 4 * 2 - 1
            z = Z_SAIA + ((.50 if abs(x) > .9 else .455 if abs(x) > .4 else .40) - Z_SAIA) * t
            p = ponto_saia(0, z, .032 + .012 * (1 - abs(x)))
            ln.append((x * (.050 + .024 * t), p[1], z))
        G.append(ln)
    pano("tabardo", "tabardo", G, .014, p_saia, dens=1.4, **ks)


def capa_curta():
    """Capa curta de ombro: metade R e L numa folha so, aberta na frente, bico atras."""
    nj, ni = 33, 7
    G = []
    for i in range(ni):
        t = i / (ni - 1)
        ln = []
        for j in range(nj):
            az = 24 + (336 - 24) * j / (nj - 1)
            a = math.radians(az)
            lat, tras = abs(math.sin(a)), max(0, -math.cos(a))
            bico = max(0.0, 1 - abs(az - 180) / 40.0)
            hem = 1.265 - .045 * lat - .015 * tras - .185 * bico ** 1.15
            z = 1.545 + (hem - 1.545) * t
            q = np.clip((1.545 - z) / .31, 0, 1)
            rx = .140 + .372 * q ** .46      # passa por cima do braco
            ry = (.108 + .115 * q ** .6) if math.cos(a) > 0 else (.112 + .118 * q ** .6)
            if z < 1.24:
                ry += (1.24 - z) * .10
            r = 1 / math.sqrt((math.sin(a) / rx) ** 2 + (math.cos(a) / ry) ** 2)
            p = dir_az(az) * r
            ln.append((p[0], p[1], z))
        G.append(ln)
    pano("capa", "capa", G, .016, p_capelet, malha="tecido", dens=1.15)


def pelagem():
    """Gola de pele: um rolo gordo so (massa esculpida) com tufos grandes na beirada."""
    rnd = random.Random(7)

    def centro(az):
        q = dir_az(az)
        r = math.radians(az)
        return V([q[0] * .185, q[1] * .125 + .012, 1.545 - .022 * abs(math.sin(r)) + .016 * max(0, -math.cos(r))])
    C = [centro(20 + 320 * k / 28) for k in range(29)]
    fim = [.25, .62, .88] + [1] * 23 + [.88, .62, .25]
    # rolo levemente gomado, para ler pelo e nao boia
    tubo("pele_base", "pele_base", C, [(.074 * f * (1 + .07 * (-1) ** k), .066 * f * (1 + .07 * (-1) ** k)) for k, f in enumerate(fim)],
         so("chest"), 10, malha="cabelo", ref=(0, 0, 1), dens=.9)
    k = 0
    for nq, el, comp, larg, desl in ((13, -44, .150, .082, 0), (10, 12, .100, .078, 14)):
        for i in range(nq):
            az = 27 + desl + (306 - 2 * desl) * i / (nq - 1) + (rnd.uniform(-5, 5) if 0 < i < nq - 1 else 0)
            d = dir_az(az)
            c = centro(az)
            e = math.radians(el + rnd.uniform(-7, 7))
            f = norm(d * math.cos(e) + V([0, 0, math.sin(e)]) + np.cross((0, 0, 1), d) * rnd.uniform(-.25, .25))
            tras = max(0.0, 1 - abs(az - 180) / 30)
            L = comp * rnd.uniform(.80, 1.22) * (1 + (.55 * tras if el < 0 else 0))
            lg = larg * rnd.uniform(.88, 1.1)
            p0 = c + f * .030
            cai = V([0, 0, -1.0])
            p1 = p0 + f * L * .45
            p2 = p1 + norm(f + cai * .35) * L * .34
            p3 = p2 + norm(f + cai * .9) * L * .30
            mecha(f"pele_{k}", "pele", [p0, p1, p2, p3], [lg * .8, lg * .92, lg * .60, .004],
                  [.030, .034, .024, .003], f + V([0, 0, .7]), so("chest"), f"pele_i{k % 5}")
            k += 1


def bracos():
    for n, s in (("R", 1), ("L", -1)):
        def pt(t, de=0.0):
            return esp(OMBRO + DB * t + V([0, de, 0]), s)
        pb = p_braco(n)
        perfil = [(-.07, .060), (-.02, .080), (.06, .080), (.16, .072), (.25, .070), (.31, .078), (.37, .092), (.405, .088), (.425, .066)]
        tubo("manga_" + n, "manga", [pt(t) for t, _ in perfil], [r for _, r in perfil], pb, 12, dens=.9)
        cu = [(.392, .078), (.396, .094), (.448, .090), (.452, .072)]
        tubo("punho_" + n, "punho", [pt(t) for t, _ in cu], [r for _, r in cu], so("forearm." + n), 12)
        lu = [(.435, .058), (.47, .052), (.50, .047), (.528, .042), (.545, .040)]
        tubo("luva_" + n, "luva", [pt(t) for t, _ in lu], [r for _, r in lu],
             lambda p, u=0, v=0, n=n, s=s: misto([("forearm." + n, 1 - float(rampa(np.dot(esp(p, s) - PUNHO, DB), -.03, .015))),
                                                 ("hand." + n, float(rampa(np.dot(esp(p, s) - PUNHO, DB), -.03, .015)))]), 10)
        fx = [(.478, .050), (.480, .060), (.498, .058), (.500, .048)]
        tubo("bracelete_" + n, "prata", [pt(t) for t, _ in fx], [r for _, r in fx], so("forearm." + n), 10, dens=.6)


def maos():
    F, S, N = MAO_F, MAO_S, MAO_N
    # DIREITA: punho fechado de verdade em volta do cabo (circulo de raio cabo + dedo)
    c0 = PEGA
    G = [(PUNHO - F * .012, .038, .034), (PUNHO + F * .02 - N * .004, .050, .036), (PUNHO + F * .060 - N * .014, .062, .031), (PUNHO + F * .104 - N * .012, .062, .024)]
    tubo("palma_R", "luva_mao", [g[0] for g in G], [(g[1], g[2]) for g in G], so("hand.R"), 10, ref=N, exp=.8)
    rd = .0185
    R = RAIO_CABO + rd * .86
    for q in range(4):
        so_ = (-.048 + q * .032)
        C = []
        for th in (28, 62, 98, 134, 170, 206, 236):
            a = math.radians(th)
            C.append(c0 + S * so_ + (-N * math.cos(a) + F * math.sin(a)) * R)
        rr = [rd * 1.05, rd * 1.12, rd * 1.05, rd * 1.05, rd, rd * .95, rd * .72]
        tubo(f"dedo_R{q}", "luva_dedo", C, rr, so("hand.R"), 7, ref=S, dens=.8, ilha=f"dedo_i{q % 2}")
    C = [PUNHO + F * .030 + S * .042 - N * .004]
    for th in (-52, -92, -132, -165):
        a = math.radians(th)
        C.append(c0 + S * (.070 - .004 * (th + 52) / -60) + (-N * math.cos(a) + F * math.sin(a)) * (R + .002))
    tubo("polegar_R", "luva_dedo", C, [.020, .022, .021, .019, .013], so("hand.R"), 7, ref=S, dens=.8, ilha="dedo_i0")
    # ESQUERDA: mao de conjurar, aberta, dedos em dois ossos
    def E(p):
        return esp(p, -1)
    tubo("palma_L", "luva_mao", [E(g[0] + N * .006) for g in G], [(g[1], g[2]) for g in G], so("hand.L"), 10, ref=esp(N, -1), exp=.8, ilha="palma_R")
    k0 = PUNHO + F * .098
    for q in range(4):
        so_ = -.048 + q * .032
        cp = [1.0, 1.12, 1.08, .92][3 - q]
        ab = (q - 1.5) * .10
        C = [k0 + S * so_ + (F + S * ab) * d * cp + N * (.55 * d * d / .09) for d in (-.014, .022, .046, .068, .092)]

        def pd(p, u=0, v=0):
            t = np.dot(E(p) - k0, F)
            a, b = float(rampa(t, -.012, .012)), float(rampa(t, .030, .052))
            return misto([("hand.L", 1 - a), ("fingers_a.L", a * (1 - b)), ("fingers_b.L", a * b)])
        tubo(f"dedo_L{q}", "luva_dedo", [E(c) for c in C], [.0185, .0200, .0190, .0175, .012], pd, 7, ref=S, dens=.8, ilha=f"dedo_i{q % 2}")
    C = [PUNHO + F * .030 + S * .030, PUNHO + F * .055 + S * .054 + N * .006, PUNHO + F * .080 + S * .070 + N * .012, PUNHO + F * .102 + S * .078 + N * .018]
    tubo("polegar_L", "luva_dedo", [E(c) for c in C], [.021, .022, .019, .013],
         lambda p, u=0, v=0: misto([("hand.L", 1 - float(rampa(np.dot(E(p) - PUNHO, S), .035, .055))), ("thumb.L", float(rampa(np.dot(E(p) - PUNHO, S), .035, .055)))]), 7, dens=.8, ilha="dedo_i0")


def pernas():
    for n, s in (("R", 1), ("L", -1)):
        pp = p_perna(n)
        Q, J, T = QUADRIL, JOELHO, TORNOZELO
        C = [Q + V([-.01, 0, .05]), Q, Q + (J - Q) * .4, Q + (J - Q) * .8, J, J + (T - J) * .22, J + (T - J) * .5, J + (T - J) * .8, T + V([0, 0, .0])]
        R = [(.080, .095), (.092, .102), (.086, .094), (.072, .078), (.069, .075), (.072, .080), (.069, .076), (.057, .062), (.055, .060)]
        tubo("perna_" + n, "calca", [esp(c, s) for c in C], R, pp, 12)
        # joelheira branca em V
        C = [J + V([0, -.004, .058]), J + V([0, -.008, .050]), J + V([0, -.008, -.030]), J + V([0, -.004, -.040])]
        tubo("joelheira_" + n, "joelheira", [esp(c, s) for c in C], [.070, .087, .084, .070], lambda p, u=0, v=0, n=n: misto([("thigh." + n, .5), ("shin." + n, .5)]), 12)
        # cano da bota: placa branca que abre em bico
        C, R = [], []
        for t, r in [(.60, .064), (.62, .083), (.80, .076), (1.0, .072), (1.05, .062)]:
            C.append(J + (T - J) * t)
            R.append((r, r * 1.08))
        tubo("caneleira_" + n, "caneleira", [esp(c, s) for c in C], R, lambda p, u=0, v=0, n=n: misto([("shin." + n, 1 - .5 * float(rampa(p[2], .15, .09))), ("foot." + n, .5 * float(rampa(p[2], .15, .09)))]), 12)
        # pe grande e chato
        G = []
        cx = T[0]
        for y, w, h, z0 in [(.098, .040, .070, .030), (.085, .050, .100, .026), (.03, .056, .118, .026), (-.05, .058, .112, .024), (-.12, .062, .086, .024), (-.18, .056, .066, .024), (-.215, .036, .048, .026)]:
            an = []
            for j in range(12):
                a = 2 * pi * j / 12 + pi / 2
                ct, st = math.cos(a), math.sin(a)
                ct = math.copysign(abs(ct) ** .7, ct)
                an.append(((cx + .012 * (-y > .1) + w * ct) * s, y, max(z0, z0 + h * .5 + h * .5 * math.copysign(abs(st) ** .8, st))))
            G.append(an)
        grade("bota_" + n, "bota", G, True, so("foot." + n), True, True)
        G = []
        for z, k in [(0.0, .96), (.006, 1.0), (.030, 1.0), (.034, .94)]:
            an = []
            for x, y in [(0, .108), (.034, .104), (.050, .08), (.052, .02), (.056, -.05), (.066, -.12), (.058, -.185), (.030, -.224), (-.012, -.226), (-.046, -.19), (-.058, -.12), (-.056, -.05), (-.052, .02), (-.050, .08), (-.034, .104)]:
                an.append(((cx + .004 + x * k) * s, y * k, z))
            G.append(an)
        grade("sola_" + n, "sola", G, True, so("foot." + n), True, True, dens=.5)


CAB = V([0, -.004, 1.775])
CR = V([.112, .128, .150])     # cranio (meias medidas)


def cabeca():
    G = []
    # z, meia largura, frente (y-), costas (y+)
    perf = [(1.52, .052, .044, .056), (1.60, .050, .048, .058), (1.632, .044, .072, .064), (1.640, .034, .104, .068), (1.652, .048, .116, .078),
            (1.680, .072, .119, .098), (1.712, .089, .121, .112), (1.745, .099, .120, .122), (1.780, .104, .117, .128), (1.82, .105, .118, .130),
            (1.86, .100, .112, .124), (1.895, .083, .092, .102), (1.918, .048, .055, .060)]
    n = 24
    for z, rx, yf, yb in perf:
        an = anel(z, rx, yf, yb, n, .92)
        an = [list(p) for p in an]
        for p in an:
            fr = max(0.0, 1 - abs(p[0]) / .020) if p[1] < 0 else 0
            p[1] -= fr * (.020 * math.exp(-((z - 1.716) / .020) ** 2) + .006 * math.exp(-((z - 1.75) / .03) ** 2) + .004 * math.exp(-((z - 1.665) / .010) ** 2))
            # orbitas
            ol = math.exp(-((abs(p[0]) - .042) / .022) ** 2) * math.exp(-((z - 1.752) / .018) ** 2)
            if p[1] < 0:
                p[1] += ol * .006
        G.append(an)
    grade("cabeca", "rosto", G, True, p_cabeca, False, True, dens=2.2)
    for s in (1, -1):
        C = [(s * .098, .012, 1.725), (s * .108, .020, 1.740), (s * .112, .026, 1.765), (s * .106, .024, 1.785)]
        tubo(f"orelha{s}", "orelha", C, [(.010, .012), (.012, .020), (.012, .022), (.007, .012)], so("head"), 6)


def cabelo():
    rnd = random.Random(11)
    G = []
    for el in (-22, -4, 14, 34, 54, 74):
        e = math.radians(el)
        an = []
        for j in range(20):
            az = 180 + 360 * j / 20
            d = dir_az(az)
            fr = max(0, math.cos(math.radians(az)))
            sobe = .60 * fr * (1 if el < 40 else 0)      # abre o rosto na frente
            ee = max(e, math.radians(38) * (fr > .35) + e * (fr <= .35))
            an.append(CAB + V([d[0] * CR[0] * 1.10 * math.cos(ee), d[1] * CR[1] * 1.10 * math.cos(ee) + .006, CR[2] * 1.06 * math.sin(ee)]))
        G.append(an)
    grade("cabelo_base", "cabelo_base", G, True, so("head"), True, True, malha="cabelo", dens=.5)

    def ponto(az, el, k=1.08):
        e = math.radians(el)
        d = dir_az(az)
        n = V([d[0] * math.cos(e), d[1] * math.cos(e), math.sin(e)])
        return CAB + V([0, .006, 0]) + n * CR * k, n

    q = [0]

    def fio(az, el, comp, larg, cai, abre, torce=0.0):
        """Mecha que desce colada no cranio e solta so a ponta (abre = quanto a ponta foge)."""
        total = math.degrees(comp / .150) * cai
        C, ns = [], []
        for t, k in ((-.10, 1.02), (.28, 1.17), (.62, 1.22), (.86, 1.17), (1.0, 1.10)):
            p, n = ponto(az + torce * 38 * max(t, 0), max(el - total * t, -58), k)
            if t > .6:
                p = p + V([n[0], n[1], n[2] * .3]) * abre * .11 * (t - .6) / .4
            C.append(p)
            ns.append(n)
        mecha(f"mecha_{q[0]}", "cabelo", C, [larg * .60, larg * .98, larg * .84, larg * .50, .003], [.016, .026, .024, .014, .002],
              ns[1], so("head"), f"cabelo_i{q[0] % 6}", dens=1.3)
        q[0] += 1

    # poucas massas grandes, tamanhos bem diferentes; as pontas soltas fazem a silhueta
    for az, comp, larg, ab, tor in ((126, .105, .058, .55, -.3), (155, .135, .066, .35, .15), (184, .115, .070, .5, -.1), (212, .140, .064, .35, -.25), (238, .100, .056, .6, .3)):
        fio(az, 0, comp, larg, 1.0, ab, tor)
    for az, comp, larg, ab, tor in ((74, .115, .058, 1.0, -.2), (102, .150, .074, 1.25, -.4), (138, .125, .078, .8, .2), (172, .160, .084, .75, -.2), (208, .125, .078, .9, .3), (244, .165, .078, 1.25, .45), (284, .120, .060, 1.0, .25)):
        fio(az, 28, comp, larg, 1.0, ab, tor)
    for az, comp, larg, ab, tor in ((62, .135, .064, 1.1, -.25), (112, .165, .088, .95, .15), (160, .140, .092, .7, .4), (216, .175, .090, .8, -.25), (266, .150, .086, 1.1, .35), (300, .135, .064, 1.0, .3)):
        fio(az, 54, comp, larg, 1.0, ab, tor)
    for az, comp, larg, ab, tor in ((40, .105, .070, .7, .7), (120, .150, .092, .8, .5), (200, .165, .096, .6, .45), (290, .140, .088, .9, .5)):
        fio(az, 80, comp, larg, 1.0, ab, tor)
    # costeletas e franja jogada para um lado, olhos livres
    for s in (1, -1):
        fio(s * 68, 14, .130, .036, 1.0, .25, 0)
    for az, comp, larg, ab, tor in ((-56, .145, .042, .5, .0), (-36, .128, .048, .5, .30), (-14, .120, .052, .45, .42), (8, .102, .044, .4, .40), (28, .118, .044, .5, -.20), (50, .145, .042, .5, -.05)):
        fio(az, 52, comp, larg, 1.0, ab, tor)
    # fio rebelde do topo
    C = [(0.0, .02, 1.930), (0.004, .015, 1.985), (.018, .045, 2.018), (.040, .090, 2.012), (.050, .118, 1.988)]
    mecha("rebelde", "cabelo", C, [.012, .015, .014, .010, .002], [.010, .011, .010, .008, .002], (0, -.6, .8), so("hair_1"), "cabelo_i0", dens=1.3)


def joias():
    gema("broche", (0, -.200, 1.452), (0, -1, .12), .048, .062, so("chest"))
    gema("broche_b", (0, -.176, 1.345), (0, -1, 0), .018, .026, so("chest"))
    for s in (1, -1):
        gema(f"presilha{s}", (s * .125, -.222, 1.372), (s * .45, -1, .1), .027, .035, so("chest"))
        C = [(s * t * .125, -.206 - .020 * t - .006 * math.sin(pi * t), 1.430 - .055 * t - .040 * math.sin(pi * t)) for t in np.linspace(.35, .85, 5)]
        tubo(f"corrente{s}", "prata", C, [.0075] * 5, so("chest"), 5, dens=.5)


def cajado():
    """Eixo local: s ao longo do cabo (positivo = cabeca), a e b em volta."""
    S = MAO_S
    A = V([1.0, 0, 0])
    B = V([0, 0, 1.0])
    st = so("staff")
    kw = {"malha": "cajado"}

    def pt(s, a=0.0, b=0.0):
        return PEGA + S * s + A * a + B * b

    def torno(nome, tinta, perf, n=10, **k):
        tubo(nome, tinta, [pt(s) for s, _ in perf], [r for _, r in perf], st, n, ref=(1, 0, 0), **{**kw, **k})
    r = RAIO_CABO
    torno("haste", "prata_haste", [(-.74, r * .9), (-.45, r), (.0, r), (.45, r), (.80, r)], 8)
    torno("couro_cabo", "couro_cabo", [(-.20, r + .001), (-.195, r + .0035), (.255, r + .0035), (.26, r + .001)], 10)
    for s0 in (-.215, .27, .60):
        torno(f"anel{s0}", "prata", [(s0 - .022, r), (s0 - .016, r + .013), (s0 + .016, r + .013), (s0 + .022, r)], 8, dens=.6)
    # pe do cajado: garra e cristal pequeno
    torno("garra_pe", "prata", [(-.77, r * .6), (-.74, .036), (-.68, .030), (-.64, r)], 8)
    cristal("cristal_pe", pt(-.74), -S, .150, .042, st)
    # cabeca: gema, colar com asas e o leque de cristais
    torno("colar_a", "prata", [(.66, r), (.69, .042), (.745, .042), (.775, r)], 8)
    for a in (1, -1):
        gema(f"gema_haste{a}", pt(.717, 0, a * .036), B * a, .034, .058, st, "cajado", ref=S)
    torno("colar_b", "azul_metal", [(.80, r), (.815, .052), (.865, .060), (.900, .046)], 8)
    torno("colar_c", "prata", [(.862, .058), (.872, .068), (.888, .068), (.90, .050)], 8)
    for a in (1, -1):
        # asas de prata: duas laminas curvas que abracam o cristal
        C = [pt(.83, a * .045), pt(.875, a * .115), pt(.955, a * .160), pt(1.06, a * .165), pt(1.13, a * .135)]
        mecha(f"asa{a}", "prata", C, [.024, .034, .030, .020, .003], [.018, .020, .017, .012, .002], B, st, f"asa_i", "cajado")
        C = [pt(.82, a * .040), pt(.80, a * .095), pt(.765, a * .135), pt(.715, a * .150)]
        mecha(f"asa_b{a}", "prata", C, [.018, .024, .018, .003], [.014, .015, .011, .002], B, st, f"asa_i", "cajado")
    cristal("cristal_0", pt(.875), S, .560, .098, st)
    for k, (a, b, ang, comp, larg) in enumerate([(1, 0, 26, .36, .062), (-1, 0, 26, .36, .062), (.5, .9, 24, .30, .054), (-.5, -.9, 24, .30, .054), (1, -.3, 50, .20, .040), (-1, .3, 50, .20, .040)]):
        d = norm(A * a + B * b)
        x = math.radians(ang)
        cristal(f"cristal_{k + 1}", pt(.880) + d * .034, S * math.cos(x) + d * math.sin(x), comp, larg, st)


# ------------------------------------------------------------------ proporcao Albion
# Perna curta e cabeca marcante: 5,5 a 6 cabecas de altura (guia REFERENCIAS-VISUAIS-ALBION.md).
# Mude aqui: ESC_CABECA cresce so a cabeca e o cabelo; ESC_PERNA encurta so da cintura para baixo.
ESC_CABECA = 1.09
ESC_PERNA = 0.90
DESCE = 1.0 - ESC_PERNA
PESCOCO = V([0, .005, 1.625])


def proporcao(P, rigido=False, cabeca=False):
    """Leva pontos do molde para a proporcao final. rigido = braco, mao e cajado (so descem)."""
    P = np.array(P, float)
    if cabeca:
        k = rampa(P[..., 2], 1.60, 1.66)[..., None] * (ESC_CABECA - 1) + 1
        P = PESCOCO + (P - PESCOCO) * k
    if rigido:
        P[..., 2] -= DESCE
    else:
        P[..., 2] = np.where(P[..., 2] < 1.0, P[..., 2] * ESC_PERNA, P[..., 2] - DESCE)
    return P


RIGIDAS = ("manga", "punho", "luva", "bracelete", "palma", "dedo", "polegar")


def ossos_finais():
    out = []
    for n, h, t, pai in ossos():
        r = n.startswith(("upper_arm", "forearm", "hand", "fingers", "thumb", "staff"))
        c = n in ("head", "hair_1")
        out.append((n, proporcao(h, r, c), proporcao(t, r, c), pai))
    return out


def montar():
    PECAS.clear()
    for f in (tronco, cinto, saia, capa_curta, pelagem, bracos, maos, pernas, cabeca, cabelo, joias, cajado):
        f()
        for p in PECAS:
            if not hasattr(p, "P0"):
                p.P0 = p.P.copy()          # molde: pesos e pintura usam estas medidas
                p.W = [p.pesos(v) for v in p.P0]
                p.P = proporcao(p.P0, p.malha == "cajado" or p.nome.startswith(RIGIDAS), f in (cabeca, cabelo))
    return PECAS
