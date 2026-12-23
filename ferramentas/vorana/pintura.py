"""Textura pintada da Vorana: cada ponto é pintado com a posição 3D, a normal, a sombra de contato e as quinas.
Mesma técnica da Vesper (luz de cima, brilho na quina, pincelada larga), cores da folha dela.
Onde mudar cor: PALETA (base, sombra, luz). Onde mudar os desenhos: funções chama(), rosto() e o fim de pintar()."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from modelo import J, F0, N0, CABECA
from geometria import TAM

HEX = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
PALETA = {
    "pele": ("eba684", "b9674f", "ffd0ae"), "pele_dedo": ("f0a57c", "c06a4c", "ffd2a8"), "rosto": ("efae8c", "c47a62", "ffd6b6"),
    "cabelo": ("d8b27c", "965941", "f1d6a4"), "gola": ("c22a30", "6c1622", "ee5a4c"), "capa": ("b8262e", "66141f", "e4544a"), "capa_dentro": ("5a1822", "33101a", "8a2c34"),
    "vinho": ("742c38", "3c1622", "a84b4e"), "vinho_escuro": ("43202b", "261019", "66343e"), "manga": ("66303c", "351825", "985058"),
    "top": ("3c2f35", "1f171d", "6d5a60"), "couro": ("3f2e2e", "21171a", "755850"), "couro_claro": ("7c4a34", "42241c", "b8794f"), "escuro": ("46303a", "27191f", "705260"),
    "calca_escura": ("4c333e", "2a1a23", "7d5963"), "creme": ("dcbf9c", "a0745c", "f2dfc2"), "ouro": ("d99a45", "8a4c26", "ffe19a"), "sola": ("c98a40", "7c4425", "f6cd84"),
    "luva": ("402d30", "22171b", "765a58"), "bota": ("4a2f32", "28181c", "805854"), "cauda": ("a82a2c", "5e1620", "de5a40"),
    "cristal": ("a9e4e4", "5b9fb0", "f2ffff"), "fogo": ("ff8a1e", "e04a10", "ffe37a"), "lente": ("f78a22", "a8400f", "ffe08a"),
}
MATS = list(PALETA)
CENTRO = np.array([0, 1.60, 0])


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


# ------------------------------------------------------------------ desenhos: distância até a borda (positivo = dentro)
def carimbo(poligonos, furos=()):
    """polígonos em (x, y) de -1 a 1 -> função que mede a distância até a borda do desenho."""
    N = 256
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    q = lambda P: [((x + 1.25) / 2.5 * N, (1.25 - y) / 2.5 * N) for x, y in P]
    for P in poligonos:
        d.polygon(q(P), fill=255)
    for P in furos:
        d.polygon(q(P), fill=0)
    a = np.asarray(im) > 127
    D = (ndimage.distance_transform_edt(a) - ndimage.distance_transform_edt(~a)) * 2.5 / N

    def f(x, y):
        return ndimage.map_coordinates(D, [(1.25 - np.asarray(y)) / 2.5 * N, (np.asarray(x) + 1.25) / 2.5 * N], order=1, mode="nearest")
    return f


# emblema da coxa: chama com miolo vazado, ponta embaixo
EMBLEMA = carimbo([[(0, 1.15), (.20, .62), (.16, .30), (.44, .56), (.52, .95), (.78, .30), (.74, -.10), (.50, -.45), (.0, -1.15), (-.50, -.45), (-.74, -.10), (-.78, .30), (-.60, .72), (-.46, .30), (-.24, .40), (-.18, .75)]],
                  [[(0, .42), (.26, -.02), (.16, -.34), (0, -.52), (-.16, -.34), (-.26, -.02)]])
# labareda de barra: base larga embaixo, três línguas
LABAREDA = carimbo([[(-1.0, -1.1), (-.92, -.2), (-.62, .35), (-.60, -.10), (-.34, .22), (-.16, 1.10), (.10, .55), (.06, .10), (.34, .42), (.42, .85), (.66, .25), (.62, -.15), (.86, .10), (1.0, -1.1)]])


def fogo(cor, d, alto, forca=1.0, contorno="8e2418"):
    """pinta uma chama de três tons a partir da distância d (em unidades do carimbo) e da altura 0..1."""
    dentro = np.clip(d / .05 + .5, 0, 1) * forca
    c = mistura(np.tile(HEX("e2491f"), (len(d), 1)), HEX("ff7a1f"), d * 7)
    c = mistura(c, HEX("ffb53a"), np.clip(d * 6 - .5, 0, 1) * (1.15 - alto))
    c = mistura(c, HEX("fff0a0"), np.clip(d * 6 - 1.2, 0, 1) * (.9 - alto))
    fora = np.clip((d + .10) / .05, 0, 1) * forca
    return mistura(cor, HEX(contorno), fora * .75) * (1 - dentro)[:, None] + c * dentro[:, None], dentro


def rosto(P, N, larga):
    """Olhos âmbar, sobrancelha grossa, sorriso de lado e as três marcas de brasa. x e y em metros."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    c = mistura(np.tile(HEX("efae8c"), (len(P), 1)), HEX("ffd2b0"), N[:, 1] * .6 + .35 + larga * .5)
    c = mistura(c, HEX("d1826a"), np.clip((np.abs(x) - .062) / .05, 0, 1) * .55 + np.clip((1.655 - y) / .06, 0, 1) * .35)
    c = mistura(c, HEX("e8735c"), np.exp(-(((np.abs(x) - .062) / .024) ** 2 + ((y - 1.676) / .016) ** 2)) * .50)      # rubor
    f = z > .03
    ax, lado = np.abs(x), np.sign(x)
    # olho: amêndoa grande que sobe no canto de fora
    u, v = (ax - .047) / .030, (y - 1.722 - (ax - .047) * .20) / .0215
    olho = np.where(v > 0, 1 - np.abs(u) ** 2.2 - v ** 2, 1 - np.abs(u) ** 2.0 - (v * 1.25) ** 2)
    aa = lambda d, k: np.clip(d * k + .5, 0, 1) * f
    c = mistura(c, HEX("a8503f"), aa(olho + .42, 5) * .35)
    c = mistura(c, HEX("fff6ea"), aa(olho, 7))
    ix, iy = (ax - .0455) / .0155, (y - 1.7225) / .0195
    iris = 1 - ix ** 2 - iy ** 2
    k = aa(np.minimum(iris, olho), 6)
    ci = mistura(np.tile(HEX("ffc53a"), (len(P), 1)), HEX("e2601a"), np.clip(iy * .8 + .35, 0, 1))
    ci = mistura(ci, HEX("5a1a10"), np.clip(1 - iris * 3.2, 0, 1))
    ci = mistura(ci, HEX("2a0d0c"), np.clip((.22 - ix ** 2 * 1.5 - iy ** 2) * 9, 0, 1))
    c = c * (1 - k)[:, None] + ci * k[:, None]
    bx, by = (x - lado * .0455 + .005) / .0052, (y - 1.7300) / .0056
    c = mistura(c, HEX("ffffff"), aa(1 - bx ** 2 - by ** 2, 3) * (olho > 0))
    c = mistura(c, HEX("33161a"), np.clip(1 - np.abs(olho - .02) / .24, 0, 1) * (v > -.05) * f * 1.3)              # cílio de cima
    c = mistura(c, HEX("33161a"), aa(1 - ((ax - .079) / .009) ** 2 - ((y - 1.7345) / .0045) ** 2, 3))                  # puxadinho
    # sobrancelha castanha, inclinada para dentro
    t = np.clip((ax - .018) / .064, 0, 1)
    ys = 1.7535 + .017 * t - .010 * np.clip(t - .72, 0, 1) / .28 * .8
    c = mistura(c, HEX("5b2f26"), aa(1 - np.abs(y - ys) / (.0062 * (1.15 - .75 * t)), 1.6) * (ax > .017) * (ax < .084))
    # boca: sorriso maior para um lado, com dentes
    xb = x - .006
    yc = 1.6455 + 9.0 * xb ** 2 + .10 * xb
    boca = np.minimum((.034 - np.abs(xb)) / .034, 1)
    alt = .0075 * np.clip(boca, 0, 1) ** .6
    c = mistura(c, HEX("7a2a26"), aa((alt + .0022 - np.abs(y - yc + .002)) / .004, 1.5) * (np.abs(xb) < .037))
    c = mistura(c, HEX("fffaf0"), aa((alt * .62 - np.abs(y - yc + .0005)) / .003, 1.5) * (np.abs(xb) < .030))
    # marcas de brasa sob o olho direito dela (-X)
    for mx, my, r in ((-.071, 1.690, .0052), (-.060, 1.6815, .0042), (-.079, 1.6775, .0040)):
        c = mistura(c, HEX("c8402c"), aa(1 - np.abs(x - mx) / r - np.abs(y - my) / (r * 1.5), 2.5))
    return c


def pintar(G):
    B, ID, PC = rasterizar(G)
    m = ID >= 0
    P, N = B[m][:, :3].astype(float), B[m][:, 3:6].astype(float)
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, uvm, id_ = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), B[m][:, 8:10], ID[m]
    nomes = G["nomes"][PC[m]].astype(str)
    eh = lambda *n: np.isin(id_, [MATS.index(x) for x in n])
    peca = lambda n: np.char.startswith(nomes, n)
    r1, r2 = Ruido(3), Ruido(11)
    larga = r1(P, 7.0) * .6 + r1(P, 15.0) * .4 - .5
    pinc = r2(P * np.array([1, .35, 1]), 52.0) - .5
    cor, emi = np.zeros((len(P), 3)), np.zeros((len(P), 3))
    for k, nome in enumerate(MATS):
        s = id_ == k
        if not s.any():
            continue
        base, esc, luz = (np.tile(HEX(h), (s.sum(), 1)) for h in PALETA[nome])
        v = .56 + .28 * N[s][:, 1] + .08 * N[s][:, 2] + .24 * larga[s] + .10 * pinc[s] + .75 * (ao[s] - .80)
        c = np.where((v < .5)[:, None], mistura(esc, base, v * 2), mistura(base, luz, (v - .5) * 1.5))
        quina = .35 if nome.startswith(("pele", "rosto", "cabelo", "creme")) else .80
        c = mistura(c, luz, np.clip(bo[s] * 1.2 - .14 + pinc[s] * .35, 0, quina))
        cor[s] = mistura(c, esc, np.clip(-bo[s] * 1.1, 0, .5))
    # ouro: faixa larga de reflexo, sombra quente embaixo
    s = eh("ouro", "sola")
    f = np.exp(-((N[s][:, 1] - .35 - larga[s] * .6) / .22) ** 2)
    cor[s] = mistura(cor[s], HEX("fff0b8"), f * .38)
    cor[s] = mistura(cor[s], HEX("7a3a22"), np.clip(-N[s][:, 1] * 1.2 - .15, 0, .5))
    # cabelo: mechas pintadas ao longo do fio, raiz quente, ponta clara
    s = eh("cabelo")
    fio = np.sin(uvm[s][:, 0] * 165 + larga[s] * 7) * .5 + np.sin(uvm[s][:, 0] * 78 + 1) * .5
    cor[s] = mistura(cor[s], HEX("a8714d"), np.clip(fio - .30, 0, 1) * .60)
    cor[s] = mistura(cor[s], HEX("f7e4b8"), np.clip(-fio - .35, 0, 1) * .60)
    raiz = np.linalg.norm(P[s] - np.array([.03, 1.96, -.143]), axis=1)
    cor[s] = mistura(cor[s], HEX("8c523c"), np.clip(1 - raiz / .13, 0, 1) * .40)
    # tecido vermelho e vinho: dobras largas
    s = peca("gola")
    d = np.sin(P[s][:, 1] * 95 + np.arctan2(P[s][:, 0], P[s][:, 2]) * 3 + larga[s] * 6)
    cor[s] = mistura(cor[s], HEX("741824"), np.clip(d - .25, 0, 1) * .60)
    cor[s] = mistura(cor[s], HEX("f0685a"), np.clip(-d - .55, 0, 1) * .55)
    s = peca("manga")
    a = np.arctan2(P[s][:, 2], P[s][:, 0] - J["forearm.R"][0])
    d = np.sin(a * 7 + larga[s] * 5)
    cor[s] = mistura(cor[s], HEX("341622"), np.clip(d - .25, 0, 1) * .45)
    cor[s] = mistura(cor[s], HEX("a35a60"), np.clip(-d - .55, 0, 1) * .45)
    # chama na metade de baixo e de fora da manga
    ax = (J["hand.R"] - J["forearm.R"]) / np.linalg.norm(J["hand.R"] - J["forearm.R"])
    q = P[s] - J["forearm.R"]
    t = q @ ax                                                # ao longo do antebraço
    lat = q[:, 2]
    fora = q @ (-N0)
    dist = LABAREDA(lat / .105, (.085 - t) / .100)
    c, k = fogo(cor[s], dist, np.clip((.16 - t) / .20, 0, 1), np.clip(fora / .02, 0, 1))
    cor[s] = c
    emi[s] = c * (k * .28)[:, None]
    # calças: dobras que descem do quadril e apertam na barra
    for nome, esc, luz in (("calca_escura", "291822", "80586a"), ("creme", "a67c62", "f8e8cf")):
        s = eh(nome) & peca("calca")
        sx = 1 if nome == "calca_escura" else -1
        a = np.arctan2(P[s][:, 2], (P[s][:, 0] * sx - .19))
        yb = np.clip((P[s][:, 1] - .38) / .62, 0, 1)
        d = np.sin(a * 6 + larga[s] * 5 + yb * 2) * (np.abs(yb - .5) * 1.5 + .25)
        cor[s] = mistura(cor[s], HEX(esc), np.clip(d - .15, 0, 1) * .75)
        cor[s] = mistura(cor[s], HEX(luz), np.clip(-d - .25, 0, 1) * .60)
    # emblema de chama do lado de fora da coxa escura (e labareda na barra)
    s = eh("calca_escura") & peca("calca")
    lado = np.clip((P[s][:, 0] - .17) / .03, 0, 1)
    dy = (P[s][:, 1] - .665) / .165
    d = EMBLEMA((P[s][:, 2] - .030) / .110, dy)
    ouro = np.clip((d + .16) / .05, 0, 1) * np.clip((-d - .02) / .03 + .5, 0, 1) * lado
    c, k = fogo(cor[s], d, np.clip(dy * .5 + .5, 0, 1), lado)
    cor[s] = mistura(c, HEX("dfa04c"), ouro)
    emi[s] = c * (k * .42)[:, None]
    # losango dourado e escuro no joelho da perna creme
    s = eh("creme") & peca("calca")
    x, y = P[s][:, 0] + .195, P[s][:, 1] - .505
    d = 1 - np.abs(x) / .068 - np.abs(y) / .125
    fr = np.clip(P[s][:, 2] / .03, 0, 1)
    cor[s] = mistura(cor[s], HEX("d99a45"), np.clip(d * 12 + .5, 0, 1) * fr)
    cor[s] = mistura(cor[s], HEX("5c3a42"), np.clip((d - .26) * 12 + .5, 0, 1) * fr)
    cor[s] = mistura(cor[s], HEX("8a5a5c"), np.clip((d - .26) * 12 + .5, 0, 1) * fr * (x > 0) * .5)
    # capelete e cauda: labaredas subindo da barra
    s = eh("capa")
    a = np.degrees(np.arctan2(P[s][:, 0], -P[s][:, 2]))
    barra = 1.400 - .225 * np.clip(1 - np.abs(a) / 62, 0, 1)
    alto = (P[s][:, 1] - barra) / .115
    d = LABAREDA(((a + 180) % 40 - 20) / 20 * 1.02, alto * 2 - 1.0)
    c, k = fogo(cor[s], d - .02, np.clip(alto, 0, 1), .85, "8a1c1c")
    cor[s] = c
    emi[s] = c * (k * .16)[:, None]
    s = eh("cauda")
    t = np.clip((1.12 - P[s][:, 1]) / .50, 0, 1)
    cor[s] = mistura(cor[s], HEX("f0702a"), np.clip(t * 1.5 - .45 + larga[s] * .5, 0, 1) * .75)
    d = LABAREDA((P[s][:, 2] + .17) / .10, (P[s][:, 1] - .86) / .13)
    c, k = fogo(cor[s], d, np.clip((P[s][:, 1] - .73) / .26, 0, 1), .8)
    cor[s] = c
    emi[s] = c * (k * .20)[:, None]
    # dedos: a pele esquenta na ponta do indicador, de onde sai o tiro
    s = eh("pele_dedo")
    f = (P[s] - J["hand.R"]) @ F0
    k = np.clip((f - .185) / .055, 0, 1) * (nomes[s] == "dedo_indicador")
    cor[s] = mistura(cor[s], HEX("ff8a3a"), k * .85)
    emi[s] = (HEX("ff7a1f") * .55) * k[:, None]
    # rosto e barriga
    s = nomes == "rosto"
    cor[s] = rosto((P[s] - CENTRO) / CABECA + CENTRO, N[s], larga[s])
    s = nomes == "barriga"
    x, y = P[s][:, 0], P[s][:, 1]
    fr = P[s][:, 2] > 0
    cor[s] = mistura(cor[s], HEX("b0634c"), np.exp(-(x / .006) ** 2) * (y > 1.19) * fr * .35 + np.exp(-((x / .006) ** 2 + ((y - 1.198) / .011) ** 2)) * fr * .85)
    cor[s] = mistura(cor[s], HEX("c47c62"), np.exp(-((np.abs(x) - .052) / .011) ** 2) * fr * .35)
    # fogo líquido dos frascos, lentes e cristal acesos
    s = eh("fogo")
    d = np.sin(uvm[s][:, 0] * 70 + P[s][:, 1] * 60 + larga[s] * 9)
    c = mistura(np.tile(HEX("ff7a18"), (s.sum(), 1)), HEX("ffe98a"), np.clip(d * .7 + .2, 0, 1))
    c = mistura(c, HEX("d8400f"), np.clip(-d - .35, 0, 1) * .8)
    cor[s], emi[s] = c, c * .75
    s = eh("lente")
    k = np.clip(.5 + (P[s][:, 1] - 1.899) * 22 + larga[s], 0, 1)
    cor[s] = mistura(np.tile(HEX("d9601a"), (s.sum(), 1)), HEX("ffd268"), k)
    emi[s] = cor[s] * .30
    s = eh("cristal")
    emi[s] = cor[s] * .45

    img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)
