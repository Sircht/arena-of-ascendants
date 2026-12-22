"""Corpo da Vesper, peça por peça, lido do sheet "Vesper mascarada - sheet fundo cinza.png".
Medidas em metros do jogo. Proporção: 2,05 m com cabeça e capuz de 0,38 m, perto de 5,5 cabeças (Albion).
Onde mudar a proporção: JUNTAS (esqueleto) e os números de cada peça em montar()."""
import numpy as np
from malha import v3, unit, loft, membro, tubo, bulbo, pena, painel, pano, espelhar

# osso: (pai, posição). Nomes no padrão do repositório; ".R" = lado +X.
JUNTAS = {
    "Root": (None, (0, 0, 0)),
    "hips": ("Root", (0, 1.02, 0)),
    "spine": ("hips", (0, 1.17, 0)),
    "chest": ("spine", (0, 1.34, 0)),
    "head": ("chest", (0, 1.65, .0)),
    "ombreira.R": ("chest", (.225, 1.535, -.01)),
    "upper_arm.R": ("chest", (.225, 1.535, -.01)),
    "forearm.R": ("upper_arm.R", (.285, 1.265, -.015)),
    "hand.R": ("forearm.R", (.325, 1.005, .015)),
    "adaga.R": ("hand.R", (.337, .915, .03)),
    "thigh.R": ("hips", (.105, .985, 0)),
    "shin.R": ("thigh.R", (.125, .55, .012)),
    "foot.R": ("shin.R", (.14, .115, -.02)),
}
for _b in [b for b in JUNTAS if b.endswith(".R")]:
    _p, _x = JUNTAS[_b]
    JUNTAS[_b[:-1] + "L"] = (_p.replace(".R", ".L"), (-_x[0], _x[1], _x[2]))

# saiote: um osso por placa (ângulo em graus, 0 = frente, + = lado +X)
SAIAS = {"saia_FR": 25, "saia_R": 82, "saia_TR": 143, "saia_FL": -25, "saia_L": -82, "saia_TL": -143}


def cintura(ang, extra=0.0, larg=(.172, .138)):
    a = np.radians(ang)
    return v3(np.sin(a) * (larg[0] + extra), 0, np.cos(a) * (larg[1] + extra))


for _n, _a in SAIAS.items():
    JUNTAS[_n] = ("hips", tuple(cintura(_a) + (0, 1.06, 0)))

# capa: cinco correntes de três ossos. u vai de -1 (lado -X) a 1 (lado +X), t de 0 (ombro) a 1 (barra)
CAPA_U = (-.92, -.46, 0.0, .46, .92)
CAPA_T = (0.0, .34, .67, 1.0)


def capa_ponto(u, t, comp=1.0):
    """Superfície da capa em repouso: abraça o ombro em cima e abre em sino embaixo."""
    f = np.radians(82 * u)
    topo = v3(np.sin(f) * .235, 1.585 - .035 * u * u, -.025 - .125 * np.cos(f))
    barra = v3(.44 * u, .36 + .05 * u * u, -.33 + .14 * u * u)
    q = topo + (barra - topo) * t
    q[2] = topo[2] + (barra[2] - topo[2]) * t ** .72
    q[0] = topo[0] + (barra[0] - topo[0]) * t ** 1.15
    if comp != 1.0:
        q = q + unit(barra - topo) * (comp - 1.0)
    return q


for _i, _u in enumerate(CAPA_U):
    for _j in range(3):
        JUNTAS["capa%d_%d" % (_i + 1, _j + 1)] = ("chest" if _j == 0 else "capa%d_%d" % (_i + 1, _j), tuple(capa_ponto(_u, CAPA_T[_j])))

OSSOS = list(JUNTAS)
J = {b: v3(*JUNTAS[b][1]) for b in OSSOS}
ARMA = ("lamina", "farpa", "guarda", "pomo", "cabo", "colar")   # peças da malha das adagas


def troca_lado(b):
    if b.endswith(".R"):
        return b[:-1] + "L"
    if b.endswith(".L"):
        return b[:-1] + "R"
    if b.startswith("saia_"):
        return b[:-1] + ("L" if b[-1] == "R" else "R")
    return b


def montar():
    P = []

    def add(p, par=False):
        P.append(p)
        if par:
            P.append(espelhar(p, troca_lado))
        return p
    X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
    hips, chest, head = {"hips": 1}, {"chest": 1}, {"head": 1}

    # ------------------------------------------------------------ tronco: gibão justo, ombro largo
    T = [(.92, .150, .118, 0), (1.00, .178, .138, 0), (1.09, .168, .132, 0), (1.18, .150, .122, .004), (1.29, .172, .134, .008),
         (1.41, .204, .150, .008), (1.51, .206, .144, 0), (1.575, .160, .115, -.005), (1.62, .085, .080, -.005)]
    w = [hips, hips, {"hips": .75, "spine": .25}, {"hips": .15, "spine": .85}, {"spine": .55, "chest": .45}] + [chest] * 4
    add(loft("tronco", [(v3(0, y, cz), X * rx, Z * rz) for y, rx, rz, cz in T], n_seg=16, mats="couro", pesos=w, expo=2.5))

    def frente(x, y):
        """Ponto e normal na frente do gibão, x em metros."""
        ys = [r[0] for r in T]
        rx, rz, cz = (np.interp(y, ys, [r[i] for r in T]) for i in (1, 2, 3))
        c = min(.97, abs(x) / rx)
        z = (1 - c ** 2.5) ** (1 / 2.5)
        return v3(x, y, cz + z * rz), unit(v3(np.sign(x) * c ** 1.5 / rx, 0, z ** 1.5 / rz))
    pc = lambda y: {"chest": 1.0} if y > 1.38 else {"spine": .5, "chest": .5}
    # tira do meio e três alamares com botões grandes de prata
    an = []
    for y in np.linspace(1.17, 1.52, 6):
        c, n = frente(0, y)
        an.append((c, X * .020, n * .012, 4))
    add(loft("tira_meio", an, n_seg=6, mats="couro_claro", pesos=[{"spine": 1 - t, "chest": t} for t in np.linspace(0, 1, 6)]))
    for i, (y, meia) in enumerate(((1.475, .098), (1.375, .090), (1.275, .078))):
        an = []
        for x in np.linspace(-meia, meia, 7):
            c, n = frente(x, y)
            an.append((c, Y * .017, n * .016, 4))
        add(loft("alamar%d" % i, an, n_seg=6, mats="couro_claro", pesos=pc(y)))
        c, n = frente(meia, y)
        add(bulbo("botao%d" % i, c + n * .012, (.026, .026, .018), n_seg=8, n_an=4, mats="prata", pesos=pc(y)), True)

    # ------------------------------------------------------------ faixa roxa cruzada na cintura
    for i, (y0, tomba, e) in enumerate(((1.075, .020, .014), (1.130, -.024, .020))):
        an = [(v3(0, y0 + dy, .002), X * (.166 + e * q) + Y * tomba, Z * (.130 + e * q), 2.4) for dy, q in ((-.036, .1), (-.030, .9), (-.008, 1.3), (.0, .85), (.008, 1.3), (.030, .9), (.036, .1))]
        add(loft("faixa%d" % i, an, n_seg=16, mats="faixa", pesos={"hips": .8, "spine": .2}, tampa=(False, False)))
    add(bulbo("no_faixa", (.120, 1.10, .118), (.036, .044, .030), n_seg=7, mats="faixa", pesos=hips))
    # bolsa de couro no quadril (lado -X, como no sheet)
    f = unit(v3(-.62, 0, .78))
    s = np.cross(Y, f)
    c = v3(-.135, 1.005, .128)
    add(loft("bolsa", [(c + Y * y, s * .062 * q, f * .036 * q, 5) for y, q in ((-.072, .80), (-.066, .96), (.0, 1.0), (.050, .98), (.056, .85))], n_seg=12, mats="bolsa", pesos=hips, fase=np.pi / 12))
    add(loft("bolsa_aba", [(c + Y * y + f * .010, s * .068 * q, f * .038 * q, 5) for y, q in ((-.012, .55), (.004, .98), (.052, 1.02), (.064, .86))], n_seg=12, mats="bolsa", pesos=hips, fase=np.pi / 12))
    add(bulbo("bolsa_botao", c + f * .050 + Y * .004, (.016, .016, .012), n_seg=7, mats="prata", pesos=hips))

    # ------------------------------------------------------------ saiote pontudo com barra de prata
    comp = {"saia_FR": .37, "saia_R": .34, "saia_TR": .33}
    meia = {"saia_FR": 25, "saia_R": 31, "saia_TR": 32}
    for nome, l in comp.items():
        def ss(u, v, h, nome=nome, l=l):
            t = (1 - v) / 2
            return cintura(SAIAS[nome] + u * meia[nome] * (1 - .10 * t), .016 + .085 * t + h) + v3(0, 1.075 - l * t, 0)
        ponta = -.35 if nome == "saia_FR" else .1
        cont = [(-1, 1), (-.33, 1), (.33, 1), (1, 1), (1.02, .1), (.92, -.45), (ponta + .22, -.92), (ponta, -1.08), (ponta - .28, -.80), (-.95, -.30), (-1.02, .3)]
        add(painel(nome, cont, ss, pesos={nome: 1}, moldura=.17, relevo=.010, fundo=.010, forro="couro_escuro"), True)

    # ------------------------------------------------------------ pernas (lado +X, espelhadas)
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    pw = [{"hips": .7, "thigh.R": .3}, {"hips": .2, "thigh.R": .8}, {"thigh.R": 1}, {"thigh.R": 1}, {"thigh.R": .85, "shin.R": .15}, {"thigh.R": .4, "shin.R": .6}]
    add(membro("coxa", q + (0, .03, 0), k - (0, .03, 0), [(0, .088, .100), (.2, .102, .112), (.45, .098, .106), (.72, .082, .090), (.88, .078, .084), (1, .068, .074)],
               n_seg=10, mats="calca", pesos=pw), True)
    add(membro("tira_coxa", q, k, [(.50, .098, .106), (.505, .108, .116), (.60, .104, .112), (.605, .092, .100)], n_seg=10, mats="bolsa", pesos={"thigh.R": 1}, tampa=(False, False)), True)
    add(membro("canela", k + (0, .03, 0), ft, [(0, .070, .076), (.18, .076, .084, 0, -.004), (.38, .074, .086, 0, -.010), (.68, .058, .066, 0, -.004), (1, .056, .062)],
               n_seg=10, mats="calca", pesos=[{"thigh.R": .35, "shin.R": .65}] + [{"shin.R": 1}] * 4), True)

    def joelho(u, v, h):
        return k + v3(u * .066 + .004, .012 + v * .112, .082 - abs(u) * .040 - max(0, v) * .018 + h)
    add(painel("joelheira", [(0, 1.05), (.62, .42), (1, .05), (.55, -.50), (0, -1.1), (-.55, -.50), (-1, .05), (-.62, .42)], joelho, mats=("prata", "prata"),
               pesos={"shin.R": .6, "thigh.R": .4}, moldura=.26, relevo=.012, fundo=.030, pico=.042), True)
    # bota: cano dobrado, bico comprido, fivela atravessada
    add(membro("bota_cano", v3(k[0] + .010, .33, -.006), ft - (0, .02, 0), [(.0, .078, .088), (.0, .100, .112), (.10, .104, .116), (.42, .090, .100), (.44, .072, .082), (1, .070, .078)],
               n_seg=10, mats=["bota", "couro_claro", "bota", "bota", "bota"], pesos={"shin.R": 1}, expo=2.5), True)
    add(bulbo("bota_botao", v3(k[0] + .112, .285, .012), (.013, .021, .021), n_seg=7, mats="prata", pesos={"shin.R": 1}), True)
    an = []
    for z, rx, h, ex in ((-.105, .046, .10, 3), (-.095, .062, .145, 3.2), (-.03, .070, .185, 3.0), (.05, .074, .160, 3.0), (.115, .082, .122, 3.2), (.185, .078, .098, 3.0), (.235, .056, .074, 2.6), (.262, .024, .046, 2.2)):
        an.append((v3(ft[0] + .006, h / 2, ft[2] + z), X * rx, Y * h / 2, ex))
    add(loft("bota", an, n_seg=12, mats="bota", pesos={"foot.R": 1}, fase=np.pi / 12), True)
    add(loft("bota_fivela", [(v3(ft[0] + .006, h * .5 + .006, ft[2] + z), X * rx, Y * h * .5, 3.0) for z, rx, h in ((.050, .072, .158), (.054, .083, .172), (.082, .085, .154), (.086, .076, .138))],
             n_seg=12, mats="prata", pesos={"foot.R": 1}, fase=np.pi / 12), True)

    # ------------------------------------------------------------ braços
    ua, fa, ha, mt = J["upper_arm.R"], J["forearm.R"], J["hand.R"], J["adaga.R"]
    pw = [{"chest": .5, "upper_arm.R": .5}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": .85, "forearm.R": .15}, {"upper_arm.R": .5, "forearm.R": .5}, {"forearm.R": 1}]
    add(membro("manga", ua + (-.03, .012, 0), fa + unit(ha - fa) * .05, [(0, .070, .078), (.25, .080, .086), (.55, .072, .078), (.78, .066, .072), (.92, .062, .068), (1, .056, .062)],
               n_seg=10, mats="couro", pesos=pw), True)
    add(membro("antebraco", fa, ha, [(0, .056, .062), (.2, .063, .068), (.6, .054, .058), (1, .040, .044)], n_seg=10, mats="luva", pesos={"forearm.R": 1}), True)
    add(membro("bracelete", fa, ha, [(.24, .056, .060), (.24, .072, .077), (.31, .072, .077), (.33, .064, .069), (.76, .053, .058), (.78, .060, .065), (.90, .058, .063), (.90, .044, .048)],
               n_seg=10, mats=["prata", "prata", "prata", "couro", "prata", "prata", "prata"], pesos={"forearm.R": 1}, expo=2.5), True)
    lado, tras, d = v3(0, 0, 0), v3(0, 0, 0), unit(ha - fa)
    lado = unit(X - d * d[0])
    tras = np.cross(d, lado)

    def placa(u, v, h):
        """placa de prata por fora do antebraço, com bico passando do cotovelo"""
        t = .46 - .50 * v
        return fa + (ha - fa) * t + tras * u * .060 + lado * (.070 - .020 * u * u + .022 * max(0, v) + h)
    add(painel("bracelete_placa", [(0, 1.25), (.55, .62), (1, .25), (.80, -.45), (.45, -.92), (-.45, -.92), (-.80, -.45), (-1, .25), (-.55, .62)], placa, mats=("prata_escura", "prata"),
               pesos={"forearm.R": 1}, moldura=.26, relevo=.010, fundo=.024, pico=.016, forro="couro_escuro"), True)
    # ombreira: duas chapas de couro com barra de prata, por baixo da gola de penas
    for i, (a0, a1, R, w_) in enumerate(((2, 70, .104, {"ombreira.R": 1}), (54, 108, .096, {"ombreira.R": .4, "upper_arm.R": .6}))):
        def ombro(u, v, h, a0=a0, a1=a1, R=R):
            a, b = np.radians(a0 + (a1 - a0) * (1 - v) / 2), np.radians(62 * u)
            return ua + v3(.012, -.012, 0) + v3(np.sin(a) * np.cos(b), np.cos(a) * np.cos(b), np.sin(b)) * (R + h)
        add(painel("ombreira%d" % i, [(-1, 1), (-.4, 1), (.4, 1), (1, 1), (1.02, .2), (.86, -.45), (0, -1.12), (-.86, -.45), (-1.02, .2)], ombro, pesos=w_, moldura=.20, relevo=.010, fundo=.016, forro="couro_escuro"), True)

    # mão fechada no cabo de verdade: dorso, quatro dedos enrolados (eixo Z) e polegar por fora
    s, rc = .60, .025
    an = [(mt + v3(dx * s, -t * s, 0), X * rx * s, Z * rz * s, 3.0) for t, rx, rz, dx in
          ((-.17, .070, .078, .010), (-.10, .088, .108, .03), (-.03, .075, .128, .072), (.05, .07, .130, .084), (.10, .055, .122, .072), (.125, .03, .105, .052))]
    add(loft("dorso_mao", an, n_seg=10, mats="luva", pesos=[{"forearm.R": .4, "hand.R": .6}] + [{"hand.R": 1}] * 5), True)
    for i in range(4):
        cur, ra = [], []
        for a, r in ((-38, .036), (-62, .040), (-95, .039), (-130, .036), (-165, .037), (-200, .034), (-222, .026)):
            a = np.radians(a)
            rr = (rc + .034 * s) * (1.12 if r == .040 else 1.0)
            cur.append(mt + v3(np.cos(a) * rr, np.sin(a) * rr, (-.099 + .066 * i) * s))
            ra.append(r * s)
        add(tubo("dedo%d" % i, cur, ra, n_seg=5, achata=(.93, 1.0), expo=2.6, mats="luva", pesos={"hand.R": 1}), True)
    pol = ((.02, .105, .080, .040), (-.045, .080, .105, .042), (-.100, .018, .105, .040), (-.104, -.050, .080, .034), (-.088, -.072, .060, .022))
    add(tubo("polegar", [mt + v3(x, y, z) * s for x, y, z, _ in pol], [r * s for *_, r in pol], n_seg=6, expo=2.6, mats="luva", pesos={"hand.R": 1}), True)

    # ------------------------------------------------------------ adagas: cabo em Z, fio para -Y, ponta curva para +Y
    ad = {"adaga.R": 1}
    add(loft("cabo", [(mt + Z * z, X * r, Y * r, 2) for z, r in ((-.125, .021), (-.085, rc), (0, rc * 1.04), (.085, rc), (.115, .023))], n_seg=8, mats="cabo", pesos=ad), True)
    add(loft("pomo", [(mt + Z * z, X * r * .62, Y * r, 2) for z, r in ((-.222, .003), (-.180, .042), (-.150, .040), (-.120, .020), (-.112, .024))], n_seg=4, mats="prata", pesos=ad), True)
    add(loft("colar", [(mt + Z * z, X * r * .72, Y * r, 2.4) for z, r in ((.098, .028), (.106, .046), (.140, .052), (.172, .040), (.190, .020))], n_seg=8, mats="prata", pesos=ad), True)
    for i, (sy, l) in enumerate(((1, 1.0), (-1, 1.12))):
        cur = [mt + v3(0, sy * y * l, z) for y, z in ((.020, .128), (.062, .122), (.100, .136), (.128, .172))]
        add(tubo("guarda%d" % i, cur, (.026, .021, .014, .002), n_seg=5, achata=(1, .7), cima=(1, 0, 0), mats="prata", pesos=ad), True)
    Lb, an = .66, []
    for t, h in ((0, .026), (.06, .044), (.20, .054), (.38, .058), (.56, .053), (.73, .041), (.88, .023), (1, .002)):
        c = mt + v3(0, .150 * t ** 2.1 - .010 * np.sin(np.pi * t), .165 + Lb * t)
        tg = unit(v3(0, .150 * 2.1 * t ** 1.1 - .010 * np.pi * np.cos(np.pi * t), Lb))
        an.append((c, np.cross(X, tg) * -h, X * (.019 * (1 - t) + .003), 2))
    add(loft("lamina", an, n_seg=4, mats="lamina", pesos=ad, tampa=(True, False)), True)
    add(tubo("farpa", [mt + v3(0, y, z) for y, z in ((.026, .185), (.060, .225), (.078, .285), (.074, .345))], (.016, .015, .010, .001), n_seg=4, achata=(1, .6), cima=(1, 0, 0), mats="lamina", pesos=ad), True)

    # ------------------------------------------------------------ gola de pano em duas dobras
    pg = [{"chest": 1}, {"chest": 1}, {"chest": .85, "head": .15}, {"chest": .7, "head": .3}, {"chest": .6, "head": .4}, {"chest": .6, "head": .4}]
    for i, (dy, k_, queda) in enumerate(((-.030, 1.13, .085), (0, 1.0, .040))):
        an = [(v3(0, y + dy, cz), X * rx * k_, Z * rz * k_ - Y * queda * q_, 2.2) for y, rx, rz, cz, q_ in
              ((1.525, .125, .110, .0, .8), (1.545, .160, .138, .008, 1), (1.592, .172, .150, .012, 1), (1.640, .158, .140, .014, 1), (1.655, .130, .118, .014, .9), (1.625, .095, .090, .012, .6))]
        add(loft("gola%d" % i, an, n_seg=16, mats="capuz", pesos=pg, tampa=(False, False)))
    # ------------------------------------------------------------ gola de penas roxas: assinatura de cima e de costas
    rng = np.random.default_rng(5)
    for fila, (n, y0, r0, y1, r1, l, ini) in enumerate(((19, 1.585, (.150, .118), 1.560, (.375, .272), .054, 34), (15, 1.625, (.140, .112), 1.635, (.285, .215), .046, 40))):
        for i in range(n):
            a = np.radians(ini + (360 - 2 * ini) * i / (n - 1))
            e = 1 + rng.uniform(-.09, .11)
            out = v3(np.sin(a), 0, np.cos(a))
            b = v3(np.sin(a) * r0[0], y0, np.cos(a) * r0[1])
            t = v3(np.sin(a + rng.uniform(-.09, .09)) * r1[0] * e, y1 - .035 * max(0, -np.cos(a)) * (1 - fila) + rng.uniform(-.015, .015), np.cos(a) * r1[1] * e)
            add(pena("pena%d_%d" % (fila, i), b, t, l, out * .35 + Y, curva=.028, pesos=chest))

    # ------------------------------------------------------------ capuz pontudo, aberto para a câmera
    inc = np.radians(15)                       # boca do capuz inclinada para trás: a máscara aparece a 60 graus
    Yi, Zi = v3(0, np.cos(inc), -np.sin(inc)), v3(0, np.sin(inc), np.cos(inc))
    H = v3(0, 1.838, 0)
    R_ = [(.084, .124, .166, 0), (.128, .138, .186, .002), (.108, .158, .206, .004), (.045, .170, .216, .006), (-.035, .168, .212, .004), (-.110, .148, .190, .000), (-.172, .110, .146, -.006), (-.222, .060, .088, -.004), (-.256, .014, .022, .004)]
    hw = [head] * 5 + [{"head": .9, "chest": .1}] * 4
    add(loft("capuz", [(H + Zi * z + Yi * dy, X * rx, Yi * ry, 2.0) for z, rx, ry, dy in R_], n_seg=18, mats=["capuz_borda", "capuz_borda"] + ["capuz"] * 6, pesos=hw, pico=.46, tampa=(False, True)))
    add(loft("capuz_forro", [(H + Zi * z, X * rx, Yi * ry, 2.0) for z, rx, ry in ((.086, .126, .168), (.02, .126, .168), (-.04, .10, .13))], n_seg=18, mats="escuro", pesos=head, pico=.46, tampa=(False, True), fora=-1))
    # máscara branca lisa com fenda vertical (a fenda é pintada em pintura.py, na mesma medida)

    def masc(u, v, h):
        return MASC_C + X * u * MASC_R[0] + Yi * v * MASC_R[1] + Zi * (h + .052 * (1 - .85 * u * u) - .022 * v * v)
    # testa larga e queixo em ponta: escudo de máscara, não amêndoa de olho
    cont = [(0, 1.06), (.36, 1.05), (.72, .96), (.98, .70), (1.03, .26), (.94, -.16), (.68, -.62), (.32, -1.08), (0, -1.40)]
    cont = cont + [(-u, v) for u, v in cont[-2:0:-1]]
    add(painel("mascara", cont, masc, mats=("mascara", "mascara"), pesos=head, moldura=.34, relevo=0, fundo=.030, pico=.006))

    # ------------------------------------------------------------ capa: barra rasgada em pontas, dobras fundas
    nu, nv = 23, 9
    us, vs = np.linspace(-1, 1, nu), np.linspace(0, 1, nv)
    dente = [1.0, .80, .93, .72, 1.04, .84, .74, .97, .80, 1.10, .88, .78, 1.0, .74, .92, 1.08, .80, .70, .96, .82, .98, .76, .96]
    G = np.zeros((nu, nv, 3))
    tt = np.zeros((nu, nv))
    for i, u in enumerate(us):
        for j, v in enumerate(vs):
            t = v * (1 + (dente[i] - 1) * v ** 2.5)
            tt[i, j] = t
            dob = .024 * np.sin(u * np.pi * 4.0) * min(1, t * 1.6)
            q = capa_ponto(u, min(t, 1), 1 + max(0, t - 1) * 1.1)
            G[i, j] = q + unit(v3(u * .8, .1, -1)) * dob

    def pcapa(i, j):
        u, t = us[i], min(1, tt[i, j])
        a = np.clip(np.interp(u, CAPA_U, range(5)), 0, 4)
        c0 = min(3, int(a))
        fu = a - c0
        # ao longo: cada osso manda no seu gomo, com transição larga entre gomos
        g = np.clip(np.interp(t, (.0, .17, .505, .835, 1), (0, 0, 1, 2, 2)), 0, 2)
        g0 = min(1, int(g))
        fg = g - g0
        preso = max(0.0, 1 - t / .10)
        o = {"chest": preso}
        for c_, wu in ((c0, 1 - fu), (c0 + 1, fu)):
            for g_, wg in ((g0, 1 - fg), (g0 + 1, fg)):
                if wu * wg > .01:
                    o["capa%d_%d" % (c_ + 1, g_ + 1)] = wu * wg * (1 - preso)
        o = dict(sorted(o.items(), key=lambda x: -x[1])[:4])
        return {b: w_ for b, w_ in o.items() if w_ > .004}
    add(pano("capa", G, .012, ("capa", "capa_dentro"), pcapa))
    return P


MASC_C, MASC_R = v3(0, 1.836, .072), (.112, .138)
