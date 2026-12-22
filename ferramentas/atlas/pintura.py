"""Textura do Atlas pintada por texel: luz de cima, tom por faceta, quina clara, junta escura,
rachadura grande e veio ciano espaçado. Onde mudar cor: SKINS. Onde mudar veio: VEIOS."""
import numpy as np
from scipy import ndimage

HEX = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
# sombra, base, luz, quina
SKINS = {
    "base": {"pedra": ("443c49", "8b7d83", "c2b0ad", "ecd8c8"), "junta": "2c2833", "ouro": ("7a4714", "cf8a26", "f7c94f", "fff0a6"),
             "ciano": ("0b8fa8", "22e6f2", "c8ffff"), "globo": ("071a55", "1140b4", "2f70f0", "5d9cff"),
             "tecido": ("12225a", "20409c", "355fcb", "5b86e6"), "marmore": None},
    "alpha": {"pedra": ("868ea6", "d3d3d8", "f3f0ea", "ffffff"), "junta": "4c5470", "ouro": ("80490f", "d9942a", "ffd158", "fff4b4"),
              "ciano": ("1273d8", "35b6ff", "d6f6ff"), "globo": ("071a5c", "123fc0", "3277fa", "6aa8ff"),
              "tecido": ("10246a", "1d43b4", "3568e0", "6595f5"), "marmore": "8f95a8"},
    "beta": {"pedra": ("131216", "302e34", "57535a", "8a8386"), "junta": "08070a", "ouro": ("3d3f47", "8e919a", "d2d5dc", "ffffff"),
             "ciano": ("b01208", "ff3a1e", "ffd0a8"), "globo": ("3a040c", "8e0d1a", "d42430", "ff5a54"),
             "tecido": ("3a070c", "861519", "bb2a28", "e2564a"), "marmore": None},
}
# Vistas: F frente (x, y), T costas (-x, y), L lado de fora (z, y), D lado de dentro (z, y), C cima (x para fora, z).
# Pontos em -1..1 da caixa da peça, meia largura em metros. "_x" vale para dir e esq; o traço de cada lado é próprio.
VEIOS = [
    ("ombreira_esq", "F", [(.98, .75), (.72, .30), (.50, .16), (.40, -.35), (.10, -.55), (.02, -.98)], .0085),
    ("ombreira_esq", "C", [(.98, .10), (.55, .02), (.38, -.22), (-.05, -.26), (-.22, -.55), (-.60, -.66)], .009),
    ("ombreira_esq", "C", [(.38, -.22), (.30, -.55), (.12, -.72)], .006),
    ("ombreira_dir", "C", [(-.80, .35), (-.38, .22), (-.22, -.10), (.20, -.20), (.30, -.62), (.52, -.90)], .009),
    ("ombreira_frente_dir", "F", [(-.98, .20), (-.62, .10), (-.45, -.28), (-.05, -.38), (.12, -.92)], .008),
    ("biceps_esq", "F", [(.80, .95), (.52, .40), (.60, .05), (.28, -.40), (.32, -.95)], .008),
    ("antebraco_esq", "F", [(-.35, .98), (-.28, .55), (.02, .34), (.0, -.06), (.24, -.30), (.16, -.72), (.34, -.98)], .0095),
    ("antebraco_esq", "F", [(.0, -.06), (-.30, -.24), (-.36, -.50)], .006),
    ("antebraco_esq", "T", [(.55, .90), (.30, .52), (.36, .14), (-.05, -.08), (-.10, -.55), (-.38, -.86)], .009),
    ("antebraco_dir", "T", [(-.90, .42), (-.48, .34), (-.26, .02), (.16, -.04), (.30, -.46), (.24, -.90)], .009),
    ("antebraco_dir", "F", [(.30, .98), (.40, .58), (.22, .30), (.34, -.08), (.70, -.26)], .008),
    ("dorso_dir", "T", [(.15, .98), (.06, .50), (-.24, .26), (-.20, -.20), (-.46, -.50)], .008),
    ("peito_baixo", "F", [(-.98, .35), (-.72, .10), (-.76, -.3), (-.58, -.9)], .008),
    ("espadua_dir", "T", [(-.95, .40), (-.50, .30), (-.30, -.02), (.10, -.08), (.22, -.60)], .009),
    ("coxa_p_dir", "F", [(-.95, .30), (-.52, .22), (-.40, -.16), (-.02, -.28), (.02, -.80)], .008),
    ("canela_dir", "F", [(.72, .92), (.40, .60), (.44, .18), (.08, -.02), (.10, -.46), (-.22, -.95)], .009),
    ("canela_esq", "F", [(.90, .30), (.52, .22), (.36, -.12), (.42, -.50), (.14, -.95)], .008),
    ("canela_esq", "T", [(.20, .98), (.08, .48), (.30, .14), (.18, -.30), (.42, -.92)], .009),
    ("canela_dir", "T", [(-.95, .20), (-.50, .10), (-.34, -.26), (.05, -.40)], .007),
    ("nuca", "T", [(.9, .5), (.42, .32), (.30, -.02), (-.05, -.18), (-.10, -.7)], .006),
]
# rachadura escura desenhada; as outras pedras grandes recebem uma sorteada
GRANDES = ("ombreira", "antebraco", "dorso", "peito_", "coxa_p", "canela", "biceps", "espadua", "peito_pe", "cranio", "lombo", "trapezio", "barriga")


def rasterizar(G, tam):
    esc = tam / 2048
    uv = G["uv"] * esc
    n = len(G["V"])
    st = np.zeros((n, 2))
    b = 0
    for p in G["pecas"]:
        if hasattr(p, "st"):
            st[b:b + len(p.V)] = p.st
        b += len(p.V)
    A = np.concatenate([G["V"], G["N"], G["tom"][:, None], G["chanfro"][:, None], st], 1).astype(np.float32)
    B = np.zeros((tam, tam, A.shape[1]), np.float32)
    PC = -np.ones((tam, tam), np.int16)
    FA = -np.ones((tam, tam), np.int16)
    for t in G["T"]:
        p = uv[t]
        x0, y0 = np.floor(p.min(0) - 1).astype(int)
        x1, y1 = np.ceil(p.max(0) + 1).astype(int)
        d = (p[1, 0] - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (p[1, 1] - p[0, 1])
        if abs(d) < 1e-6:
            continue
        xs, ys = np.meshgrid(np.arange(max(0, x0), min(tam, x1 + 1)), np.arange(max(0, y0), min(tam, y1 + 1)))
        px, py = xs + .5, ys + .5
        l1 = ((px - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (py - p[0, 1])) / d
        l2 = ((p[1, 0] - p[0, 0]) * (py - p[0, 1]) - (px - p[0, 0]) * (p[1, 1] - p[0, 1])) / d
        l0 = 1 - l1 - l2
        m = (l0 > -.03) & (l1 > -.03) & (l2 > -.03)
        if m.any():
            B[ys[m], xs[m]] = np.stack([l0[m], l1[m], l2[m]], 1).astype(np.float32) @ A[t]
            PC[ys[m], xs[m]] = G["peca"][t[0]]
            FA[ys[m], xs[m]] = G["faceta"][t[0]]
    return B, PC, FA


class Ruido:
    def __init__(self, seed):
        self.g = np.random.default_rng(seed).random((32, 32, 32)).astype(np.float32)

    def __call__(self, P, freq):
        return ndimage.map_coordinates(self.g, np.asarray(P * freq + 100.0, np.float32).T, order=1, mode="grid-wrap") - .5


def mis(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[:, None]


def rampa(cs, v):
    """v em 0..1 percorre as quatro cores da paleta."""
    cs = np.array([HEX(c) for c in cs])
    x = np.clip(v, 0, 1) * (len(cs) - 1)
    i = np.minimum(x.astype(int), len(cs) - 2)
    return cs[i] + (cs[i + 1] - cs[i]) * (x - i)[:, None]


def traco(q, pts):
    """distância à linha quebrada e posição 0..1 ao longo dela."""
    pts = np.asarray(pts, float)
    c = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
    D, S = np.full(len(q), 9.0), np.zeros(len(q))
    for k in range(len(pts) - 1):
        a, b = pts[k], pts[k + 1]
        t = np.clip(((q - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        d = np.linalg.norm(q - a - t[:, None] * (b - a), axis=1)
        m = d < D
        D[m], S[m] = d[m], ((c[k] + t * (c[k + 1] - c[k])) / c[-1])[m]
    return D, S


def vista(p, n, vi, lado):
    """projeta o ponto e devolve (coordenadas, quanto a face olha para a vista)."""
    if vi == "F":
        return p[:, [0, 1]] * (1, 1), n[:, 2]
    if vi == "T":
        return p[:, [0, 1]] * (-1, 1), -n[:, 2]
    if vi == "L":
        return p[:, [2, 1]], n[:, 0] * lado
    if vi == "D":
        return p[:, [2, 1]], -n[:, 0] * lado
    return p[:, [0, 2]] * (lado, 1), n[:, 1]


class Mapa:
    """Tudo que não depende da skin: buffers, sombra, linhas."""

    def __init__(self, G, ao, tam=2048):
        self.tam, self.G = tam, G
        B, PC, FA = rasterizar(G, tam)
        self.m = m = PC >= 0
        self.pc, self.fa = PC[m], FA[m]
        A = B[m]
        self.P, self.N = A[:, :3], A[:, 3:6] / np.maximum(1e-6, np.linalg.norm(A[:, 3:6], axis=1))[:, None]
        self.tom, self.ch, self.st = A[:, 6], A[:, 7], A[:, 8:10]
        k = tam // ao.shape[0]
        self.ao = ndimage.zoom(ao, k, order=1)[m] if k > 1 else ao[m]
        self.nome = np.array([p.nome for p in G["pecas"]])
        self.mat = np.array([p.mat for p in G["pecas"]])[self.pc]
        # distância (px) até a quina mais próxima, na folha
        q = np.zeros((tam, tam), bool)
        q[m] = self.ch > .5
        self.dq = ndimage.distance_transform_edt(~q)[m] / (tam / 2048)
        r1, r2 = Ruido(3), Ruido(11)
        self.larga = r1(self.P, 5) * .6 + r1(self.P, 12) * .4
        self.pinc = r2(self.P * (1, .4, 1), 34)
        self.fino = r2(self.P * (1, .5, 1), 80)
        self.linhas()

    def linhas(self):
        n = len(self.P)
        self.veio, self.vs, self.rach = np.full(n, 9.0), np.zeros(n), np.full(n, 9.0)
        self.labio = np.full(n, 9.0)
        rng = np.random.default_rng(77)
        r3 = Ruido(23)
        torto = np.stack([r3(self.P, 14), r3(self.P + 5, 14)], 1) * .016
        for ip, p in enumerate(self.G["pecas"]):
            s = np.where(self.pc == ip)[0]
            if p.mat != "pedra" or not len(s):
                continue
            V0, V1 = p.V.min(0), p.V.max(0)
            c, h = (V0 + V1) / 2, (V1 - V0) / 2
            lado = 1 if c[0] > 0 else -1
            meus = [w for w in VEIOS if w[0] == p.nome]
            for _, vi, pts, larg in meus:
                q, olha = vista(self.P[s] - c, self.N[s], vi, lado)
                hh = {"F": h[[0, 1]], "T": h[[0, 1]], "L": h[[2, 1]], "D": h[[2, 1]], "C": h[[0, 2]]}[vi]
                d, t = traco(q + torto[s] * .5, np.array(pts) * hh)
                w = larg * (.30 + .95 * np.sin(np.pi * np.clip(t * .86 + .07, 0, 1)))
                d = np.where(olha > .12, d / w, 9)
                m = d < self.veio[s]
                self.veio[s[m]], self.vs[s[m]] = d[m], t[m]
            if p.nome.startswith(GRANDES):
                usados = {w[1] for w in meus}
                for vi in [x for x in ("F", "T", "L", "C") if x not in usados][:3]:
                    if rng.random() < .30:
                        continue
                    hh = {"F": h[[0, 1]], "T": h[[0, 1]], "L": h[[2, 1]], "C": h[[0, 2]]}[vi]
                    a = rng.uniform(0, 2 * np.pi)
                    x = np.array([np.cos(a), np.sin(a)]) * .95
                    pts = [x]
                    dirc = -x / np.linalg.norm(x)
                    for k in range(rng.integers(3, 5)):
                        g = rng.uniform(.35, .8) * (1 if k % 2 else -1)
                        dd = np.array([dirc[0] * np.cos(g) - dirc[1] * np.sin(g), dirc[0] * np.sin(g) + dirc[1] * np.cos(g)])
                        pts.append(pts[-1] + dd * rng.uniform(.22, .42))
                    q, olha = vista(self.P[s] - c, self.N[s], vi, lado)
                    q = q + torto[s] * .6
                    d, t = traco(q, np.array(pts) * hh)
                    w = .0075 * (1.15 - t)
                    ok = olha > .15
                    self.rach[s] = np.minimum(self.rach[s], np.where(ok, d / w, 9))
                    d2, _ = traco(q + (0, .007) if vi != "C" else q + (.005, .005), np.array(pts) * hh)
                    self.labio[s] = np.minimum(self.labio[s], np.where(ok, d2 / w, 9))


def constelacoes():
    """Estrelas do globo em direções 3D: a da arte (estrela grande e linha quebrada) repetida em volta e no alto."""
    base = [(-26, 2), (-9, 19), (6, 12), (23, 8), (30, 24)]
    L, E = [], []
    for k, (lo0, la0, inv) in enumerate(((0, 14, 1), (92, 6, -1), (180, 14, 1), (268, 4, -1), (40, 62, 1), (215, 58, -1), (130, -38, 1), (310, -36, -1))):
        d = []
        for x, y in base:
            la = np.radians(la0 + y * (.9 if la0 < 50 else .6))
            lo = np.radians(lo0 + x * inv / max(.35, np.cos(np.radians(la0 + y))) * .9)
            d.append(np.array([np.sin(lo) * np.cos(la), np.sin(la), np.cos(lo) * np.cos(la)]))
        L += list(zip(d[:-1], d[1:]))
        E += [(x, 1.0 if i != 1 else 2.6) for i, x in enumerate(d)]
    return L, E


def pintar(M, skin):
    S = SKINS[skin]
    P, N, ao, nome = M.P, M.N, M.ao, M.nome[M.pc]
    cor, emi = np.zeros((len(P), 3), np.float32), np.zeros((len(P), 3), np.float32)
    ci = [HEX(c) for c in S["ciano"]]
    luz = N @ np.array([-.30, .86, .42])                 # luz pintada: de cima, da frente e um pouco da esquerda
    junta = HEX(S["junta"])
    sombra = np.clip((ao - .30) / .62, 0, 1)
    # ------------------------------------------------ pedra
    s = np.isin(M.mat, ["pedra", "pedra_clara", "pedra_escura"])
    v = .45 + .25 * luz[s] + .125 * M.tom[s] + .16 * M.larga[s] + .07 * M.pinc[s] + .30 * (sombra[s] - .75)
    v += .10 * np.exp(-M.dq[s] / 7) * (luz[s] > -.1)      # claro que nasce na quina
    v = np.where(M.mat[s] == "pedra_clara", v + .22, np.where(M.mat[s] == "pedra_escura", v - .20, v))
    c = rampa(S["pedra"], v)
    c = c * (1 + np.array([.05, 0, -.05], np.float32) * (M.larga[s] * 1.4 + .4 * M.tom[s])[:, None])   # manchas quentes e frias
    q = (M.ch[s] > .5) * np.clip(.50 + .55 * luz[s] + .8 * M.pinc[s], .0, .92)
    c = mis(c, HEX(S["pedra"][3]), q)
    c = mis(c, junta, (1 - sombra[s]) ** 1.5 * .80)
    c = mis(c, junta, np.clip((.16 - (P[s][:, 1])) / .20, 0, .35))   # pés mais escuros
    if S["marmore"]:
        r = Ruido(41)
        w = P[s] + np.stack([r(P[s], 6), r(P[s] + 3, 6), r(P[s] + 9, 6)], 1) * .22
        z = np.abs(r(w, 5.5))
        c = mis(c, HEX(S["marmore"]), np.exp(-(z / .012) ** 2) * .55 + np.exp(-(z / .05) ** 2) * .16)
    c = mis(c, HEX(S["pedra"][3]), np.clip(1.6 - M.labio[s], 0, 1) * .55)
    c = mis(c, junta, np.clip(1.7 - M.rach[s], 0, 1) * .92)
    # veio: beira escura cavada, brilho, miolo claro
    d = M.veio[s]
    c = mis(c, junta, np.clip((3.0 - d) / .9, 0, 1) * .88)
    c = mis(c, ci[0], np.clip((1.45 - d) / .35, 0, 1))
    c = mis(c, ci[1], np.clip((1.05 - d) / .35, 0, 1))
    c = mis(c, ci[2], np.clip((.42 - d) / .30, 0, 1) * .8)
    e = np.clip((1.45 - d) / .5, 0, 1)
    halo = np.exp(-np.clip(d - 1.4, 0, 9) / 1.5) * (d < 8.5) * .20
    c = mis(c, ci[1], halo * (d > 1.4))
    cor[s] = c
    emi[s] = (mis(np.tile(ci[1], (s.sum(), 1)), ci[2], np.clip((.42 - d) / .3, 0, 1) * .6)) * e[:, None] * .9 + ci[1] * (halo * (d > 1.4) * .35)[:, None]
    # ------------------------------------------------ rosto: órbita funda
    s = np.isin(nome, ["cranio", "maca_dir", "maca_esq", "nariz", "sobrancelha_dir", "sobrancelha_esq"])
    x, y, z = np.abs(P[s][:, 0]), P[s][:, 1], P[s][:, 2]
    g = np.exp(-((x - .094) / .075) ** 4 - ((y - 2.255) / .045) ** 4) * (z > .12)
    cor[s] = mis(cor[s], junta, g * .75 * (nome[s] != "nariz"))
    cor[s] = mis(cor[s], ci[1], g * .16)
    # ------------------------------------------------ metal: faixa de reflexo larga
    s = M.mat == "ouro"
    h = N[s][:, 1] * .75 + N[s][:, 2] * .22 - N[s][:, 0] * .18
    v = .40 + .30 * h + .14 * M.larga[s] + .10 * M.pinc[s] + .22 * (sombra[s] - .7) + .20 * np.exp(-((h - .30 - .4 * M.larga[s]) / .16) ** 2) - .10 * np.exp(-((h + .12) / .12) ** 2)
    c = rampa(S["ouro"], v)
    c = mis(c, HEX(S["ouro"][3]), (M.ch[s] > .5) * np.clip(.45 + .5 * h, .12, .85))
    c = mis(c, HEX(S["ouro"][0]) * .55, (1 - sombra[s]) ** 1.4 * .85)
    risco = Ruido(51)(P[s] * (1, 3, 1), 17)
    cor[s] = mis(c, HEX(S["ouro"][0]), np.clip(risco - .30, 0, 1) * 2.2)
    # ------------------------------------------------ gemas e olhos
    s = M.mat == "ciano"
    v = .45 + .35 * luz[s] + .25 * M.tom[s]
    c = mis(np.tile(ci[0], (s.sum(), 1)), ci[1], v * 1.7)
    c = mis(c, ci[2], np.maximum(v * 1.5 - .75, (M.ch[s] > .5) * .7))
    olho = np.char.startswith(nome[s].astype(str), "olho")
    t = np.clip((P[s][:, 1] - 2.232) / .04, 0, 1)
    c[olho] = mis(np.tile(ci[2], (olho.sum(), 1)), ci[1], t[olho] * 1.2)
    cor[s], emi[s] = c, c * .85
    # ------------------------------------------------ globo
    s = M.mat == "globo"
    from modelo import GLOBO, RAIO
    D = (P[s] - GLOBO) / RAIO
    D /= np.linalg.norm(D, axis=1)[:, None]
    v = .36 + .24 * D[:, 1] + .12 * M.tom[s] + .20 * M.larga[s] + .05 * M.pinc[s]
    c = rampa(S["globo"], v)
    # aresta clara entre triângulos
    F = -np.ones((M.tam, M.tam), np.int32)
    F[M.m] = np.where(s, M.fa, -1)
    b = np.zeros_like(F, bool)
    b[1:] |= F[1:] != F[:-1]
    b[:, 1:] |= F[:, 1:] != F[:, :-1]
    db = ndimage.distance_transform_edt(~b)[M.m][s] / (M.tam / 2048)
    c = mis(c, HEX(S["globo"][3]), np.clip(1.5 - db / 1.6, 0, 1) * (.20 + .25 * np.clip(D[:, 1] + .2, 0, 1)))
    L, E = constelacoes()
    br = np.zeros(len(D))
    nu = np.zeros(len(D))
    for a, b_ in L:
        n = np.cross(a, b_)
        n /= np.linalg.norm(n)
        am = (a + b_) / 2
        am /= np.linalg.norm(am)
        perto = D @ am > (a @ am) - .001
        d = np.abs(D @ n)
        br = np.maximum(br, perto * np.clip((.017 - d) / .007, 0, 1) * .80)
    for a, k in E:
        x = np.cross((0, 1, 0), a)
        x /= np.linalg.norm(x)
        y = np.cross(a, x)
        u, w = np.abs(D @ x), np.abs(D @ y)
        f = D @ a > .5
        r = np.hypot(u, w)
        if k > 2:       # estrela de quatro pontas
            est = np.clip((.030 - np.sqrt(u * w) - np.clip(r - .15, 0, 1) * .6) / .010, 0, 1) * (r < .24)
            br = np.maximum(br, f * np.maximum(est, np.clip((.05 - r) / .02, 0, 1)))
            nu = np.maximum(nu, f * np.exp(-(r / .20) ** 2) * .45)
        else:
            br = np.maximum(br, f * np.clip((.044 - r) / .012, 0, 1))
            nu = np.maximum(nu, f * np.exp(-(r / .09) ** 2) * .35)
    r = np.random.default_rng(9)
    X = r.normal(size=(90, 3))
    X /= np.linalg.norm(X, axis=1)[:, None]
    for a, k in zip(X, r.uniform(.008, .017, 90)):
        br = np.maximum(br, np.clip((k - np.linalg.norm(D - a, axis=1)) / .005, 0, 1) * .75)
    c = mis(c, ci[1], nu)
    c = mis(c, ci[1], br * 1.2)
    c = mis(c, ci[2], br * 1.6 - .9)
    cor[s] = c
    emi[s] = c * np.clip(br + nu * .25, 0, 1)[:, None] * .9 + c * .05
    # ------------------------------------------------ tecido: triângulos claros e escuros, dobra e barra dourada
    s = M.mat == "tecido"
    v = .42 + .20 * luz[s] + .20 * M.larga[s] + .10 * M.pinc[s] + .10 * M.tom[s] + .42 * (sombra[s] - .72)
    n2 = nome[s].astype(str)
    if s.any():
        f = np.abs(np.sin(np.arctan2(N[s][:, 0], np.abs(N[s][:, 2]) + 1e-3)))
        v -= .16 * f
        com = np.isin(n2, ["toga_peito", "toga_cauda", "toga_capa"])
        tam = {p.nome: p.tam for p in M.G["pecas"] if hasattr(p, "tam")}
        T = np.array([tam.get(x, (1, 1)) for x in M.nome])[M.pc[s]]
        a = M.st[s] * T
        lado = np.where(n2 == "toga_capa", .115, .088)
        gy = a[:, 1] / (lado * .87)
        i = np.floor(gy)
        fy = gy - i
        gx = (a[:, 0] - T[:, 0] / 2) / lado + .5 * (i % 2)
        fx = gx - np.floor(gx)
        dentro = np.abs(fx - .5) < fy * .5
        r = np.random.default_rng(5).random((64, 64))
        sor = r[(np.floor(gx).astype(int) + dentro * 31) % 64, i.astype(int) % 64]
        est = np.where(dentro, .15, -.10) + (sor - .5) * .15
        apaga = np.where(n2 == "toga_capa", np.clip((M.st[s][:, 1] - .12) / .3, 0, 1) * .75, 1)
        v = v + est * com * apaga
    c = rampa(S["tecido"], v)
    c = mis(c, HEX(S["tecido"][3]), (M.ch[s] > .5) * .30)
    c = mis(c, HEX(S["tecido"][0]) * .5, (1 - sombra[s]) ** 1.5 * .8)
    # barra
    u, w = M.st[s][:, 0], M.st[s][:, 1]
    bar = np.isin(n2, ["toga_cauda", "toga_cauda_tras"]) & (w > .925) | (n2 == "toga_capa") & ((w > .945) | (np.abs(u - .5) > .47))
    fil = np.isin(n2, ["toga_cauda", "toga_cauda_tras"]) & (w > .912) | (n2 == "toga_capa") & ((w > .936) | (np.abs(u - .5) > .462))
    c = mis(c, HEX(S["tecido"][0]) * .6, (fil & ~bar) * .9)
    vo = .44 + .20 * luz[s] + .35 * M.larga[s] + .20 * M.pinc[s] - .18 * f + .35 * (sombra[s] - .72)
    co = mis(rampa(S["ouro"], vo), HEX(S["ouro"][3]), (M.ch[s] > .5) * .35)
    cor[s] = np.where(bar[:, None], co, c)
    # ------------------------------------------------ sangria
    out = []
    ij = ndimage.distance_transform_edt(~M.m, return_distances=False, return_indices=True)
    for x in (cor, emi):
        im = np.zeros((M.tam, M.tam, 3), np.float32)
        im[M.m] = np.clip(x, 0, 1)
        out.append((im[ij[0], ij[1]] * 255).astype(np.uint8))
    return out
