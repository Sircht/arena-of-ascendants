"""Textura pintada do Valeron: cada texel usa posição, normal, sombra de contato e quina da malha.
Volumes grandes: base, sombra fria, luz quente de cima, brilho na quina e pincelada larga.
Onde mudar cor: PALETA (cores do sheet: vinho, creme, ouro, marrom, azul noite)."""
import numpy as np
from scipy import ndimage
from modelo import G_, ROSTO, JUNTAS

HEX = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
# base, sombra, luz
PALETA = {
    "vinho": ("96242f", "4a1022", "d24a48"), "vinho_aba": ("a02833", "571326", "d64f4b"), "capa": ("9a2430", "4a0f24", "cf4643"),
    "forro_capa": ("5a1626", "2c0a18", "86303a"), "ouro": ("c98a33", "6d3f1c", "ffd877"), "ouro_claro": ("dba041", "80491d", "ffe594"),
    "casaco": ("3b2c3a", "1e1522", "64505e"), "casaco_saia": ("46323f", "241826", "745a68"), "calca": ("382c3c", "1c1522", "5f4f63"),
    "greva": ("43333f", "221824", "75606e"), "couro_preto": ("3a2b32", "1c141b", "68535a"), "luva": ("3a2e3e", "1b1521", "6a5a6c"),
    "couro": ("5b3329", "2c1619", "8f5a42"), "cabo_couro": ("6a2230", "300e1a", "a04a4c"), "pele": ("eab088", "ad6048", "ffd9b4"),
    "cabelo": ("4a2c28", "21131a", "8a5842"), "pelo": ("e6cda4", "a27c62", "fff6de"), "olho": ("f7efe2", "c4ad9e", "ffffff"),
    "iris": ("d8791a", "4a1c0c", "ffc64a"), "rubi": ("d8202c", "6d0a1c", "ff8a6a"), "brasa": ("ff8a20", "c8400c", "ffe07a"),
    "lamina": ("d8872e", "8a2f1a", "ffd873"),
}
MATS = list(PALETA)


def rasterizar(G, tam):
    uv = G["uvpx"] * tam / 2048
    mi = np.array([MATS.index(m) for m in G["mat"]])
    A = np.concatenate([G["pos"], G["nor"], G["ao"][:, None], G["borda"][:, None], G["uv"][:, :2]], 1).astype(np.float32)
    B = np.zeros((tam, tam, A.shape[1]), np.float32)
    ID, PC = -np.ones((tam, tam), np.int16), -np.ones((tam, tam), np.int16)
    for t in G["idx"]:
        if hasattr(G["pecas"][G["peca"][t[0]]], "espelho_de"):
            continue            # espelhada usa a ilha da original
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
        if m.any():
            B[ys[m], xs[m]] = np.stack([l0[m], l1[m], l2[m]], 1).astype(np.float32) @ A[t]
            ID[ys[m], xs[m]], PC[ys[m], xs[m]] = mi[t[0]], G["peca"][t[0]]
    return B, ID, PC


class Ruido:
    def __init__(self, seed):
        self.g = np.random.default_rng(seed).random((32, 32, 32)).astype(np.float32)

    def __call__(self, P, freq):
        return ndimage.map_coordinates(self.g, np.asarray(P * freq + 100.0, np.float32).T, order=1, mode="grid-wrap")


def mistura(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[:, None]


def degrau(x, w):
    return np.clip(.5 + x / w, 0, 1)


def poligono(q, pts):
    """Distância com sinal a um polígono (dentro > 0). q em N x 2."""
    pts = np.array(pts, float)
    d = np.full(len(q), 1e9)
    dentro = np.zeros(len(q), bool)
    for a, b in zip(pts, np.roll(pts, -1, 0)):
        e, w = b - a, q - a
        t = np.clip((w @ e) / (e @ e), 0, 1)
        d = np.minimum(d, np.linalg.norm(w - t[:, None] * e, axis=1))
        c = (a[1] <= q[:, 1]) != (b[1] <= q[:, 1])
        with np.errstate(divide="ignore", invalid="ignore"):
            x = a[0] + (q[:, 1] - a[1]) / (b[1] - a[1]) * e[0]
        dentro ^= c & (q[:, 0] < x)
    return np.where(dentro, d, -d)


# desenhos do sheet em (|u|, v), v de 0 (cima) a 1 (barra); meia figura, espelhada
CAPA_DESENHO = [
    [(-.01, .10), (.055, .17), (.02, .21), (.035, .27), (-.01, .34)],                                       # losango do alto
    [(-.01, .37), (.04, .43), (.17, .41), (.23, .34), (.21, .46), (.10, .51), (.035, .50), (-.01, .60)],     # galho
    [(-.01, .60), (.022, .56), (.030, .84), (-.01, .84)],                                                    # haste
    [(-.01, .84), (.05, .92), (.15, .945), (.27, .90), (.34, .80), (.34, .90), (.45, .925), (.57, .86), (.63, .72), (.63, .87), (.74, .895), (.85, .80), (.90, .66), (.90, .84), (1.02, .78), (1.02, 1.02), (-.01, 1.02)],
]
ABA_DESENHO = [[(-.10, .90), (-.42, .80), (-.50, .68), (-.30, .58), (-.14, .50), (-.22, .42), (.02, .34), (.16, .44), (.06, .54), (.24, .52), (.42, .60), (.30, .66), (.44, .74), (.22, .84), (.12, .78), (.10, .70), (-.06, .74), (-.12, .82)],
               [(.02, .32), (-.06, .26), (.06, .18), (.10, .27)]]


def pintar(G, tam=2048):
    B, ID, PC = rasterizar(G, tam)
    m = ID >= 0
    b = B[m]
    P, N, ao, bo, UV0 = b[:, :3], b[:, 3:6], b[:, 6], b[:, 7], b[:, 8:10]
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    id_, pc = ID[m], PC[m]
    nomes = np.array([p.nome for p in G["pecas"]])
    r1, r2 = Ruido(3), Ruido(11)
    larga = r1(P, 5.0) * .6 + r1(P, 11.0) * .4 - .5
    pinc = r2(P * np.array([1, .35, 1]), 38.0) - .5
    e = lambda *ms: np.isin(id_, [MATS.index(x) for x in ms])
    peca = lambda pre: np.char.startswith(nomes[pc].astype(str), pre)
    cor, emi = np.zeros((len(P), 3)), np.zeros((len(P), 3))
    for k, nome in enumerate(MATS):
        s = id_ == k
        if not s.any():
            continue
        base, esc, luz = (HEX(h) for h in PALETA[nome])
        n_ = s.sum()
        # luz pintada de cima e da frente; sombra fria embaixo e nos cantos fechados
        v = .50 + .30 * N[s][:, 1] + .08 * N[s][:, 2] + .26 * larga[s] + .10 * pinc[s] + .75 * (ao[s] - .76)
        c = np.where((v < .5)[:, None], mistura(np.tile(esc, (n_, 1)), base, v * 2), mistura(np.tile(base, (n_, 1)), luz, (v - .5) * 1.5))
        q = np.clip(bo[s], -1, 1)
        c = mistura(c, luz, np.clip(q * 1.2 - .12 + pinc[s] * .3, 0, .85))
        cor[s] = mistura(c, esc, np.clip(-q * 1.1, 0, .55))
    # ouro em três valores: reflexo largo no alto, faixa escura no horizonte
    s = e("ouro", "ouro_claro")
    h = N[s][:, 1] + larga[s] * .45
    cor[s] = mistura(cor[s], HEX("fff0b4"), np.exp(-((h - .50) / .16) ** 2) * .50)
    cor[s] = mistura(cor[s], HEX("7a431c"), np.exp(-((h + .22) / .20) ** 2) * .42)

    capa_(cor, e, UV0, P, G, pc, nomes)
    # tabardo: moldura de ouro e chama
    s = e("vinho_aba")
    uvp = norm_uv(UV0[s], G, pc[s])
    u, v = uvp[:, 0] * 2 - 1, uvp[:, 1]
    d = np.minimum((1 - np.abs(u)) * .105, (1 - v) * .70)
    ouro(cor, s, degrau(.018 - d, .004), P)
    for pol in ABA_DESENHO:
        ouro(cor, s, degrau(poligono(np.stack([u, v], 1) * (.105, .70), np.array(pol) * (.105, .70)), .004), P)
    # friso em chama na barra dos panos da saia
    s = e("casaco_saia")
    y = P[s][:, 1]
    z = .725 + .028 * np.sin(np.arctan2(P[s][:, 0], P[s][:, 2]) * 14)
    cor[s] = mistura(cor[s], HEX("8e2331"), degrau(z + .02 - y, .010) * .85)

    # cabelo: mechas pintadas ao comprido e ponta mais clara
    s = e("cabelo")
    me = np.sin(UV0[s][:, 0] * 105 + np.sin(UV0[s][:, 1] * 24) * 1.2)
    cor[s] = mistura(cor[s], HEX("1e1118"), np.clip(-me - .30, 0, 1) * .60)
    cor[s] = mistura(cor[s], HEX("a56a48"), np.clip(me - .55, 0, 1) * .75 * np.clip(N[s][:, 1] + .5, 0, 1))
    # pelo: raiz quente, ponta clara
    s = e("pelo")
    mx = np.array([max(p.UV[:, 1].max(), 1e-3) for p in G["pecas"]])[pc[s]]
    k = np.clip(UV0[s][:, 1] / mx, 0, 1)
    me = np.sin(UV0[s][:, 0] * 90 + UV0[s][:, 1] * 14)
    cor[s] = mistura(cor[s], HEX("a47a5c"), np.clip(.55 - k, 0, 1) * .75)
    cor[s] = mistura(cor[s], HEX("8d6950"), np.clip(-me - .5, 0, 1) * .5)
    cor[s] = mistura(cor[s], HEX("fffaf0"), np.clip(k - .5, 0, 1) * 1.0)

    rosto(cor, e, P, nomes, pc)
    # couro trançado do cabo e tiras do cinto
    s = e("cabo_couro")
    t_ = np.sin((UV0[s][:, 1] + UV0[s][:, 0] * .35) * 120)
    cor[s] = mistura(cor[s], HEX("26080f"), np.clip(t_ - .55, 0, 1) * 2.0)
    s = e("couro")
    cor[s] = mistura(cor[s], HEX("20101a"), degrau(.004 - np.abs(P[s][:, 1] - 1.148), .003) * .8)
    # rubis: brilho em cima, fundo escuro, faísca
    s = e("rubi")
    f = np.clip(.5 + N[s][:, 1] * .9 + bo[s] * .4, 0, 1)
    cor[s] = mistura(np.tile(HEX("8a0c20"), (s.sum(), 1)), HEX("ff5a3c"), f)
    cor[s] = mistura(cor[s], HEX("ffd9b0"), np.clip(f * 2.4 - 1.6, 0, 1))
    emi[s] = cor[s] * .45
    s = e("brasa")
    emi[s] = cor[s] * .9
    s = e("iris")
    emi[s] = cor[s] * .35
    lamina(cor, emi, e, P, r1)

    img, im2 = np.zeros((tam, tam, 3), np.float32), np.zeros((tam, tam, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)   # sangria
    return (img[ij[0], ij[1]] * 255).astype(np.uint8), (im2[ij[0], ij[1]] * 255).astype(np.uint8)


def norm_uv(uv, G, pc):
    mn = np.array([p.UV.min(0) for p in G["pecas"]])[pc]
    mx = np.array([p.UV.max(0) for p in G["pecas"]])[pc]
    return (uv - mn) / np.maximum(1e-6, mx - mn)


def ouro(cor, s, k, P):
    """Bordado de ouro com luz de cima para baixo."""
    p = P[s]
    f = .5 + .5 * np.sin(p[:, 1] * 21 + p[:, 0] * 9)
    c = mistura(np.tile(HEX("b87a2c"), (len(p), 1)), HEX("ffd36c"), f)
    cor[s] = mistura(cor[s], c * (.72 + .28 * np.clip(cor[s].sum(1, keepdims=True) / .85, 0, 1.2)), k)


def capa_(cor, e, UV0, P, G, pc, nomes):
    """Capa vinho: dobra pintada, sombra no alto, chama de ouro na barra e fio de ouro na beira."""
    for mat, forca in (("capa", 1.0), ("forro_capa", .45)):
        s = e(mat)
        q = norm_uv(UV0[s], G, pc[s])
        u, v = q[:, 0] * 2 - 1, np.clip(q[:, 1], 0, 1)
        dobra = np.cos(u * np.pi * 3.0)
        cor[s] = mistura(cor[s], HEX("3c0b1e"), np.clip(dobra, 0, 1) * (.20 + .40 * v) * forca)
        cor[s] = mistura(cor[s], HEX("de5a4e"), np.clip(-dobra - .35, 0, 1) * (.25 + .45 * v) * forca)
        cor[s] = mistura(cor[s], HEX("2e0a1a"), np.clip(.22 - v, 0, 1) * 2.6)
        larg = .335 + .20 * v ** .9
        esc = np.array([.46, 1.40])
        if forca == 1.0:
            for pol in CAPA_DESENHO:
                ouro(cor, s, degrau(poligono(np.stack([np.abs(u), v], 1) * esc, np.array(pol) * esc), .008), P)
        ouro(cor, s, degrau(.022 - np.minimum((1 - np.abs(u)) * larg, (1 - v) * 1.4), .006) * (1 if forca == 1 else .8), P)


def rosto(cor, e, P, nomes, pc):
    s = e("pele")
    q = P[s] - ROSTO
    ro = nomes[pc[s]] == "cranio"
    ax = np.abs(q[:, 0])
    g = lambda x, y, sx, sy: np.exp(-((ax - x) / sx) ** 2 - ((q[:, 1] - y) / sy) ** 2) * (q[:, 2] > .04) * ro
    cor[s] = mistura(cor[s], HEX("e58a68"), g(.075, .095, .034, .026) * .55)          # maçãs
    cor[s] = mistura(cor[s], HEX("8f4a3c"), g(.056, .168, .040, .020) * .80)          # órbita
    cor[s] = mistura(cor[s], HEX("2a1418"), degrau(.0045 - np.abs(q[:, 1] - .176 - (ax - .055) * .10), .004) * (np.abs(ax - .058) < .034) * (q[:, 2] > .04) * ro)   # cílio
    cor[s] = mistura(cor[s], HEX("7c3630"), degrau(.0042 - np.abs(q[:, 1] - .062 + ax * .10), .004) * (ax < .034) * (q[:, 2] > .04) * ro)   # boca
    cor[s] = mistura(cor[s], HEX("b87058"), g(0, .046, .026, .008) * .7)
    cor[s] = mistura(cor[s], HEX("6e3a34"), np.clip((q[:, 1] - .225) / .05, 0, 1) * .55 * ro)     # sombra da franja
    cor[s] = mistura(cor[s], HEX("6b382f"), (nomes[pc[s]] == "pescoco") * .55)
    s = e("iris")
    q = P[s] - ROSTO
    d = np.hypot(np.abs(q[:, 0]) - .053, q[:, 1] - .158)
    cor[s] = mistura(np.tile(HEX("ff9c22"), (s.sum(), 1)), HEX("2a0e08"), degrau(.0062 - d, .003))
    cor[s] = mistura(cor[s], HEX("5a240c"), degrau(d - .0125, .004))


def lamina(cor, emi, e, P, r1):
    """Aço dourado no fio, chama vermelha no miolo, ponta quase branca."""
    s = e("lamina")
    q = P[s] - G_
    from modelo import LAMINA
    L = np.array(LAMINA)
    meia = np.interp(q[:, 2], L[:, 0], L[:, 1])
    x = np.abs(q[:, 1]) / np.maximum(meia, 1e-4)
    z = q[:, 2]
    onda = .10 * np.sin(z * 26 + np.sign(q[:, 1]) * 1.2) + .16 * (r1(q, 14) - .5)
    miolo = degrau(.60 + onda - x - np.clip((z - .95) / .35, 0, 1) * .9, .10)
    ponta = np.clip((z - .45) / .85, 0, 1)
    fio = mistura(mistura(np.tile(HEX("c67a28"), (len(z), 1)), HEX("ffd060"), ponta * 1.1), HEX("fff4c4"), np.clip((x - .80) / .16, 0, 1) * .85)
    fogo = mistura(np.tile(HEX("9c1420"), (len(z), 1)), HEX("ef4a1c"), .5 + .5 * np.sin(z * 17 + q[:, 1] * 40))
    fogo = mistura(fogo, HEX("ffb038"), np.clip(1 - np.abs(x - .42 - onda) / .14, 0, 1) * .8)
    c = mistura(fio, fogo, miolo)
    veio = np.clip(1 - np.abs(x - .62 - onda) / .07, 0, 1) * (z > .2)
    cor[s] = mistura(c, HEX("ffe58c"), veio * .75)
    emi[s] = cor[s] * (.16 + .42 * ponta + .30 * veio)[:, None]
