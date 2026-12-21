"""Corpo do Brom e do Colosso, peça por peça. Medidas em metros do jogo, lidas do sheet
"Brom - sheet fundo cinza.jpg". k(brom, colosso) escolhe a medida de cada forma.
Onde mudar a proporção: JUNTAS (esqueleto) e os números de cada peça."""
import numpy as np
from malha import (v3, unit, loft, membro, tubo, casca, painel, bulbo, lasca, espelhar, forro)

# osso: (pai, posição no Brom, posição no Colosso). Nomes no padrão do repositório; ".R" = lado +X.
JUNTAS = {
    "Root": (None, (0, 0, 0), (0, 0, 0)),
    "hips": ("Root", (0, 1.02, 0), (0, 1.26, -.04)),
    "spine": ("hips", (0, 1.20, 0), (0, 1.48, -.02)),
    "chest": ("spine", (0, 1.42, 0), (0, 1.80, .02)),
    "head": ("chest", (0, 1.84, .05), (0, 2.34, .42)),
    "beardC_1": ("head", (0, 1.78, .29), (0, 2.28, .68)),
    "beardC_2": ("beardC_1", (0, 1.56, .37), (0, 2.01, .80)),
    "beardL_1": ("head", (-.15, 1.80, .25), (-.17, 2.30, .62)),
    "beardL_2": ("beardL_1", (-.19, 1.62, .33), (-.22, 2.08, .72)),
    "beardR_1": ("head", (.15, 1.80, .25), (.17, 2.30, .62)),
    "beardR_2": ("beardR_1", (.19, 1.62, .33), (.22, 2.08, .72)),
    "ombreira.R": ("chest", (.50, 1.70, -.02), (.90, 2.16, .02)),
    "upper_arm.R": ("chest", (.50, 1.70, -.02), (.90, 2.16, .02)),
    "forearm.R": ("upper_arm.R", (.63, 1.37, -.02), (1.16, 1.55, .02)),
    "hand.R": ("forearm.R", (.71, .98, .03), (1.32, .92, .09)),
    "martelo": ("hand.R", (.73, .85, .05), (1.35, .69, .13)),
    "ombreira.L": ("chest", (-.50, 1.70, -.02), (-.90, 2.16, .02)),
    "upper_arm.L": ("chest", (-.50, 1.70, -.02), (-.90, 2.16, .02)),
    "forearm.L": ("upper_arm.L", (-.63, 1.37, -.02), (-1.16, 1.55, .02)),
    "hand.L": ("forearm.L", (-.71, .98, .03), (-1.32, .92, .09)),
    "thigh.R": ("hips", (.21, .97, 0), (.36, 1.18, -.02)),
    "shin.R": ("thigh.R", (.28, .54, .03), (.47, .67, .04)),
    "foot.R": ("shin.R", (.32, .17, -.03), (.54, .17, -.04)),
    "thigh.L": ("hips", (-.21, .97, 0), (-.36, 1.18, -.02)),
    "shin.L": ("thigh.L", (-.28, .54, .03), (-.47, .67, .04)),
    "foot.L": ("shin.L", (-.32, .17, -.03), (-.54, .17, -.04)),
}
# saiote: um osso por placa, em volta da cintura (ângulo em graus, 0 = frente, + = lado +X)
SAIAS = {"saia_F": 0, "saia_FR": 42, "saia_R": 90, "saia_TR": 138, "saia_T": 180,
         "saia_TL": -138, "saia_L": -90, "saia_FL": -42}


def cintura(f, ang, extra=0.0):
    rx, rz = ((.375, .30), (.56, .44))[f]
    a = np.radians(ang)
    s, c = np.sin(a), np.cos(a)
    e = 2 / 2.6
    return v3(np.sign(s) * abs(s) ** e * (rx + extra), 0, np.sign(c) * abs(c) ** e * (rz + extra))


for _n, _a in SAIAS.items():
    JUNTAS[_n] = ("hips", tuple(cintura(0, _a) + (0, 1.13, 0)), tuple(cintura(1, _a) + (0, 1.40, -.03)))

OSSOS = list(JUNTAS)
J = [{b: v3(*JUNTAS[b][1 + f]) for b in OSSOS} for f in range(2)]


def troca_lado(b):
    if b.endswith(".R"):
        return b[:-2] + ".L"
    if b.endswith(".L"):
        return b[:-2] + ".R"
    if b.startswith("saia_") and b[-1] in "RL" and b not in ("saia_F", "saia_T"):
        return b[:-1] + ("L" if b[-1] == "R" else "R")
    if b.startswith("beard") and b[5] in "RL":
        return "beard" + ("L" if b[5] == "R" else "R") + b[6:]
    return b


def mistura(a, b, t):
    t = float(np.clip(t, 0, 1))
    if t < .02:
        return {a: 1.0}
    if t > .98:
        return {b: 1.0}
    return {a: 1 - t, b: t}


def montar():
    P = []

    def add(p, grupo="corpo", par=False):
        p.grupo = grupo
        P.append(p)
        if par:
            P.append(espelhar(p, troca_lado))
        return p
    X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)

    # ------------------------------------------------------------ tronco
    T = [[(.93, .27, .22, 0, 3), (1.04, .335, .265, 0, 2.6), (1.16, .345, .272, 0, 2.6), (1.28, .37, .285, .01, 2.6),
          (1.42, .425, .315, .02, 2.7), (1.56, .465, .335, .02, 2.8), (1.68, .455, .325, .0, 2.7), (1.78, .36, .27, -.02, 2.4), (1.85, .22, .20, -.01, 2)],
         [(1.12, .42, .32, -.04, 3), (1.28, .50, .39, -.04, 2.6), (1.42, .52, .41, -.03, 2.6), (1.58, .58, .45, -.01, 2.6),
          (1.76, .74, .54, .02, 2.7), (1.95, .86, .60, .02, 2.8), (2.13, .84, .57, .0, 2.7), (2.27, .64, .45, .04, 2.4), (2.33, .38, .32, .12, 2)]]
    an = [[(v3(0, y, cz), X * rx, Z * rz, e) for y, rx, rz, cz, e in T[f]] for f in range(2)]
    w = [{"hips": 1}, {"hips": 1}, {"hips": .7, "spine": .3}, {"spine": .85, "chest": .15}, {"spine": .4, "chest": .6}] + [{"chest": 1}] * 4
    add(loft("tronco", an, n_seg=20, mats=["tecido", "tecido"] + ["couraca"] * 6, pesos=w))

    # tiras de couro cruzadas nas costas e na frente (leitura de costas do sheet)
    def sup_torso(f, x, y, h):
        """ponto na superfície do tronco: x em fração da largura, y em metros do Brom."""
        ys = [r[0] for r in T[0]]
        rx, rz, cz, yy = (np.interp(y, ys, [r[i] for r in T[f]]) for i in (1, 2, 3, 0))
        c = np.clip(abs(x), 0, .98)
        z = (1 - c ** 2.7) ** (1 / 2.7)
        return rx, rz, cz, yy, z
    for lado, nome in ((1, "frente"), (-1, "costas")):
        for s in (1, -1):
            an = []
            for f in range(2):
                lst = []
                for t in np.linspace(0, 1, 7):
                    x = s * (-.70 + 1.40 * t)
                    y = 1.27 + .44 * t
                    rx, rz, cz, yy, z = sup_torso(f, x, y, 0)
                    c = v3(x * rx, yy, cz + lado * z * rz)
                    nrm = unit(v3(np.sign(x) * abs(x) ** 1.7 / rx, 0, lado * z ** 1.7 / rz))
                    esp = (.022, .036)[f] + (.006 if s > 0 else 0)
                    larg = (.052, .085)[f]
                    d = unit(v3(s * 1.4 * rx, (.44, .72)[f], 0))
                    b = unit(np.cross(nrm, d))
                    lst.append((c, b * larg, nrm * esp, 5))
                an.append(lst)
            pw = [{"spine": .75 * (1 - t) + .0, "chest": 1 - .75 * (1 - t)} if t < .6 else {"chest": 1} for t in np.linspace(0, 1, 7)]
            add(loft("tira_%s_%d" % (nome, s), an, n_seg=8, mats="couro", pesos=pw))
        # rebite de ouro no cruzamento
    for lado in (1, -1):
        def sc(f, u, v, h, lado=lado):
            c = (v3(0, 1.49, .355), v3(0, 1.85, .63))[f] if lado > 0 else (v3(0, 1.49, -.335), v3(0, 1.85, -.60))[f]
            r = (.085, .14)[f]
            return c + v3(u * r * lado, v * r, 0) + Z * lado * h
        cont = [(0, 1.15), (.8, .55), (.8, -.55), (0, -1.15), (-.8, -.55), (-.8, .55)]
        add(painel("rebite_%d" % lado, cont, sc, mats=("ouro", "ouro"), pesos={"chest": 1}, pico=.03, fundo=.03))

    # gola de ouro alta, mais alta atrás
    an = []
    for f in range(2):
        r0, r1, cy, cz, h = ((.30, .245, 1.77, -.01, .13), (.50, .38, 2.24, .12, .15))[f]
        lst = []
        for (rr, dy) in ((1.0, 0), (1.04, .25), (1.02, .8), (.94, 1.0), (.84, .96), (.78, .62)):
            c = v3(0, cy + h * dy, cz)
            lst.append((c, X * r0 * rr, Z * r1 * rr + Y * (-.10 if f == 0 else -.14) * rr, 2.3))
        an.append(lst)
    add(loft("gola", an, n_seg=18, mats=["ouro"] * 4 + ["couraca"], pesos={"chest": 1}, tampa=(False, True)))

    # ------------------------------------------------------------ cinto, fivela e saiote
    an = []
    for f in range(2):
        lst = []
        for (e, y) in ((.0, 0), (.028, .0), (.034, .22), (.018, .26), (.018, .74), (.034, .78), (.028, 1), (0, 1)):
            rx, rz = ((.36, .285), (.54, .425))[f]
            e *= (1, 1.5)[f]
            lst.append((v3(0, (1.09, 1.35)[f] + (.17, .23)[f] * y, (0, -.03)[f]), X * (rx + e), Z * (rz + e), 2.6))
        an.append(lst)
    add(loft("cinto", an, n_seg=20, mats=["ouro", "ouro", "couro", "couro", "couro", "ouro", "ouro"], pesos={"hips": 1}, tampa=(False, False)))

    def fivela(f, u, v, h):
        c = (v3(0, 1.165, .325), v3(0, 1.455, .45))[f]
        r = (.155, .24)[f]
        return c + v3(u * r, v * r, -abs(u) * r * .22) + Z * h
    add(painel("fivela", [(-.62, .82), (0, 1.0), (.62, .82), (.98, .30), (.62, -.55), (0, -1.12), (-.62, -.55), (-.98, .30)], fivela,
               mats=("runa", "ouro"), pesos={"hips": 1}, moldura=.24, relevo=.03, fundo=.05, pico=.012))

    comp = {"saia_F": (.44, .52), "saia_FR": (.40, .50), "saia_R": (.36, .46), "saia_TR": (.40, .50), "saia_T": (.46, .56)}
    meia = {"saia_F": 17, "saia_FR": 26, "saia_R": 25, "saia_TR": 26, "saia_T": 19}
    for nome, (l0, l1) in comp.items():
        ang = SAIAS[nome]

        def ss(f, u, v, h, nome=nome, ang=ang, l=(l0, l1)):
            t = (1 - v) / 2
            abre = (.05 + .17 * t, .07 + .24 * t)[f] + (.02 if nome in ("saia_F", "saia_T") else 0)
            m = meia[nome] * (1 + .10 * t)
            q = cintura(f, ang + u * m, abre * .55 + h)
            return q + v3(0, (1.15, 1.42)[f] - l[f] * t, (0, -.03)[f])
        if nome in ("saia_F", "saia_T"):
            cont = [(-.85, 1), (0, 1), (.85, 1), (.95, .1), (.92, -.5), (0, -1.12), (-.92, -.5), (-.95, .1)]
            mt = ("faixa", "ouro")
        else:
            cont = [(-.96, 1), (0, 1), (.96, 1), (1.02, .1), (1.02, -.75), (.45, -.98), (-.45, -1.0), (-1.02, -.75), (-1.02, .1)]
            mt = ("pedra", "ouro")
        add(painel(nome, cont, ss, mats=mt, pesos={nome: 1}, moldura=.24, relevo=.016, fundo=.022, pico=.012), par=nome in ("saia_FR", "saia_R", "saia_TR"))

    # ------------------------------------------------------------ pernas (lado +X, espelhadas)
    jt = lambda b: (J[0][b], J[1][b])
    q0, q1 = jt("thigh.R"), jt("shin.R")
    ft = jt("foot.R")
    pw = [{"hips": .7, "thigh.R": .3}, {"hips": .2, "thigh.R": .8}, {"thigh.R": 1}, {"thigh.R": .9, "shin.R": .1}, {"thigh.R": .5, "shin.R": .5}, {"shin.R": 1}]
    add(membro("coxa", [(q0[f] + (0, (.06, .08)[f], 0), q1[f] - (0, .05, 0)) for f in range(2)],
               [[(0, .17, .19), (.2, .205, .215), (.5, .20, .21), (.75, .175, .19), (.9, .16, .175), (1, .145, .16)],
                [(0, .27, .30), (.2, .32, .34), (.5, .31, .33), (.75, .27, .29), (.9, .24, .27), (1, .22, .24)]],
               n_seg=12, mats="tecido", pesos=pw, expo=2.3), par=True)
    # canela: armadura cônica com aro de ouro em cima e embaixo
    add(membro("canela", [(q1[f] + (0, .02, 0), ft[f] + (0, .0, 0)) for f in range(2)],
               [[(0, .15, .165), (.0, .185, .20), (.20, .19, .205), (.22, .165, .18), (.6, .16, .175), (.62, .19, .205), (.86, .195, .21), (.88, .165, .18), (1.05, .16, .175)],
                [(0, .22, .24), (.0, .275, .30), (.20, .285, .31), (.22, .25, .27), (.6, .245, .265), (.62, .285, .305), (.86, .295, .315), (.88, .25, .27), (.96, .24, .26)]],
               n_seg=12, mats=["ouro", "ouro", "ouro", "pedra", "ouro", "ouro", "ouro", "couro"], pesos={"shin.R": 1}, expo=2.5), par=True)

    def joelho(f, u, v, h):
        c = q1[f] + v3((.01, .02)[f], (.03, .04)[f], (.17, .25)[f])
        rx, ry = ((.165, .175), (.27, .28))[f]
        return c + v3(u * rx, v * ry, -abs(u) ** 1.6 * rx * .75 - max(0, v) * .03) + Z * h
    add(painel("joelheira", [(-.55, .85), (0, 1.12), (.55, .85), (1, .1), (.6, -.7), (0, -1.05), (-.6, -.7), (-1, .1)], joelho,
               mats=("ouro", "ouro"), pesos={"shin.R": .75, "thigh.R": .25}, moldura=.3, relevo=.02, fundo=.05, pico=.075), par=True)
    # bota: solado reto, bico largo, duas chapas de ouro
    an = []
    for f in range(2):
        e = (1, 1.62)[f]
        eh = (1, 1.28)[f]
        lst = []
        for z, rx, h, ex in ((-.20, .10, .13, 3), (-.185, .15, .20, 3.5), (-.06, .165, .27, 3.5), (.06, .175, .27, 3.5), (.16, .19, .225, 3.6), (.27, .195, .18, 3.6), (.35, .175, .145, 3.6), (.385, .13, .10, 3.2)):
            h *= eh
            lst.append((ft[f] + v3(.015 * e, h / 2 - ft[f][1], z * e), X * rx * e, Y * h / 2, ex))
        an.append(lst)
    add(loft("bota", an, n_seg=14, mats="bota", pesos={"foot.R": 1}, fase=np.pi / 14), par=True)
    for nome, faixa in (("chapa_bico", ((.185, .205, .222), (.20, .224, .238), (.275, .214, .206), (.29, .20, .185))),
                        ("chapa_peito", ((.02, .185, .275), (.035, .20, .30), (.13, .21, .26), (.145, .198, .235)))):
        an = []
        for f in range(2):
            e, eh = (1, 1.62)[f], (1, 1.28)[f]
            an.append([(ft[f] + v3(.015 * e, h * eh * .5 - ft[f][1] + .012, z * e), X * rx * e, Y * (h * eh * .5 - .010), 3.6) for z, rx, h in faixa])
        add(loft(nome, an, n_seg=14, mats="ouro", pesos={"foot.R": 1}, fase=np.pi / 14), par=True)

    # ------------------------------------------------------------ braços
    ua, fa, ha = jt("upper_arm.R"), jt("forearm.R"), jt("hand.R")
    pw = [{"chest": .5, "upper_arm.R": .5}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": .85, "forearm.R": .15}, {"upper_arm.R": .5, "forearm.R": .5}, {"forearm.R": 1}]
    add(membro("braco", [(ua[f] + (-.04, .02, 0), fa[f] + unit(ha[f] - fa[f]) * (.07, .12)[f]) for f in range(2)],
               [[(0, .15, .16), (.25, .17, .175), (.5, .165, .17), (.72, .14, .15), (.88, .125, .135), (1, .125, .135)],
                [(0, .28, .30), (.25, .33, .34), (.5, .31, .32), (.72, .25, .27), (.88, .225, .245), (1, .23, .25)]],
               n_seg=12, mats="pele", pesos=pw, expo=2.1), "bracos", True)
    add(membro("manga", [(ua[f], fa[f]) for f in range(2)],
               [[(.22, .175, .18), (.24, .19, .195), (.60, .185, .19), (.62, .16, .165)],
                [(.22, .33, .34), (.24, .36, .37), (.60, .35, .36), (.62, .29, .30)]],
               n_seg=12, mats="couro", pesos={"upper_arm.R": 1}, expo=2.2), "bracos", True)
    # manopla de pedra: tronco de cone com aros grossos
    add(membro("manopla", [(fa[f], ha[f]) for f in range(2)],
               [[(.06, .14, .15), (.06, .19, .20), (.10, .20, .21), (.26, .195, .205), (.28, .172, .182), (.68, .150, .160), (.70, .172, .182), (.90, .168, .178), (.94, .155, .165), (.94, .11, .12)],
                [(.06, .24, .26), (.06, .36, .38), (.10, .385, .405), (.26, .385, .405), (.28, .35, .37), (.68, .305, .325), (.70, .345, .365), (.90, .34, .36), (.94, .32, .34), (.94, .22, .24)]],
               n_seg=14, mats=["ouro"] * 4 + ["pedra"] + ["ouro"] * 4, pesos={"forearm.R": 1}, expo=2.5), "bracos", True)

    # punho fechado de verdade: dorso + 4 dedos enrolados no cabo (eixo Z) + polegar por fora
    mt = jt("martelo")
    rc = (.048, .080)     # raio do cabo do martelo
    esc = (1.0, 1.72)
    dd = [unit(ha[f] - fa[f]) for f in range(2)]
    an = []
    for f in range(2):
        s = esc[f]
        c = mt[f]
        lst = []
        for t, rx, rz, dx in ((-.19, .085, .095, .015), (-.10, .095, .115, .03), (-.03, .075, .13, .075), (.05, .07, .132, .088), (.10, .055, .125, .075), (.125, .03, .11, .055)):
            lst.append((c + v3(dx * s, -t * s, 0), X * rx * s, Z * rz * s, 3.2))
        an.append(lst)
    wf = [{"forearm.R": .4, "hand.R": .6}] + [{"hand.R": 1}] * 5
    add(loft("dorso_mao", an, n_seg=12, mats="luva", pesos=wf), "bracos", True)
    an = [[(mt[f] + Z * z * esc[f], X * (rc[f] - .006), Y * (rc[f] - .006), 2) for z in (-.12, .12)] for f in range(2)]
    add(loft("miolo_mao", an, n_seg=8, mats="luva", pesos={"hand.R": 1}), "bracos", True)
    for i in range(4):
        cur, ra = [[], []], [[], []]
        for f in range(2):
            s = esc[f]
            R = rc[f] + .036 * s
            z = (-.099 + .066 * i) * s
            for a, r in ((-38, .036), (-62, .040), (-95, .039), (-130, .036), (-165, .037), (-200, .034), (-222, .026)):
                a = np.radians(a)
                rr = R * (1.12 if r == .040 else 1.0)
                cur[f].append(mt[f] + v3(np.cos(a) * rr, np.sin(a) * rr, z))
                ra[f].append(r * s)
        add(tubo("dedo%d" % i, cur, ra, n_seg=6, achata=(.93, 1.0), expo=2.8, mats="luva", pesos={"hand.R": 1}), "bracos", True)
    cur, ra = [[], []], [[], []]
    for f in range(2):
        s = esc[f]
        for x, y, z, r in ((.02, .11, .085, .042), (-.055, .085, .115, .044), (-.115, .02, .112, .042), (-.118, -.05, .085, .036), (-.10, -.075, .065, .022)):
            cur[f].append(mt[f] + v3(x, y, z) * s)
            ra[f].append(r * s)
    add(tubo("polegar", cur, ra, n_seg=6, expo=2.8, mats="luva", pesos={"hand.R": 1}), "bracos", True)

    # ------------------------------------------------------------ ombreiras: placa grande + lame de baixo
    def ombro(camada):
        def s_(f, s, t, h):
            if camada == 0:
                a0, a1 = ((-58, 98), (-40, 108))[f]
                R = ((.335, .285, .345), (.60, .56, .62))[f]
                c = ua[f] + ((.035, .0, .0), (.08, -.05, -.03))[f]
            else:
                a0, a1 = 74, (122, 124)[f]
                R = ((.30, .30, .285), (.54, .60, .52))[f]
                c = ua[f] + ((.02, -.01, 0), (.03, -.02, 0))[f]
            a = np.radians(a0 + (a1 - a0) * s)
            b = np.radians(-86 + 172 * t)
            cb = np.sign(np.cos(b)) * abs(np.cos(b)) ** .62
            sb = np.sign(np.sin(b)) * abs(np.sin(b)) ** .9
            n = v3(np.sin(a) * cb, np.cos(a) * cb, sb)
            # aba externa alarga: silhueta de ombreira do sheet
            fl = 1 + (.16 if camada == 0 else .06) * max(0, s - .55) ** 1.2
            return c + n * (np.array(R) * v3(fl, 1, 1) + h)
        return [lambda s, t, h: s_(0, s, t, h), lambda s, t, h: s_(1, s, t, h)]
    add(casca("ombreira", ombro(0), 7, 6, mats=("lava_placa", "ouro"), pesos={"ombreira.R": 1}, borda=(.12, .13), relevo=.022, aba=.05), "bracos", True)
    add(casca("ombreira_baixo", ombro(1), 2, 6, mats=("pedra", "ouro"), pesos={"ombreira.R": .4, "upper_arm.R": .6}, borda=(.3, .12), relevo=.016, aba=.03, lados="ftb"), "bracos", True)
    add(forro("ombreira_forro", ombro(0), fundo=.045, pesos={"ombreira.R": 1}), "bracos", True)
    add(forro("ombreira_baixo_forro", ombro(1), 2, 5, fundo=.028, pesos={"ombreira.R": .4, "upper_arm.R": .6}), "bracos", True)

    # ------------------------------------------------------------ cabeça
    H = jt("head")
    hs = (1.0, 1.12)

    def hp(f, x, y, z):
        return H[f] + v3(x, y, z) * hs[f]

    def anel(lst, e=2.3):
        return [[(hp(f, 0, y, z), X * rx * hs[f], Z * rz * hs[f], e) for y, rx, rz, z in lst] for f in range(2)]
    hd = {"head": 1}
    add(loft("cranio", anel([(-.06, .11, .12, .0), (.0, .145, .15, .035), (.07, .165, .175, .045), (.15, .17, .18, .045), (.22, .165, .175, .04), (.29, .13, .14, .03)]), n_seg=14, mats="pele", pesos=[{"chest": .5, "head": .5}] + [hd] * 5))
    add(bulbo("nariz", [hp(f, 0, .115, .235) for f in range(2)], [np.array((.042, .058, .055)) * hs[f] for f in range(2)], n_seg=8, n_an=4, mats="pele", pesos=hd))
    add(tubo("ponte_nariz", [[hp(f, 0, y, z) for y, z in ((.12, .225), (.165, .222), (.205, .21))] for f in range(2)], [[r * hs[f] for r in (.034, .028, .03)] for f in range(2)], n_seg=6, mats="pele", pesos=hd))
    for nm, x, y, z, r, m in (("olho", .068, .158, .200, (.036, .024, .022), "olho"), ("iris", .062, .158, .2165, (.013, .015, .009), "iris")):
        add(bulbo(nm, [hp(f, x, y, z) for f in range(2)], [np.array(r) * hs[f] for f in range(2)], n_seg=8, n_an=4, mats=m, pesos=hd), par=True)
    add(tubo("sobrancelha", [[hp(f, *q) for q in ((.018, .178, .238), (.06, .196, .240), (.115, .222, .212), (.155, .236, .165))] for f in range(2)], [[r * hs[f] for r in (.022, .029, .025, .010)] for f in range(2)], n_seg=6, mats="barba", pesos=hd), par=True)
    # massa da barba + bigode + maçãs
    an = [[(hp(f, 0, y, z), X * rx * hs[f], Z * rz * hs[f], e) for y, rx, rz, z, e in
           ((.13, .182, .10, .07, 2.4), (.08, .205, .16, .085, 2.4), (.02, .222, .185, .098, 2.4), (-.05, .215, .185, .112, 2.3), (-.12, .175, .15, .13, 2.2), (-.18, .10, .10, .14, 2))] for f in range(2)]
    add(loft("barba", an, n_seg=14, mats="barba", pesos=hd))
    add(tubo("bigode", [[hp(f, *q) for q in ((.0, .078, .268), (.06, .070, .284), (.135, .022, .268), (.205, -.045, .225), (.255, -.075, .18))] for f in range(2)], [[r * hs[f] for r in (.036, .050, .048, .034, .006)] for f in range(2)], n_seg=7, mats="barba", pesos=hd), par=True)
    # tranças: gomos alternados, aro de aço e ponta
    for nome, osso, x0, larg, linhas, par in (("trancaC", "beardC", 0, .108, 5, False), ("trancaR", "beardR", .150, .074, 4, True)):
        A = jt(osso + "_1")
        B = jt(osso + "_2")
        passo = (.088, .072)[par]
        fs = (1.0, 1.22)
        for i in range(linhas):
            for lado in (1, -1):
                cs, rs, gi = [], [], []
                for f in range(2):
                    d = unit(B[f] - A[f])
                    s = fs[f]
                    k = i + (.0 if lado > 0 else .5)
                    af = 1 - .055 * i
                    base = A[f] + d * (passo * k * s - .015) + v3(lado * larg * .46 * s * af, 0, .012 * lado)
                    cs.append(base)
                    rs.append((larg * .74 * s * af, passo * .74 * s, larg * .82 * s * af))
                    gi.append(-lado * .55)
                t = (i + .3) / linhas
                add(bulbo("%s_%d%d" % (nome, i, lado), cs, rs, n_seg=7, n_an=4, giro=gi, mats="barba", pesos=mistura(osso + "_1", osso + "_2", (t - .4) * 4)), par=par)
        an, an2 = [], []
        for f in range(2):
            d = unit(B[f] - A[f])
            s = fs[f]
            c = A[f] + d * passo * (linhas + .05) * s
            r = larg * .80 * s
            an.append([(c + d * y * s, X * r * q, Z * r * q, 2.2) for y, q in ((-.012, .75), (-.010, 1.0), (.032, 1.0), (.034, .75))])
            an2.append([(c + d * y * s, X * r * q, Z * r * q, 2) for y, q in ((.02, .62), (.05, .92), (.085, .80), (.125, .42), (.16, .04))])
        add(loft(nome + "_aro", an, n_seg=10, mats="aco", pesos={osso + "_2": 1}), par=par)
        add(loft(nome + "_ponta", an2, n_seg=8, mats="barba", pesos={osso + "_2": 1}), par=par)
    # cabelo ruivo aparecendo sob o elmo, atrás
    an = [[(hp(f, 0, y, z), X * rx * hs[f], Z * rz * hs[f], 2.4) for y, rx, rz, z in ((.16, .19, .185, .0), (.06, .205, .20, -.015), (-.02, .19, .18, -.02), (-.08, .13, .12, -.02))] for f in range(2)]
    add(loft("cabelo", an, n_seg=14, mats="barba", pesos=hd))
    # elmo
    add(loft("elmo", anel([(.195, .19, .20, .02), (.20, .215, .225, .02), (.255, .215, .225, .018), (.26, .20, .21, .018), (.33, .185, .195, .012), (.395, .14, .15, .008), (.435, .07, .08, .005), (.445, .02, .02, .005)], 2.2),
             n_seg=16, mats=["ouro", "ouro", "ouro", "elmo", "elmo", "elmo", "elmo"], pesos=hd))
    # crista central do elmo (lâmina de ouro da testa à nuca) e protetor de nariz
    an = []
    for f in range(2):
        lst = []
        for a in np.linspace(-12, 190, 9):
            r = np.radians(a)
            c = hp(f, 0, .25 + np.sin(r) * .188, .015 + np.cos(r) * .218)
            nrm = v3(0, np.sin(r), np.cos(r))
            lst.append((c, X * .036 * hs[f], nrm * .024 * hs[f], 4))
        an.append(lst)
    add(loft("crista_elmo", an, n_seg=8, mats="ouro", pesos=hd))

    def testa(f, u, v, h):
        return hp(f, u * .058, .215 + v * .072, .243 - abs(u) * .018) + Z * h
    add(painel("losango_elmo", [(0, 1), (.8, .3), (.55, -.4), (0, -1), (-.55, -.4), (-.8, .3)], testa, mats=("ouro", "ouro"), pesos=hd, pico=.022, fundo=.02, relevo=.01))

    def face(f, u, v, h):
        x = .188 - .012 * (1 - v)
        return hp(f, x + h, .115 + v * .105, .045 + u * .085 - .02 * (1 - v))
    add(painel("guarda_face", [(-.9, 1), (.95, 1), (.85, .1), (.35, -1), (-.4, -.8), (-.9, 0)], face, mats=("elmo", "ouro"), pesos=hd, moldura=.3, relevo=.012, fundo=.02), par=True)
    # chifres grandes
    c0 = [(.165, .265, .01), (.225, .275, .008), (.295, .30, .008), (.355, .355, .015), (.378, .435, .028), (.355, .515, .045), (.310, .575, .06), (.290, .597, .066)]
    c1 = [(.165, .265, .01), (.24, .275, .0), (.35, .305, -.005), (.45, .38, .005), (.495, .50, .03), (.47, .62, .07), (.40, .71, .11), (.365, .745, .125)]
    r0 = (.074, .072, .068, .060, .050, .035, .016, .004)
    add(tubo("chifre", [[hp(0, *q) for q in c0], [hp(1, *q) for q in c1]], [r0, [r * 1.35 for r in r0]], n_seg=9, mats="chifre", pesos=hd, cima=(0, 0, 1)), par=True)
    add(tubo("aro_chifre", [[hp(0, *q) for q in ((.19, .27, .01), (.192, .27, .01), (.232, .277, .009), (.234, .277, .009))], [hp(1, *q) for q in ((.19, .27, .005), (.193, .27, .005), (.25, .277, .0), (.253, .277, .0))]],
             [(.070, .088, .086, .068), (.095, .118, .116, .092)], n_seg=9, mats="ouro", pesos=hd), par=True)

    # ------------------------------------------------------------ martelo (osso próprio "martelo")
    mm = {"martelo": 1}

    def hz(lst, m, ex=2, n=8, fase=0.0, nome="cabo"):
        an = [[(mt[f] + Z * z, X * r, Y * r, ex) for z, r in lst[f]] for f in range(2)]
        add(loft(nome, an, n_seg=n, mats=m, pesos=mm, fase=fase), "bracos")
    R0, R1 = rc
    hz([[(-.46, R0 * .9), (-.40, R0), (.0, R0), (.40, R0), (.84, R0)], [(-.86, R1 * .9), (-.7, R1), (.0, R1), (.62, R1), (1.3, R1)]], ["madeira", "cabo_couro", "cabo_couro", "madeira"], n=10)
    for i, (a, b) in enumerate((((-.45, -.38), (-.84, -.72)), ((.36, .43), (.58, .70)))):
        hz([[(z0, r * q) for z0, q in ((lo, 1.02), (lo + .004, 1.42), (hi - .004, 1.42), (hi, 1.02))] for (lo, hi), r in ((a, R0), (b, R1))], "ouro", n=10, nome="aro_cabo%d" % i)
    hz([[(-.60, .012), (-.565, .060), (-.505, .085), (-.455, .058), (-.44, .045)], [(-1.12, .02), (-1.06, .11), (-.96, .15), (-.87, .10), (-.84, .08)]], "ouro", n=6, nome="pomo")
    hz([[(.58, .052), (.585, .082), (.64, .088), (.65, .070), (.70, .078), (.705, .115), (.76, .125), (.77, .10)], [(.92, .085), (.93, .135), (1.02, .145), (1.04, .115), (1.10, .13), (1.11, .20), (1.21, .215), (1.23, .17)]], "ouro", n=10, nome="colar")
    zc = (.985, 1.60)
    an = []
    for f in range(2):
        L, rx, rz = ((.375, .215, .225), (.68, .39, .40))[f]
        c = mt[f] + Z * zc[f]
        an.append([(c + Y * L * y, X * rx * q, Z * rz * q, 7) for y, q in ((-1, .70), (-.97, .84), (-.86, 1.0), (-.34, 1.0), (-.30, .955), (0, .95), (.30, .955), (.34, 1.0), (.86, 1.0), (.97, .84), (1, .70))])
    add(loft("cabeca_martelo", an, n_seg=16, mats=["lava_martelo"] * 10, pesos=mm, fase=np.pi / 16), "bracos")
    an = []
    for f in range(2):
        L, rx, rz = ((.375, .215, .225), (.68, .39, .40))[f]
        c = mt[f] + Z * zc[f]
        an.append([(c + Y * L * y, X * rx * q, Z * rz * q, 7) for y, q in ((-.24, .94), (-.235, 1.05), (-.20, 1.08), (.20, 1.08), (.235, 1.05), (.24, .94))])
    add(loft("cinta_martelo", an, n_seg=16, mats="ouro", pesos=mm, fase=np.pi / 16), "bracos")
    for s in (1, -1):
        def pl(f, u, v, h, s=s):
            r = (.13, .23)[f]
            return mt[f] + Z * (zc[f] + u * r * .95) + Y * v * r * .62 + X * s * ((.236, .425)[f] + h)
        add(painel("placa_martelo%d" % s, [(-.9, 1), (.9, 1), (1.1, 0), (.9, -1), (-.9, -1), (-1.1, 0)], pl, mats=("runa_m", "ouro"), pesos=mm, moldura=.26, relevo=.014, fundo=.02), "bracos")

    # ------------------------------------------------------------ só do Colosso: some dentro do corpo no Brom
    # crista de lava única da nuca à lombar
    esp = [((0, 2.32, -.20), (0, 2.86, -.62), .19), ((0, 2.14, -.42), (0, 2.76, -1.04), .23), ((0, 1.92, -.50), (0, 2.40, -1.20), .22), ((0, 1.70, -.46), (0, 2.00, -1.08), .18), ((0, 1.52, -.38), (0, 1.66, -.84), .14)]
    ybr = (1.76, 1.68, 1.56, 1.42, 1.30)
    for i, (a, b, r) in enumerate(esp):
        o = v3(0, ybr[i], -.12)
        w = {"chest": 1} if i < 3 else mistura("spine", "chest", .6 if i == 3 else .2)
        add(lasca("crista%d" % i, [o, a], [o + (0, .012, -.012), b], [.01, r], curva=((0, 0, 0), (0, .06, .0)), n_seg=6, pesos=w), "crista")
    # rochas nas ombreiras
    for i, (d, l, r, dz) in enumerate(((( .10, 1.0, -.30), .52, .19, -.22), ((.55, .85, .10), .60, .22, .10), ((.95, .42, -.25), .46, .18, -.16), ((.25, .80, .62), .32, .14, .34))):
        d = unit(d)
        c1_ = ua[1] + v3(.08, -.05, -.03) + d * v3(.52, .50, .54)
        o = ua[0] + v3(.03, .08, dz * .3)
        add(lasca("rocha_ombro%d" % i, [o, c1_], [o + d * .015, c1_ + d * l], [.01, r], curva=((0, 0, 0), tuple(v3(0, .10, -.05))), n_seg=5, mats="lava", pesos={"ombreira.R": 1}), "crista", True)
    # nós de pedra na mão e pontas no martelo
    for i in range(3):
        o = mt[0] + v3(.05, -.02, (-.06 + .06 * i))
        b = mt[1] + v3(.17, -.13, (-.10 + .10 * i) * 1.5)
        add(lasca("no_mao%d" % i, [o, b], [o + (.01, -.01, 0), b + (.12, -.10, 0)], [.008, .075], mats="pedra", pesos={"hand.R": 1}), "crista", True)
    for i, (sy, sx) in enumerate(((1, 1), (1, -1), (-1, 1), (-1, -1))):
        o = mt[0] + v3(sx * .08, sy * .2, .98)
        b = mt[1] + v3(sx * .27, sy * .52, 1.60 + .28)
        add(lasca("ponta_martelo%d" % i, [o, b], [o + (0, 0, .01), b + v3(sx * .10, sy * .14, .32)], [.01, .15], mats="lava", pesos=mm), "crista")
    return P
