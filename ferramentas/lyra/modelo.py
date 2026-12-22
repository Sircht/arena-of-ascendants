"""Corpo da Lyra, peça por peça, lido do sheet oficial (cabelo verde ondulado com flores, ombreiras de
penas, corpete branco, saia de painéis verde e creme, botas brancas e arco de madeira com vinhas).
Medidas em metros do jogo; 2,02 m com cabeça de 0,36 m, perto de 5,6 cabeças (Albion), igual à Vesper.
Onde mudar a proporção: JUNTAS (esqueleto) e os números de cada peça em montar()."""
import numpy as np
from boneco.malha import (v3, unit, X, Y, Z, loft, membro, tubo, bulbo, pena, painel, pano, espelhar, mecha, aro, gema, mao, suave)
from boneco.pano import Correntes
from boneco.rig import Boneco, espelha_juntas, quadro

MAO = 1.12                                   # tamanho da mão
_H = v3(.292, 1.045, .012)                   # punho direito em repouso
JUNTAS = espelha_juntas({
    "Root": (None, (0, 0, 0)),
    "hips": ("Root", (0, 1.06, 0)),
    "spine": ("hips", (0, 1.19, 0)),
    "chest": ("spine", (0, 1.34, 0)),
    "neck": ("chest", (0, 1.585, -.012)),
    "head": ("neck", (0, 1.665, -.004)),
    "ombreira.R": ("chest", (.182, 1.522, -.008)),
    "upper_arm.R": ("chest", (.182, 1.522, -.008)),
    "forearm.R": ("upper_arm.R", (.250, 1.275, -.018)),
    "hand.R": ("forearm.R", tuple(_H)),
    "dedos_1.R": ("hand.R", tuple(_H + v3(-.003, -.096, 0) * MAO)),
    "dedos_2.R": ("dedos_1.R", tuple(_H + v3(-.003, -.139, 0) * MAO)),
    "polegar.R": ("hand.R", tuple(_H + v3(-.012, -.040, .048) * MAO)),
    "punho.R": ("hand.R", tuple(_H + v3(-.040, -.062, 0) * MAO)),
    "thigh.R": ("hips", (.088, 1.02, 0)),
    "shin.R": ("thigh.R", (.098, .575, .014)),
    "foot.R": ("shin.R", (.104, .150, -.022)),
})
PUNHO = v3(*JUNTAS["punho.R"][1])
BRACO_ARCO = .165                             # distância do punho até a corda em repouso
JUNTAS["arco_cima"] = ("punho.R", tuple(PUNHO + (0, -.045, .20)))
JUNTAS["arco_baixo"] = ("punho.R", tuple(PUNHO + (0, -.045, -.20)))
JUNTAS["corda"] = ("punho.R", tuple(PUNHO + (0, BRACO_ARCO, 0)))
JUNTAS["flecha"] = ("Root", tuple(PUNHO + (0, BRACO_ARCO, 0)))

SAIAS = {"saia_F": 0, "saia_FR": 48, "saia_R": 98, "saia_FL": -48, "saia_L": -98}


def cintura(ang, extra=0.0, larg=(.158, .122)):
    a = np.radians(ang)
    return v3(np.sin(a) * (larg[0] + extra), 0, np.cos(a) * (larg[1] + extra))


for _n, _a in SAIAS.items():
    JUNTAS[_n] = ("hips", tuple(cintura(_a) + (0, 1.075, 0)))

# ---- cauda da saia: sete correntes de três ossos, do lado +X (62 graus) pelas costas até o lado -X
SAIA_ANG = np.linspace(62, 298, 7)
SAIA_T = np.linspace(0, 1, 4)


def saia_ponto(ang, t, fora=0.0):
    a = np.radians(ang)
    tras = max(0.0, -np.cos(a))
    d = v3(np.sin(a), 0, np.cos(a))
    return cintura(ang, .006 + fora) + d * (.27 + .08 * tras) * t ** 1.15 + v3(0, 1.075 - (.70 + .13 * tras) * t, 0)


# ---- cabelo comprido: cinco correntes de três ossos, da nuca à cintura
CAB_U = np.linspace(-1, 1, 5)
CAB_T = np.linspace(0, 1, 4)


def cabelo_ponto(u, t, fora=0.0):
    f = np.radians(84 * u)
    topo = v3(np.sin(f) * (.122 + fora), 1.86 - .03 * u * u, -.020 - (.118 + fora) * np.cos(f))
    barra = v3(.27 * u, 1.00 + .12 * u * u, -.275 - fora + .10 * u * u)
    q = topo + (barra - topo) * t
    q[2] = topo[2] + (barra[2] - topo[2]) * (t ** .9 + .10 * np.sin(np.pi * t))
    q[0] = topo[0] + (barra[0] - topo[0]) * t ** .85
    return q


def _corpo_caps(quadril=True):
    o = (0, 0, 0)
    c = [("hips", (0, .02, .0), "chest", o, .135), ("chest", o, "neck", (0, -.08, 0), .135), ("upper_arm.R", o, "upper_arm.L", o, .085), ("neck", (0, .02, 0), "head", (0, .12, 0), .10)]
    for l in "RL":
        c += [("upper_arm." + l, o, "forearm." + l, o, .055), ("forearm." + l, o, "hand." + l, o, .055)]
    return c


def _perna_caps():
    o, c = (0, 0, 0), [("hips", (0, -.02, 0), "hips", (0, .05, 0), .145)]
    for l in "RL":
        c += [("thigh." + l, o, "shin." + l, o, .105), ("shin." + l, o, "foot." + l, o, .085), ("foot." + l, o, "foot." + l, (0, -.10, .12), .06)]
    return c


SAIA = Correntes("skirt", [[saia_ponto(a, t) for t in SAIA_T] for a in SAIA_ANG], "hips", _perna_caps(), arrasto=2.3, forma=15.0, perfil=(0, 1.0, .5, .25), ondas=2.4)
CABELO = Correntes("hair", [[cabelo_ponto(u, t) for t in CAB_T] for u in CAB_U], "head", _corpo_caps(), arrasto=2.6, forma=9.0, perfil=(0, 1.0, .35, .10), ondas=2.0, folga=(.45, 1.25), acompanha=.88)
for _p in (SAIA, CABELO):
    _p.juntas(JUNTAS)


def _armar(R, T, p, S):
    """Corda, lâminas do arco e flecha seguem a mão que puxa. puxa: 0 solta, 1 na mão. flecha: 0 some, 1 aparece."""
    J = H.J
    P, G = T["punho.R"], R["punho.R"]
    rest = P + G @ (J["corda"] - J["punho.R"])
    k = p["puxa"]
    dedo = T["punho.L"] + R["punho.L"] @ v3(.004, -.012, 0)
    T["corda"], R["corda"] = rest + (dedo - rest) * k, G
    curva = np.clip(k * (np.linalg.norm(dedo - rest)) * 26, -3, 13)     # as pontas cedem quando puxa
    for b, s in (("arco_cima", 1), ("arco_baixo", -1)):
        a = np.radians(-curva * s)
        T[b] = P + G @ (J[b] - J["punho.R"])
        R[b] = G @ np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    alvo = P + G @ v3(0, 0, .022)
    d = T["corda"] - alvo
    T["flecha"] = T["corda"]
    R["flecha"] = quadro(d if np.linalg.norm(d) > .02 else G @ Y, G @ Z)
    S["flecha"] = float(np.clip(p["flecha"], .001, 1))


H = Boneco("Lyra", JUNTAS, (SAIA, CABELO), SAIAS, sola=(.045, .150, -.065, .185), ponta=(.62, .05), depois=_armar)
J = H.J
ARMA = ("arco", "corda", "flecha", "vinha", "folha_arco")


def troca_lado(b):
    if b.endswith(".R"):
        return b[:-1] + "L"
    if b.startswith("saia_") and b[-1] in "R":
        return b[:-1] + "L"
    for pref, n in (("skirt", 7), ("hair", 5)):
        if b.startswith(pref):
            c, j = b[len(pref):].split("_")
            return "%s%d_%s" % (pref, n + 1 - int(c), j)
    return b


def _peso_grade(pref, x, n, t, pai, solta=.10):
    """Pesos em grade de correntes: x = posição entre correntes (0 a n-1), t = 0 a 1 ao longo do pano."""
    c0 = min(n - 2, int(np.clip(x, 0, n - 1)))
    fu = np.clip(x, 0, n - 1) - c0
    g = np.interp(t, (.0, .17, .5, .83, 1), (0, 0, 1, 2, 2))
    g0 = min(1, int(g))
    fg, preso = g - g0, max(0.0, 1 - t / solta)
    o = {pai: preso}
    for c, wu in ((c0, 1 - fu), (c0 + 1, fu)):
        for j, wg in ((g0, 1 - fg), (g0 + 1, fg)):
            if wu * wg > .01:
                o["%s%d_%d" % (pref, c + 1, j + 1)] = wu * wg * (1 - preso)
    return {b: w for b, w in sorted(o.items(), key=lambda q: -q[1])[:4] if w > .004}


peso_saia = lambda ang, t: _peso_grade("skirt", (ang - SAIA_ANG[0]) / (SAIA_ANG[1] - SAIA_ANG[0]), 7, min(t, 1), "hips")
peso_cabelo = lambda u, t: _peso_grade("hair", (u + 1) * 2, 5, min(t, 1), "head", .06)


def montar():
    P = []

    def add(p, par=False):
        for q in (p if isinstance(p, list) else [p]):
            P.append(q)
            if par:
                P.append(espelhar(q, troca_lado))
        return p
    hips, chest, head = {"hips": 1}, {"chest": 1}, {"head": 1}

    # ------------------------------------------------------------ tronco: calção, corpete branco, busto verde, colo
    T = [(.945, .120, .100, -.004), (1.00, .158, .122, -.006), (1.06, .152, .116, -.004), (1.13, .126, .097, 0), (1.205, .110, .086, .002), (1.285, .124, .096, .003),
         (1.365, .146, .110, .004), (1.43, .156, .110, .002), (1.475, .162, .100, -.003), (1.515, .158, .084, -.008), (1.553, .110, .066, -.012), (1.585, .056, .052, -.012), (1.61, .046, .047, -.010)]
    w = [hips, hips, hips, {"hips": .6, "spine": .4}, {"spine": 1}, {"spine": .6, "chest": .4}] + [chest] * 7
    add(loft("tronco", [(v3(0, y, cz), X * rx, Z * rz) for y, rx, rz, cz in T], n_seg=16, mats=["calcao"] * 2 + ["branco"] * 4 + ["verde"] * 2 + ["pele"] * 4, pesos=w, expo=2.35))
    ys = [r[0] for r in T]

    def frente(x, y, h=0.0):
        rx, rz, cz = (np.interp(y, ys, [r[i] for r in T]) for i in (1, 2, 3))
        c = min(.97, abs(x) / rx)
        z = (1 - c ** 2.35) ** (1 / 2.35)
        return v3(x, y, cz + z * rz) + unit(v3(np.sign(x) * c ** 1.35 / rx, 0, z ** 1.35 / rz)) * h
    add(bulbo("busto", (.066, 1.410, .070), (.070, .062, .060), n_seg=10, n_an=6, mats="verde", pesos=chest), True)
    volta = lambda y, e, tomba=0: (v3(0, y, np.interp(y, ys, [r[3] for r in T])), X * (np.interp(y, ys, [r[1] for r in T]) + e) + Y * tomba, Z * (np.interp(y, ys, [r[2] for r in T]) + e), 2.35)
    add(loft("friso_busto", [volta(1.352, .002), volta(1.354, .010), volta(1.366, .011), volta(1.368, .002)], n_seg=16, mats="ouro", pesos=chest, tampa=(False, False)))
    # bico de ouro com gema entre o busto, tiras do pescoço
    add(painel("bico_busto", [(0, 1), (.55, .55), (1, .75), (.6, -.1), (0, -1.2), (-.6, -.1), (-1, .75), (-.55, .55)], lambda u, v_, h: v3(u * .050, 1.372 + v_ * .046, .121 - .020 * u * u + h + .006 * v_),
               mats=("ouro", "ouro"), pesos=chest, moldura=.3, relevo=.006, fundo=.03, pico=.010))
    add(gema("gema_busto", v3(0, 1.372, .126), X * .020, Y * .028, .016, pesos=chest))
    add(tubo("tira_colo", [v3(.026, 1.598, .046), v3(.050, 1.545, .070), v3(.078, 1.495, .092), v3(.088, 1.455, .112)], (.010, .011, .011, .010), n_seg=6, achata=(1.3, .6), mats="verde_escuro", pesos=chest), True)
    add(tubo("tira_costas", [v3(.020, 1.605, -.060), v3(.060, 1.555, -.078), v3(.105, 1.490, -.098), v3(.120, 1.440, -.092)], (.010, .012, .012, .010), n_seg=6, achata=(1.3, .6), mats="verde_escuro", pesos=chest), True)
    for i, y in enumerate((1.30, 1.235, 1.17)):
        add(bulbo("botao%d" % i, frente(.052 - .006 * i, y, .003), (.0085, .0085, .007), n_seg=6, n_an=3, mats="ouro", pesos={"spine": .7, "chest": .3} if y > 1.25 else {"spine": 1}), True)

    # ------------------------------------------------------------ cinto duplo de couro com gema
    for i, (y0, tomba, e) in enumerate(((1.095, .014, .010), (1.068, -.022, .016))):
        an = [(v3(0, y0 + dy, -.002), X * (.143 + e * q + .008 * i) + Y * tomba, Z * (.110 + e * q + .007 * i), 2.35) for dy, q in ((-.021, .1), (-.018, 1), (.018, 1), (.021, .1))]
        add(loft("cinto%d" % i, an, n_seg=18, mats="couro", pesos=hips if i else {"hips": .8, "spine": .2}, tampa=(False, False)))
    c = v3(0, 1.078, .133)
    add(painel("fivela", [(0, 1), (.38, .38), (1, 0), (.38, -.38), (0, -1), (-.38, -.38), (-1, 0), (-.38, .38)], lambda u, v_, h: c + v3(u * .056, v_ * .056, h - .012 * abs(u)), mats=("ouro", "ouro"), pesos=hips, moldura=.35, relevo=.008, fundo=.02, pico=.008))
    add(gema("gema_cinto", c + Z * .008, X * .024, Y * .030, .016, pesos=hips))

    # ------------------------------------------------------------ saiote: penas brancas em duas fileiras, aba bordada na frente
    rng = np.random.default_rng(4)
    for fila, (n, a0, a1, l0, l1, lg, dr) in enumerate(((7, 26, 128, .25, .40, .036, .012), (6, 30, 118, .16, .27, .034, .030))):
        for i in range(n):
            t = i / (n - 1)
            a = a0 + (a1 - a0) * t
            comp = (l0 + (l1 - l0) * t) * (1 + rng.uniform(-.06, .06))
            b = cintura(a, dr) + v3(0, 1.068 - .008 * fila, 0)
            d = unit(v3(np.sin(np.radians(a + 8)), 0, np.cos(np.radians(a + 8))))
            pt = b + d * (.055 + .035 * t) * comp / .3 + v3(0, -comp, 0)
            k = "saia_FR" if a < 72 else "saia_R"
            add(pena("pena_saia%d_%d" % (fila, i), b, pt, lg, d + Y * .25, curva=.02, mats="pena" if (i + fila) % 3 else "pena_verde", pesos={k: 1} if abs(a - 72) > 12 else {"saia_FR": .5, "saia_R": .5}), True)

    def aba(u, v_, h, s=1.0, dr=.030, comp=.33, ang=0, larg=17):
        t = (1 - v_) / 2
        return cintura(ang + u * larg * (1 + .15 * t), dr + .06 * t + h) + v3(0, 1.070 - comp * t, 0)
    add(painel("aba_frente", [(-.95, 1), (0, 1), (.95, 1), (1.05, .1), (.95, -.42), (.40, -.80), (0, -1.12), (-.40, -.80), (-.95, -.42), (-1.05, .1)], aba, mats=("verde_claro", "ouro"),
               pesos={"saia_F": 1}, moldura=.16, relevo=.008, fundo=.008, forro="forro"))
    add(painel("petala_frente", [(-.9, 1), (0, 1), (.9, 1), (1.0, .2), (.75, -.4), (.15, -1.1), (-.55, -.55), (-1.0, .1)], lambda u, v_, h: aba(u, v_, h, dr=.020, comp=.30, ang=31, larg=17), mats=("verde", "ouro"),
               pesos={"saia_FR": .75, "saia_F": .25}, moldura=.15, relevo=.007, fundo=.008, forro="forro"), True)

    # ------------------------------------------------------------ cauda: painéis em ponta, verde por cima e creme por baixo
    def folha(nome, ang, meia, comp, k, dr, mats, tomba=0.0, nu=9, nv=9):
        us, vs = np.linspace(-1, 1, nu), np.linspace(0, 1, nv)
        A, Tt, G = np.zeros((nu, nv)), np.zeros((nu, nv)), np.zeros((nu, nv, 3))
        for i, u in enumerate(us):
            for j, q in enumerate(vs):
                t = q * comp * (1 - k * abs(u - tomba) ** 1.35 * q ** 1.6)
                a = ang + u * meia * (1 - .22 * q ** 2)
                A[i, j], Tt[i, j] = a, t
                G[i, j] = saia_ponto(a, t, dr + .012 * np.cos(u * np.pi * 2) * min(1, t * 2))
        return pano(nome, G[::-1], .007, mats, lambda i, j: peso_saia(A[nu - 1 - i, j], Tt[nu - 1 - i, j]))
    add(folha("cauda_creme", 157, 24, .97, .42, .000, ("creme", "forro")), True)
    add(folha("cauda_creme", 108, 24, 1.02, .46, .002, ("creme", "forro"), -.2), True)
    add(folha("cauda_creme", 74, 14, .74, .50, .012, ("creme", "forro"), .2), True)
    add(folha("cauda_verde", 133, 24, .94, .42, .018, ("saia", "forro")), True)
    add(folha("cauda_verde", 88, 21, .86, .50, .024, ("saia", "forro"), -.15), True)
    add(folha("cauda_centro", 180, 27, 1.0, .30, .034, ("saia_centro", "forro"), nu=11))
    # fita e gema douradas no meio das costas
    add(loft("fita_costas", [(saia_ponto(180, t, .050), X * q, Z * .006, 4) for t, q in ((0, .022), (.10, .024), (.22, .026), (.36, .020), (.40, .004))], n_seg=6, mats="ouro", pesos=[peso_saia(180, t) for t in (0, .1, .22, .36, .4)]))
    q = saia_ponto(180, .40, .054)
    add(gema("gema_cauda", q, X * -.026, Y * .040, .014, mats="gema", pesos=peso_saia(180, .40)))

    # ------------------------------------------------------------ pernas (lado +X, espelhadas)
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    th, sh = {"thigh.R": 1}, {"shin.R": 1}
    pw = [{"hips": .75, "thigh.R": .25}, {"hips": .25, "thigh.R": .75}, th, th, th, th, {"thigh.R": .85, "shin.R": .15}, {"thigh.R": .4, "shin.R": .6}]
    add(membro("coxa", q + (.002, .02, 0), k - (0, .025, 0), [(0, .078, .090), (.12, .083, .096), (.28, .082, .094), (.42, .078, .089), (.43, .080, .091), (.66, .070, .079), (.86, .059, .066), (1, .053, .058)],
               n_seg=12, mats=["calcao", "pele", "pele", "meia", "meia", "meia", "meia"], pesos=pw), True)
    add(membro("meia_barra", q + (.002, .02, 0), k - (0, .025, 0), [(.405, .078, .090), (.41, .086, .098), (.455, .085, .096), (.46, .076, .087)], n_seg=12, mats="ouro", pesos=th, tampa=(False, False)), True)
    cx = q + (k - q) * .46

    def ponta_meia(u, v_, h):
        return cx + v3(u * .040, v_ * .075, .086 - .30 * (u * .040) ** 2 / .09 - abs(u) * .010 + v_ * .010 + h)
    add(painel("meia_ponta", [(0, 1), (.7, .25), (1, -.35), (.45, -.30), (0, -.9), (-.45, -.30), (-1, -.35), (-.7, .25)], ponta_meia, mats=("verde_claro", "ouro"), pesos=th, moldura=.30, relevo=.006, fundo=.022, pico=.008), True)
    add(membro("canela", k + (0, .025, 0), ft + (0, .02, 0), [(0, .054, .059), (.16, .058, .066, 0, -.004), (.38, .056, .068, 0, -.010), (.68, .042, .050, 0, -.006), (1, .036, .042)],
               n_seg=10, mats="meia", pesos=[{"thigh.R": .35, "shin.R": .65}] + [sh] * 4), True)
    # joelheira em bico e greva branca com beirada dourada
    add(painel("joelheira", [(0, 1.15), (.55, .45), (1, .10), (.62, -.55), (0, -1.0), (-.62, -.55), (-1, .10), (-.55, .45)], lambda u, v_, h: k + v3(u * .056, .030 + v_ * .100, .066 - abs(u) * .030 - max(0, v_) * .012 + h),
               mats=("placa", "ouro"), pesos={"shin.R": .6, "thigh.R": .4}, moldura=.18, relevo=.008, fundo=.028, pico=.034), True)

    def greva(u, v_, h):
        t = .52 - .42 * v_
        c = k + (ft - k) * t
        r = np.interp(t, (0, .3, .6, 1), (.062, .066, .056, .048))
        a = np.radians(u * 78)
        return c + v3(np.sin(a) * (r + h), 0, np.cos(a) * (r + h) - .006)
    add(painel("greva", [(0, .82), (.6, .98), (1, .55), (.92, -.2), (.80, -.85), (0, -1.12), (-.80, -.85), (-.92, -.2), (-1, .55), (-.6, .98)], greva, mats=("placa", "ouro"), pesos=sh, moldura=.13, relevo=.007, fundo=.012, pico=.012), True)
    # bota de salto: peito do pé alto, bico dourado e tornozeleira
    ps = {"foot.R": 1}
    add(membro("tornozelo", ft + (0, .070, .003), ft + (0, -.050, .004), [(0, .040, .046), (.02, .050, .056), (.25, .049, .055), (.27, .042, .050), (1, .042, .056)], n_seg=10, mats=["ouro", "ouro", "ouro", "placa"], pesos=[{"shin.R": .7, "foot.R": .3}] * 4 + [ps]), True)
    fx = ft[0]
    an = [(v3(fx, cy, ft[2] + z), X * rx, v3(0, ry, ry * inc), 2.5) for z, cy, rx, ry, inc in ((-.060, .108, .026, .040, 0), (-.045, .108, .038, .056, .1), (-.005, .104, .044, .062, .25), (.045, .076, .045, .050, .4), (.095, .045, .047, .038, .35), (.140, .030, .044, .029, .2), (.180, .020, .026, .019, 0), (.200, .014, .006, .008, 0))]
    add(loft("bota", an, n_seg=12, mats=["placa"] * 4 + ["ouro", "ouro", "ouro"], pesos=ps), True)
    add(tubo("salto", [v3(fx, .088, ft[2] - .046), v3(fx, .045, ft[2] - .052), v3(fx, .0, ft[2] - .058)], (.024, .013, .011), n_seg=6, cima=(0, 0, 1), mats="ouro", pesos=ps), True)
    add(tubo("tira_bota", [v3(fx - .044, .108, ft[2] + .020), v3(fx - .012, .122, ft[2] + .058), v3(fx + .030, .098, ft[2] + .064), v3(fx + .046, .066, ft[2] + .052)], (.009,) * 4, n_seg=5, mats="ouro", pesos=ps), True)

    # ------------------------------------------------------------ braços
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    up, fo = {"upper_arm.R": 1}, {"forearm.R": 1}
    add(membro("braco", ua + (-.022, .010, 0), fa + unit(ha - fa) * .03, [(0, .046, .050), (.14, .052, .056), (.40, .045, .050), (.72, .040, .043), (.92, .037, .040), (1, .036, .040)], n_seg=10, mats="pele",
               pesos=[{"chest": .55, "upper_arm.R": .45}, {"chest": .1, "upper_arm.R": .9}, up, up, {"upper_arm.R": .5, "forearm.R": .5}, fo]), True)
    add(membro("faixa_braco", ua, fa, [(.50, .044, .048), (.505, .052, .056), (.545, .052, .056), (.55, .047, .051), (.70, .046, .050), (.705, .051, .055), (.735, .050, .054), (.74, .041, .044)], n_seg=10,
               mats=["ouro"] * 3 + ["verde"] + ["ouro"] * 3, pesos=up, tampa=(False, False)), True)
    add(membro("antebraco", fa, ha, [(0, .037, .041), (.25, .043, .047), (.65, .037, .040), (1, .029, .032)], n_seg=10, mats="luva", pesos=fo), True)
    add(membro("bracelete", fa, ha, [(.14, .042, .046), (.15, .055, .060), (.22, .055, .059), (.24, .050, .054), (.72, .042, .046), (.74, .047, .051), (.88, .043, .047), (.89, .032, .035)], n_seg=10,
               mats=["ouro"] * 3 + ["verde"] + ["ouro"] * 3, pesos=fo, tampa=(False, False)), True)
    lado = unit(X - unit(ha - fa) * unit(ha - fa)[0])
    tras = np.cross(unit(ha - fa), lado)

    def placa(u, v_, h):
        t = .44 - .52 * v_
        return fa + (ha - fa) * t + tras * u * .044 + lado * (.054 - .014 * u * u + .020 * max(0, v_) ** 2 - .010 * max(0, -v_) + h)
    add(painel("bracelete_placa", [(0, 1.15), (.5, .55), (1, .30), (.80, -.40), (.45, -.85), (0, -1.0), (-.45, -.85), (-.80, -.40), (-1, .30), (-.5, .55)], placa, mats=("placa", "ouro"), pesos=fo, moldura=.24, relevo=.008, fundo=.018, pico=.012), True)
    add(gema("gema_braco", placa(0, .10, .010), tras * .017, unit(fa - ha) * .026, .012, pesos=fo), True)
    add(mao(ha, J["dedos_1.R"], J["dedos_2.R"], MAO, luva="luva", dedo="pele"), True)
    # ombreira de penas: três fileiras abrindo do pescoço para fora do ombro
    om = {"ombreira.R": 1}
    for fila, (n, l, r0, lg, sobe) in enumerate(((7, .185, .050, .034, -.02), (6, .150, .040, .032, .20), (4, .105, .028, .028, .45))):
        for i in range(n):
            a = np.radians(-72 + 144 * i / (n - 1))
            d = unit(v3(np.cos(a), 0, np.sin(a)) + Y * (sobe - .30 - .12 * abs(np.sin(a))))
            b = ua + v3(-.012, .034 + .008 * fila, 0) + d * r0 * .6
            add(pena("pena_ombro%d_%d" % (fila, i), b, b + d * l * (1 - .10 * abs(np.sin(a)) + rng.uniform(-.05, .05)), lg, Y + d * .2, curva=.030, mats="pena", pesos=om), True)
    add(bulbo("ombro_base", ua + (-.010, .034, 0), (.050, .026, .054), n_seg=8, n_an=4, mats="verde", pesos=om), True)
    add(gema("gema_ombro", ua + v3(-.004, .058, .014), X * .016, Z * -.020, .012, pesos=om), True)

    # ------------------------------------------------------------ gola verde com gema, pescoço
    nk = {"neck": 1}
    add(loft("pescoco", [(v3(0, y, z), X * r, Z * r * 1.03, 2) for y, r, z in ((1.57, .050, -.012), (1.62, .044, -.010), (1.70, .044, .002))], n_seg=10, mats="pele", pesos=[{"chest": .7, "neck": .3}, nk, {"neck": .3, "head": .7}]))
    add(loft("gola", [(v3(0, y, -.011), X * r, Z * r * 1.02, 2) for y, r in ((1.572, .058), (1.575, .066), (1.586, .063), (1.588, .058), (1.622, .054), (1.624, .059), (1.634, .058), (1.636, .046))], n_seg=14, mats=["ouro"] * 3 + ["verde_escuro"] + ["ouro"] * 3,
             pesos={"chest": .5, "neck": .5}, tampa=(False, False)))
    add(gema("gema_gola", v3(0, 1.586, .054), X * .020, Y * .026, .014, pesos={"chest": .6, "neck": .4}))

    # ------------------------------------------------------------ cabeça: rosto fino, queixo delicado, olhos pintados em pintura.py
    R_ = [(1.655, .026, .028, .060), (1.666, .046, .050, .045), (1.692, .073, .078, .028), (1.730, .094, .102, .014), (1.775, .105, .116, .006), (1.825, .109, .121, .002), (1.880, .104, .117, -.004), (1.925, .083, .094, -.010), (1.955, .040, .050, -.012)]
    add(loft("cabeca", [(v3(0, y, cz), X * rx, Z * rz, 2.25) for y, rx, rz, cz in R_], n_seg=20, mats="pele", pesos=head))
    add(loft("nariz", [(v3(0, 1.788, .114), X * .006, Y * .010, 2), (v3(0, 1.757, .1235), X * .0085, v3(0, .008, .004), 2), (v3(0, 1.747, .117), X * .008, Y * .005, 2)], n_seg=8, mats="pele", pesos=head))
    add(pena("orelha", v3(.100, 1.772, .000), v3(.176, 1.832, -.052), .022, v3(.35, 0, 1), curva=-.004, mats="pele", pesos=head), True)

    # ------------------------------------------------------------ cabelo
    topo = lambda c: c - v3(0, 1.80, -.02)
    add(loft("cabelo_capa", [(v3(0, y, cz), X * rx, Z * rz, 2.1) for y, rx, rz, cz in ((1.70, .100, .080, -.050), (1.76, .117, .100, -.042), (1.83, .123, .112, -.030), (1.89, .120, .116, -.022), (1.94, .100, .103, -.018), (1.975, .066, .072, -.014), (1.992, .024, .028, -.012))], n_seg=16, mats="cabelo", pesos=head))
    fr = lambda pts, l, e, nome, **kw: add(mecha(nome, pts, l, e, topo, mats="cabelo", pesos=head, **kw))
    # franja: repartida do lado, pontas desencontradas caindo até a sobrancelha
    for i, (x0, x1, y1, x2, y2, l) in enumerate(((.020, .010, 1.905, -.006, 1.815, .026), (.012, -.022, 1.905, -.044, 1.812, .028), (.004, -.052, 1.895, -.078, 1.800, .028), (-.006, -.080, 1.880, -.108, 1.760, .028),
                                                 (.026, .044, 1.905, .040, 1.822, .026), (.032, .072, 1.895, .082, 1.806, .028), (.036, .094, 1.875, .112, 1.765, .026))):
        zf = lambda x, y: .010 + np.sqrt(max(0.0, 1 - (x / .135) ** 2)) * np.interp(y, (1.76, 1.83, 1.90, 1.97), (.128, .133, .122, .070))
        fr([v3(x0, 1.985, .020), v3((x0 + x1) / 2, 1.962, .078), v3(x1, y1, zf(x1, y1)), v3(x2 * .97, (y1 + y2) / 2, zf(x2 * .97, (y1 + y2) / 2)), v3(x2, y2, zf(x2, y2))], l, .014, "cabelo_franja%d" % i, perfil=((0, .6), (.3, 1), (.65, .9), (1, .05)))
    # mechas que emolduram o rosto e caem na frente do ombro
    pm = lambda c, t: {"head": 1} if t < .45 else {"head": 1 - (t - .45) * 1.0, "chest": (t - .45) * 1.0}
    for s in (1, -1):
        for i, pts in enumerate((((.085, 1.945, .040), (.122, 1.860, .055), (.120, 1.760, .062), (.112, 1.660, .070), (.128, 1.560, .100), (.108, 1.450, .128), (.128, 1.370, .118)),
                                 ((.080, 1.940, .000), (.130, 1.850, .012), (.134, 1.740, .015), (.128, 1.640, .025), (.152, 1.550, .070), (.150, 1.470, .100)))):
            add(mecha("cabelo_lado%d" % i, [v3(x * s, y, z) for x, y, z in pts], .026 - .003 * i, .014, topo if i else (lambda c: v3(c[0] * .6, 0, 1)), n=13, mats="cabelo", pesos=pm))
        # meia trança: mecha torcida da têmpora até o laço
        an = suave([v3(.104 * s, 1.915, .045), v3(.122 * s, 1.898, -.030), v3(.100 * s, 1.884, -.098), v3(.046 * s, 1.872, -.134), v3(.0, 1.866, -.144)], 17)
        add(tubo("cabelo_tranca", an, [.017 + .006 * abs(np.sin(j * 1.35)) for j in range(17)], n_seg=6, cima=(0, 1, 0), mats="cabelo_claro", pesos=head))
    # massa comprida das costas: fundo contínuo e onze mechas onduladas por cima
    us, vs = np.linspace(-1, 1, 13), np.linspace(0, 1, 9)
    G = np.array([[cabelo_ponto(u, t * (.90 - .10 * abs(np.sin(u * 7))), -.010) for t in vs] for u in us])
    add(pano("cabelo_fundo", G, .012, ("cabelo_escuro", "cabelo_escuro"), lambda i, j: peso_cabelo(us[i], vs[j] * .9)))
    for i, u in enumerate(np.linspace(-1.0, 1.0, 11)):
        f = 2.1 * i
        L = 1.0 + .07 * np.sin(i * 2.4) + (.05 if i % 2 else -.02)
        pts, ts = [], np.linspace(0, 1, 9)
        for t in ts:
            uu = u * (1 + .25 * t * t) + .26 * np.sin(t * 8.5 + f) * t ** .7 / 1.4 + .14 * np.sin(f) * t ** 3
            pts.append(cabelo_ponto(np.clip(uu, -1.25, 1.25), t * L, .014 + .036 * np.cos(t * 8.5 + f) * t))
        add(mecha("cabelo_onda%d" % i, pts, .042, .021, lambda c: v3(c[0] * 1.1, .15, c[2] - .02), n=17, mats="cabelo" if i % 3 else "cabelo_claro",
                  pesos=lambda c, t, u=u, L=L: peso_cabelo(u, t * L), perfil=((0, .75), (.3, 1.0), (.6, 1.0), (.85, .66), (1, .03))))
    # laço dourado com duas pontas compridas
    lc = v3(0, 1.864, -.168)
    for s in (1, -1):
        add(pena("laco", lc, lc + v3(.082 * s, .034, -.018), .030, -Z, curva=.012, mats="fita", pesos=head))
        add(mecha("laco_ponta", [lc, lc + v3(.030 * s, -.060, -.022), lc + v3(.050 * s, -.150, -.050), lc + v3(.082 * s, -.250, -.070)], .020, .005, -Z, n=7, mats="fita", pesos=lambda c, t, s=s: peso_cabelo(.25 * s, t * .30), perfil=((0, .4), (.5, .9), (1, 1.0))))
    add(bulbo("laco_no", lc - Z * .006, (.018, .018, .014), n_seg=7, mats="fita", pesos=head))
    # flores brancas, folhas e penas douradas do lado do cabelo
    fc = v3(.112, 1.905, .066)
    fn = unit(v3(.72, .32, .62))
    fa_, fb = unit(np.cross(Y, fn)), None
    fb = np.cross(fn, fa_)
    for i, (dx, dy, r) in enumerate(((-.026, -.012, .033), (.028, -.010, .031), (.002, .036, .032))):
        c = fc + fa_ * dx + fb * dy + fn * .024
        for j in range(5):
            a = 2 * np.pi * j / 5 + i
            d = fa_ * np.cos(a) + fb * np.sin(a)
            add(pena("flor%d_%d" % (i, j), c, c + d * r + fn * .010, .0165, fn, curva=.008, mats="flor", pesos=head))
        add(bulbo("flor_miolo%d" % i, c + fn * .010, (.0085, .0085, .0085), n_seg=6, n_an=3, mats="miolo", pesos=head))
    for i, (a, l) in enumerate(((-30, .070), (-75, .062), (200, .066), (155, .060), (40, .055))):
        d = fa_ * np.cos(np.radians(a)) + fb * np.sin(np.radians(a))
        add(pena("folha%d" % i, fc + fn * .012, fc + d * l + fn * .014, .019, fn, curva=.010, mats="folha", pesos=head))
    for i, (a, l) in enumerate(((68, .125), (92, .145), (116, .120), (140, .095))):
        d = fa_ * np.cos(np.radians(a)) + fb * np.sin(np.radians(a))
        add(pena("pena_ouro%d" % i, fc, fc + d * l + fn * .010, .017, fn, curva=-.012, mats="ouro", pesos=head))

    # ------------------------------------------------------------ aljava no quadril, com folha dourada e flechas brancas
    qa, qb = v3(.196, 1.085, -.060), v3(.232, .800, -.120)
    al = {"hips": 1}
    add(membro("aljava", qb, qa, [(0, .036, .032), (.03, .044, .040), (.12, .046, .042), (.13, .042, .038), (.84, .050, .045), (.85, .056, .050), (.98, .057, .051), (1, .050, .044)], n_seg=10, mats=["ouro", "ouro", "ouro", "couro", "ouro", "ouro", "ouro"], pesos=al))
    ax = unit(qa - qb)
    n_ = unit(X - ax * ax[0])
    m_ = np.cross(ax, n_)
    for a, l in ((0, .115), (32, .080), (-32, .080)):
        d = ax * np.cos(np.radians(a)) + m_ * np.sin(np.radians(a))
        b = (qa + qb) / 2 + n_ * .044 - ax * .06
        add(pena("aljava_folha", b, b + d * l, .013, n_, curva=-.002, mats="ouro", pesos=al))
    for i, (dx, dz, h) in enumerate(((.012, .014, .10), (-.018, .010, .12), (.004, -.018, .115), (-.012, -.010, .09))):
        b = qa + n_ * dx + m_ * dz
        t = b + ax * h
        add(tubo("aljava_haste%d" % i, [b - ax * .03, t], (.005, .005), n_seg=5, mats="couro", pesos=al))
        for a in (0, 120, 240):
            d = n_ * np.cos(np.radians(a)) + m_ * np.sin(np.radians(a))
            add(pena("aljava_pena%d" % i, t - ax * .055 + d * .010, t + ax * .018 + d * .016, .012, np.cross(ax, d), mats="pena", pesos=al))

    arco(add)
    return P


# curva do arco: (z ao longo, y; + = lado da corda)
CURVA = ((0, .012), (.07, -.004), (.15, -.045), (.25, -.092), (.36, -.096), (.46, -.050), (.55, .030), (.63, .110), (.70, .158), (.765, .160))
RAIO = (.019, .021, .024, .022, .020, .018, .016, .014, .011, .004)


def arco(add):
    """Arco recurvo de madeira viva com ponteiras de ouro, vinhas e gema; corda e flecha têm osso próprio."""
    M, pu = PUNHO, {"punho.R": 1}
    n = 26
    for s, b in ((1, "arco_cima"), (-1, "arco_baixo")):
        C = suave([(0, y, z * s) for z, y in CURVA], n)
        r = np.interp(np.abs(C[:, 2]), [z for z, _ in CURVA], RAIO)
        w = [{"punho.R": 1 - t, b: t} for t in np.clip((np.abs(C[:, 2]) - .12) / .16, 0, 1)]
        mt = ["couro" if abs(C[i, 2]) < .055 else "ouro" if abs(C[i, 2]) > .60 else "madeira" for i in range(n - 1)]
        add(tubo("arco%d" % (s > 0), M + C, r, n_seg=8, achata=(1.0, 1.15), cima=(1, 0, 0), mats=mt, pesos=w, expo=2.4))
        on = lambda z, dy=0.0, dx=0.0: M + v3(dx, np.interp(z, C[:, 2] * s, C[:, 1]) + dy, z * s)
        bw = lambda z: {"punho.R": 1 - np.clip((z - .12) / .16, 0, 1), b: np.clip((z - .12) / .16, 0, 1) + 1e-6}
        # asas douradas ao lado do punho
        for dy, l in ((-.012, .150), (.012, .105)):
            add(pena("arco_asa", on(.060, dy), on(.060 + l, dy * 1.4 - .016 if dy < 0 else .034), .020, X, mats="ouro", pesos=bw(.1)))
            add(pena("arco_asa", on(.060, dy), on(.060 + l, dy * 1.4 - .016 if dy < 0 else .034), .020, -X, mats="ouro", pesos=bw(.1)))
        for z in (.055, .20, .585):
            c, d = on(z), unit(on(z + .02) - on(z - .02))
            add(tubo("arco_anel", [c - d * .009, c + d * .009], [np.interp(z, [q[0] for q in CURVA], RAIO) + .007] * 2, n_seg=8, cima=(1, 0, 0), mats="ouro", pesos=bw(z)))
        # vinha enrolada e folhas
        zs = np.linspace(.17, .56, 22)
        V = [on(z, np.sin((z - .17) * 38) * .024, np.cos((z - .17) * 38) * .024) for z in zs]
        add(tubo("vinha", V, [.0055] * 22, n_seg=5, cima=(1, 0, 0), mats="folha", pesos=[bw(z) for z in zs]))
        for z, a, l in ((.21, 200, .085), (.29, 160, .095), (.35, 215, .075), (.43, 150, .090), (.50, 25, .070), (.54, 190, .065)):
            d = unit(v3(np.sin(np.radians(a)) * .5, np.cos(np.radians(a)), .7 * s))
            add(pena("folha_arco", on(z) + d * .014, on(z) + d * l, .021, np.cross(d, v3(.3, .2, 1)), curva=.010, mats="folha", pesos=bw(z)))
        # corda: da ponteira ao meio
        a_, m_ = M + v3(0, .160, .700 * s), M + v3(0, BRACO_ARCO, 0)
        add(tubo("corda%d" % (s > 0), [a_, a_ * .5 + m_ * .5, m_], (.0042,) * 3, n_seg=5, cima=(1, 0, 0), mats="corda", pesos=[{b: 1}, {b: .5, "corda": .5}, {"corda": 1}]))
    # estrela com gema na frente do punho
    for a, l in ((0, .060), (90, .042), (180, .060), (270, .042)):
        d = Z * np.cos(np.radians(a)) + X * np.sin(np.radians(a))
        add(pena("arco_estrela", M - Y * .020, M - Y * .026 + d * l, .018, -Y, mats="ouro", pesos=pu))
    add(gema("arco_gema", M - Y * .028, X * .020, Z * .030, .020, pesos=pu))
    # flecha: haste, ponta de luz e penas; nasce na corda e aponta para fora do arco
    fl, N = {"flecha": 1}, M + Y * BRACO_ARCO
    add(tubo("flecha_haste", [N, N - Y * .66], (.0075, .0075), n_seg=6, cima=(0, 0, 1), mats="branco", pesos=fl))
    add(loft("flecha_ponta", [(N - Y * y, X * r, Z * r, 2) for y, r in ((.64, .006), (.665, .026), (.70, .020), (.80, .001))], n_seg=4, mats="gema", pesos=fl))
    for a in (90, 210, 330):
        d = X * np.cos(np.radians(a)) + Z * np.sin(np.radians(a))
        add(pena("flecha_pena", N - Y * .125 + d * .006, N + Y * .010 + d * .020, .022, np.cross(Y, d), mats="folha", pesos=fl))
