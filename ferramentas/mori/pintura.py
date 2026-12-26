"""Textura pintada do Mori: cada ponto é pintado com a posição 3D, a normal, a sombra de contato e as quinas.
Mesma técnica da Vesper e da Vorana (luz de cima, brilho na quina, pincelada larga), cores da folha dele.
A luz das velas também é pintada: tudo que está perto da vela, da lanterna e dos olhos ganha um banho quente (LUZES).
Onde mudar cor: PALETA (base, sombra, luz). Onde mudar os desenhos: fim de pintar()."""
import numpy as np
from scipy import ndimage
from modelo import J, CAVEIRA, OLHO, VELA, CHAMA_LANTERNA, PA, ESCUDO
from geometria import TAM

HEX = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
PALETA = {
    "placa": ("1e2e50", "0c1124", "43608f"), "caixao": ("1a2849", "0b1024", "395381"), "escuro": ("181b2c", "0b0c1a", "343b56"), "ferro": ("232432", "10111c", "4a4c62"),
    "prata": ("6c6e7c", "322e3c", "b8bac4"), "aco": ("8a8f9e", "3e3c4e", "dcdfe8"), "osso": ("cdb58c", "7c5a42", "f2e2bc"), "barba": ("807e8c", "444056", "bcb9c4"),
    "capa": ("1b2d72", "0c1338", "36529f"), "capa_dentro": ("111c48", "090e28", "24397a"), "couro": ("4e3226", "251716", "83583a"), "madeira": ("553626", "281814", "86603f"),
    "bronze": ("8a5430", "41241e", "d6964e"), "cera": ("e8bd76", "b86a2c", "ffe9b0"), "pavio": ("2a1c18", "140e0e", "553626"), "chama": ("ffc040", "ff7a1c", "fff4b0"), "olho": ("ffb52e", "ff7410", "fff3b4"),
    "vidro": ("ffb040", "e0661a", "ffe890"), "petala": ("d2bf9c", "8a6a54", "f2e6c8"), "estame": ("d09a38", "7c4c20", "f4cc6c"), "folha": ("4c5f28", "222e16", "80923e"), "talo": ("3e4d22", "1e2814", "687834"),
}
MATS = list(PALETA)
# (centro, alcance em metros, força): banho de luz pintado em volta de cada fogo
LUZES = [(VELA + (0, .06, 0), .44, .95), (CHAMA_LANTERNA + (0, 0, .02), .46, .85), (J["pa"] + (0, -PA["centro"], .05), .16, .35)]


def rasterizar(G):
    uv = G["uvpx"]
    mi = np.array([MATS.index(m) for m in G["mat"]])
    A = np.concatenate([G["pos"], G["nor"], G["ao"][:, None], G["borda"][:, None], G["uv"][:, :2]], 1).astype(np.float32)
    B = np.zeros((TAM, TAM, A.shape[1]), np.float32)
    ID, PC = -np.ones((TAM, TAM), np.int16), -np.ones((TAM, TAM), np.int16)
    for t in G["idx"]:
        if G["copia"][G["peca"][t[0]]]:
            continue            # espelhadas e flores repetidas usam a mesma ilha: só a peça original pinta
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


def risco(x, y, pts):
    """distância de cada ponto (x, y) até a linha quebrada pts, e quanto da linha já passou (0 a 1)."""
    P = np.array(pts, float)
    m, onde = np.full(len(x), 9.0), np.zeros(len(x))
    for i in range(len(P) - 1):
        d = P[i + 1] - P[i]
        k = np.clip(((x - P[i, 0]) * d[0] + (y - P[i, 1]) * d[1]) / (d @ d), 0, 1)
        r = np.hypot(x - P[i, 0] - d[0] * k, y - P[i, 1] - d[1] * k)
        onde = np.where(r < m, (i + k) / (len(P) - 1), onde)
        m = np.minimum(m, r)
    return m, onde


# rachaduras em brasa da lâmina: x e y em metros a partir do meio da lâmina
RACHAS = [[(.0, .07), (-.03, .15), (-.02, .21), (-.055, .29)], [(-.03, .15), (-.09, .19), (-.12, .26)], [(.03, .06), (.07, .13), (.06, .19), (.11, .28)], [(.07, .13), (.14, .15), (.19, .20)],
          [(-.08, .02), (-.14, .05), (-.20, .03)], [(-.14, .05), (-.17, .11)], [(.08, -.02), (.13, -.06), (.19, -.05)], [(.13, -.06), (.15, -.14), (.12, -.20)], [(-.05, -.08), (-.10, -.14), (-.09, -.22)], [(-.10, -.14), (-.17, -.15)],
          [(.02, -.10), (.05, -.19), (.02, -.27)]]
# costuras da barriga: ângulo em graus (0 = frente, + = lado da vela) e altura
COSTURAS = [[(-8, 1.36), (-26, 1.30), (-44, 1.20), (-60, 1.08)], [(12, 1.38), (32, 1.33), (52, 1.22), (70, 1.14)], [(150, 1.55), (165, 1.40), (190, 1.30)]]


def _cortes(cor, p, n, quantos=150):
    """cortes de lâmina na chapa: sulco escuro com a beira de baixo em metal vivo (medidas em metros)"""
    sorte = np.random.default_rng(7)
    for i in sorte.integers(0, len(p), quantos):
        t = np.cross(n[i], sorte.normal(size=3) * (1, .5, 1))
        t /= max(np.linalg.norm(t), 1e-6)
        lado = np.cross(n[i], t)
        lado *= -1 if lado[1] > 0 else 1                                  # a beira clara fica embaixo
        meia, grossa = sorte.uniform(.05, .17), sorte.uniform(.008, .018)
        v = p - p[i]
        perto = (np.abs(v @ n[i]) < .05) & (n @ n[i] > .5)
        c, d = v[perto] @ t, v[perto] @ lado
        fino = grossa * np.clip(1 - (c / meia) ** 2, 0, 1)
        d = d + .10 * c * c / meia
        cor[perto] = mistura(cor[perto], HEX("0c0e16"), np.clip((fino - np.abs(d)) / .002, 0, 1) * .85)
        cor[perto] = mistura(cor[perto], HEX("a4abb4"), np.clip((fino * .8 - np.abs(d - fino * 1.5)) / .002, 0, 1) * .80)
    return cor


def pintar(G):
    B, ID, PC = rasterizar(G)
    m = ID >= 0
    P, N = B[m][:, :3].astype(float), B[m][:, 3:6].astype(float)
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, uvm, id_ = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), B[m][:, 8:10], ID[m]
    nomes = G["nomes"][PC[m]].astype(str)
    eh = lambda *n: np.isin(id_, [MATS.index(x) for x in n])
    peca = lambda *n: np.any([np.char.startswith(nomes, x) for x in n], axis=0)
    r1, r2 = Ruido(3), Ruido(11)
    larga = r1(P, 5.0) * .6 + r1(P, 11.0) * .4 - .5
    pinc = r2(P * np.array([1, .35, 1]), 44.0) - .5
    fina = r2(P * np.array([.5, 1, .5]), 90.0) - .5
    cor, emi = np.zeros((len(P), 3)), np.zeros((len(P), 3))
    for k, nome in enumerate(MATS):
        s = id_ == k
        if not s.any():
            continue
        base, esc, luz = (np.tile(HEX(h), (s.sum(), 1)) for h in PALETA[nome])
        v = .54 + .30 * N[s][:, 1] + .08 * N[s][:, 2] + .24 * larga[s] + .12 * pinc[s] + .75 * (ao[s] - .80)
        c = np.where((v < .5)[:, None], mistura(esc, base, v * 2), mistura(base, luz, (v - .5) * 1.5))
        quina = .35 if nome in ("osso", "barba", "petala", "cera") else .22 if nome in ("placa", "caixao") else .80
        c = mistura(c, luz, np.clip(bo[s] * 1.2 - .14 + pinc[s] * .35, 0, quina))
        cor[s] = mistura(c, esc, np.clip(-bo[s] * 1.1, 0, .5))

    # chapa azul: reflexo largo em cima, pincelada torta, arranhão claro e ferrugem subindo de baixo
    s = eh("placa", "caixao")
    f = np.exp(-((N[s][:, 1] - .50 - larga[s] * .5) / .20) ** 2)
    cor[s] = mistura(cor[s], HEX("5a7db8"), f * .34)
    dobra = np.sin((P[s][:, 0] * .6 + P[s][:, 1] + P[s][:, 2] * .4) * 38 + larga[s] * 14) * .5 + pinc[s]
    cor[s] = mistura(cor[s], HEX("0d1530"), np.clip(dobra - .32, 0, 1) * .20)
    cor[s] = mistura(cor[s], HEX("3e5c94"), np.clip(-dobra - .42, 0, 1) * .16)
    cor[s] = mistura(cor[s], HEX("7e9cc8"), np.clip((fina[s] - .36) * 9, 0, 1) * np.clip(larga[s] * 6, 0, 1) * .55)
    cor[s] = mistura(cor[s], HEX("5a3426"), np.clip(-N[s][:, 1] * .9 - .02 + larga[s] * 1.3 + pinc[s] * .5, 0, 1) * .34)
    # mossas e arranhões largos: mancha funda com a beira de baixo clara, risco cruzado de lâmina
    d1, d2 = r1(P[s], 9.0), r1(P[s] + np.array([0, .014, 0]), 9.0)
    cor[s] = mistura(cor[s], HEX("0a1026"), np.clip((d1 - .66) * 9, 0, 1) * .55)
    cor[s] = mistura(cor[s], HEX("7c9ccc"), np.clip((d1 - d2 - .035) * 14, 0, 1) * np.clip((d1 - .50) * 6, 0, 1) * .60)
    Q = P[s] @ np.array([[.8, .6, 0], [-.6, .8, 0], [.2, .1, 1.0]]).T
    ar = r2(Q * np.array([9.0, 90.0, 60.0]), 1.0)
    cor[s] = mistura(cor[s], HEX("93b0da"), np.clip((ar - .83) * 14, 0, 1) * .55)
    cor[s] = mistura(cor[s], HEX("080c1e"), np.clip((r2(Q * np.array([9.0, 90.0, 60.0]) + .22, 1.0) - .85) * 14, 0, 1) * .5)
    # emendas das ombreiras: dois arcos marcados que acompanham o domo
    s = peca("ombreira") & ~peca("ombreira_aba") & eh("placa")
    alt = uvm[s][:, 0] + larga[s] * .012
    for u0 in (.22, .39):
        cor[s] = mistura(cor[s], HEX("080c1e"), np.clip((.0065 - np.abs(alt - u0)) / .003, 0, 1) * .9)
        cor[s] = mistura(cor[s], HEX("6c8cc0"), np.exp(-((alt - u0 - .014) / .006) ** 2) * .55)
    s = eh("placa", "caixao")
    cor[s] = mistura(cor[s], HEX("6a3c28"), np.clip(bo[s] * -1.4 + .1 + pinc[s] * .8, 0, 1) * .55)
    # prata gasta: faixa de reflexo, lascas escuras, fundo quente
    s = eh("prata", "aco")
    f = np.exp(-((N[s][:, 1] - .30 - larga[s] * .7) / .24) ** 2)
    cor[s] = mistura(cor[s], HEX("e2e4ec"), f * .30)
    cor[s] = mistura(cor[s], HEX("3c3848"), np.clip((pinc[s] - .16) * 5, 0, 1) * .38)
    cor[s] = mistura(cor[s], HEX("6a4230"), np.clip(-N[s][:, 1] * 1.1 - .10 + larga[s] * .6, 0, .55))
    # madeira e couro: veio ao longo do cabo, tira cruzada
    s = eh("madeira")
    ve = np.sin(uvm[s][:, 0] * 210 + larga[s] * 12) * .5 + pinc[s] * .8
    cor[s] = mistura(cor[s], HEX("33201c"), np.clip(ve - .20, 0, 1) * .60)
    s = eh("couro") & peca("pa_")
    ve = np.sin((P[s][:, 1] + .5 * np.arctan2(P[s][:, 0] - J["pa"][0], P[s][:, 2] - J["pa"][2]) * .03) * 190)
    cor[s] = mistura(cor[s], HEX("2c1a1a"), np.clip(ve - .45, 0, 1) * .85)
    # barba: fios pintados ao longo da mecha, raiz escura
    s = eh("barba")
    fio = np.sin(uvm[s][:, 0] * 150 + larga[s] * 8) * .55 + np.sin(uvm[s][:, 0] * 71 + 1 + larga[s] * 4) * .45
    cor[s] = mistura(cor[s], HEX("413d54"), np.clip(fio - .22, 0, 1) * .75)
    cor[s] = mistura(cor[s], HEX("ccc8d2"), np.clip(-fio - .30, 0, 1) * .70)
    cor[s] = mistura(cor[s], HEX("8a6248"), np.clip((.96 - P[s][:, 1]) / .20, 0, 1) * .40)
    # capa: dobras largas de cima para baixo e barra mais escura
    s = eh("capa", "capa_dentro")
    a = np.where(peca("capa")[s], P[s][:, 0] * 15 / .76, P[s][:, 0] * 40)
    d = np.sin(a * 1.6 + larga[s] * 5 + P[s][:, 1] * 1.5)
    cor[s] = mistura(cor[s], HEX("0a102e"), np.clip(d - .05, 0, 1) * .62)
    cor[s] = mistura(cor[s], HEX("3f5cae"), np.clip(-d - .40, 0, 1) * .62)
    cor[s] = mistura(cor[s], HEX("0a0f28"), np.clip((.62 - P[s][:, 1]) / .6, 0, 1) * .45)
    cor[s] = mistura(cor[s], HEX("5c3a30"), np.clip((.40 - P[s][:, 1]) / .3 + larga[s] * 1.4 + pinc[s], 0, 1) * .22)
    # pétalas: nervura no meio, miolo esverdeado; folha com nervura clara
    s = eh("petala")
    cor[s] = mistura(cor[s], HEX("f4e8cc"), np.clip(N[s][:, 1] * .5 + larga[s], 0, .5))
    s = eh("petala") & peca("flor_lirio", "cx_flor", "pa_flor")
    nv = np.abs(np.sin(uvm[s][:, 0] * 9))
    cor[s] = mistura(cor[s], HEX("96785c"), np.clip(.20 - nv, 0, 1) * 1.6)
    s = eh("petala")
    cor[s] = mistura(cor[s], HEX("8c8a4a"), np.clip(.62 - ao[s], 0, 1) * 1.6)
    cor[s] = mistura(cor[s], HEX("b0906c"), np.clip(.92 - ao[s] + pinc[s] * .2, 0, 1) * .9)

    # costuras da barriga: risco fundo, linha cruzada em cima
    s = peca("barriga")
    ang = np.degrees(np.arctan2(P[s][:, 0], P[s][:, 2]))
    ang = np.where(ang < -100, ang + 360, ang)
    for c_ in COSTURAS:
        q = [(a * .0095, y) for a, y in c_]
        d, t = risco(ang * .0095, P[s][:, 1], q)
        d = d + larga[s] * .006
        cor[s] = mistura(cor[s], HEX("5474ac"), np.exp(-((d - .016) / .006) ** 2) * .5)
        cor[s] = mistura(cor[s], HEX("070a18"), np.clip((.009 - d) / .004, 0, 1))
        ponto = np.abs(((t * 13) % 1) - .5) < .11
        cor[s] = mistura(cor[s], HEX("c4a888"), np.clip((.024 - d) / .004, 0, 1) * ponto * (t > .02) * (t < .98))
    # emenda das duas metades da barriga e rebites na altura do peito
    y = P[s][:, 1]
    cor[s] = mistura(cor[s], HEX("5c3626"), np.clip((1.16 - y) / .20 + larga[s] * .9, 0, 1) * np.clip(P[s][:, 2] * 4, 0, 1) * .42)

    # tampa do caixão: tábuas compridas e filete de dentro
    s = peca("cx_tampa") & eh("caixao")
    x, y = (P[s][:, 0] - J["escudo"][0]) / ESCUDO["meia_l"], (P[s][:, 1] - J["escudo"][1]) / ESCUDO["meia_h"]
    for x0 in (-.50, -.17, .17, .50):
        d = np.abs(x - x0 * (1 - .25 * np.clip(-y, 0, 1)) + larga[s] * .03)
        cor[s] = mistura(cor[s], HEX("070b1c"), np.clip((.020 - d) / .012, 0, 1) * .9)
        cor[s] = mistura(cor[s], HEX("4e6ea8"), np.exp(-((d - .035) / .012) ** 2) * .45)
    ve = np.sin(x * 60 + larga[s] * 10 + np.sin(y * 7) * 1.2) * .5 + pinc[s]
    cor[s] = mistura(cor[s], HEX("0c1430"), np.clip(ve - .30, 0, 1) * .45)
    cor[s] = mistura(cor[s], HEX("5c3626"), np.clip(-y - .35 + larga[s] * 1.6 + pinc[s] * .6, 0, 1) * .38)

    # lâmina da pá: ferro rachado com brasa por dentro
    s = peca("pa_lamina") & eh("ferro")
    x, y = P[s][:, 0] - J["pa"][0], P[s][:, 1] - (J["pa"][1] - PA["centro"])
    jit = larga[s] * .022 + fina[s] * .010
    d = np.min([risco(x + jit, y - jit, q)[0] for q in RACHAS], axis=0)
    frag = np.sin(x * 60 + larga[s] * 16) * np.sin(y * 52 + larga[s] * 13)
    cor[s] = mistura(cor[s], HEX("1a1b2c"), np.clip(np.abs(frag) * -9 + 1, 0, 1) * .5)
    quente = np.exp(-(d / .022) ** 2)
    cor[s] = mistura(cor[s], HEX("d8641c"), quente * .55)
    cor[s] = mistura(cor[s], HEX("ffb23a"), np.clip((.0085 - d) / .004, 0, 1))
    cor[s] = mistura(cor[s], HEX("fff0a8"), np.clip((.0035 - d) / .003, 0, 1))
    emi[s] = HEX("ff8a24") * (quente * .30 + np.clip((.0085 - d) / .004, 0, 1) * .75)[:, None]

    # caveira: órbita funda com fogo lá dentro, nariz, rachadura e maçã do rosto quente
    s = nomes == "caveira"
    q = (P[s] - CAVEIRA)
    x, y, fr = q[:, 0], q[:, 1], np.clip(q[:, 2] / .04, 0, 1)
    ax = np.abs(x)
    d = np.hypot((ax - OLHO[0]) / .064, (y + .020 + .10 * (ax - OLHO[0])) / .064)
    cor[s] = mistura(cor[s], HEX("b48a62"), np.exp(-((d - 1.12) / .16) ** 2) * fr * .55)
    k = np.clip((1.06 - d) * 9, 0, 1) * fr
    fundo = mistura(np.tile(HEX("2c130e"), (len(d), 1)), HEX("b0480e"), np.clip(1.02 - d, 0, 1) * 1.1)
    fundo = mistura(fundo, HEX("ff9a24"), np.clip(.62 - d, 0, 1) * 2.0)
    cor[s] = cor[s] * (1 - k)[:, None] + fundo * k[:, None]
    emi[s] = fundo * (k * np.clip(1.0 - d, 0, 1) * 1.1)[:, None]
    d = np.maximum(ax / .019 - .1, 0) + np.abs(y + .092) / .030 + np.where(y > -.092, ax / .03, -.15 * (ax < .006))
    cor[s] = mistura(cor[s], HEX("3a1f18"), np.clip((1.05 - d) * 5, 0, 1) * fr)
    d, t = risco(x, y, [(.035, .235), (.055, .19), (.040, .15), (.070, .115), (.062, .085)])
    cor[s] = mistura(cor[s], HEX("6a4630"), np.clip((.0055 * (1.3 - t) - d) / .003, 0, 1) * fr * .85)
    cor[s] = mistura(cor[s], HEX("f6e8c8"), np.clip(N[s][:, 1] - .35 + larga[s], 0, 1) * .55)
    cor[s] = mistura(cor[s], HEX("a87c58"), np.clip((-y - .09) / .10, 0, 1) * .55)
    # alto da cabeça: é o que a câmera do jogo mais vê, então leva sutura, manchas de osso velho e têmpora funda
    alto = np.clip(N[s][:, 1] * 1.6 - .35, 0, 1)
    cor[s] = mistura(cor[s], HEX("a98a62"), np.clip(.35 + larga[s] * 3.0 + pinc[s] * 1.1, 0, 1) * (.25 + .45 * alto))
    zz = .012 * np.sign(np.sin(q[:, 2] * 150)) * np.abs(np.sin(q[:, 2] * 150)) ** .5
    sut = np.abs(x + zz * .6)
    zz = .010 * np.sin(x * 170)
    sut = np.minimum(sut, np.abs(q[:, 2] - .035 + zz))
    cor[s] = mistura(cor[s], HEX("5e4130"), np.clip((.0075 - sut) / .004, 0, 1) * alto * .85)
    for pts in ([(-.10, .10), (-.06, .05), (-.085, .00), (-.045, -.06)], [(-.06, .05), (-.02, .035)], [(.11, -.02), (.07, -.05), (.085, -.10)]):
        d, t = risco(x, q[:, 2], pts)
        cor[s] = mistura(cor[s], HEX("4a3024"), np.clip((.006 * (1.4 - t) - d) / .003, 0, 1) * alto * .9)
    cor[s] = mistura(cor[s], HEX("7a5a44"), np.exp(-((ax - .165) / .035) ** 2) * np.clip(1 - np.abs(y - .03) / .10, 0, 1) * .55)

    # acerto para a luz do jogo: o sol da arena bate de cima e clareia tudo que olha para o céu.
    # Sem isto o azul da folha vira azul-claro e a prata vira branco. (peso, puxa para)
    for nomes_, peso, tom in (("placa caixao", .66, "1a2440"), ("capa capa_dentro", .70, "141f4a"), ("prata aco", .74, "5a5650"), ("barba", .84, "6e6a70"), ("osso", .93, "a88a62")):
        s = eh(*nomes_.split())
        ceu = np.clip(N[s][:, 1], 0, 1)
        cor[s] = mistura(cor[s] * (1 - (1 - peso) * (.45 + .55 * ceu))[:, None], HEX(tom), .10 + .14 * ceu)

    # ferro velho: cinza quase neutro aqui, porque a luz da arena já devolve o azulado.
    # A quina mostra metal vivo lascado e os cortes são largos para ler de longe.
    s = eh("placa", "caixao")
    cinza = (cor[s] @ np.array([.3, .5, .2]))[:, None] * np.array([1.12, 1.17, 1.21]) * 1.38
    cor[s] = mistura(cor[s], cinza, np.full(s.sum(), .80))
    lasca = np.clip((bo[s] - np.percentile(bo[s], 93) + pinc[s] * .12) * 6, 0, 1)
    cor[s] = mistura(cor[s], HEX("8f959c"), lasca * .62)
    cor[s] = _cortes(cor[s], P[s], N[s])
    s = eh("prata", "aco")
    cor[s] = cor[s] * np.array([1.0, .98, .86])
    cor[s] = mistura(cor[s], HEX("34313a"), np.clip((larga[s] + pinc[s] * .7 - .10) * 4, 0, 1) * .45)
    s = eh("capa", "capa_dentro")
    cinza = (cor[s] @ np.array([.3, .5, .2]))[:, None] * np.array([1.0, 1.10, 1.55])
    cor[s] = mistura(cor[s], cinza, np.full(s.sum(), .66))

    # fogo: miolo claro, ponta laranja; vidro da lanterna com a vela desenhada por dentro
    for nome, c0, h in (("chama", VELA, .165), ("olho", OLHO - (0, .034, 0), .085)):
        s = eh(nome)
        t = np.clip((P[s][:, 1] - c0[1]) / h, 0, 1)
        c = mistura(np.tile(HEX("fff6c0"), (s.sum(), 1)), HEX("ffc648"), t * 1.5 - .25)
        c = mistura(c, HEX("ff8a1e"), t * 2 - 1.05)
        c = mistura(c, HEX("ffa030"), np.clip(.16 - t, 0, 1) * 4)
        cor[s], emi[s] = c, c * .95
    s = eh("vidro")
    a = np.arctan2(P[s][:, 0] - CHAMA_LANTERNA[0], P[s][:, 2] - CHAMA_LANTERNA[2])
    a = (a + np.pi / 3 * .5) % (np.pi / 3) - np.pi / 6
    t = (P[s][:, 1] - .70) / .145
    c = mistura(np.tile(HEX("ffb240"), (s.sum(), 1)), HEX("d85e14"), np.abs(t - .5) * 1.5 + np.abs(a) * .8 - .3)
    v = 1 - (a / .19) ** 2 - ((t - .20) / .30) ** 2
    c = mistura(c, HEX("fff0c4"), np.clip(v * 3, 0, 1) * (t < .45))
    v = 1 - (a / (.17 * np.clip(1.15 - t, .05, 1))) ** 2 - ((t - .64) / .27) ** 2
    c = mistura(c, HEX("fffce0"), np.clip(v * 3, 0, 1))
    cor[s], emi[s] = c, c * .85
    s = eh("cera")
    t = np.clip((P[s][:, 1] - 2.16) / .14, 0, 1)
    cor[s] = mistura(cor[s], HEX("ffc05a"), t * .55)
    cor[s] = mistura(cor[s], HEX("fff2be"), np.clip(P[s][:, 1] - 2.285, 0, 1) * 40)
    emi[s] = HEX("ff9a34") * (t ** 1.5 * .55)[:, None]

    # banho quente das velas: forte de perto, só no lado que olha para o fogo
    sem = eh("chama", "olho", "vidro")
    for c0, r, fo in LUZES:
        v = c0 - P
        d = np.linalg.norm(v, axis=1)
        lado = np.clip((N * v).sum(1) / np.maximum(d, 1e-6) * .7 + .35, 0, 1)
        k = np.clip(1 - d / r, 0, 1) ** 1.6 * lado * fo * ~sem
        lum = cor.mean(1)
        cor = mistura(cor, HEX("ffa844"), k * (.62 - .25 * lum))
        emi += HEX("ff8c2c") * (k * .30)[:, None]
    img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)
