"""Corpo do Mori, peça por peça, lido da folha "Mori, o Coveiro que Não Enterra Ninguém" (frente, turnaround e detalhes).
Medidas em metros do jogo. As formas de base (tubo, placa, pano) são as mesmas da Vesper: ferramentas/vesper/malha.py.
Onde mudar a proporção: JUNTAS (esqueleto) e os números de cada peça em montar().
Lado da vela e da pá = +X (".R" no repositório); lado do lírio grande e do caixão = -X (".L").
A pá e o caixão são desenhados afastados do corpo: quem põe os dois na mão é a pose (poses.py)."""
import numpy as np
from malha import Peca, v3, unit, loft, membro, tubo, bulbo, painel, pano, espelhar

NOME = "Mori"
MALHAS = ("Mori_Corpo", "Mori_Armas")

JUNTAS = {
    "Root": (None, (0, 0, 0)),
    "hips": ("Root", (0, .98, 0)),
    "spine": ("hips", (0, 1.17, 0)),
    "chest": ("spine", (0, 1.48, -.02)),
    "head": ("chest", (0, 1.88, .10)),
    "ombreira.R": ("chest", (.56, 1.74, -.03)),
    "upper_arm.R": ("chest", (.56, 1.74, -.03)),
    "forearm.R": ("upper_arm.R", (.74, 1.38, -.03)),
    "hand.R": ("forearm.R", (.83, 1.00, .04)),
    "thigh.R": ("hips", (.25, .90, 0)),
    "shin.R": ("thigh.R", (.315, .52, .03)),
    "foot.R": ("shin.R", (.345, .16, -.02)),
}
for _b in [b for b in JUNTAS if b.endswith(".R")]:
    _p, _x = JUNTAS[_b]
    JUNTAS[_b[:-1] + "L"] = (_p.replace(".R", ".L"), (-_x[0], _x[1], _x[2]))
PEGA = v3(.02, -.12, .03)                                   # do pulso ao meio do punho fechado
JUNTAS["pa"] = ("hand.R", (1.75, 1.20, .10))
JUNTAS["escudo"] = ("hand.L", (-1.95, .95, .10))
# medidas que a pose usa para nada furar o chão
PA = dict(pomo=-.40, haste=.42, centro=.80, meia_l=.275, meia_h=.36)          # ao longo do cabo, a partir da mão
ESCUDO = dict(meia_l=.36, meia_h=.68, frente=.13)

# correntes de pano, barba e lanterna: nome -> (osso pai, pontos em repouso). Viram ossos nome_1, nome_2...
CORRENTES = {
    "barba": ("head", [(0, 1.74, .44), (0, 1.47, .575), (0, 1.22, .60), (0, .98, .575), (0, .80, .56)]),
    "capa_c": ("chest", [(0, 1.76, -.38), (0, 1.38, -.56), (0, 1.00, -.62), (0, .62, -.68), (0, .20, -.76)]),
    "capa_r": ("chest", [(.36, 1.74, -.30), (.50, 1.38, -.46), (.58, 1.00, -.53), (.64, .62, -.59), (.70, .20, -.67)]),
    "capa_l": ("chest", [(-.36, 1.74, -.30), (-.50, 1.38, -.46), (-.58, 1.00, -.53), (-.64, .62, -.59), (-.70, .20, -.67)]),
    "faixa": ("hips", [(.06, 1.02, .40), (.06, .72, .44), (.06, .34, .45)]),
    "lanterna": ("hips", [(-.235, .985, .46), (-.235, .62, .47)]),
}
for _n, (_pai, _pts) in CORRENTES.items():
    for _i, _q in enumerate(_pts[:-1]):
        JUNTAS["%s_%d" % (_n, _i + 1)] = (_pai if _i == 0 else "%s_%d" % (_n, _i), _q)

OSSOS = list(JUNTAS)
J = {b: v3(*JUNTAS[b][1]) for b in OSSOS}
ARMA = ("pa_", "cx_")                                       # peças da segunda malha: pá e caixão
CAVEIRA = v3(0, 2.105, .150)                                # centro da caveira
OLHO = v3(.088, 2.088, .305)
VELA = v3(.60, 2.330, -.02)                                 # pé da chama do ombro
CHAMA_LANTERNA = v3(-.235, .755, .47)


def troca_lado(b):
    return b[:-1] + ("L" if b[-1] == "R" else "R") if b.endswith((".R", ".L")) else b


def peso_corrente(nome, t):
    """t de 0 (raiz) a 1 (ponta): cada elo manda no seu trecho, com passagem macia."""
    n = len(CORRENTES[nome][1]) - 1
    g = np.clip(t * n - .5, 0, n - 1)
    a = min(n - 1, int(g))
    f = g - a
    d = {"%s_%d" % (nome, a + 1): 1 - f}
    if f > 1e-3 and a + 1 < n:
        d["%s_%d" % (nome, a + 2)] = f
    return d


def suave(P, n):
    """curva macia (Catmull-Rom) por cima de poucos pontos."""
    P = np.array(P, float)
    P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    for t in np.linspace(0, len(P) - 3 - 1e-6, n):
        i, u = int(t), t - int(t)
        a, b, c, d = P[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    return np.array(out)


def raios(perfil, n):
    return np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(perfil)), perfil)


# ------------------------------------------------------------------ formas que só o Mori usa
def casca(nome, sup, ns, nt, mats, pesos, borda=(.12, .10), relevo=.020, esp=.035, lados="ftbi"):
    """Placa curva grossa com moldura: sup(s, t, h) -> ponto, s e t de 0 a 1. lados = onde tem moldura
    (f fim de s, i início de s, t e b pontas de t). mats = (chapa, moldura, avesso)."""
    def linhas(n, b, ini, fim):
        x = list(np.linspace(b if ini else 0, 1 - b if fim else 1, n))
        h = [0] * n
        if ini:
            x, h = [0, b * .92] + x, [1, 1] + h
        if fim:
            x, h = x + [1 - b * .92, 1], h + [1, 1]
        return x, h
    S, hs = linhas(ns, borda[0], "i" in lados, "f" in lados)
    T, ht = linhas(nt, borda[1], "b" in lados, "t" in lados)
    p = Peca(nome)
    a, b = len(S), len(T)
    P = np.array([[sup(s, t, relevo * max(x, y)) for t, y in zip(T, ht)] for s, x in zip(S, hs)])
    D = np.array([[sup(s, t, -esp) for t in T] for s in S])
    U = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=2).mean(1))])
    W = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=1), axis=2).mean(0))])
    for lado, G in enumerate((P, D)):
        for i in range(a):
            for j in range(b):
                p.V.append(G[i, j])
                p.UV.append((U[i], W[j]))
                p.W.append(pesos if isinstance(pesos, dict) else pesos(S[i], T[j]))
                p.C.append(lado)
    k = lambda l, i, j: l * a * b + i * b + j
    nrm = np.cross(P[1, 0] - P[0, 0], P[0, 1] - P[0, 0]) @ (np.array(sup(.5, .5, .1)) - sup(.5, .5, 0))
    vira = (lambda q: q) if nrm > 0 else (lambda q: q[::-1])
    for i in range(a - 1):
        for j in range(b - 1):
            q = (k(0, i, j), k(0, i + 1, j), k(0, i + 1, j + 1), k(0, i, j + 1))
            p.F.append(vira(q))
            p.M.append(mats[1] if max(hs[i], hs[i + 1], ht[j], ht[j + 1]) > 0 else mats[0])
            p.F.append(vira(tuple(x + a * b for x in q[::-1])))
            p.M.append(mats[2])
    beira = [(i, 0) for i in range(a)] + [(a - 1, j) for j in range(1, b)] + [(i, b - 1) for i in range(a - 2, -1, -1)] + [(0, j) for j in range(b - 2, 0, -1)]
    base, comp, ant = len(p.V), 0.0, None
    for i, j in beira + beira[:1]:
        comp += np.linalg.norm(P[i, j] - ant) if ant is not None else 0
        ant = P[i, j]
        for lado, G in enumerate((P, D)):
            p.V.append(G[i, j])
            p.UV.append((comp, (esp + relevo) * lado))
            p.W.append(pesos if isinstance(pesos, dict) else pesos(S[i], T[j]))
            p.C.append(2)
    for q in range(len(beira)):
        o = base + 2 * q
        p.F.append(vira((o + 2, o, o + 1, o + 3)))
        p.M.append(mats[1])
    return p.fechar()


def clonar(p, nome, R, t, esc, pesos):
    """cópia girada: divide a mesma pintura da peça original (flores, folhas, rebites)."""
    q = Peca(nome)
    q.V = (p.V * esc) @ np.asarray(R).T + t
    q.F, q.M, q.UV, q.C, q.W = list(p.F), list(p.M), p.UV.copy(), p.C.copy(), [pesos] * len(p.V)
    q.espelho_de = p
    return q


def juntar(nome, pecas):
    """várias formas numa peça só (uma ilha por forma no mapa de pintura)."""
    q, base, ilha = Peca(nome), 0, 0
    for p in pecas:
        q.V += list(p.V)
        q.F += [tuple(i + base for i in f) for f in p.F]
        q.M += list(p.M)
        q.UV += [tuple(x) for x in p.UV]
        q.C += [c + ilha for c in p.C]
        q.W += list(p.W)
        base += len(p.V)
        ilha += int(max(p.C)) + 1
    return q.fechar()


def losango(nome, base, ponta, larg, normal, esp, mats):
    """folha ou pétala pequena: losango grosso de oito faces."""
    A, B, n = (np.asarray(x, float) for x in (base, ponta, normal))
    d = B - A
    a = unit(np.cross(d, n))
    n = unit(np.cross(a, d))
    p = Peca(nome)
    m = A + d * .50
    p.V = [A, m + a * larg, B, m - a * larg, m + n * esp, m - n * esp * .4]
    L = np.linalg.norm(d)
    p.UV = [(0, 0), (larg, L * .5), (0, L), (-larg, L * .5), (0, L * .5), (0, L * .5)]
    for i in range(4):
        p.F += [(i, (i + 1) % 4, 4), ((i + 1) % 4, i, 5)]
        p.M += [mats] * 2
    p.V, p.UV = p.V + p.V, p.UV + [(x + 3 * larg, y) for x, y in p.UV]
    p.F = [f if f[2] == 4 else tuple(x + 6 for x in f) for f in p.F]
    f0 = p.F[0]
    if np.cross(p.V[f0[1]] - p.V[f0[0]], p.V[f0[2]] - p.V[f0[0]]) @ n < 0:
        p.F = [f[::-1] for f in p.F]
    p.C, p.W = [0] * 12, [{}] * 12
    return p.fechar()


def lirio():
    """lírio aberto de raio 1 olhando para +Z: seis pétalas que dobram para trás e estames."""
    ps = []
    for k in range(6):
        a = np.radians(60 * k + (0 if k % 2 else 4))
        d, lado, q = v3(np.cos(a), np.sin(a), 0), v3(-np.sin(a), np.cos(a), 0), .94 if k % 2 else 1.04
        z0 = .05 if k % 2 else 0
        an = []
        for r, z, l, g in ((.04, .02, .10, .03), (.30, .22, .25, .05), (.62, .34, .30, .05), (.88, .27, .19, .04), (1.05, .08, .02, .015)):
            an.append((d * r * q + v3(0, 0, z + z0), lado * l, unit(v3(0, 0, 1) - d * (.7 - 1.7 * r)) * g, 2.0))
        ps.append(loft("p", an, n_seg=4, mats="petala", pesos={}, tampa=(False, False)))
    for k in range(3):
        a = np.radians(120 * k + 30)
        d = v3(np.cos(a), np.sin(a), 0)
        ps.append(tubo("e", [(0, 0, .05), d * .14 + (0, 0, .35), d * .30 + (0, 0, .55)], (.022, .020, .045), n_seg=3, mats="estame", pesos={}, cima=(0, 1, .1)))
    return juntar("flor_lirio", ps)


def florzinha():
    ps = []
    for k in range(5):
        a = np.radians(72 * k)
        d = v3(np.cos(a), np.sin(a), 0)
        ps.append(losango("p", d * .06, d + (0, 0, .26), .36, (0, 0, 1), .10, "petala"))
    ps.append(bulbo("m", (0, 0, .12), (.16, .16, .12), n_seg=5, n_an=2, mats="estame", pesos={}))
    return juntar("flor_pequena", ps)


def caveira():
    """bola de osso com órbitas fundas, testa alta e maçãs do rosto; a boca fica debaixo do bigode."""
    p = Peca("caveira")
    nu, nv = 40, 26
    R = v3(.222, .222, .238)
    for j in range(nv + 1):
        b = np.pi * j / nv
        for i in range(nu + 1):
            t = 2 * np.pi * i / nu - np.pi
            a = t - .42 * np.sin(t)                            # mais pontos na frente, onde está o rosto
            d = v3(np.sin(a) * np.sin(b), np.cos(b), np.cos(a) * np.sin(b))
            q = d * R
            baixo = np.clip(-d[1], 0, 1)
            q[0] *= 1 - .30 * baixo ** 1.2
            q[2] += .02 * baixo * (d[2] > 0) - .012 * np.clip(d[1], 0, 1) * d[2]
            for s in (-1, 1):
                e = np.hypot((d[0] - .40 * s) / .275, (d[1] + .10 + .10 * (s * d[0] - .40)) / .27) if d[2] > 0 else 9
                q -= v3(d[0] * .3, d[1] * .3, d[2]) * .115 / (1 + e ** 5)
                q += d * .020 * np.exp(-((e - 1.38) / .28) ** 2) * (1.0 if d[1] > -.1 else .55)            # beirada da órbita
                q += d * .030 * np.exp(-(((d[0] - .62 * s) / .16) ** 2 + ((d[1] + .46) / .13) ** 2)) * (d[2] > 0)
            nz = np.hypot(d[0] / .085, (d[1] + .42) / .13) if d[2] > 0 else 9
            q -= d * .050 / (1 + nz ** 6)
            p.V.append(CAVEIRA + q)
            p.UV.append((t * .22, b * .22))
            p.W.append({"head": 1})
            p.C.append(0)
    L = nu + 1
    for j in range(nv):
        for i in range(nu):
            q = (j * L + i, (j + 1) * L + i, (j + 1) * L + i + 1, j * L + i + 1)
            if j == 0:
                q = (q[0], q[1], q[2])
            elif j == nv - 1:
                q = (q[0], q[1], q[3])
            p.F.append(q)
            p.M.append("osso")
    return p.fechar()


def chama(nome, c, r, h, pesos, mats="chama"):
    return loft(nome, [(np.asarray(c, float) + v3(x * r, y * h, 0), v3(r * q, 0, 0), v3(0, 0, r * q), 2) for y, q, x in ((0, .30, 0), (.12, .80, 0), (.30, 1.0, 0), (.52, .74, .10), (.76, .36, .05), (1.0, .03, -.15))],
                n_seg=8, mats=mats, pesos=pesos)


class Grudar:
    """acha o ponto da superfície já montada onde uma flor ou um ramo encosta."""
    def __init__(self, pecas):
        T, W = [], []
        for p in pecas:
            for q in p.F:
                for i in range(1, len(q) - 1):
                    T.append((p.V[q[0]], p.V[q[i]], p.V[q[i + 1]]))
                    W.append(p.W[q[0]])
        self.T, self.W = np.array(T), W

    def __call__(self, o, d):
        o, d = np.asarray(o, float), unit(d)
        a, e1, e2 = self.T[:, 0], self.T[:, 1] - self.T[:, 0], self.T[:, 2] - self.T[:, 0]
        h = np.cross(d, e2)
        det = (e1 * h).sum(1)
        with np.errstate(all="ignore"):
            s = o - a
            u = (s * h).sum(1) / det
            q = np.cross(s, e1)
            v = (q @ d) / det
            t = (e2 * q).sum(1) / det
        ok = (np.abs(det) > 1e-10) & (u > -1e-4) & (v > -1e-4) & (u + v < 1.0002) & (t > 0)
        if not ok.any():
            return None
        i = np.where(ok)[0][np.argmin(t[ok])]
        n = unit(np.cross(e1[i], e2[i]))
        return o + d * t[i], (n if n @ d < 0 else -n), self.W[i]


def base_de(n, giro=0.0):
    """matriz que leva +Z para n."""
    n = unit(n)
    x = unit(np.cross((0, 1, 0) if abs(n[1]) < .95 else (0, 0, 1), n))
    y = np.cross(n, x)
    g = np.radians(giro)
    return np.stack([x * np.cos(g) + y * np.sin(g), y * np.cos(g) - x * np.sin(g), n], 1)


def montar():
    P = []

    def add(p, par=False):
        P.append(p)
        if par:
            P.append(espelhar(p, troca_lado))
        return p
    X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
    hips, spine, chest, head = {"hips": 1}, {"spine": 1}, {"chest": 1}, {"head": 1}
    anel = lambda lst, e=2.2: [(v3(0, y, cz), X * rx, Z * rz, e) for y, rx, rz, cz in lst]

    # ------------------------------------------------------------ barriga de ferro: uma bola só, costurada na pintura
    T = [(.93, .30, .27, .00), (.99, .415, .375, .015), (1.08, .490, .455, .040), (1.20, .535, .505, .060), (1.34, .550, .520, .065), (1.48, .535, .495, .050), (1.62, .500, .430, .020),
         (1.74, .430, .350, -.010), (1.83, .320, .270, -.015), (1.88, .200, .180, .0)]
    w = [hips, hips, {"hips": .75, "spine": .25}, {"hips": .35, "spine": .65}, {"spine": .75, "chest": .25}, {"spine": .3, "chest": .7}] + [chest] * 4
    add(loft("barriga", anel(T), n_seg=28, mats="placa", pesos=w))
    # gola: aro de prata, mais alta atrás
    add(loft("gola", [(v3(0, y, cz), X * r, Z * r * .86 + Y * -til, 2.2) for y, r, cz, til in ((1.76, .330, -.02, .05), (1.80, .345, -.02, .06), (1.90, .322, -.02, .07), (1.92, .300, -.02, .07), (1.88, .270, -.01, .06), (1.80, .22, .0, .03))],
             n_seg=22, mats=["placa", "placa", "prata", "prata", "escuro"], pesos=chest, tampa=(False, False)))
    # cinto: duas cintas de prata e couro escuro, caído na frente
    cin = lambda y, e, til=.045: (v3(0, y, .012), X * (.425 + e), Z * (.385 + e) - Y * til, 2.2)
    add(loft("cinto", [cin(.955, .0), cin(.955, .034), cin(.985, .042), cin(.990, .030), cin(1.050, .056), cin(1.055, .072), cin(1.085, .078), cin(1.088, .04)], n_seg=26,
             mats=["prata", "prata", "prata", "couro", "prata", "prata", "prata"], pesos=hips, tampa=(False, False)))
    add(loft("quadril", anel([(.74, .20, .20, 0), (.82, .32, .27, 0), (.92, .38, .33, .005), (.99, .38, .33, .01)]), n_seg=18, mats="escuro", pesos=hips))

    # saiote: três chapas de cada lado, com moldura
    def tasset(ang, meia, alto, comp, abre):
        def s(u, v, h):
            t = (1 - v) / 2
            a = np.radians(ang + u * meia * (1 + .10 * t))
            return v3(np.sin(a) * (.430 + abre * t + h), alto - comp * t, .01 + np.cos(a) * (.392 + abre * t + h))
        return s
    cont = [(-1, 1), (0, 1), (1, 1), (1, -.45), (.45, -.86), (0, -1.05), (-.45, -.86), (-1, -.45)]
    for nome, ang, meia, comp, q in (("saia_f", 47, 18, .30, .55), ("saia_l", 88, 21, .33, .45), ("saia_t", 131, 19, .32, .35)):
        add(painel(nome, cont, tasset(ang, meia, .985, comp, .11), mats=("placa", "prata"), pesos={"hips": 1 - q, "thigh.R": q}, moldura=.24, relevo=.016, fundo=.024, pico=.010, forro="escuro"), True)

    # ------------------------------------------------------------ pernas de coluna
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    pw = [{"hips": .7, "thigh.R": .3}, {"hips": .2, "thigh.R": .8}, {"thigh.R": 1}, {"thigh.R": .85, "shin.R": .15}, {"thigh.R": .4, "shin.R": .6}]
    add(membro("coxa", q + (0, .06, 0), k - (0, .06, 0), [(0, .185, .20), (.25, .215, .225), (.6, .205, .215), (.85, .175, .19), (1, .155, .17)], n_seg=14, mats="escuro", pesos=pw, expo=2.2), True)
    add(membro("coxote", q, k, [(.30, .216, .226), (.30, .240, .250), (.36, .246, .256), (.38, .232, .242), (.66, .222, .232), (.68, .236, .246), (.76, .232, .242), (.76, .19, .20)], n_seg=16,
               mats=["prata", "prata", "prata", "placa", "prata", "prata", "prata"], pesos={"thigh.R": 1}, expo=2.3, tampa=(False, False)), True)
    add(membro("canela", k, ft, [(.04, .15, .165), (.04, .190, .205), (.14, .200, .215), (.17, .186, .200), (.45, .196, .214), (.78, .180, .195), (.80, .200, .215), (.94, .212, .228), (.98, .195, .21), (.98, .13, .15)], n_seg=16,
               mats=["prata", "prata", "prata", "placa", "placa", "prata", "prata", "prata", "prata"], pesos={"shin.R": 1}, expo=2.4, tampa=(False, False)), True)

    def joelho(u, v, h):
        c = k + v3(.012, .035, .185)
        return c + v3(u * .178, v * .185, -abs(u) ** 1.7 * .13 - max(0, -v) * .02) + Z * h
    add(painel("joelheira", [(-.62, .84), (0, 1.12), (.62, .84), (1, .12), (.62, -.62), (0, -1.12), (-.62, -.62), (-1, .12)], joelho, mats=("placa", "prata"), pesos={"shin.R": .7, "thigh.R": .3},
               moldura=.26, relevo=.022, fundo=.06, pico=.065), True)

    def bico_canela(u, v, h):
        c = ft + v3(.004, .20, .205)
        return c + v3(u * .150, v * .115, -abs(u) ** 1.6 * .10 - v * .012) + Z * h
    add(painel("canela_bico", [(-1, .85), (0, .30), (1, .85), (.85, -.1), (0, -1.0), (-.85, -.1)], bico_canela, mats=("placa", "prata"), pesos={"shin.R": 1}, moldura=.34, relevo=.016, fundo=.03, pico=.012), True)
    bx = ft[0] + .010
    an = [(v3(bx, h / 2, ft[2] + z), X * rx, Y * h / 2, e) for z, rx, h, e in ((-.215, .10, .14, 2.6), (-.195, .155, .21, 3), (-.06, .180, .285, 2.9), (.06, .188, .285, 2.8), (.17, .198, .240, 2.7), (.28, .194, .195, 2.6), (.365, .160, .150, 2.5), (.405, .095, .095, 2.3))]
    add(loft("bota", an, n_seg=16, mats="placa", pesos={"foot.R": 1}, fase=np.pi / 16), True)
    for i, (z, rx, h) in enumerate(((.085, .200, .284), (.195, .206, .240))):
        add(loft("bota_lame%d" % i, [(v3(bx, h_ / 2 + .004, ft[2] + z + dz), X * (rx + e), Y * (h_ / 2 + e), 2.7) for dz, e, h_ in ((-.012, -.02, h), (-.010, .008, h), (.032, .008, h - .014), (.034, -.02, h - .014))], n_seg=16, mats="prata",
                 pesos={"foot.R": 1}, fase=np.pi / 16, tampa=(False, False)), True)

    # ------------------------------------------------------------ braços: malha escura, cotoveleira, manopla de aba larga
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    pw = [{"chest": .5, "upper_arm.R": .5}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": .8, "forearm.R": .2}, {"upper_arm.R": .4, "forearm.R": .6}, {"forearm.R": 1}]
    add(membro("braco", ua + (-.05, .02, 0), fa + unit(ha - fa) * .10, [(0, .17, .18), (.25, .185, .19), (.5, .175, .18), (.72, .155, .165), (.88, .14, .15), (1, .135, .145)], n_seg=14, mats="escuro", pesos=pw, expo=2.1), True)
    add(membro("braco_aros", ua, fa, [(.56, .17, .175), (.56, .192, .198), (.66, .196, .202), (.67, .180, .186), (.74, .180, .186), (.75, .186, .192), (.84, .180, .186), (.84, .15, .155)], n_seg=16,
               mats=["prata", "placa", "prata", "escuro", "placa", "placa", "prata"], pesos={"upper_arm.R": .92, "forearm.R": .08}, tampa=(False, False), expo=2.1), True)
    add(membro("manopla", fa, ha, [(.10, .13, .14), (.10, .205, .215), (.16, .222, .232), (.22, .206, .216), (.24, .188, .198), (.66, .158, .168), (.68, .178, .188), (.86, .186, .196), (.92, .168, .178), (.92, .11, .12)], n_seg=16,
               mats=["prata", "prata", "prata", "prata", "placa", "prata", "placa", "prata", "prata"], pesos={"forearm.R": 1}, tampa=(False, False), expo=2.25), True)
    add(bulbo("cotovelo", fa + (.045, .0, -.10), (.135, .135, .115), n_seg=10, n_an=5, mats="placa", pesos={"forearm.R": .6, "upper_arm.R": .4}), True)
    # punho fechado em volta de um cabo no eixo Z: dorso, quatro dedos em gomos e polegar por fora
    mt = ha + PEGA
    an = [(mt + v3(dx, -t, 0), X * rx, Z * rz, 3.0) for t, rx, rz, dx in ((-.17, .092, .105, .010), (-.10, .108, .128, .028), (-.03, .088, .140, .075), (.05, .080, .142, .088), (.10, .062, .132, .074), (.128, .030, .112, .055))]
    add(loft("dorso_mao", an, n_seg=12, mats="placa", pesos=[{"forearm.R": .4, "hand.R": .6}] + [{"hand.R": 1}] * 5), True)
    for i in range(4):
        z = -.105 + .070 * i
        cur, ra = [], []
        for a, r in ((-38, .038), (-66, .044), (-98, .042), (-134, .039), (-170, .040), (-205, .035), (-226, .026)):
            a = np.radians(a)
            rr = .088 * (1.10 if r == .044 else 1)
            cur.append(mt + v3(np.cos(a) * rr, np.sin(a) * rr, z))
            ra.append(r)
        add(tubo("dedo%d" % i, cur, ra, n_seg=6, achata=(.93, 1.0), expo=2.8, mats="placa", pesos={"hand.R": 1}), True)
    add(tubo("polegar", [mt + v3(*q) for q in ((.02, .115, .09), (-.058, .090, .120), (-.118, .022, .118), (-.122, -.052, .090), (-.10, -.080, .070))], (.044, .047, .044, .038, .022), n_seg=6, expo=2.8, mats="placa", pesos={"hand.R": 1}), True)

    # ------------------------------------------------------------ ombreiras: domo com moldura, lame de baixo e aba do pescoço
    def ombro(camada):
        a0, a1, Rx, Ry, Rz, dx, dy = ((-34, 96, .375, .315, .375, .03, .02), (80, 122, .345, .330, .340, .025, .02))[camada]

        def s(s_, t, h):
            onda = .10 * np.exp(-((t - .5) / .16) ** 2) * max(0, s_ - .5) * 2      # bico no meio da barra, como na folha
            a = np.radians(a0 + (a1 - a0) * (s_ + onda * (.5 if camada else 1)))
            b = np.radians(-84 + 168 * t)
            cb, sb = np.cos(b) ** .62, np.sign(np.sin(b)) * abs(np.sin(b)) ** .9
            n = v3(np.sin(a) * cb, np.cos(a) * cb, sb)
            fl = 1 + (.14, .05)[camada] * max(0, s_ - .6) ** 1.2
            return ua + v3(dx, dy, 0) + n * (v3(Rx * fl, Ry, Rz) + h)
        return s
    add(casca("ombreira_baixo", ombro(1), 3, 9, ("placa", "prata", "escuro"), {"ombreira.R": .45, "upper_arm.R": .55}, borda=(.32, .07), relevo=.016, esp=.025, lados="ftb"), True)
    add(casca("ombreira", ombro(0), 6, 11, ("placa", "prata", "escuro"), {"ombreira.R": 1}, borda=(.13, .075), relevo=.024, esp=.04, lados="ftb"), True)

    def aba(s_, t, h):
        b = np.radians(-74 + 148 * t)
        alto = .250 * np.cos(b) ** .55
        c = ua + v3(-.150 + .055 * s_ - .02 * np.cos(b), .175 * np.cos(b) ** .7 + alto * s_, np.sin(b) * (.315 + .03 * s_))
        return c + unit(v3(1, .25, 0)) * h
    add(casca("ombreira_aba", aba, 3, 9, ("placa", "prata", "placa"), {"ombreira.R": .7, "chest": .3}, borda=(.26, .06), relevo=.016, esp=.030, lados="ftb"), True)

    # vela do ombro direito: prato de bronze, cera que escorre, pavio
    o = {"ombreira.R": 1}
    bx_, bz = VELA[0], VELA[2]
    add(loft("vela_prato", [(v3(bx_, y, bz), X * r, Z * r, 2) for y, r in ((2.055, .050), (2.085, .060), (2.098, .118), (2.110, .134), (2.124, .134), (2.118, .115), (2.112, .05))], n_seg=14, mats="bronze", pesos=o))
    an = [(v3(bx_, y, bz), X * r, Z * r, 2) for y, r in ((2.110, .096), (2.125, .088), (2.150, .078), (2.240, .076), (2.290, .080), (2.304, .074), (2.300, .040), (2.290, .020))]
    add(loft("vela_cera", an, n_seg=14, mats="cera", pesos=o))
    for i, (a, l) in enumerate(((20, .10), (75, .15), (140, .08), (205, .13), (260, .06), (320, .16))):
        a = np.radians(a)
        c = v3(bx_ + np.cos(a) * .073, 2.292, bz + np.sin(a) * .073)
        add(tubo("vela_pingo%d" % i, [c, c - Y * l * .6, c - Y * l], (.013, .015, .019), n_seg=5, mats="cera", pesos=o))
    add(tubo("vela_pavio", [VELA - Y * .04, VELA - Y * .005, VELA + v3(.006, .030, 0)], (.008, .008, .006), n_seg=4, mats="pavio", pesos=o))
    add(chama("vela_chama", VELA + Y * .008, .046, .165, o))

    # ------------------------------------------------------------ cabeça
    add(caveira())
    for s in (-1, 1):
        add(chama("olho%d" % s, OLHO * (s, 1, 1) + v3(0, -.034, -.012), .030, .085, head, "olho"))
    add(loft("pescoco", anel([(1.78, .16, .15, .02), (1.88, .14, .14, .06), (1.96, .12, .12, .09)], 2), n_seg=12, mats="escuro", pesos=[chest, {"chest": .5, "head": .5}, head]))
    # barba: gota grande no peito, bigode de duas asas, trança com quatro aros e o tufo
    B = lambda t: suave(CORRENTES["barba"][1], 60)[int(np.clip(t, 0, 1) * 59)]
    pb = lambda t: {"head": 1 - t / .10 * .5, "barba_1": t / .10 * .5} if t < .10 else peso_corrente("barba", t)
    an, ws = [], []
    for y, z, rx, rz, t in ((1.965, .225, .185, .085, 0), (1.90, .290, .222, .130, .02), (1.80, .385, .240, .150, .06), (1.68, .455, .228, .148, .14), (1.56, .510, .190, .125, .24), (1.46, .548, .135, .095, .32), (1.375, .575, .070, .066, .40)):
        an.append((v3(0, y, z), X * rx, unit(v3(0, .35, 1)) * rz, 2.1))
        ws.append(pb(t))
    add(loft("barba_gota", an, n_seg=22, mats="barba", pesos=ws))
    for i, (x, r) in enumerate(((.105, .058), (.185, .046))):                                          # mechas de lado que quebram a gota
        cur = suave([(x * .9, 1.93, .30), (x * 1.22, 1.78, .40), (x * 1.05, 1.62, .50), (x * .55, 1.48, .575)], 9)
        add(tubo("barba_mecha%d" % i, cur, raios((r * .5, r, r * .95, .006), 9), n_seg=6, achata=(1, .8), mats="barba", pesos=[pb(np.clip((1.93 - c[1]) / 1.1, 0, 1)) for c in cur]), True)
    cur = suave([(.0, 1.965, .350), (.085, 1.955, .395), (.185, 1.905, .365), (.290, 1.865, .270), (.375, 1.885, .165)], 12)
    add(tubo("bigode", cur, raios((.042, .066, .066, .045, .004), 12), n_seg=8, achata=(1, .85), mats="barba", pesos=head), True)
    cur = suave([(.02, 1.945, .372), (.10, 1.905, .400), (.20, 1.825, .355), (.255, 1.735, .315)], 9)
    add(tubo("bigode_baixo", cur, raios((.034, .050, .042, .004), 9), n_seg=7, achata=(1, .85), mats="barba", pesos=head), True)
    ys, passo = 1.375, .108
    for i in range(4):
        y = ys - passo * i
        t = np.clip((1.74 - y) / .94, 0, 1)
        c = B(t)
        k_ = 1 - .07 * i
        for lado in (1, -1):
            cy = y - .058 - (.022 if lado < 0 else 0)
            c1 = B(np.clip((1.74 - cy) / .94, 0, 1))
            an = []
            d = unit(v3(-lado * .62, -1, .08))
            a = unit(np.cross(d, Z))
            for u, r in ((-.074, .20), (-.052, .78), (-.012, 1.0), (.030, .86), (.066, .25)):
                an.append((c1 + v3(lado * .034 * k_, 0, .012 * lado) + d * u, a * .062 * r * k_, np.cross(d, a) * .058 * r * k_, 2))
            add(loft("tranca%d%d" % (i, lado), an, n_seg=8, mats="barba", pesos=peso_corrente("barba", t + .05)))
        add(loft("tranca_aro%d" % i, [(c + Y * dy, X * r * k_, Z * r * .92 * k_, 2.2) for dy, r in ((-.016, .055), (-.020, .086), (.020, .086), (.020, .055))], n_seg=12, mats="aco", pesos=peso_corrente("barba", t)))
    y = ys - passo * 4
    c = B((1.74 - y) / .94)
    add(loft("tranca_aro4", [(c + Y * dy, X * r, Z * r * .92, 2.2) for dy, r in ((-.024, .045), (-.024, .068), (.022, .068), (.022, .045))], n_seg=12, mats="aco", pesos=peso_corrente("barba", .88), tampa=(False, False)))
    for i, (dx, dz, l, r) in enumerate(((0, .01, .185, .052), (.036, 0, .150, .034), (-.036, 0, .160, .034), (.0, -.030, .150, .034))):
        cur = [c + v3(dx * .5, -.010, dz), c + v3(dx * 1.1, -l * .42, dz * 1.2), c + v3(dx * .9, -l * .8, dz), c + v3(dx * .4, -l, dz)]
        add(tubo("tufo%d" % i, cur, (r * .7, r, r * .6, .003), n_seg=6, mats="barba", pesos=peso_corrente("barba", 1)))

    # ------------------------------------------------------------ capa rasgada e faixa da frente
    nu, nv = 29, 11
    G = np.zeros((nu, nv, 3))
    us = np.linspace(-1, 1, nu)
    dente = np.array([.0, .13, .03, .20, .06, .02, .16, .05, .24, .10, .01, .12, .04, .18, .0, .15, .03, .09, .22, .05, .0, .17, .06, .14, .02, .21, .08, .16, .03])
    cs = {n: suave(CORRENTES[n][1], nv) for n in ("capa_l", "capa_c", "capa_r")}
    for i, u in enumerate(us):
        lado = cs["capa_r"] if u > 0 else cs["capa_l"]
        a = abs(u) / .62
        for j in range(nv):
            t = j / (nv - 1)
            q = cs["capa_c"][j] + (lado[j] - cs["capa_c"][j]) * a
            q[2] += .075 * max(0, a - 1) * (1 + t) + .035 * np.sin(u * 15) * t ** .7 + .05 * (1 - np.cos(a * 1.4)) * (1 - t)
            q[1] += (dente[i] * 1.05 - .02) * t ** 4 + .03 * a * (1 - t)
            G[i, j] = q
    G[:, :, 1] = np.maximum(G[:, :, 1], .05)

    def pcapa(i, j):
        t, k_ = j / (nv - 1), min(1, abs(us[i]) / .62)
        lado = "capa_r" if us[i] > 0 else "capa_l"
        if j == 0:
            return chest
        o_ = {}
        for nome, fz in (("capa_c", 1 - k_), (lado, k_)):
            for b, x in peso_corrente(nome, t).items():
                o_[b] = o_.get(b, 0) + x * fz
        return {b: x for b, x in o_.items() if x > .01}
    add(pano("capa", G, .016, ("capa", "capa_dentro"), pcapa))
    beira = G[:, 0] + v3(0, .008, .0)
    add(tubo("capa_gola", beira[2:-2], [.030] * (nu - 4), n_seg=6, mats="capa", pesos=chest, cima=(0, 1, .2)))
    nu2, nv2 = 11, 7
    G2 = np.zeros((nu2, nv2, 3))
    C = suave(CORRENTES["faixa"][1], nv2)
    d2 = np.array([.10, .0, .13, .04, .19, .02, .12, .0, .16, .05, .14])
    for i, u in enumerate(np.linspace(-1, 1, nu2)):
        for j in range(nv2):
            t = j / (nv2 - 1)
            G2[i, j] = C[j] + v3(u * (.150 + .015 * t), d2[i] * t ** 3 - .02 * t, .020 * np.sin(u * 8) * t - .06 * u * u)
    add(pano("faixa", G2[::-1], .014, ("capa", "capa_dentro"), lambda i, j: hips if j == 0 else peso_corrente("faixa", j / (nv2 - 1))))

    # ------------------------------------------------------------ lanterna no cinto
    lw = {"lanterna_1": 1}
    lx, lz = CHAMA_LANTERNA[0], CHAMA_LANTERNA[2]
    aro = lambda lst, n, m, nome, tampa=(True, True): add(loft(nome, [(v3(lx, y, lz), X * r, Z * r, 2) for y, r in lst], n_seg=n, mats=m, pesos=lw, tampa=tampa))
    add(tubo("lant_gancho", [(lx, .985, lz - .05), (lx, 1.005, lz - .01), (lx, .985, lz + .015), (lx, .960, lz)], (.014, .014, .014, .012), n_seg=5, mats="aco", pesos=hips, cima=(1, 0, 0)))
    cur = [v3(lx + np.cos(a) * .030, .940 + np.sin(a) * .030, lz) for a in np.linspace(0, 2 * np.pi, 9)]
    add(tubo("lant_argola", cur, [.009] * 9, n_seg=5, mats="bronze", pesos=lw, cima=(0, 0, 1)))
    aro(((.920, .012), (.905, .030), (.895, .030), (.888, .055), (.862, .098), (.850, .122), (.838, .122), (.838, .08)), 12, "bronze", "lant_topo")
    aro(((.845, .092), (.70, .096), (.695, .090)), 12, "vidro", "lant_vidro", (False, False))
    aro(((.705, .08), (.705, .118), (.690, .126), (.672, .126), (.660, .095), (.640, .05), (.622, .018), (.612, .004)), 12, "bronze", "lant_base")
    for i in range(6):
        a = np.radians(60 * i + 30)
        add(tubo("lant_haste%d" % i, [v3(lx + np.cos(a) * .102, y, lz + np.sin(a) * .102) for y in (.845, .77, .70)], (.010, .009, .010), n_seg=4, mats="bronze", pesos=lw, cima=(1, 0, .2)))

    # ------------------------------------------------------------ pá: lâmina de caixão, rachaduras de brasa, cabo de madeira
    g0, pw_ = J["pa"], {"pa": 1}
    ao = lambda s: g0 - Y * s                                # s = distância da mão ao longo do cabo (positivo = lâmina)
    haste = lambda nome, lst, m, n=10, e=2, fase=0.0: add(loft("pa_" + nome, [(ao(s), X * r, Z * r, e) for s, r in lst], n_seg=n, mats=m, pesos=pw_, fase=fase))
    haste("cabo", ((-.30, .040), (-.20, .043), (.0, .040), (.20, .043), (.44, .046)), "madeira")
    for i, (a, b) in enumerate(((-.12, -.02), (.02, .12), (.17, .27))):
        haste("couro%d" % i, ((a, .040), (a + .004, .050), (a + .035, .054), (b - .035, .050), (b - .004, .053), (b, .040)), "couro")
    haste("pomo", ((-.425, .006), (-.395, .052), (-.355, .078), (-.340, .078), (-.335, .058), (-.315, .056), (-.310, .066), (-.270, .066), (-.265, .042)), "prata", 6)
    haste("anel", ((.300, .046), (.302, .064), (.345, .068), (.350, .046)), "prata", 12)
    haste("luva", ((.385, .050), (.388, .074), (.420, .080), (.440, .074), (.500, .070), (.505, .05)), "prata", 12)
    cont = [(-.66, 1), (0, 1), (.66, 1), (.98, .66), (1, -.38), (.52, -.76), (0, -1.10), (-.52, -.76), (-1, -.38), (-.98, .66)]
    lam = lambda u, v, h: ao(PA["centro"] - v * PA["meia_h"]) + X * u * PA["meia_l"] + Z * (.004 + h)
    face = add(painel("pa_lamina", cont, lam, mats=("ferro", "prata"), pesos=pw_, moldura=.20, relevo=.030, fundo=.005, pico=.006))
    giro = np.diag([-1.0, 1, -1])
    add(clonar(face, "pa_lamina_tras", giro, g0 - giro @ g0, 1.0, pw_))
    for s in (-1, 1):
        for x, z in ((-.13, 0), (0, .02), (.13, 0)):
            add(loft("pa_garra%d%d" % (s, int(x * 100)), [(ao(d) + X * x * (1 if d > .4 else .5) + Z * s * (.040 + z * .2), X * w_, Z * .014, 4) for d, w_ in ((.425, .034), (.52, .036), (.585, .030), (.615, .008))], n_seg=6, mats="prata", pesos=pw_))

    # ------------------------------------------------------------ caixão-escudo: normal +Z, comprido em Y
    e0, ew = J["escudo"], {"escudo": 1}
    cont = [(-.52, 1), (0, 1), (.52, 1), (1, .46), (.86, 0), (.70, -.52), (.55, -1), (0, -1), (-.55, -1), (-.70, -.52), (-.86, 0), (-1, .46)]
    cx = lambda u, v, h: e0 + v3(u * ESCUDO["meia_l"], v * ESCUDO["meia_h"], ESCUDO["frente"] + h - .030 * u * u)
    add(painel("cx_tampa", cont, cx, mats=("caixao", "prata"), pesos=ew, moldura=.17, relevo=.034, fundo=.105, pico=.012, forro="madeira"))
    add(tubo("cx_alca", [e0 + v3(-.17, 0, .04), e0 + v3(-.13, 0, 0), e0, e0 + v3(.13, 0, 0), e0 + v3(.17, 0, .04)], (.024, .026, .028, .026, .024), n_seg=6, mats="couro", pesos=ew, cima=(0, 1, 0)))
    cur = suave([e0 + v3(.02, -.56, .150), e0 + v3(.055, -.30, .152), e0 + v3(.02, -.05, .158), e0 + v3(.0, .12, .165)], 8)
    add(tubo("cx_talo", cur, raios((.007, .013, .016, .020), 8), n_seg=5, mats="folha", pesos=ew))
    for a, b, l in (((.04, -.20), (.22, -.10), .045), ((.03, -.14), (-.18, -.02), .045), ((.05, -.38), (.14, -.31), .028)):
        q = losango("cx_folha%d" % int(b[0] * 100), e0 + v3(*a, .158), e0 + v3(*b, .172), l, (0, 0, 1), .014, "folha")
        q.W = [ew] * len(q.V)
        add(q)

    # ------------------------------------------------------------ flores e ramos grudados na armadura
    F1, F2 = lirio(), florzinha()
    folha = losango("folha_molde", (0, 0, 0), (0, 1, .18), .36, (0, 0, 1), .10, "folha")
    molde = {"flor_lirio": F1, "flor_pequena": F2, "folha": folha}
    usados = {}

    def por(tipo, R, t, esc, w_, pref=""):
        q_ = molde[tipo]
        n_ = "%s%s_%d" % (pref, tipo, len(P))
        c_ = clonar(q_, n_, R, t, esc, w_)
        if tipo not in usados:                              # a primeira vira a dona da pintura
            del c_.espelho_de
            usados[tipo] = c_
        else:
            c_.espelho_de = usados[tipo]
        add(c_)
    cola = Grudar(P)
    rng = np.random.default_rng(12)
    # flor grande: (de onde olha, para onde, tamanho, giro)
    c_om = v3(-.60, 1.78, -.03)
    LIRIOS = [(c_om + v3(.02, .9, .40), c_om + v3(.03, .1, .02), .215, 12), (v3(-.62, 1.52, 1.5), v3(-.27, 1.66, .2), .125, 40), (v3(.95, 1.62, 1.2), v3(.62, 1.70, .1), .100, 70), (v3(.62, .86, 1.2), v3(.36, .74, .1), .105, 20),
              (v3(-1.5, 1.90, -.6), v3(-.70, 1.75, -.1), .100, 0), (v3(.70, 2.6, -1.3), v3(.55, 1.85, -.15), .110, 25)]
    for o_, d_, r, g in LIRIOS:
        h = cola(o_, d_ - o_)
        if h:
            por("flor_lirio", base_de(h[1] * .6 + unit(o_ - h[0]) * .7, g), h[0] + h[1] * .012, r, h[2])
            for m in range(4):
                por("folha", base_de(h[1], g + 90 * m + 30), h[0] + h[1] * .004, r * .95, h[2])
    por("flor_lirio", base_de((0, .10, 1), 14), e0 + v3(0, .20, .165), .255, ew, "cx_")
    por("flor_lirio", base_de((0, 0, 1), 5), ao(.80) + Z * .012, .150, pw_, "pa_")
    por("flor_lirio", base_de((0, 0, -1), 5), ao(.80) - Z * .012, .150, pw_, "pa_")

    # ramos: linha de pontos vistos de fora; cada ponto gruda na chapa e solta folha e florzinha
    RAMOS = [([(.92, 2.30, .55), (.98, 2.05, .75), (.95, 1.75, .85), (.80, 1.50, .90)], (.60, 1.74, -.03), 9), ([(-.35, 2.4, .6), (-.62, 2.3, .8), (-.95, 2.1, .75), (-1.2, 1.80, .55)], (-.60, 1.72, -.03), 10),
             ([(.34, 1.86, 1.2), (.40, 1.70, 1.2), (.38, 1.52, 1.2), (.33, 1.38, 1.2)], (.20, 1.55, 0), 9), ([(-.30, 1.80, 1.2), (-.36, 1.62, 1.2), (-.42, 1.44, 1.2), (-.38, 1.26, 1.2)], (-.22, 1.5, 0), 9),
             ([(-.55, 1.32, 1.1), (-.48, 1.14, 1.1), (-.30, 1.06, 1.2), (-.12, 1.02, 1.2)], (-.1, 1.10, 0), 8), ([(-.6, 2.5, -.9), (-.85, 2.1, -1.1), (-1.0, 1.7, -1.0)], (-.58, 1.72, -.06), 7),
             ([(.45, 2.5, -.9), (.8, 2.2, -1.0), (1.1, 1.8, -.9)], (.58, 1.72, -.06), 7), ([(.62, .62, .9), (.66, .42, .9), (.60, .24, .9)], (.335, .40, 0), 6), ([(-.70, .60, .8), (-.66, .40, .9), (-.58, .22, .9)], (-.335, .38, 0), 6)]
    for pts, alvo, n in RAMOS:
        cur, hs = suave(pts, n), []
        for q_ in cur:
            h = cola(q_, np.array(alvo) + (0, (q_[1] - np.mean([p_[1] for p_ in pts])) * .55, 0) - q_)
            if h:
                hs.append(h)
        if len(hs) < 3:
            continue
        add(tubo("ramo_%d" % len(P), [h[0] + h[1] * .010 for h in hs], [.0085] * len(hs), n_seg=4, mats="talo", pesos=[h[2] for h in hs], cima=(.3, .9, .2)))
        for m, h in enumerate(hs):
            for z_ in range(2):
                por("folha", base_de(h[1], rng.uniform(0, 360)), h[0] + h[1] * .012 + rng.normal(0, .010, 3), rng.uniform(.070, .100), h[2])
            if m % 2 == 1:
                por("flor_pequena", base_de(h[1] + rng.normal(0, .25, 3), rng.uniform(0, 72)), h[0] + h[1] * .022, rng.uniform(.048, .064), h[2])
    for s, a, lado in ((.33, 30, 1), (.30, 200, -1), (-.29, 60, 1)):                        # raminho no cabo da pá
        n_ = v3(np.cos(np.radians(a)), 0, np.sin(np.radians(a)))
        for m in range(3):
            por("folha", base_de(n_ + v3(0, .3 * (m - 1), 0), 120 * m), ao(s) + n_ * .066, .085, pw_, "pa_")
        por("flor_pequena", base_de(n_), ao(s + .02) + n_ * .078, .052, pw_, "pa_")
    return P
