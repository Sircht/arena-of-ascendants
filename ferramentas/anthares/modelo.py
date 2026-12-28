"""Corpo do Anthares, peça por peça, lido da arte aprovada: rei guerreiro enorme, elmo de asas, um braço nu tatuado e o
outro de armadura, manto carmim rasgado e a lança de lâmina larga. Medidas em metros do jogo.
As formas de base são da Vesper (ferramentas/vesper/malha.py) e a placa curva é do Mori (ferramentas/mori/modelo.py).
A lança fica em +X (nomes .R), como na arte; não há espelho no fim. Onde mudar a proporção: JUNTAS e os números de montar().
A lança é desenhada afastada do corpo: quem põe na mão é a pose (poses.py). As peças fogo_ são o fogo da passiva: o osso
"fogo" cresce com os níveis e estica a lâmina (arena3d/heroi_visual_3d.gd)."""
import importlib.util
import os
import numpy as np
from malha import v3, unit, loft, membro, tubo, bulbo, painel, pano, espelhar

_s = importlib.util.spec_from_file_location("modelo_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/modelo.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
casca, suave, raios, losango, juntar = _m.casca, _m.suave, _m.raios, _m.losango, _m.juntar

NOME = "Anthares"
MALHAS = ("Anthares_Corpo", "Anthares_Lanca", "Anthares_Fogo")

JUNTAS = {
    "Root": (None, (0, 0, 0)),
    "hips": ("Root", (0, 1.10, 0)),
    "spine": ("hips", (0, 1.26, 0)),
    "chest": ("spine", (0, 1.46, 0)),
    "head": ("chest", (0, 1.845, .015)),
    "ombreira.R": ("chest", (.290, 1.700, -.010)),
    "upper_arm.R": ("chest", (.290, 1.700, -.010)),
    "forearm.R": ("upper_arm.R", (.415, 1.395, -.030)),
    "hand.R": ("forearm.R", (.500, 1.090, .030)),
    "thigh.R": ("hips", (.145, 1.060, 0)),
    "shin.R": ("thigh.R", (.195, .620, .015)),
    "foot.R": ("shin.R", (.215, .155, -.030)),
}
for _b in [b for b in JUNTAS if b.endswith(".R")]:
    _p, _x = JUNTAS[_b]
    JUNTAS[_b[:-1] + "L"] = (_p.replace(".R", ".L"), (-_x[0], _x[1], _x[2]))
PEGA = v3(.014, -.092, .022)                                # do pulso ao meio do punho fechado
JUNTAS["lanca"] = ("hand.R", (1.60, 1.80, .10))
JUNTAS["fogo"] = ("lanca", (1.60, .86, .10))                # nasce na base da lâmina: esticar o osso estica a lâmina
OSSO_ARMA = "lanca"
PA = dict(pomo=-.66, haste=.80, centro=1.25, meia_l=.120, meia_h=.440)     # ao longo do cabo, a partir da mão
ESCUDO = dict(meia_l=.05, meia_h=.05, frente=.05)           # não tem escudo: é só o tamanho da mão livre
PE = dict(meia=.098, tras=-.155, frente=.290, alto=.155)

CORRENTES = {
    "capa_c": ("chest", [(0, 1.740, -.200), (0, 1.420, -.310), (0, 1.080, -.390), (0, .740, -.450), (0, .440, -.500)]),
    "capa_r": ("chest", [(.210, 1.740, -.140), (.300, 1.420, -.230), (.350, 1.080, -.300), (.390, .740, -.360), (.420, .440, -.410)]),
    "capa_l": ("chest", [(-.210, 1.740, -.140), (-.300, 1.420, -.230), (-.350, 1.080, -.300), (-.390, .740, -.360), (-.420, .440, -.410)]),
    "aba": ("hips", [(0, 1.120, .190), (0, .860, .270), (0, .600, .325), (0, .360, .360)]),
    "saia_r": ("hips", [(.225, 1.120, 0), (.320, .860, -.005), (.375, .600, -.010), (.410, .360, -.015)]),
    "saia_l": ("hips", [(-.225, 1.120, 0), (-.320, .860, -.005), (-.375, .600, -.010), (-.410, .360, -.015)]),
    "saia_c": ("hips", [(0, 1.120, -.180), (0, .860, -.265), (0, .600, -.320), (0, .360, -.350)]),
}
for _n, (_pai, _pts) in CORRENTES.items():
    for _i, _q in enumerate(_pts[:-1]):
        JUNTAS["%s_%d" % (_n, _i + 1)] = (_pai if _i == 0 else "%s_%d" % (_n, _i), _q)

OSSOS = list(JUNTAS)
J = {b: v3(*JUNTAS[b][1]) for b in OSSOS}
ARMA, FOGO = "lc_", "fogo_"
GRUPOS = (ARMA, FOGO)                                       # segunda e terceira malhas: lança e fogo
CZ = .030                                                    # a cabeça vai um pouco à frente
GEMA_D = .845                                                # onde a gema fica no cabo


def troca_lado(b):
    if b.endswith((".R", ".L")):
        return b[:-1] + ("L" if b[-1] == "R" else "R")
    return b.replace("_r_", "_#_").replace("_l_", "_r_").replace("_#_", "_l_")


def peso_corrente(nome, t):
    n = len(CORRENTES[nome][1]) - 1
    g = np.clip(t * n - .5, 0, n - 1)
    a = min(n - 1, int(g))
    f = g - a
    d = {"%s_%d" % (nome, a + 1): 1 - f}
    if f > 1e-3 and a + 1 < n:
        d["%s_%d" % (nome, a + 2)] = f
    return d


def mistura_pesos(lista):
    d = {}
    for k, pesos in lista:
        for b, w in pesos.items():
            if k * w > 1e-3:
                d[b] = d.get(b, 0) + k * w
    d = dict(sorted(d.items(), key=lambda x: -x[1])[:4])
    return d


def para_fora(p, fora):
    soma = sum(np.cross(p.V[q[1]] - p.V[q[0]], p.V[q[2]] - p.V[q[0]]) @ fora(p.V[list(q)].mean(0)) for q in p.F if p.C[q[0]] == 0)
    if soma < 0:
        p.F = [q[::-1] for q in p.F]
    return p


def pano_fora(nome, G, esp, mats, pesos, fora):
    """pano com a frente virada para fora: a grade é invertida se for preciso, senão o avesso escuro fica à mostra."""
    N = np.cross(np.gradient(G, axis=0), np.gradient(G, axis=1))
    if sum(N[i, j] @ fora(G[i, j]) for i in range(G.shape[0]) for j in range(G.shape[1])) < 0:
        n = G.shape[0] - 1
        return para_fora(pano(nome, G[::-1], esp, mats, lambda i, j: pesos(n - i, j)), fora)
    return para_fora(pano(nome, G, esp, mats, pesos), fora)


def estrela(nome, c, n, r0, r1, larg, esp, mats, pesos, pontas=8, menor=.55, giro=0.0):
    """estrela de pontas finas, grandes e pequenas alternadas, no plano de normal n."""
    n = unit(n)
    a = unit(np.cross((0, 1, 0) if abs(n[1]) < .9 else (0, 0, 1), n))
    b = np.cross(n, a)
    ps = []
    for k in range(pontas):
        g = np.radians(360 / pontas * k + giro)
        d = a * np.cos(g) + b * np.sin(g)
        lado = np.cross(n, d)
        q = 1 if k % 2 == 0 else menor
        an = [(c + d * r0, lado * larg * .8, n * esp * .8, 2), (c + d * (r0 + (r1 - r0) * .30 * q), lado * larg * (.9 if q == 1 else .7), n * esp, 2), (c + d * (r0 + (r1 - r0) * q), lado * .003, n * .003, 2)]
        ps.append(loft("p", an, n_seg=4, mats=mats, pesos=pesos, tampa=(False, False)))
    return juntar(nome, ps)


def montar():
    P = []

    def add(p, par=False):
        P.append(p)
        if par:
            P.append(espelhar(p, troca_lado))
        return p
    X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
    hips, spine, chest, head = {"hips": 1}, {"spine": 1}, {"chest": 1}, {"head": 1}
    anel = lambda lst, e=2.3: [(v3(0, y, cz), X * rx, Z * rz, e) for y, rx, rz, cz in lst]

    def disco(nome, c, n, r, pesos):                                                                    # broche: prato de ouro, estrela e gema vermelha
        n = unit(n)
        a = unit(np.cross(Y, n))
        b = np.cross(n, a)
        add(loft(nome, [(c + n * z, a * r * q, b * r * q, 2) for z, q in ((-.014, .96), (.006, 1.0), (.014, .96), (.014, .82), (.007, .78), (.007, .2))], n_seg=18, mats=["ouro", "ouro", "ouro", "ouro", "ouro_fundo"], pesos=pesos))
        add(estrela(nome + "_estrela", c + n * .008, n, r * .10, r * .80, r * .20, r * .17, "ouro", pesos, 8, .58))
        add(loft(nome + "_gema", [(c + n * z, a * r * q, b * r * q, 2) for z, q in ((.006, .30), (.018 + r * .08, .27), (.022 + r * .15, .13), (.023 + r * .16, .02))], n_seg=8, mats="gema", pesos=pesos))

    # ------------------------------------------------------------ tronco: colete escuro, túnica bordada, faixa carmim atravessada
    TR = [(1.140, .212, .168, .0), (1.240, .204, .158, .002), (1.340, .222, .170, .008), (1.440, .256, .192, .016), (1.550, .284, .206, .020), (1.640, .286, .198, .012), (1.725, .252, .168, .000), (1.790, .172, .130, -.002), (1.830, .110, .105, .004)]
    pt = [hips, {"hips": .4, "spine": .6}, {"spine": .8, "chest": .2}, {"spine": .3, "chest": .7}] + [chest] * 5
    add(loft("tronco", anel(TR, 2.35), n_seg=26, mats="colete", pesos=pt))

    def pele_tronco(y, ang, h):
        rx, rz, cz = (np.interp(y, [t[0] for t in TR], [t[k] for t in TR]) for k in (1, 2, 3))
        c, s = np.sin(ang), np.cos(ang)
        e = 2 / 2.35
        q = v3(np.sign(c) * abs(c) ** e * rx, y, cz + np.sign(s) * abs(s) ** e * rz)
        return q + unit(v3(c / rx, 0, s / rz)) * h
    pesos_y = lambda y: {"chest": float(np.clip((y - 1.28) / .16, .001, 1)), "spine": 1.001 - float(np.clip((y - 1.28) / .16, 0, 1))}
    for s in (-1, 1):
        add(bulbo("peitoral%d" % s, (s * .118, 1.600, .135), (.130, .090, .078), n_seg=12, n_an=6, mats="tunica", pesos=chest))
    add(casca("tunica", lambda s_, t, h: pele_tronco(1.775 - .335 * s_, np.radians(-52 + 104 * t) * (1 - .25 * s_), .012 + .050 * np.exp(-((s_ - .42) / .30) ** 2) + h), 7, 11, ("tunica", "ouro", "escuro"), chest, borda=(.05, .04), relevo=.006, esp=.008, lados="i"))
    # faixa: nasce no ombro da lança e desce para o outro lado da cintura, com dobras fundas
    nu, nv = 9, 15
    G = np.zeros((nu, nv, 3))
    for j, t in enumerate(np.linspace(0, 1, nv)):
        ang, y = np.radians(46 - 118 * t), 1.735 - .455 * t ** 1.10
        for i, u in enumerate(np.linspace(-1, 1, nu)):
            l = .068 + .030 * np.sin(np.pi * t) + .012 * t
            yy = y + u * l * .92
            aa = ang + u * l * .95
            busto = .058 * np.exp(-((yy - 1.60) / .085) ** 2) * np.exp(-((abs(np.degrees(aa)) - 32) / 34) ** 2)
            G[i, j] = pele_tronco(yy, aa, .026 + busto + .016 * np.cos(u * 6.8 + t * 3) - .010 * u * u)
    add(pano_fora("faixa_peito", G, .016, ("carmim", "carmim_dentro"), lambda i, j: pesos_y(G[i, j][1]), lambda c: v3(c[0], 0, c[2])))
    for k, (a0, a1, y0, y1) in enumerate(((58, 40, 1.72, 1.30), (-52, -40, 1.72, 1.32))):                    # tiras de couro com fivela
        pts = [pele_tronco(y0 + (y1 - y0) * t, np.radians(a0 + (a1 - a0) * t), .020 + .030 * np.exp(-((t - .35) / .25) ** 2)) for t in np.linspace(0, 1, 7)]
        add(tubo("tira_peito%d" % k, pts, [.026] * 7, n_seg=6, achata=(1.0, .34), expo=4, mats="couro", pesos=[pesos_y(q[1]) for q in pts], cima=(0, .1, 1)))
        c = pts[3]
        add(tubo("tira_fivela%d" % k, [c + (0, .034, .004), c, c - (0, .034, .004)], [.036] * 3, n_seg=6, achata=(1.0, .42), expo=4, mats="ouro", pesos=[pesos_y(c[1])] * 3, cima=(0, .1, 1)))
    # pescoço grosso, gola escura
    add(loft("pescoco", anel([(1.78, .098, .094, .004), (1.86, .084, .086, .016), (1.95, .080, .086, .024)], 2.1), n_seg=14, mats="pele", pesos=[chest, {"chest": .5, "head": .5}, head]))
    add(loft("gola", anel([(1.770, .145, .125, .002), (1.800, .136, .124, .004), (1.822, .118, .114, .006), (1.822, .100, .098, .006)], 2.2), n_seg=16, mats=["colete", "ouro", "ouro"], pesos=chest, tampa=(False, False)))

    # ------------------------------------------------------------ manto: rolo de pano nos ombros, caimento no ombro nu e capa rasgada
    cur, ws = [], []
    for a in np.linspace(np.radians(-128), np.radians(128), 19):                                          # por trás do pescoço, de broche a broche
        q = abs(a) / np.radians(128)
        cur.append(v3(np.sin(a) * (.205 + .030 * q), 1.800 + .035 * np.cos(a) - .060 * q ** 3, -np.cos(a) * .170 - .005))
        ws.append(chest)
    for k, (dr, dy, r) in enumerate(((0, 0, .062), (.045, -.050, .058), (-.035, .035, .044))):
        cc = [q + unit(v3(q[0], 0, q[2])) * dr + Y * (dy + .012 * np.sin(i * 1.3 + k * 2)) for i, q in enumerate(cur)]
        add(tubo("manto_rolo%d" % k, cc, [r * (.55 + .45 * np.sin(np.pi * np.clip(i / 18, .12, .88))) * (1 + .10 * np.sin(i * 2.1 + k)) for i in range(19)], n_seg=8, achata=(1, .85), mats="carmim", pesos=ws, cima=(0, 1, .1)))
    oL = J["upper_arm.L"]

    def ombro_pano(s_, t, h):                                                                              # pano drapeado por cima do ombro nu
        a = np.radians(-38 + 122 * s_)
        b = np.radians(-88 + 176 * t)
        cb, sb = np.cos(b) ** .75, np.sign(np.sin(b)) * abs(np.sin(b)) ** .9
        n = v3(-np.sin(a) * cb, np.cos(a) * cb, sb)
        dobra = .012 * np.sin(t * 21) * s_
        return oL + v3(.014, .012, 0) + n * (v3(.142, .128, .158) * (1 + .13 * s_ ** 2) + h + dobra) + v3(0, -.045 * s_ ** 3 * (1 + .5 * np.sin(t * 9)), 0)
    add(para_fora(casca("ombro_pano", ombro_pano, 6, 15, ("carmim", "ouro", "carmim_dentro"), {"ombreira.L": .8, "chest": .2}, borda=(.10, .04), relevo=.006, esp=.012, lados="f"), lambda c: c - oL))
    rng = np.random.default_rng(11)

    def rasgo(n, forte, semente):                                                                         # barra rasgada: dentes de tamanhos diferentes
        r = np.random.default_rng(semente)
        d = r.random(n) * forte
        d[1::2] *= .35
        return d
    nu, nv = 21, 11
    G = np.zeros((nu, nv, 3))
    ra = rasgo(nu, .20, 3)
    for i, u in enumerate(np.linspace(-1, 1, nu)):
        for j, t in enumerate(np.linspace(0, 1, nv)):
            a = u * np.radians(82 - 14 * t)
            R_ = .235 + .190 * t ** .8
            dob = (.010 + .030 * t) * np.sin(u * 13 + .6)
            G[i, j] = v3(np.sin(a) * (R_ + .045 + dob), 1.775 - (1.265 - ra[i] + .09 * abs(u)) * t, -.010 - np.cos(a) * (R_ * .82 + dob) - .110 * t)
    def pc(i, j):
        u, t = -1 + 2 * i / (nu - 1), j / (nv - 1)
        l = np.clip(abs(u) * 1.25, 0, 1)
        r = [(1 - l, peso_corrente("capa_c", t)), (l, peso_corrente("capa_r" if u > 0 else "capa_l", t))]
        return chest if j == 0 else mistura_pesos([(max(0, .8 - t * 5), chest)] + r)
    add(pano_fora("capa", G, .014, ("carmim", "carmim_dentro"), pc, lambda c: v3(c[0], 0, c[2])))
    # aba do manto que cai na frente do ombro de armadura
    nu2, nv2 = 6, 7
    G2 = np.zeros((nu2, nv2, 3))
    for i, u in enumerate(np.linspace(0, 1, nu2)):
        for j, t in enumerate(np.linspace(0, 1, nv2)):
            G2[i, j] = v3(.190 + .125 * u + .02 * t, 1.700 - (.330 + .07 * (1 - abs(u - .3))) * t, .185 - .055 * u + .035 * np.sin(np.pi * t) + .012 * np.sin(u * 9))
    add(pano_fora("manto_aba", G2, .012, ("carmim", "carmim_dentro"), lambda i, j: {"chest": 1 - .25 * j / 6, "spine": .001 + .25 * j / 6}, lambda c: v3(0, 0, 1)))
    disco("broche_r", v3(.176, 1.705, .186), (.25, .15, 1), .062, chest)
    disco("broche_l", v3(-.186, 1.712, .170), (-.30, .15, 1), .056, chest)

    # ------------------------------------------------------------ cinturão largo de rei, placa da estrela, bolsas e tiras
    add(loft("quadril", anel([(.900, .110, .115, 0), (.960, .195, .160, 0), (1.040, .222, .176, 0), (1.160, .214, .170, 0)], 2.4), n_seg=18, mats="colete", pesos=hips))
    cin = lambda y, r: (v3(0, y, .003), X * (.216 + r), Z * (.172 + r), 2.4)
    add(loft("cinto", [cin(1.080, .004), cin(1.078, .034), cin(1.096, .038), cin(1.100, .030), cin(1.230, .024), cin(1.234, .032), cin(1.252, .028), cin(1.250, .0)], n_seg=26,
             mats=["ouro", "ouro", "ouro", "cinto", "ouro", "ouro", "ouro"], pesos=hips, tampa=(False, False)))

    def placa(u, v, h):
        a = u * .50
        return v3(np.sin(a) * .262, 1.166 + v * .100, .003 + np.cos(a) * .218 + h)
    add(painel("cinto_placa", [(-1, .30), (-.72, .78), (-.30, 1.02), (0, 1.12), (.30, 1.02), (.72, .78), (1, .30), (1, -.30), (.72, -.78), (.30, -1.02), (0, -1.12), (-.30, -1.02), (-.72, -.78), (-1, -.30)], placa,
               mats=("cinto", "ouro"), pesos=hips, moldura=.16, relevo=.012, fundo=.030))
    disco("cinto_disco", v3(0, 1.166, .226), (0, 0, 1), .082, hips)
    for i, (g, y, w_, h_, p_) in enumerate(((-58, 1.030, .050, .062, .034), (-84, 1.035, .046, .070, .036), (66, 1.040, .050, .060, .034), (92, 1.030, .058, .070, .040), (150, 1.035, .062, .062, .040))):
        a = np.radians(g)
        d = v3(np.sin(a), 0, np.cos(a))
        t = np.cross(Y, d)
        c = d * v3(.262, 0, .216) + Y * y
        wq = {"hips": .8, "thigh.R" if g > 0 else "thigh.L": .2}
        add(loft("bolsa%d" % i, [(c + Y * dy * h_, t * w_ * q, d * p_ * q, 3.6) for dy, q in ((-1, .55), (-.93, .86), (-.3, 1.05), (.5, 1.0), (.85, .86), (.95, .5))], n_seg=10, mats="couro", pesos=wq, fase=np.pi / 10))
        add(loft("bolsa_aba%d" % i, [(c + d * .004 + Y * dy * h_, t * w_ * q, d * p_ * q, 3.6) for dy, q in ((.02, 1.0), (.0, 1.14), (.55, 1.14), (.95, .98), (1.08, .5))], n_seg=10, mats="couro_claro", pesos=wq, fase=np.pi / 10, tampa=(False, True)))
        add(bulbo("bolsa_botao%d" % i, c + d * p_ * 1.13 + Y * h_ * .12, (.012, .012, .012), n_seg=6, n_an=3, mats="ouro", pesos=wq))
    for i, (g, l) in enumerate(((-34, .20), (-44, .15), (40, .19), (50, .24))):
        a = np.radians(g)
        d = v3(np.sin(a), 0, np.cos(a))
        c = d * v3(.246, 0, .204) + Y * 1.085
        t = np.cross(Y, d)
        q0 = "saia_r_1" if g > 0 else "saia_l_1"
        add(loft("tira%d" % i, [(c + d * (.012 + .070 * u) - Y * l * u, t * .017 * q, d * .008, 4) for u, q in ((0, 1), (.5, 1), (.78, 1), (.80, 1.25), (1.0, 1.25), (1.08, .4))], n_seg=6, mats=["couro_claro", "couro_claro", "ouro", "ouro", "ouro"], pesos={"hips": .5, "aba_1": .25, q0: .25}))

    # ------------------------------------------------------------ saia de panos soltos: carmim, carvão e linho rasgado, cada um numa camada
    def pesos_saia(ang, t):
        c, s = np.cos(ang), np.sin(ang)
        r = [(max(0, c) ** 2, peso_corrente("aba", t)), (s * s, peso_corrente("saia_r" if s > 0 else "saia_l", t)), (max(0, -c) ** 2, peso_corrente("saia_c", t))]
        return mistura_pesos([(max(0, .75 - t * 5), hips)] + r)

    def saia(nome, a0, a1, comp, camada, mats, nu, ponta, forte, semente, nv=7, dobras=9):
        G = np.zeros((nu, nv, 3))
        ra = rasgo(nu, forte, semente)
        W = {}
        for i, k in enumerate(np.linspace(0, 1, nu)):
            for j, t in enumerate(np.linspace(0, 1, nv)):
                a = np.radians(a0 + (a1 - a0) * (.5 + (k - .5) * (1 + .10 * t)))
                q = t ** .85
                e = camada + (.004 + .020 * t) * np.sin(k * dobras + semente)
                L = comp - ra[i] + ponta(k)
                G[i, j] = v3(np.sin(a) * (.216 + .165 * q + e), 1.130 - L * t, np.cos(a) * (.176 + .165 * q + e))
                W[i, j] = pesos_saia(a, t * L / .77)
        add(pano_fora(nome, G, .011, mats, lambda i, j: W[i, j], lambda c: v3(c[0], 0, c[2])))
    car, cav, lin = ("carmim", "carmim_dentro"), ("carvao", "carvao"), ("linho", "linho")
    saia("saia_fundo", 58, 302, .800, .0, car, 27, lambda k: 0, .20, 4, dobras=26)
    saia("saia_linho", 2, 40, .820, .010, lin, 7, lambda k: 0, .16, 9)
    saia("saia_carvao_r", 8, 84, .640, .026, cav, 11, lambda k: .12 * np.sin(np.pi * k), .06, 5)
    saia("saia_carvao_l", -88, -30, .400, .026, cav, 9, lambda k: .08 * (1 - k), .05, 6)
    saia("saia_lado_r", 74, 122, .690, .040, car, 8, lambda k: .13 * (1 - abs(2 * k - 1)), .04, 7)
    saia("saia_lado_l", -124, -58, .660, .044, car, 10, lambda k: .17 * (1 - abs(2 * k - .7)), .04, 8)
    saia("saia_frente", -25, 14, .560, .046, car, 9, lambda k: .22 * (1 - abs(2 * k - 1.35)), .0, 2, dobras=6)

    # ------------------------------------------------------------ pernas: calça larga de linho, joelheira, greva em três placas, bota
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    pw = [{"hips": .7, "thigh.R": .3}, {"hips": .2, "thigh.R": .8}, {"thigh.R": 1}, {"thigh.R": 1}, {"thigh.R": .85, "shin.R": .15}, {"thigh.R": .5, "shin.R": .5}, {"thigh.R": .2, "shin.R": .8}]
    add(membro("calca", q + (0, .05, 0), k - (0, .05, 0), [(0, .130, .145), (.22, .146, .156), (.50, .146, .156, .004, 0), (.72, .150, .160, .006, 0), (.86, .142, .150, .004, 0), (.95, .112, .122), (1.03, .084, .092)], n_seg=16, mats="linho", pesos=pw, expo=2.1), True)
    add(membro("panturrilha", k, ft, [(-.06, .084, .090), (.10, .084, .096, 0, -.012), (.35, .092, .106, 0, -.020), (.70, .072, .082, 0, -.010), (1, .066, .072)], n_seg=12, mats="couro", pesos=[{"thigh.R": .4, "shin.R": .6}] + [{"shin.R": 1}] * 4, expo=2.1), True)

    def greva(ini, fim, bico, folga):
        def f(s_, t, h):
            b = np.radians(-104 + 208 * t)
            u = ini + (fim - ini) * s_
            c = k + (ft - k) * u
            r = np.interp(u, (0, .15, .45, .8, 1), (.112, .116, .114, .092, .098)) + folga * (1 - s_ * .5)
            pt_ = max(0, 1 - abs(b) / .75)
            return c + v3(np.sin(b) * r, -bico * s_ * pt_, np.cos(b) * r * 1.16 + .016 * max(0, np.cos(b)) ** 4) + unit(v3(np.sin(b), 0, np.cos(b))) * h
        return f
    eixo_p = lambda c: c - (k + (ft - k) * np.clip((k[1] - c[1]) / (k[1] - ft[1]), 0, 1))
    for i, (a, b_, bi, fo) in enumerate(((.44, .98, .0, .0), (.26, .54, .045, .010), (.08, .34, .050, .020))):
        add(para_fora(casca("greva%d" % i, greva(a, b_, bi, fo), 3, 9, ("bronze", "ouro", "couro"), {"shin.R": 1}, borda=(.12, .06), relevo=.008, esp=.012, lados="ftb"), eixo_p), True)

    def joelho(u, v, h):
        return k + v3(u * .112, .030 + v * .135, .132 - abs(u) ** 1.7 * .080 + (1 - abs(v)) * .020) + Z * h
    add(painel("joelheira", [(-.72, .80), (0, 1.0), (.72, .80), (1, .1), (.70, -.55), (0, -1.05), (-.70, -.55), (-1, .1)], joelho, mats=("bronze", "ouro"), pesos={"thigh.R": .4, "shin.R": .6}, moldura=.22, relevo=.014, fundo=.034, pico=.030, forro="couro"), True)
    add(membro("joelho_tira", q, k, [(.90, .118, .126), (.90, .128, .136), (.95, .122, .130), (.95, .100, .108)], n_seg=14, mats="couro", pesos={"thigh.R": .7, "shin.R": .3}, tampa=(False, False)), True)
    bx = ft[0] + .005
    an = []
    for z, rx, h, ex in ((-.145, .056, .110, 2.8), (-.130, .076, .150, 3), (-.052, .086, .190, 2.8), (.038, .090, .185, 2.6), (.115, .098, .150, 2.7), (.195, .097, .124, 2.7), (.255, .074, .098, 2.4), (.276, .032, .062, 2.2)):
        an.append((v3(bx, .030 + h / 2, ft[2] + z), X * rx, Y * h / 2, ex))
    add(loft("bota", an, n_seg=14, mats="bronze", pesos={"foot.R": 1}, fase=np.pi / 14), True)
    an = []
    for z, rx, h in ((-.163, .052, .046), (-.150, .084, .056), (-.052, .092, .050), (.038, .097, .050), (.138, .109, .052), (.226, .104, .052), (.284, .074, .052), (.305, .032, .044)):
        an.append((v3(bx, .052 - h / 2, ft[2] + z), X * rx, Y * h / 2, 4))
    add(loft("bota_sola", an, n_seg=12, mats="couro", pesos={"foot.R": 1}, fase=np.pi / 12), True)
    add(loft("tornozelo", [(v3(bx, y, ft[2] - .002), X * r, Z * r * 1.14) for y, r in ((.140, .076), (.138, .096), (.175, .108), (.215, .104), (.222, .074))], n_seg=14, mats=["ouro", "bronze", "bronze", "ouro"], pesos={"foot.R": .7, "shin.R": .3}, tampa=(False, False)), True)
    for i, (z, rx, h) in enumerate(((.045, .092, .188), (.110, .101, .156), (.172, .102, .134))):          # lâminas do peito do pé
        add(loft("bota_lame%d" % i, [(v3(bx, .030 + h * .5, ft[2] + z + dz), X * (rx + e), Y * (h * .5 + e), 2.7) for dz, e in ((-.026, -.012), (-.024, .010), (.016, .006), (.018, -.014))], n_seg=12, mats=["ouro", "bronze", "ouro"], pesos={"foot.R": 1}, fase=np.pi / 12, tampa=(False, False)), True)

    # ------------------------------------------------------------ braços: o nu e tatuado em -X, o de armadura em +X
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    esq = lambda p: P.append(espelhar(p, troca_lado))                                                     # desenha em +X e guarda só o outro lado
    pb = [{"chest": .7, "upper_arm.R": .3}, {"chest": .25, "upper_arm.R": .75}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": .85, "forearm.R": .15}, {"upper_arm.R": .4, "forearm.R": .6}]
    dp = unit(ha - fa)
    esq(membro("nu_braco", ua + (-.06, .016, 0), fa + dp * .04, [(0, .088, .100), (.16, .112, .122, .010, 0), (.34, .108, .112, .012, .004), (.50, .088, .102, .002, .010), (.66, .084, .106, .0, .014), (.86, .068, .080, 0, .004), (1, .064, .074)], n_seg=16, mats="pele", pesos=pb, expo=2.1))
    esq(membro("nu_antebraco", fa - dp * .02, ha + dp * .01, [(0, .066, .074), (.12, .082, .086, .006, 0), (.30, .088, .088, .008, 0), (.55, .072, .074, .004, 0), (.80, .054, .058), (1, .046, .052)], n_seg=16, mats="pele",
               pesos=[{"upper_arm.R": .4, "forearm.R": .6}, {"forearm.R": 1}, {"forearm.R": 1}, {"forearm.R": 1}, {"forearm.R": .9, "hand.R": .1}, {"forearm.R": .5, "hand.R": .5}], expo=2.1))
    add(membro("manga", ua + (-.05, .012, 0), fa + dp * .05, [(0, .090, .100), (.20, .104, .112), (.45, .098, .106), (.70, .088, .098), (.84, .094, .100), (1, .070, .078)], n_seg=14, mats="linho", pesos=pb[:2] + pb[2:3] * 2 + pb[5:], expo=2.1))
    add(membro("bracal", fa, ha, [(-.03, .062, .068), (-.05, .092, .100), (.03, .098, .106), (.08, .090, .098), (.34, .086, .094), (.40, .092, .100), (.44, .084, .090), (.76, .068, .074), (.78, .080, .086), (.93, .084, .090), (.95, .060, .066)], n_seg=16,
               mats=["ouro", "ouro", "bronze", "bronze", "ouro", "ouro", "bronze", "ouro", "bronze", "ouro"], pesos={"forearm.R": 1}, tampa=(False, False), expo=2.2))
    fora = unit(v3(1, 0, -.25) - dp * (v3(1, 0, -.25) @ dp))

    def cotovelo(u, v, h):                                                                               # ponta da braçadeira que passa do cotovelo
        c = fa + (ha - fa) * (.16 - v * .46)
        return c + np.cross(fora, dp) * u * .084 + fora * (.094 - u * u * .046 + (v + 1) * .020 + h)
    add(painel("bracal_bico", [(-.8, -.9), (0, -1.05), (.8, -.9), (1, .0), (.60, .60), (0, 1.15), (-.60, .60), (-1, .0)], cotovelo, mats=("bronze", "ouro"), pesos={"forearm.R": 1}, moldura=.24, relevo=.010, fundo=.014, pico=.014, forro="couro"))
    E_ = .66                                                                                              # punho fechado em volta do cabo, eixo Z
    mt = ha + PEGA

    def punho(nome, dorso, dedo, poe, abre=1.0):
        an = [(mt + v3(dx, -t, 0) * E_, X * rx * E_, Z * rz * E_, 3.0) for t, rx, rz, dx in ((-.19, .080, .092, .0), (-.10, .100, .118, .026), (-.03, .088, .134, .072), (.05, .080, .138, .086), (.10, .062, .130, .074), (.128, .030, .110, .055))]
        poe(loft(nome + "_dorso", an, n_seg=12, mats=dorso, pesos=[{"forearm.R": .4, "hand.R": .6}] + [{"hand.R": 1}] * 5))
        for i in range(4):
            z = -.105 + .070 * i
            cur, ra = [], []
            for a, r in ((-38, .038), (-66, .044), (-98, .042), (-134, .039), (-170, .040), (-205, .035), (-226, .026)):
                a = np.radians(-38 + (a + 38) * abre)
                rr = .084 * (1.10 if r == .044 else 1) * (1 + (1 - abre) * .9)
                cur.append(mt + v3(np.cos(a) * rr, np.sin(a) * rr, z) * E_)
                ra.append(r * E_)
            poe(tubo("%s_dedo%d" % (nome, i), cur, ra, n_seg=6, achata=(.93, 1.0), expo=2.6, mats=dedo, pesos={"hand.R": 1}))
        poe(tubo(nome + "_polegar", [mt + v3(*q_) * E_ for q_ in ((.02, .115, .09), (-.058, .090, .120), (-.112, .022, .118), (-.116, -.052, .090), (-.095, -.080, .070))], [r * E_ for r in (.044, .047, .044, .038, .022)], n_seg=6, expo=2.6, mats=dedo[0], pesos={"hand.R": 1}))
    punho("manopla", "bronze", ["bronze", "ouro", "bronze", "couro", "couro", "couro"], add)
    punho("mao_nua", "pele", ["pele"] * 6, esq, .80)
    add(membro("manopla_punho", fa, ha, [(.84, .058, .064), (1.0, .056, .062), (1.14, .050, .058)], n_seg=12, mats="couro", pesos=[{"forearm.R": 1}, {"forearm.R": .5, "hand.R": .5}, {"hand.R": 1}], tampa=(False, False)))

    # ------------------------------------------------------------ ombreira enorme em quatro placas, só no braço da lança
    def ombro(a0, a1, Rx, Ry, Rz, dx, dy, abre_):
        def f(s_, t, h):
            a = np.radians(a0 + (a1 - a0) * (s_ + .08 * np.exp(-((t - .5) / .20) ** 2) * max(0, s_ - .4)))
            b = np.radians(-84 + 168 * t)
            cb, sb = np.cos(b) ** .7, np.sign(np.sin(b)) * abs(np.sin(b)) ** .9
            n = v3(np.sin(a) * cb, np.cos(a) * cb, sb)
            return ua + v3(dx, dy, 0) + n * (v3(Rx, Ry, Rz) * (1 + abre_ * s_ ** 2) + h)
        return f
    for i, (arg, w) in enumerate((((84, 122, .168, .172, .178, .004, -.050, .06), .75), ((74, 108, .178, .176, .188, .004, -.020, .07), .55), ((60, 96, .184, .176, .196, .004, .004, .08), .30))):
        add(casca("ombreira_baixo%d" % i, ombro(*arg), 3, 11, ("bronze", "ouro", "couro"), {"ombreira.R": 1 - w, "upper_arm.R": w}, borda=(.26, .05), relevo=.008, esp=.010, lados="ftb"))
    add(casca("ombreira", ombro(-46, 74, .184, .178, .204, .002, .016, .11), 7, 13, ("bronze", "ouro", "couro"), {"ombreira.R": 1}, borda=(.12, .06), relevo=.012, esp=.016, lados="iftb"))
    add(casca("ombreira_gola", lambda s_, t, h: ua + v3(-.085 - .012 * s_, .150 + .085 * s_, -.115 + .230 * t) + v3(-.35, .25, 0) * h - X * .030 * (2 * t - 1) ** 2, 2, 7, ("bronze", "ouro", "couro"), {"ombreira.R": 1}, borda=(.24, .08), relevo=.008, esp=.012, lados="ftb"))

    # ------------------------------------------------------------ rosto: queixo e barba à mostra debaixo do elmo
    add(loft("rosto", anel([(1.900, .052, .050, CZ + .050), (1.925, .080, .086, CZ + .030), (1.970, .098, .114, CZ + .012), (2.030, .108, .128, CZ), (2.110, .110, .130, CZ)], 2.2), n_seg=18, mats="pele", pesos=head))
    add(loft("nariz", [(v3(0, y, CZ + z), X * r, Z * d_, 2) for y, z, r, d_ in ((1.992, .124, .020, .014), (2.000, .132, .024, .024), (2.030, .130, .016, .024))], n_seg=8, mats="pele", pesos=head))
    add(tubo("boca", [(-.036, 1.956, CZ + .108), (0, 1.960, CZ + .124), (.036, 1.956, CZ + .108)], (.004, .010, .004), n_seg=6, achata=(1, .8), mats="boca", pesos=head, cima=(0, 1, .1)))

    def barba(s_, t, h):                                                                                  # da costeleta ao queixo, aberta em volta da boca
        b = np.radians(-96 + 192 * t)
        f = max(0, np.cos(b)) ** 3
        y = 1.930 + .088 * (1 - f) - (.085 + .020 * f + .045 * (1 - f)) * s_
        k_ = np.interp(y, (1.85, 1.89, 1.93, 1.98, 2.03), (.55, .84, .98, 1.02, 1.02))
        return v3(np.sin(b) * .108 * k_, y, CZ + .010 + np.cos(b) * (.122 + .010 * s_) * k_) + unit(v3(np.sin(b), -.2, np.cos(b))) * (h + .010 + .010 * np.sin(np.pi * s_))
    add(para_fora(casca("barba", barba, 5, 17, ("barba", "barba", "barba"), head, borda=(.05, .05), relevo=.0, esp=.030, lados=""), lambda c: v3(c[0], 0, c[2])))
    add(loft("barba_queixo", [(v3(0, y, CZ + z), X * r, Z * d_, 2.2) for y, z, r, d_ in ((1.905, .086, .058, .044), (1.870, .096, .048, .040), (1.838, .102, .030, .026), (1.812, .104, .004, .004))], n_seg=10, mats="barba", pesos=head))
    for s in (-1, 1):
        add(tubo("bigode%d" % s, [(0, 1.984, CZ + .130), (s * .030, 1.980, CZ + .126), (s * .058, 1.958, CZ + .106), (s * .068, 1.925, CZ + .090)], (.010, .014, .013, .006), n_seg=6, mats="barba", pesos=head, cima=(0, 1, .2)))

    # ------------------------------------------------------------ elmo liso, viseira com fenda, coroa baixa na testa
    H = [(2.010, .124, .140, CZ - .010), (2.060, .134, .152, CZ - .008), (2.120, .138, .158, CZ - .006), (2.170, .130, .150, CZ - .006), (2.215, .108, .128, CZ - .008), (2.248, .070, .086, CZ - .012), (2.264, .022, .028, CZ - .014)]
    add(loft("elmo", anel(H, 2.1), n_seg=26, mats="ouro_velho", pesos=head, tampa=(False, True)))

    def testa(y, b, h):
        m = abs(b) / 1.42
        cunha = .034 * max(0, 1 - m) ** 1.3
        k_ = np.interp(y, (1.88, 1.96, 2.04, 2.12, 2.18, 2.24), (.90, .97, 1.0, 1.0, .95, .80))
        return v3(np.sin(b) * .144 * k_, y, CZ - .008 + np.cos(b) * .160 * k_ + cunha * np.interp(y, (1.90, 2.02, 2.12, 2.22), (.6, 1.0, 1.0, .5))) + unit(v3(np.sin(b), 0, np.cos(b))) * h
    ang = lambda t: np.radians(-86 + 172 * t)
    fenda = lambda b: 2.072 + .020 * min(1, abs(b) / 1.0)

    def baixo(b):                                                                                         # nariz no meio, boca livre, bochecha comprida
        b = abs(b)
        return 2.026 - .046 * np.exp(-(b / .15) ** 2) - .118 * np.clip((b - .42) / .26, 0, 1) ** .8 + .030 * np.clip((b - 1.15) / .3, 0, 1)
    add(casca("viseira_baixo", lambda s_, t, h: testa(fenda(ang(t)) - .010 + (baixo(ang(t)) - fenda(ang(t)) + .010) * s_, ang(t), h), 5, 21, ("ouro_velho", "ouro", "escuro"), head, borda=(.09, .04), relevo=.006, esp=.012, lados="ftb"))
    dente = lambda b: max(0, 1 - abs(((np.degrees(b) + 15) % 30) - 15) / 13)                              # sete pontas baixas: a coroa
    add(casca("coroa", lambda s_, t, h: testa(fenda(ang(t)) + .010 + s_ * (.040 + (.026 + .034 * np.exp(-(ang(t) / .30) ** 2)) * dente(ang(t))), ang(t), h + .008 + .006 * s_), 3, 47, ("ouro_velho", "ouro", "escuro"), head, borda=(.16, .015), relevo=.006, esp=.014, lados="iftb"))
    add(casca("fenda", lambda s_, t, h: testa(2.045 + .070 * s_, ang(t) * .97, h - .014), 2, 13, ("escuro", "escuro", "escuro"), head, relevo=.0, esp=.006, lados=""))
    add(tubo("elmo_quilha", suave([testa(2.140, 0, .010), (0, 2.215, CZ + .122), (0, 2.262, CZ + .040), (0, 2.270, CZ - .040), (0, 2.215, CZ - .130), (0, 2.120, CZ - .168), (0, 2.030, CZ - .160)], 12), raios((.008, .012, .014, .014, .012, .008), 12), n_seg=5, mats="ouro", pesos=head, cima=(1, 0, 0)))
    add(loft("coroa_gema", [(testa(2.112, 0, .016) + v3(0, 0, z), X * r * .75, Y * r, 2) for z, r in ((0, .016), (.008, .014), (.014, .004))], n_seg=6, mats="gema", pesos=head))
    # asas do elmo: duas camadas de penas de metal que sobem e varrem para trás
    raiz = v3(.142, 2.085, CZ - .010)
    for cam, (n, comp, larg, dx) in enumerate(((8, 1.0, .030, .010), (6, .58, .026, .024))):
        for i in range(n):
            t = i / (n - 1)
            el = np.radians(62 - 80 * t)                                                                  # da mais alta à mais deitada
            m = comp * (.480 - .230 * t ** .8)
            d = v3(.36 - .06 * t, np.sin(el), -np.cos(el) * .95)
            a = raiz + v3(dx, .034 * (1 - 2 * t), -.012 - .030 * t)
            b = a + unit(d) * m
            sobe = unit(np.cross(d, X))
            sobe = sobe * np.sign(sobe @ v3(0, .5, .6))
            cur = suave([a, a + (b - a) * .35 - sobe * m * .10 + X * .012, a + (b - a) * .72 - sobe * m * .09, b + sobe * m * .06], 6)
            add(tubo("asa_p%d_%d" % (cam, i), cur, [larg * q_ * (1.1 - .3 * t) for q_ in (.60, 1.0, 1.06, .92, .60, .04)], n_seg=6, achata=(1.0, .26), cima=(1, 0, 0), expo=2.0, mats="ouro", pesos=head, tampa=(False, False)), True)
    add(loft("asa_raiz", [(raiz + v3(x, -.004, -.004), Z * r * 1.05, Y * r, 2) for x, r in ((-.012, .050), (.022, .052), (.032, .044), (.032, .030), (.040, .026), (.046, .006))], n_seg=14, mats=["ouro", "ouro", "ouro_fundo", "ouro", "ouro"], pesos=head), True)
    for i, g in enumerate((-64, -38, -13, 13, 38, 64)):                                                    # tiras de metal da nuca até os ombros
        a = np.radians(180 + g)
        d = v3(np.sin(a), 0, np.cos(a))
        c = v3(0, 0, CZ - .010)
        cur = [c + d * r + Y * y for y, r in ((2.030, .150), (1.970, .158), (1.910, .168), (1.860, .182))]
        add(tubo("elmo_tira%d" % i, cur, (.028, .031, .029, .010), n_seg=6, achata=(1.0, .30), expo=3, mats=["ouro", "ouro_velho", "ouro"], pesos=[head, head, {"head": .75, "chest": .25}, {"head": .55, "chest": .45}], cima=d))

    # ------------------------------------------------------------ lança: cabo de couro, anéis gravados, gema, lâmina larga com o fio em brasa
    g0, wl = J["lanca"], {"lanca": 1}
    no = lambda d, x=0.0, z=0.0: g0 + v3(x, -d, z)
    rod = lambda nome, lst, n_seg=10, mats="ouro", w=wl: add(loft(nome, [(no(d), X * r, Z * r, 2) for d, r in lst], n_seg=n_seg, mats=mats, pesos=w))
    rod("lc_cabo", [(-.56, .021), (-.30, .023), (0, .024), (.40, .024), (.78, .025)], 10, "cabo")
    rod("lc_pomo", [(-.66, .003), (-.62, .017), (-.575, .026), (-.560, .036), (-.545, .036), (-.535, .026)], 8)
    for i, d in enumerate((-.36, .30, .345, .50, .66)):
        l = .012 if i in (1, 2) else .024
        rod("lc_anel%d" % i, [(d - l, .024), (d - l * .9, .037), (d - l * .3, .032), (d + l * .3, .032), (d + l * .9, .037), (d + l, .024)], 12)
    rod("lc_luva", [(.700, .026), (.704, .040), (.725, .040), (.735, .034), (.790, .038), (.800, .050), (.820, .052), (.880, .044), (.930, .028)], 14, ["ouro", "ouro", "ouro", "ouro_fundo", "ouro", "ouro", "ouro", "ouro"])
    ps = []
    for s in (-1, 1):                                                                                     # garras de ouro que seguram a lâmina
        for x0, d0, x1, d1, l in ((.030, .850, .150, .770, .020), (.036, .885, .175, .860, .022), (.030, .925, .120, .985, .020)):
            q_ = losango("g", no(d0, s * x0), no(d1, s * x1), l, Z, .022, "ouro")
            q_.W = [wl] * len(q_.V)
            ps.append(q_)
            q_ = losango("g", no(d0, s * x0), no(d1, s * x1), l, -Z, .022, "ouro")
            q_.W = [wl] * len(q_.V)
            ps.append(q_)
    add(juntar("lc_garras", ps))
    for s in (1, -1):
        c = no(GEMA_D, 0, s * .034)
        add(loft("lc_engaste%d" % s, [(c + Z * s * z, X * r * .78, Y * r, 2) for z, r in ((-.010, .054), (.014, .056), (.022, .046), (.016, .040))], n_seg=14, mats="ouro", pesos=wl))
        add(loft("lc_gema%d" % s, [(c + Z * s * z, X * r * .74, Y * r, 2) for z, r in ((.010, .041), (.028, .034), (.038, .018), (.040, .003))], n_seg=10, mats="gema", pesos=wl))
    folha = lambda d: np.interp(d, (.870, .930, 1.00, 1.10, 1.22, 1.38, 1.54, 1.66, 1.72), (.030, .100, .124, .120, .104, .080, .048, .018, .0))
    ds = (.870, .930, 1.00, 1.10, 1.22, 1.38, 1.54, 1.66)
    add(loft("lc_fio", [(no(d), X * (folha(d) + .020), Z * .007, 1.35) for d in ds] + [(no(1.735), X * .002, Z * .002, 1.35)], n_seg=8, mats="fio", pesos=wl))
    add(loft("lc_lamina", [(no(d), X * folha(d), Z * (.020 - .010 * (d - .87) / .85), 1.35) for d in ds] + [(no(1.700), X * .002, Z * .002, 1.35)], n_seg=8, mats="lamina", pesos=wl))
    add(loft("lc_nervo", [(no(d), X * w_, Z * z, 1.6) for d, w_, z in ((.90, .022, .028), (1.10, .015, .024), (1.40, .009, .017), (1.62, .003, .008))], n_seg=6, mats="ouro", pesos=wl))
    for s in (-1, 1):                                                                                     # farpas da base da lâmina
        add(tubo("lc_farpa%d" % s, [no(1.00, s * .098), no(.940, s * .135), no(.872, s * .156), no(.800, s * .168)], (.030, .026, .016, .002), n_seg=4, achata=(1.0, .34), cima=(0, 0, 1), mats="fio", pesos=wl))

    # ------------------------------------------------------------ fogo da passiva: lâmina de chama por fora e línguas que voam para trás
    wf = {"fogo": 1}
    lar = lambda d: np.interp(d, (.90, 1.0, 1.20, 1.45, 1.70, 1.95, 2.12), (.06, .150, .150, .120, .085, .045, .003))
    for i, (z, k_, m_) in enumerate(((0, 1.0, "fogo"), (0, .62, "fogo_miolo"))):
        add(loft("fogo_folha%d" % i, [(no(d, .014 * np.sin(d * 11 + i), z), X * lar(d) * k_ * (1 + .12 * np.sin(d * 23)), Z * (.030 if i == 0 else .036), 1.5) for d in np.linspace(.92, 2.12 if i == 0 else 1.95, 13)], n_seg=8, mats=m_, pesos=wf))
    for i, (d0, s, l, r) in enumerate(((1.05, 1, .30, .040), (1.05, -1, .34, .042), (1.30, 1, .34, .040), (1.34, -1, .30, .038), (1.58, 1, .26, .030), (1.62, -1, .28, .030))):
        x0 = lar(d0) * .75
        cur = suave([no(d0 + .06, s * x0 * .6), no(d0 - l * .25, s * (x0 + .055)), no(d0 - l * .65, s * (x0 + .050)), no(d0 - l, s * (x0 + .105))], 7)
        add(tubo("fogo_lingua%d" % i, cur, raios((r * .7, r, r * .85, r * .5, .002), 7), n_seg=6, achata=(1.0, .55), cima=(0, 0, 1), mats="fogo", pesos=wf))
    return P
