"""Textura handpainted do Brom: pintada por texel com a posição 3D, a normal, a oclusão e as
arestas da própria malha. Volumes grandes: gradiente, luz pintada de cima, brilho na quina e
pinceladas largas. Onde mudar cor: PALETA (cores do sheet)."""
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree

HEX = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
# base, sombra, luz
PALETA = {
    "pedra": ("453b43", "211b25", "776870"), "lava_placa": ("3d3239", "1d161d", "6f5c61"),
    "lava_martelo": ("3d333b", "1d161e", "705f66"), "couraca": ("40373f", "201a22", "6c5f67"),
    "tecido": ("352c34", "1b161f", "54474f"), "faixa": ("4c464f", "2a2631", "7a737c"),
    "couro": ("5d3829", "2d1a18", "93603f"), "cabo_couro": ("633a2c", "2c1a18", "9a6547"),
    "madeira": ("41292a", "201517", "6e4a3e"), "luva": ("40323a", "1e161c", "6c565c"),
    "bota": ("463b42", "211a21", "776970"), "ouro": ("8c5226", "41241a", "cc8a48"),
    "aco": ("8a807d", "433b40", "d5cbc2"), "elmo": ("4a424a", "252027", "7f757b"),
    "pele": ("cc875f", "854433", "efb78a"), "barba": ("bd3a19", "641610", "f07a3c"),
    "chifre": ("a06a34", "4c2c1b", "d9a866"), "olho": ("f4ead8", "b9a690", "ffffff"),
    "iris": ("3a1c10", "1c0d08", "ffb040"), "escuro": ("2a2228", "19141a", "40343a"),
    "runa": ("332a30", "1b151a", "55474c"), "runa_m": ("3d333b", "1d161e", "705f66"),
    "lava": ("3c2729", "1b1116", "6e473c"),
}
MATS = list(PALETA)
COM_LAVA = {"lava_placa": 1.0, "lava_martelo": 1.0, "pedra": .55}


def rasterizar(G, tam):
    """Buffers por texel: posição, normal, AO, borda, material, peça."""
    esc = tam / 2048
    uv = G["uvpx"] * esc
    pos = np.where((G["grupo"] == 2)[:, None], G["pos1"], G["pos0"])
    nor = np.where((G["grupo"] == 2)[:, None], G["n1"], G["n0"])
    mi = np.array([MATS.index(m) for m in G["mat"]])
    A = np.concatenate([pos, nor, G["ao"][:, None], G["borda"][:, None], G["uv"][:, :2]], 1).astype(np.float32)
    B = np.zeros((tam, tam, A.shape[1]), np.float32)
    ID = -np.ones((tam, tam), np.int16)
    PC = -np.ones((tam, tam), np.int16)
    for t in G["idx"]:
        # espelhadas usam a mesma ilha: só a peça original pinta
        if hasattr(G["pecas"][G["peca"][t[0]]], "espelho_de"):
            continue
        p = uv[t]
        x0, y0 = np.floor(p.min(0) - 1).astype(int)
        x1, y1 = np.ceil(p.max(0) + 1).astype(int)
        xs, ys = np.meshgrid(np.arange(max(0, x0), min(tam, x1 + 1)), np.arange(max(0, y0), min(tam, y1 + 1)))
        d = (p[1, 0] - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (p[1, 1] - p[0, 1])
        if abs(d) < 1e-6:
            continue
        px, py = xs + .5, ys + .5
        l1 = ((px - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (py - p[0, 1])) / d
        l2 = ((p[1, 0] - p[0, 0]) * (py - p[0, 1]) - (px - p[0, 0]) * (p[1, 1] - p[0, 1])) / d
        l0 = 1 - l1 - l2
        m = (l0 > -.02) & (l1 > -.02) & (l2 > -.02)
        if not m.any():
            continue
        L = np.stack([l0[m], l1[m], l2[m]], 1).astype(np.float32)
        B[ys[m], xs[m]] = L @ A[t]
        ID[ys[m], xs[m]] = mi[t[0]]
        PC[ys[m], xs[m]] = G["peca"][t[0]]
    return B, ID, PC


class Ruido:
    def __init__(self, seed):
        r = np.random.default_rng(seed)
        self.g = r.random((32, 32, 32)).astype(np.float32)

    def __call__(self, P, freq):
        q = np.asarray(P * freq + 100.0, np.float32)
        return ndimage.map_coordinates(self.g, q.T, order=1, mode="grid-wrap")


def voronoi(P, tam, seed, achata=(1, 1, 1)):
    """Distância à divisa entre blocos (rachadura) e sorteio por bloco."""
    r = np.random.default_rng(seed)
    q = P * np.array(achata)
    lo, hi = q.min(0) - tam, q.max(0) + tam
    n = np.maximum(1, np.ceil((hi - lo) / tam).astype(int))
    g = np.stack(np.meshgrid(*[np.arange(k) for k in n], indexing="ij"), -1).reshape(-1, 3)
    s = lo + (g + .5 + (r.random(g.shape) - .5) * .85) * tam
    d, i = cKDTree(s).query(q, k=3, workers=4)
    # distância real à divisa entre as duas sementes mais próximas
    a, b = s[i[:, 0]], s[i[:, 1]]
    e = np.abs(((q - (a + b) / 2) * (b - a)).sum(1)) / np.maximum(1e-6, np.linalg.norm(b - a, axis=1))
    b2 = s[i[:, 2]]
    e2 = np.abs(((q - (a + b2) / 2) * (b2 - a)).sum(1)) / np.maximum(1e-6, np.linalg.norm(b2 - a, axis=1))
    return np.minimum(e, e2), r.random(len(s))[i[:, 0]], e2


def mistura(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[:, None]


def segmento(p, a, b):
    a, b = np.array(a, float), np.array(b, float)
    t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * (b - a), axis=1), t


def runa(p):
    """Símbolo de lava da fivela: galho em Y com três pontas, p em -1..1."""
    d = np.full(len(p), 9.0)
    for a, b, w in (((0, -.72), (0, .22), .13), ((0, -.10), (.46, .34), .11), ((0, -.10), (-.46, .34), .11),
                    ((.46, .34), (.34, .66), .08), ((-.46, .34), (-.34, .66), .08), ((0, .22), (0, .5), .06)):
        q, t = segmento(p, a, b)
        d = np.minimum(d, q / (w * (1 - .45 * t)))
    return d


def pintar(G, tam=2048):
    B, ID, PC = rasterizar(G, tam)
    m = ID >= 0
    P, N = B[m][:, :3], B[m][:, 3:6]
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, id_, pc = B[m][:, 6], B[m][:, 7], ID[m], PC[m]
    nomes = np.array([p.nome for p in G["pecas"]])
    r1, r2 = Ruido(3), Ruido(11)
    larga = r1(P, 5.0) * .6 + r1(P, 11.0) * .4 - .5            # manchas largas de tinta
    pinc = r2(P * np.array([1, .35, 1]), 38.0) - .5            # pincelada curta e vertical
    cor = np.zeros((len(P), 3))
    emi = np.zeros((len(P), 3))
    for k, nome in enumerate(MATS):
        s = id_ == k
        if not s.any():
            continue
        base, esc, luz = (HEX(h) for h in PALETA[nome])
        up = N[s][:, 1]
        # luz pintada: de cima e um pouco da frente; sombra fria embaixo
        v = .50 + .34 * up + .08 * N[s][:, 2] + .30 * larga[s] + .12 * pinc[s] + .75 * (ao[s] - .78)
        c = np.where((v < .5)[:, None], mistura(np.tile(esc, (s.sum(), 1)), base, v * 2), mistura(np.tile(base, (s.sum(), 1)), luz, (v - .5) * 1.5))
        # quina viva clara, canto fechado escuro
        q = np.clip(bo[s], -1, 1)
        c = mistura(c, luz, np.clip(q * 1.25 - .12 + pinc[s] * .35, 0, .85))
        c = mistura(c, esc, np.clip(-q * 1.1, 0, .55))
        cor[s] = c
    metal = np.isin(id_, [MATS.index(x) for x in ("ouro", "aco")])
    # ouro: faixa de reflexo larga, pintada
    f = np.exp(-((N[metal][:, 1] - .42 - larga[metal] * .5) / .20) ** 2)
    cor[metal] = mistura(cor[metal], HEX("e2a55c"), f * .34)

    # blocos de pedra: rachadura escura larga nas placas, lava nas placas quentes
    for mats, celula, seed in ((("lava_placa",), .21, 5), (("lava_martelo", "runa_m"), .225, 9), (("pedra", "bota", "elmo"), .30, 21), (("couraca",), .26, 33)):
        s = np.isin(id_, [MATS.index(x) for x in mats])
        if not s.any():
            continue
        q = P[s] + (np.stack([r1(P[s], 9), r1(P[s] + 7, 9), r1(P[s] + 13, 9)], 1) - .5) * .045
        e, bloco, _ = voronoi(q, celula, seed)
        c = cor[s] * (1 + (bloco - .5) * .30)[:, None]
        quente = np.isin(id_[s], [MATS.index("lava_placa"), MATS.index("lava_martelo")])
        # bandas onde a lava aparece também na pedra comum: manopla
        man = np.char.startswith(nomes[pc[s]].astype(str), "manopla")
        quente = quente | man
        larg = np.where(quente, .0085, .0042) * (0.55 + 1.1 * r2(P[s], 6.0))
        # chanfro pintado do bloco: luz na borda de cima
        c = mistura(c, HEX("a08c8c"), np.clip(1 - np.abs(e - larg - .008) / .007, 0, 1) * (.18 + .22 * np.clip(N[s][:, 1] + .3, 0, 1)))
        c = mistura(c, HEX("1d1520"), np.clip(1.25 - e / np.maximum(larg, 1e-5), 0, 1) * np.where(quente, .9, .62))
        cor[s] = c
        if quente.any():
            forca = np.clip((r1(P[s] + 3, 3.2) - .22) * 3.2, 0, 1) * quente
            x = e / larg
            nuc = np.clip(1.15 - x * 1.0, 0, 1) * forca
            halo = np.exp(-(e / .020) ** 2) * forca
            cc = mistura(cor[s], HEX("c8380e"), halo * .42)
            cc = mistura(cc, HEX("ff7a1c"), np.clip(nuc * 1.8, 0, 1))
            cc = mistura(cc, HEX("ffd860"), np.clip(nuc * 2.2 - 1.0, 0, 1))
            cor[s] = cc
            emi[s] = np.clip(nuc * 1.6, 0, 1)[:, None] * mistura(np.tile(HEX("ff5a10"), (s.sum(), 1)), HEX("ffc040"), nuc) + (halo * .22)[:, None] * HEX("ff4a08")

    # runas: fivela e placas do martelo
    for pref, cen, ex, r in (("fivela", (0, 1.165), (0, 1), .145), ("placa_martelo", None, None, .12)):
        s = np.char.startswith(nomes[pc].astype(str), pref) & np.isin(id_, [MATS.index("runa"), MATS.index("runa_m")])
        if not s.any():
            continue
        if cen:
            q = np.stack([P[s][:, 0] / r, (P[s][:, 1] - cen[1]) / r], 1)
        else:
            c0 = np.array([0, .85, .05 + .985])
            q = np.stack([(P[s][:, 1] - c0[1]) / .085, (P[s][:, 2] - c0[2]) / .12], 1)
        d = runa(q)
        n_ = np.clip(1.6 - d, 0, 1)
        h = np.exp(-np.maximum(0, d - 1) ** 2 / .8)
        c = mistura(cor[s], HEX("b8330c"), h * .5)
        c = mistura(c, HEX("ff8a20"), n_)
        cor[s] = mistura(c, HEX("ffe27a"), np.clip(1.5 - d * 1.7, 0, 1))
        emi[s] = n_[:, None] * HEX("ff9a30") + (h * .2)[:, None] * HEX("ff4a08")

    # divisa V pintada na faixa central
    s = id_ == MATS.index("faixa")
    x, y = np.abs(P[s][:, 0]), P[s][:, 1]
    for y0 in (1.02, .90, .78):
        d = np.abs(y - y0 - x * .75)
        cor[s] = mistura(cor[s], HEX("38323d"), np.clip(1.4 - d / .012, 0, 1) * .8)
        cor[s] = mistura(cor[s], HEX("a49ca3"), np.clip(1 - np.abs(y - y0 - x * .75 + .018) / .007, 0, 1) * .5)

    # barba e cabelo: mechas largas; pontas mais claras
    s = id_ == MATS.index("barba")
    uvb = B[m][:, 8:10][s]
    me = np.sin(uvb[:, 0] * 95 + np.sin(uvb[:, 1] * 26) * 1.3)
    cor[s] = mistura(cor[s], HEX("7a1f14"), np.clip(-me - .35, 0, 1) * .6)
    cor[s] = mistura(cor[s], HEX("ff9a58"), np.clip(me - .45, 0, 1) * .55)
    # chifre: anéis largos e ponta clara, base escura
    s = id_ == MATS.index("chifre")
    alt = np.clip((P[s][:, 1] - 2.10) / .33, 0, 1)
    cor[s] = mistura(cor[s], HEX("8a5a33"), (1 - alt) * .55)
    cor[s] = mistura(cor[s], HEX("fff0c4"), np.clip(alt * 1.5 - .6, 0, 1) * .6)
    vv = B[m][:, 9][s]
    cor[s] = mistura(cor[s], HEX("6b4328"), np.clip(np.sin(vv * 78) - .72, 0, 1) * 2.0 * (1 - alt * .6))
    # pele: rubor no nariz e nas maçãs, órbita escura, boca
    s = id_ == MATS.index("pele")
    rosto = np.isin(nomes[pc[s]], ["cranio", "nariz", "ponte_nariz"])
    q = P[s] - np.array([0, 1.84, .05])
    cor[s] = mistura(cor[s], HEX("cf6a4e"), rosto * np.exp(-((np.abs(q[:, 0]) - .085) ** 2 + (q[:, 1] - .105) ** 2) / .0022) * .55)
    cor[s] = mistura(cor[s], HEX("d0664a"), (nomes[pc[s]] == "nariz") * .45)
    cor[s] = mistura(cor[s], HEX("6a3126"), rosto * np.exp(-((np.abs(q[:, 0]) - .068) ** 2 / .0022 + (q[:, 1] - .165) ** 2 / .0007)) * (q[:, 2] > .1) * .75)
    # cabo: tiras de couro diagonais
    s = id_ == MATS.index("cabo_couro")
    uvb = B[m][:, 8:10][s]
    t_ = np.sin((uvb[:, 1] + uvb[:, 0] * .30) * 62)
    cor[s] = mistura(cor[s], HEX("2a1816"), np.clip(t_ - .62, 0, 1) * 2.4)
    cor[s] = mistura(cor[s], HEX("c08a62"), np.clip(1 - np.abs(t_ - .35) / .3, 0, 1) * .3)
    # lascas de lava do Colosso: base de pedra, corpo em brasa, ponta amarela
    s = id_ == MATS.index("lava")
    vv = B[m][:, 9][s]
    pcs = pc[s]
    mx = np.array([p.UV[:, 1].max() if len(p.UV) else 1 for p in G["pecas"]])
    g_ = np.clip(vv / mx[pcs] + larga[s] * .25, 0, 1)
    c = mistura(cor[s], HEX("a3240a"), np.clip(g_ * 3.0 - .9, 0, 1))
    c = mistura(c, HEX("ff6a14"), np.clip(g_ * 3 - 1.5, 0, 1))
    c = mistura(c, HEX("ffd458"), np.clip(g_ * 3.4 - 2.6, 0, 1))
    c = mistura(c, HEX("ffe9a0"), np.clip(bo[s], 0, 1) * .35 * np.clip(g_ * 2, 0, 1))
    cor[s] = c
    emi[s] = c * np.clip(g_ * 1.6 - .55, 0, .9)[:, None]
    # olho com brilho
    s = nomes[pc] == "iris"
    cor[s] = mistura(cor[s], HEX("ffb648"), np.clip((P[s][:, 1] - 2.0) / .004, 0, 1) * .5)

    img = np.zeros((tam, tam, 3), np.float32)
    im2 = np.zeros((tam, tam, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    # sangria: preenche o entorno das ilhas com a cor mais próxima
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)
