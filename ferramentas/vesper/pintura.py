"""Textura handpainted da Vesper: cada texel é pintado com a posição 3D, a normal, a sombra de
contato e as quinas da malha. Volumes grandes, luz pintada de cima, brilho na quina, pincelada larga.
Onde mudar cor: PALETA (base, sombra, luz), tirada do sheet e clareada para ler no chão escuro."""
import numpy as np
from scipy import ndimage
from modelo import MASC_C, MASC_R, J
from geometria import TAM

HEX = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
PALETA = {
    "couro": ("41394b", "1f1b28", "776d86"), "couro_claro": ("5b5067", "2d2736", "948aa3"), "couro_escuro": ("241f2d", "14111b", "3d3649"),
    "calca": ("352f40", "1a1722", "605770"), "capuz": ("38324a", "19162a", "6f6690"), "capuz_borda": ("544b6d", "2a2440", "978dba"),
    "pluma": ("864a9c", "41205a", "cf8fe0"), "faixa": ("763b85", "381b47", "b56cc2"), "capa": ("3c3352", "1b172b", "766b9a"),
    "capa_dentro": ("2a2138", "15101f", "4a3c5f"), "prata": ("868ca2", "3f4258", "dfe4f0"), "prata_escura": ("6f7389", "363849", "b9bfd2"),
    "mascara": ("ece4e2", "a493a8", "ffffff"), "bolsa": ("7a4d46", "3a2226", "b57d6b"), "luva": ("2f2a3a", "17141f", "5c536e"),
    "bota": ("3b3446", "1b1723", "6d6380"), "cabo": ("6a3a7c", "2f1840", "a56bb8"), "escuro": ("0d0a14", "08060d", "15111f"),
    "lamina": ("22c9df", "0b6f8d", "b9fbff"),
}
MATS = list(PALETA)


def rasterizar(G):
    uv = G["uvpx"]
    mi = np.array([MATS.index(m) for m in G["mat"]])
    A = np.concatenate([G["pos"], G["nor"], G["ao"][:, None], G["borda"][:, None], G["uv"][:, :2]], 1).astype(np.float32)
    B = np.zeros((TAM, TAM, A.shape[1]), np.float32)
    ID, PC = -np.ones((TAM, TAM), np.int16), -np.ones((TAM, TAM), np.int16)
    for t in G["idx"]:
        if G["copia"][G["peca"][t[0]]]:
            continue            # espelhadas usam a mesma ilha: só a peça original pinta
        p = uv[t]
        x0, y0 = np.maximum(0, np.floor(p.min(0) - 1).astype(int))
        x1, y1 = np.minimum(TAM - 1, np.ceil(p.max(0) + 1).astype(int))
        d = (p[1, 0] - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (p[1, 1] - p[0, 1])
        if abs(d) < 1e-6:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        px, py = xs + .5, ys + .5
        l1 = ((px - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (py - p[0, 1])) / d
        l2 = ((p[1, 0] - p[0, 0]) * (py - p[0, 1]) - (px - p[0, 0]) * (p[1, 1] - p[0, 1])) / d
        m = (l1 + l2 < 1.02) & (l1 > -.02) & (l2 > -.02)
        L = np.stack([1 - l1[m] - l2[m], l1[m], l2[m]], 1).astype(np.float32)
        B[ys[m], xs[m]] = L @ A[t]
        ID[ys[m], xs[m]], PC[ys[m], xs[m]] = mi[t[0]], G["peca"][t[0]]
    return B, ID, PC


class Ruido:
    def __init__(self, seed):
        self.g = np.random.default_rng(seed).random((32, 32, 32)).astype(np.float32)

    def __call__(self, P, freq):
        return ndimage.map_coordinates(self.g, np.asarray(P * freq + 100.0, np.float32).T, order=1, mode="grid-wrap")


def mistura(a, b, t):
    return a + (b - a) * np.clip(t, 0, 1)[:, None]


def fenda(P):
    """Fenda vertical da máscara: 1 dentro, 0 fora, com beirada macia. Largura e altura aqui."""
    u = (P[:, 0] - MASC_C[0]) / MASC_R[0]
    inc = np.radians(15)
    v = ((P[:, 1] - MASC_C[1]) * np.cos(inc) - (P[:, 2] - MASC_C[2] - .04) * np.sin(inc)) / MASC_R[1]
    # corte reto e comprido, do alto ao queixo, da mesma largura quase toda: rachadura de máscara, nunca pupila
    w = np.minimum(np.clip((.93 - v) / .30, -1, 1), np.clip((v + 1.10) / .42, -1, 1))
    return u, v, .082 * w - np.abs(u - .02 * v)


def pintar(G):
    B, ID, PC = rasterizar(G)
    m = ID >= 0
    P, N = B[m][:, :3], B[m][:, 3:6]
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, uvm, id_ = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), B[m][:, 8:10], ID[m]
    nomes = G["nomes"][PC[m]].astype(str)
    eh = lambda *n: np.isin(id_, [MATS.index(x) for x in n])
    r1, r2 = Ruido(3), Ruido(11)
    larga = r1(P, 7.0) * .6 + r1(P, 15.0) * .4 - .5
    pinc = r2(P * np.array([1, .35, 1]), 52.0) - .5
    cor, emi = np.zeros((len(P), 3)), np.zeros((len(P), 3))
    for k, nome in enumerate(MATS):
        s = id_ == k
        if not s.any():
            continue
        base, esc, luz = (np.tile(HEX(h), (s.sum(), 1)) for h in PALETA[nome])
        v = .52 + .30 * N[s][:, 1] + .08 * N[s][:, 2] + .30 * larga[s] + .12 * pinc[s] + .80 * (ao[s] - .80)
        c = np.where((v < .5)[:, None], mistura(esc, base, v * 2), mistura(base, luz, (v - .5) * 1.5))
        c = mistura(c, luz, np.clip(bo[s] * 1.2 - .14 + pinc[s] * .35, 0, .80))      # quina viva clara
        cor[s] = mistura(c, esc, np.clip(-bo[s] * 1.1, 0, .55))                       # canto fechado escuro
    # prata: faixa larga de reflexo e base fria, três valores bem separados
    s = eh("prata", "prata_escura")
    f = np.exp(-((N[s][:, 1] - .38 - larga[s] * .6) / .20) ** 2)
    cor[s] = mistura(cor[s], HEX("ffffff"), f * .30)
    cor[s] = mistura(cor[s], HEX("5a4a78"), np.clip(-N[s][:, 1] * 1.2 - .1, 0, .5))

    # capa: noite no ombro, roxo vivo na barra, dobras fundas e fio claro na beirada rasgada
    for nome, topo, meio, barra in (("capa", "352d4a", "563874", "a04fc0"), ("capa_dentro", "1f1a2c", "36234a", "5e2f78")):
        s = eh(nome)
        t = np.clip((1.55 - P[s][:, 1]) / 1.15, 0, 1)
        g = np.where((t < .5)[:, None], mistura(np.tile(HEX(topo), (s.sum(), 1)), HEX(meio), t * 2), mistura(np.tile(HEX(meio), (s.sum(), 1)), HEX(barra), t * 2 - 1))
        ang = P[s][:, 0] / np.maximum(.16, .235 + .205 * t)
        dobra = np.sin(ang * np.pi * 4.0)
        sombra = .80 + .22 * dobra * np.clip(t * 2, .25, 1) + .26 * larga[s] + .10 * pinc[s] + .10 * np.clip(N[s][:, 1], 0, 1)
        cor[s] = g * np.clip(sombra, .45, 1.3)[:, None]
        if nome == "capa":
            cor[s] = mistura(cor[s], HEX("c98be0"), np.clip(dobra - .72, 0, 1) * 1.1 * t)
            cor[s] = mistura(cor[s], HEX("c58ade"), np.clip(bo[s] - .55, 0, 1) * .9 * np.clip(t * 1.5 - .4, 0, 1))
    # penas: raiz escura, ponta clara, veio no meio
    s = eh("pluma")
    r = np.hypot(P[s][:, 0] / 1.30, P[s][:, 2])
    k = np.clip((r - .12) / .15, 0, 1)
    cor[s] = mistura(cor[s], HEX("35194a"), (1 - k) * .75)
    cor[s] = mistura(cor[s], HEX("e0a6f0"), np.clip(k * 1.6 - .95, 0, 1) * .6)
    # máscara: branco liso, sombra só na beirada e no queixo, fenda preta
    s = eh("mascara")
    u, v, fe = fenda(P[s])
    c = mistura(np.tile(HEX("f3ecea"), (s.sum(), 1)), HEX("ffffff"), np.clip(v * .6 + .3 + larga[s] * .4, 0, 1))
    c = mistura(c, HEX("b7a6bd"), np.clip((np.abs(u) - .40) * 1.6, 0, 1) * .8 + np.clip(-v * .7 - .35, 0, 1) * .5)
    c = mistura(c, HEX("8b7a96"), np.clip(1 - np.abs(fe + .05) / .07, 0, 1) * .55)
    c = mistura(c, HEX("07050c"), np.clip(fe / .035 + .5, 0, 1))
    cor[s] = c
    branco = np.clip(-fe / .05, 0, 1)
    emi[s] = (branco * .34)[:, None] * HEX("efe4f4")
    # lâmina: contorno ciano claro, miolo mais fundo, tudo aceso
    s = eh("lamina")
    per = np.array([uvm[nomes == n][:, 0].max() if (nomes == n).any() else 1 for n in ("lamina", "farpa")])[(nomes[s] == "farpa").astype(int)]
    q = np.abs((uvm[s][:, 0] / per * 2) % 1 - .5) * 2               # 1 no fio, 0 na espinha
    c = mistura(np.tile(HEX("0a6f95"), (s.sum(), 1)), HEX("14c3e0"), q * 1.5 - .15)
    c = mistura(c, HEX("7ff6ff"), q * 3.2 - 2.0)
    z = np.clip((P[s][:, 2] - .19) / .66, 0, 1)
    c = mistura(c, HEX("a8fbff"), np.clip(z - .75, 0, 1) * 2.4)
    cor[s], emi[s] = c, c * (.45 + .35 * q)[:, None]
    # cabo: tira roxa em espiral
    s = eh("cabo")
    t = np.sin((uvm[s][:, 1] + uvm[s][:, 0] * .45) * 210)
    cor[s] = mistura(cor[s], HEX("241130"), np.clip(t - .45, 0, 1) * 1.7)
    # faixa: vincos largos na diagonal
    s = eh("faixa")
    t = np.sin(P[s][:, 1] * 150 + P[s][:, 0] * 26 + larga[s] * 5)
    cor[s] = mistura(cor[s], HEX("33173f"), np.clip(t - .3, 0, 1) * .75)
    cor[s] = mistura(cor[s], HEX("cf8adb"), np.clip(-t - .55, 0, 1) * .75)
    # capuz: costura central e luz fria no alto, para ler de cima
    s = eh("capuz") & np.char.startswith(nomes, "capuz")
    cor[s] = mistura(cor[s], HEX("16122a"), np.clip(1 - np.abs(P[s][:, 0]) / .006, 0, 1) * (N[s][:, 1] > -.2) * .7)
    cor[s] = mistura(cor[s], HEX("9287b8"), np.clip(N[s][:, 1] - .45, 0, 1) * .55)
    # gibão: costuras verticais do sheet
    s = nomes == "tronco"
    x = np.abs(P[s][:, 0])
    for x0 in (.055, .125):
        cor[s] = mistura(cor[s], HEX("17131f"), np.clip(1 - np.abs(x - x0 - (P[s][:, 1] - 1.3) * .10) / .0045, 0, 1) * .7)
        cor[s] = mistura(cor[s], HEX("8a7f9b"), np.clip(1 - np.abs(x - x0 - .009 - (P[s][:, 1] - 1.3) * .10) / .005, 0, 1) * .45)

    img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)
