"""Corpo do Aion, peça por peça, lido do sheet oficial (casaco azul de gola alta com ouro, relógio de
engrenagem no peito, pêndulo-estrela, saia longa azul e creme, cabelo revolto com mecha branca, espada-ponteiro).
Medidas em metros do jogo; 2,03 m com cabeça e cabelo de 0,37 m, perto de 5,5 cabeças.
O mesmo corpo serve às duas formas: o jogo mostra a espada só no Ponteiro.
Onde mudar a proporção: JUNTAS (esqueleto) e os números de cada peça em montar()."""
import numpy as np
from boneco.malha import (v3, unit, X, Y, Z, loft, membro, tubo, bulbo, pena, painel, pano_em_volta, espelhar, mecha, aro, chapa, circulo, dentes, estrela, mao, suave)
from boneco.pano import Correntes
from boneco.rig import Boneco, espelha_juntas, rot

MAO = 1.30
_H = v3(.362, 1.035, .016)
JUNTAS = espelha_juntas({
    "Root": (None, (0, 0, 0)),
    "hips": ("Root", (0, 1.05, 0)),
    "spine": ("hips", (0, 1.18, 0)),
    "chest": ("spine", (0, 1.34, 0)),
    "neck": ("chest", (0, 1.600, -.014)),
    "head": ("neck", (0, 1.680, -.004)),
    "ombreira.R": ("chest", (.232, 1.545, -.010)),
    "upper_arm.R": ("chest", (.232, 1.545, -.010)),
    "forearm.R": ("upper_arm.R", (.312, 1.285, -.018)),
    "hand.R": ("forearm.R", tuple(_H)),
    "dedos_1.R": ("hand.R", tuple(_H + v3(-.003, -.096, 0) * MAO)),
    "dedos_2.R": ("dedos_1.R", tuple(_H + v3(-.003, -.139, 0) * MAO)),
    "polegar.R": ("hand.R", tuple(_H + v3(-.012, -.040, .048) * MAO)),
    "punho.R": ("hand.R", tuple(_H + v3(-.041, -.062, 0) * MAO)),
    "runa.R": ("punho.R", tuple(_H + v3(-.030, -.060, 0) * MAO)),      # o círculo de conjuração olha para fora da palma
    "espada.R": ("punho.R", tuple(_H + v3(-.041, -.062, 0) * MAO)),     # osso próprio: some quando é arremessada
    "thigh.R": ("hips", (.108, 1.00, 0)),
    "shin.R": ("thigh.R", (.132, .555, .014)),
    "foot.R": ("shin.R", (.148, .118, -.022)),
})
del JUNTAS["espada.L"]                       # uma espada só, na mão +X
PUNHO = v3(*JUNTAS["punho.R"][1])


def cintura(ang, extra=0.0, larg=(.186, .150)):
    a = np.radians(ang)
    return v3(np.sin(a) * (larg[0] + extra), 0, np.cos(a) * (larg[1] + extra))


# ---- saia do casaco: nove correntes de três ossos, de costas a costas passando pela frente (abertura atrás)
SAIA_ANG = np.linspace(-176, 176, 9)
SAIA_T = np.linspace(0, 1, 4)


def saia_ponto(ang, t, fora=0.0):
    a = np.radians(ang)
    fr = max(0.0, np.cos(a))
    d = v3(np.sin(a) * 1.05, 0, np.cos(a))
    return cintura(ang, .004 + fora) + d * (.215 - .05 * fr) * t ** 1.05 + v3(0, 1.095 - (.735 - .05 * fr) * t, 0)


# ---- cabelo: cinco correntes de dois ossos, da nuca ao ombro. pêndulo: uma corrente na frente
CAB_U = np.linspace(-1, 1, 5)
CAB_T = np.linspace(0, 1, 3)


def cabelo_ponto(u, t, fora=0.0):
    f = np.radians(100 * u)
    topo = v3(np.sin(f) * (.112 + fora), 1.900 - .01 * abs(u), -.020 - (.108 + fora) * np.cos(f))
    barra = v3(np.sin(f) * (.165 + fora), 1.600 + .03 * abs(u), -.030 - (.170 + fora) * np.cos(f))
    q = topo + (barra - topo) * t
    b = .035 * np.sin(np.pi * t)
    return q + v3(np.sin(f) * b, 0, -np.cos(f) * b)


PEND = np.array([[(0, 1.055, .196), (0, .890, .226), (0, .700, .250)]], float)


def _perna_caps():
    o, c = (0, 0, 0), [("hips", (0, -.04, 0), "hips", (0, .05, 0), .165)]
    for l in "RL":
        c += [("thigh." + l, o, "shin." + l, (0, 0, .02), .158), ("shin." + l, (0, 0, .02), "foot." + l, o, .130)]
    return c


SAIA = Correntes("skirt", [[saia_ponto(a, t) for t in SAIA_T] for a in SAIA_ANG], "hips", _perna_caps(), arrasto=2.0, forma=17.0, perfil=(0, 1.0, .55, .30), ondas=2.2, folga=(.55, 1.15))
CABELO = Correntes("hair", [[cabelo_ponto(u, t) for t in CAB_T] for u in CAB_U], "head", [("chest", (0, .12, 0), "neck", (0, .02, 0), .125)], arrasto=2.0, forma=26.0, perfil=(0, 1.0, .6), ondas=2.2, acompanha=.85, folga=(.6, 1.2))
PENDULO = Correntes("pendulo", PEND, "hips", [("thigh.R", (0, 0, 0), "shin.R", (0, 0, 0), .165), ("thigh.L", (0, 0, 0), "shin.L", (0, 0, 0), .165), ("hips", (0, 0, 0), "hips", (0, -.2, .02), .19)], vizinhas=False, arrasto=1.2, forma=14.0, perfil=(0, 1.0, .5), ondas=1.6)
for _p in (SAIA, CABELO, PENDULO):
    _p.juntas(JUNTAS)


def _runas(R, T, p, S):
    """Espada (lam: 1 na mão, 0 longe). O círculo de conjuração fica de frente para a palma: Y do osso = para fora da palma."""
    T["espada.R"], R["espada.R"], S["espada.R"] = T["punho.R"], R["punho.R"], float(np.clip(p["lam"], .001, 1))
    for l, s in (("R", 1), ("L", -1)):
        T["runa." + l] = T["punho." + l] + R["punho." + l] @ (H.J["runa." + l] - H.J["punho." + l])
        R["runa." + l] = R["punho." + l] @ rot((0, 0, 1), 90 * s)


H = Boneco("Aion", JUNTAS, (SAIA, CABELO, PENDULO), {}, sola=(.062, .118, -.095, .215), ponta=(1.15, .05), depois=_runas)
J = H.J


def troca_lado(b):
    if b.endswith(".R"):
        return b[:-1] + "L"
    for pref, n in (("skirt", 9), ("hair", 5)):
        if b.startswith(pref):
            c, j = b[len(pref):].split("_")
            return "%s%d_%s" % (pref, n + 1 - int(c), j)
    return b


def _peso_grade(pref, x, n, t, pai, gomos=3, solta=.10):
    c0 = min(n - 2, int(np.clip(x, 0, n - 1)))
    fu = np.clip(x, 0, n - 1) - c0
    g = np.interp(t, (.0, .17, .5, .83, 1), (0, 0, 1, 2, 2)) if gomos == 3 else np.interp(t, (0, .25, .75, 1), (0, 0, 1, 1))
    g0 = min(gomos - 2, int(g))
    fg, preso = g - g0, max(0.0, 1 - t / solta)
    o = {pai: preso}
    for c, wu in ((c0, 1 - fu), (c0 + 1, fu)):
        for j, wg in ((g0, 1 - fg), (g0 + 1, fg)):
            if wu * wg > .01:
                o["%s%d_%d" % (pref, c + 1, j + 1)] = wu * wg * (1 - preso)
    return {b: w for b, w in sorted(o.items(), key=lambda q: -q[1])[:4] if w > .004}


peso_saia = lambda ang, t: _peso_grade("skirt", (ang - SAIA_ANG[0]) / (SAIA_ANG[1] - SAIA_ANG[0]), 9, min(t, 1), "hips")
peso_cabelo = lambda u, t: _peso_grade("hair", (u + 1) * 2, 5, min(t, 1), "head", 2, .08)


def montar():
    P = []

    def add(p, par=False):
        for q in (p if isinstance(p, list) else [p]):
            P.append(q)
            if par:
                P.append(espelhar(q, troca_lado))
        return p
    hips, chest, head, spine = {"hips": 1}, {"chest": 1}, {"head": 1}, {"spine": 1}

    # ------------------------------------------------------------ tronco: camisa escura e peito largo
    T = [(.93, .150, .120, 0), (1.00, .180, .142, 0), (1.09, .172, .136, 0), (1.18, .166, .130, .004), (1.29, .188, .142, .008), (1.41, .222, .160, .010),
         (1.50, .230, .152, .002), (1.555, .196, .118, -.008), (1.600, .110, .080, -.012), (1.625, .068, .064, -.010)]
    w = [hips, hips, {"hips": .8, "spine": .2}, spine, {"spine": .55, "chest": .45}] + [chest] * 5
    add(loft("tronco", [(v3(0, y, cz), X * rx, Z * rz) for y, rx, rz, cz in T], n_seg=16, mats=["calca"] * 2 + ["camisa"] * 5 + ["pele"] * 2, pesos=w, expo=2.5))
    ys = [r[0] for r in T]
    em = lambda y: [np.interp(y, ys, [r[i] for r in T]) for i in (1, 2, 3)]

    def corpo(ang, y, h=0.0):
        """Ponto na pele do tronco no ângulo ang (0 = frente, + = lado +X), h para fora."""
        rx, rz, cz = em(y)
        a = np.radians(ang)
        s, c = np.sin(a), np.cos(a)
        k = (abs(s) ** 2.5 + abs(c) ** 2.5) ** (-1 / 2.5)
        return v3(s * k * (rx + h), y, cz + c * k * (rz + h))
    pt = lambda y: chest if y > 1.40 else {"spine": 1 - np.clip((y - 1.22) / .18, 0, 1), "chest": np.clip((y - 1.22) / .18, 0, 1) + 1e-6}

    # costelas douradas da camisa, abertas em V para baixo do relógio
    for i, (y0, y1, a1) in enumerate(((1.355, 1.390, 25), (1.305, 1.345, 27), (1.255, 1.297, 27), (1.205, 1.245, 25))):
        C = [corpo(a, y0 + (y1 - y0) * (a / a1) ** 1.4, .006) for a in np.linspace(2, a1, 5)]
        add(tubo("costela%d" % i, C, (.010, .012, .012, .011, .008), n_seg=5, achata=(1.0, .7), cima=(0, 0, 1), mats="ouro", pesos=pt(y0)), True)
    add(tubo("esterno", [corpo(0, y, .008) for y in (1.19, 1.26, 1.33, 1.40)], (.010, .012, .012, .012), n_seg=5, achata=(1.2, .8), cima=(1, 0, 0), mats="ouro", pesos=[pt(1.19), pt(1.26), pt(1.33), chest]))

    # ------------------------------------------------------------ casaco: colete aberto na frente, faixa creme e fio de ouro
    def casca(nome, a0, a1, y0, y1, h, esp, mats, nu=13, nv=7, pesos=pt, h2=None):
        us, vs = np.linspace(a0, a1, nu), np.linspace(y1, y0, nv)
        G = np.array([[corpo(a, y, h + ((h2 or h) - h) * j / (nv - 1)) for j, y in enumerate(vs)] for a in us])
        return pano_em_volta(nome, G, esp, mats, lambda i, j: pesos(vs[j]))
    add(casca("casaco", 38, 322, 1.095, 1.585, .020, .014, ("casaco", "forro"), nu=27))
    add(casca("casaco_creme", 29, 44, 1.10, 1.52, .024, .014, ("creme", "forro"), nu=4), True)
    add(casca("casaco_fio", 26, 31, 1.10, 1.545, .029, .018, ("ouro", "ouro"), nu=3), True)

    # gola alta, virada para fora, com beirada de ouro
    def gola(nome, t0, t1, h, esp, mats, nv):
        us, G = np.linspace(38, 322, 23), []
        for a in us:
            r, l = np.radians(a), []
            for t in np.linspace(t0, t1, nv):
                tras = (1 - np.cos(r)) / 2
                l.append(v3(np.sin(r) * (.098 + .078 * t ** 1.3 + h), 1.572 + (.150 + .035 * tras) * t, -.014 + np.cos(r) * (.092 + .066 * t ** 1.3 + h)))
            G.append(l)
        return pano_em_volta(nome, np.array(G), esp, mats, lambda i, j: {"chest": .8, "neck": .2})
    add(gola("gola", 0, .86, 0, .012, ("casaco", "forro"), 5))
    add(gola("gola_fio", .84, 1.02, .005, .022, ("ouro", "ouro"), 3))

    # capelete: cobre o ombro em bico, com beirada grossa de ouro
    def cap(nome, t0, t1, h, esp, mats, nv):
        us, G, W = np.linspace(106, 336, 27), [], []
        for a in us:
            r = np.radians(a)
            s, c = np.sin(r), np.cos(r)
            lado = abs(s)
            bico = .055 * np.exp(-((a % 180 - (38 if a < 180 else 142)) / 15) ** 2) - .045 * np.exp(-((a - 180) / 50) ** 2)
            l, wl = [], []
            for t in np.linspace(t0, t1, nv):
                R = .110 + (.215 * lado ** 1.3 + .085 + bico) * t
                y = 1.606 + .016 * lado * np.sin(np.pi * min(1, t * 1.2)) - .010 * t - (.108 + .035 * lado + bico * .9) * t ** 2.2
                l.append(v3(s * (R + h), y + h * .7, -.012 + c * (R * (.84 if c < 0 else .94) + h)))
                o = np.clip((lado - .45) * 1.7, 0, 1) * np.clip(t * 1.5 - .3, 0, 1) * .85
                wl.append({"chest": 1 - o, "ombreira." + ("R" if s > 0 else "L"): o + 1e-6})
            G.append(l)
            W.append(wl)
        return pano_em_volta(nome, np.array(G), esp, mats, lambda i, j: W[i][j])
    add(cap("capelete", 0, .91, 0, .014, ("roxo", "forro"), 6))
    add(cap("capelete_fio", .90, 1.0, .007, .024, ("ouro", "ouro"), 3))

    # Placas sobrepostas no lado da espada, com arestas de ouro e quina externa.
    for i in range(3):
        cx, cy = .257 + .037*i, 1.608 - .073*i
        peso = {"ombreira.R": 1.0 - i*.18, "upper_arm.R": i*.18}
        def placa(h, l, g):
            return (v3(cx,cy+h,-.009), X*l, Z*g, 3.0)
        add(loft("dragonas", [placa(-.054,.159-.011*i,.159), placa(-.038,.166-.011*i,.163),
                  placa(.022,.132-.012*i,.136), placa(.059,.069,.070)], n_seg=8,
                  mats=["ouro","aco","aco"], pesos=peso, fase=np.pi/8))
        add(pena("dragona_quilha",v3(cx-.067,cy-.018,.159),v3(cx+.075,cy-.029,.162),
                 .009,Z,mats="ouro",pesos=peso))
        add(pena("dragona_bico",v3(cx+.074,cy-.015,-.024),v3(cx+.207-.013*i,cy+.025,-.056),
                 .043,Y,mats="ouro",pesos=peso))

    # Faixa de marfim presa ao tronco, passando ao lado do broche.
    def faixa(u,t):
        a = 48 - 95*t + u*13
        y = 1.565 - .454*t + .033*u
        return corpo(a,y,.059 + .012*np.cos(u*3.14) + .014*np.sin(t*3.14))
    us, ts = np.linspace(-1,1,6), np.linspace(0,1,12)
    add(pano_em_volta("faixa",np.array([[faixa(u,t) for t in ts] for u in us]),.012,
                      ("creme","roxo"),lambda i,j: pt(faixa(us[i],ts[j])[1])))
    for u in (-1,1):
        borda = [faixa(u,t) for t in ts]
        add(tubo("faixa_vivo",borda,[.006]*len(ts),n_seg=5,mats="ouro",pesos=[pt(p[1]) for p in borda]))

    # Manto com pregas e pontas independentes. A barra acompanha as correntes já simuladas da saia.
    def manto(u,t):
        h = 1.565 - t*(1.31 - .13*abs(u) + .105*np.cos(3*np.pi*u) + .05*u)
        z = -.17 - .32*t - .084*np.sin(np.pi*t) + .033*np.sin(5*np.pi*u)*(.25+t)
        return v3(u*(.22+.31*t) - .058*t,h,z+.048*u*u)
    def peso_manto(u,t):
        if t < .38:
            return {"chest":1-t/.38, "hips":t/.38}
        return peso_saia((176-33*abs(u))*(-1 if u>0 else 1), (t-.38)/.62)
    us, ts = np.linspace(-1,1,25), np.linspace(0,1,12)
    add(pano_em_volta("manto",np.array([[manto(u,t) for t in ts] for u in us]),.01,
                      ("forro","roxo"),lambda i,j:peso_manto(us[i],ts[j])))
    for u in (-1,1):
        add(tubo("manto_vivo",[manto(u,t) for t in ts],[.007]*len(ts),n_seg=5,
                 mats="ouro",pesos=[peso_manto(u,t) for t in ts]))

    # ------------------------------------------------------------ relógio do peito, colar aceso
    c, n = corpo(0, 1.468, .040), unit(v3(0, .10, 1))
    up = np.cross(n, X)
    add(chapa("relogio_dentes", dentes(12, .82), c - n * .006, X * .092, up * .092, .015, pesos=chest, furo=circulo(48, .62)))
    add(chapa("relogio_face", circulo(24, 1), c - n * .004, X * .064, up * .064, .012, mats="mostrador", pesos=chest, chanfro=.05))
    add(aro("relogio_aro", c + n * .008, X * .064, up * .064, .008, pesos=chest, n=24))
    for a, l, g in ((118, .034, .0075), (40, .046, .006)):
        d = X * np.cos(np.radians(a)) + up * np.sin(np.radians(a))
        add(pena("relogio_mao", c + n * .012, c + d * l + n * .012, g, n, mats="bronze", pesos=chest))
    add(bulbo("relogio_eixo", c + n * .014, (.009, .009, .007), n_seg=8, n_an=3, mats="ouro", pesos=chest))
    add(pena("relogio_ponta", c - up * .078 + n * .004, c - up * .150 - n * .006, .020, n, mats="ouro", pesos=chest))
    add(tubo("colar", [v3(.080, 1.628, .012), v3(.066, 1.590, .066), v3(.036, 1.552, .118), v3(.012, 1.535, .150)], (.006,) * 4, n_seg=5, mats="luz", pesos=chest), True)

    # ------------------------------------------------------------ cinto, engrenagem-estrela, corrente e pêndulo
    an = [(v3(0, 1.098 + dy, .002), X * (.186 + e), Z * (.152 + e), 2.4) for dy, e in ((-.040, .002), (-.036, .016), (.036, .016), (.040, .002))]
    add(loft("cinto", an, n_seg=20, mats="couro", pesos={"hips": .85, "spine": .15}, tampa=(False, False)))
    for s in (72, 180, 288):
        a = np.radians(s)
        q, d = cintura(s, .020) + v3(0, 1.098, .002), v3(np.sin(a), 0, np.cos(a))
        add(chapa("cinto_passador", [(-1, -1), (1, -1), (1, 1), (-1, 1)], q, np.cross(Y, d) * .020, Y * .047, .010, pesos=hips))
    c = v3(0, 1.098, .184)

    def engrenagem(nome, c, r, pesos, n=Z, raio_estrela=.60, dts=10):
        e = np.cross(Y, n)
        add(chapa(nome + "_dentes", dentes(dts, .80), c, e * r, Y * r, .016, pesos=pesos, furo=circulo(dts * 4, .60)))
        add(chapa(nome + "_fundo", circulo(20, 1), c - n * .004, e * r * .64, Y * r * .64, .006, mats="bronze", pesos=pesos, chanfro=.05))
        add(chapa(nome + "_estrela", estrela(8, .22), c + n * .010, e * r * raio_estrela, Y * r * raio_estrela, .009, mats="luz", pesos=pesos, chanfro=.45))
    engrenagem("fivela", c, .066, hips)
    p1, p2 = {"pendulo1_1": 1}, {"pendulo1_2": 1}
    for i in range(6):
        t = i / 5
        q = PEND[0][0] * (1 - t) + PEND[0][1] * t + v3(0, -.004, .012)
        wq = {"hips": 1 - t, "pendulo1_1": t} if t < .4 else p1 if t < .9 else {"pendulo1_1": .5, "pendulo1_2": .5}
        add(chapa("corrente%d" % i, [(-1, -.42), (1, -.42), (1, .42), (-1, .42)] if i % 2 else [(-.5, -.62), (.5, -.62), (.5, .62), (-.5, .62)], q, X * .022, Y * .022, .009, pesos=wq))
    c = PEND[0][1] * .52 + PEND[0][2] * .48 + v3(0, -.012, .014)
    np_ = unit(np.cross(X, PEND[0][2] - PEND[0][1]) * -1)
    add(chapa("pendulo_fundo", circulo(24, 1), c - np_ * .006, X * .070, np.cross(np_, X) * .070, .008, mats="bronze", pesos=p2, chanfro=.05))
    add(aro("pendulo_aro", c, X * .070, np.cross(np_, X) * .070, .012, pesos=p2, n=26))
    add(chapa("pendulo_estrela", estrela(8, .20), c + np_ * .008, X * .064, np.cross(np_, X) * .064, .009, mats="luz", pesos=p2, chanfro=.45))
    add(loft("pendulo_ponta", [(c + v3(0, -y, .006 + y * .02), X * r, Z * r * .6, 2) for y, r in ((.074, .010), (.092, .026), (.200, .002))], n_seg=4, mats="ouro", pesos=p2))

    # ------------------------------------------------------------ saia do casaco: painéis azuis e creme com barra de ouro
    def folha(nome, a0, a1, dr, mats, bico=0.0, comp=1.0, nu=7):
        us, vs = np.linspace(0, 1, nu), np.linspace(0, 1, 9)
        for parte, r0, r1, e, h, mt in (("", 0, .954, .010, 0, mats), ("_barra", .939, 1.0, .016, .006, ("ouro", "ouro"))):
            nv = 8 if not parte else 3
            q = np.linspace(r0, r1, nv)
            Tt = np.array([[t * comp * (1 + bico * (abs(u - .5) * 2 - .5) * t ** 3) for t in q] for u in us])
            A = np.array([a0 + (a1 - a0) * u for u in us])
            G = np.array([[saia_ponto(A[i], Tt[i, j], dr + h + .012 * np.sin(np.pi * us[i]) * Tt[i, j]) for j in range(nv)] for i in range(nu)])
            add(pano_em_volta(nome + parte, G, e, mt, lambda i, j, Tt=Tt, A=A: peso_saia(A[i], Tt[i, j])))
    folha("saia_frente", -30, 30, -.006, ("creme", "forro"), -.34, .68, 9)
    for s in (1, -1):
        f = lambda n_, a, b, *r, **k: folha(n_, *((a, b) if s > 0 else (-b, -a)), *r, **k)
        f("saia_creme", 21, 50, .014, ("saia" if s > 0 else "roxo", "forro"), -.37, .53 if s > 0 else .76)
        f("saia_azul", 48, 92, .006, ("saia", "forro"), -.34, .76 if s > 0 else .94, nu=8)
        f("saia_creme", 88, 120, .014, ("roxo", "forro"), -.22, .93)
        f("saia_azul", 117, 175, .006, ("saia", "forro"), .10, 1.03, nu=9)

    # ------------------------------------------------------------ pernas e botas
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    th, sh, ps = {"thigh.R": 1}, {"shin.R": 1}, {"foot.R": 1}
    pw = [{"hips": .7, "thigh.R": .3}, {"hips": .2, "thigh.R": .8}, th, th, {"thigh.R": .85, "shin.R": .15}, {"thigh.R": .4, "shin.R": .6}]
    add(membro("coxa", q + (0, .03, 0), k - (0, .03, 0), [(0, .090, .104), (.2, .104, .116), (.45, .100, .110), (.72, .086, .094), (.88, .080, .086), (1, .072, .078)], n_seg=10, mats="calca", pesos=pw), True)
    add(membro("canela", k + (0, .03, 0), ft, [(0, .074, .080), (.18, .080, .090, 0, -.004), (.38, .080, .092, 0, -.010), (.68, .068, .076, 0, -.004), (1, .064, .070)], n_seg=10, mats="bota",
               pesos=[{"thigh.R": .35, "shin.R": .65}] + [sh] * 4), True)
    add(tubo("canela_fio", [k + (ft - k) * t + v3(0, 0, r) for t, r in ((.12, .092), (.35, .096), (.60, .086), (.80, .080))], (.007, .010, .010, .010), n_seg=5, achata=(1.5, .7), mats="ouro", pesos=sh), True)

    # Joelheira em escudo sobre a canela. O lado espelhado segue o osso oposto.
    escudo = [(0, -.16), (.076, -.019), (.078, .065), (0, .126), (-.078, .065), (-.076, -.019)]
    base = k + v3(.008, -.032, .096)
    add(chapa("greva_fio", np.array(escudo)*8, base, X*.125, Y*.125, .018, pesos=sh, chanfro=.22), True)
    add(chapa("greva_aco", np.array(escudo)*8, base + Z*.016, X*.1075, Y*.1075, .026,
              pesos=sh, mats="aco", chanfro=.82), True)
    add(pena("greva_luz", base+Z*.045+Y*.061,base+Z*.045-Y*.055,.012,Z,
             mats="ouro",pesos=sh), True)

    def torn(u, v_, h):
        a = np.radians(u * 180)
        c_ = k + (ft - k) * (.86 - .12 * v_)
        return c_ + v3(np.sin(a) * (.080 + h), .030 * max(0, np.cos(a)) ** 3 * 1.6, np.cos(a) * (.088 + h))
    us = np.linspace(-1, 1, 15)
    add(pano_em_volta("tornozeleira", np.array([[torn(u, v_, 0) for v_ in (1, .35, -.35, -1)] for u in us]), .016, ("ouro", "ouro"), lambda i, j: {"shin.R": .8, "foot.R": .2}), True)
    an = [(v3(ft[0] + .004, h / 2, ft[2] + z), X * rx, Y * h / 2, ex) for z, rx, h, ex in ((-.105, .048, .10, 3), (-.092, .064, .150, 3.2), (-.03, .070, .185, 3.0), (.05, .072, .156, 3.0), (.108, .078, .118, 3.2), (.112, .083, .124, 3.2), (.172, .078, .100, 3.0), (.215, .056, .076, 2.6), (.236, .024, .046, 2.2))]
    add(loft("bota", an, n_seg=12, mats=["bota"] * 5 + ["ouro"] * 3, pesos=ps, fase=np.pi / 12), True)
    add(loft("bota_sola", [(v3(ft[0] + .004, .014, ft[2] + z), X * rx, Y * .014, 6) for z, rx in ((-.110, .050), (-.095, .068), (.05, .076), (.12, .086), (.18, .082), (.225, .056), (.243, .026))], n_seg=12, mats="couro", pesos=ps, fase=np.pi / 12), True)

    # ------------------------------------------------------------ braços: manga azul, braçadeiras de ouro, luva escura
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    up_, fo = {"upper_arm.R": 1}, {"forearm.R": 1}
    add(membro("manga", ua + (-.034, .014, 0), fa, [(0, .062, .070), (.18, .088, .094), (.45, .092, .098), (.66, .096, .102), (.68, .086, .092)], n_seg=12, mats="casaco",
               pesos=[{"chest": .5, "upper_arm.R": .5}, {"chest": .08, "upper_arm.R": .92}, up_, up_, up_]), True)
    add(membro("manga_barra", ua, fa, [(.625, .088, .094), (.63, .107, .113), (.76, .112, .118), (.77, .092, .098)], n_seg=12, mats="ouro", pesos=up_, tampa=(False, False)), True)
    add(membro("manga_fio", ua, fa, [(.36, .090, .096), (.365, .102, .108), (.43, .102, .108), (.435, .090, .096)], n_seg=12, mats="ouro", pesos=up_, tampa=(False, False)), True)
    add(membro("braco", ua + (fa - ua) * .55, fa + unit(ha - fa) * .05, [(0, .066, .072), (.45, .064, .070), (.8, .060, .066), (1, .058, .064)], n_seg=10, mats="pele", pesos=[up_, up_, {"upper_arm.R": .5, "forearm.R": .5}, fo]), True)
    add(membro("antebraco", fa, ha, [(.02, .058, .064), (.22, .068, .074), (.55, .064, .068), (1, .042, .048)], n_seg=10, mats="aco", pesos=fo), True)
    add(membro("bracadeira", fa, ha, [(.08, .062, .068), (.09, .088, .094), (.13, .094, .100), (.30, .088, .094), (.34, .080, .086), (.35, .062, .068)], n_seg=12, mats=["ouro","aco","aco","ouro","ouro"], pesos=fo, tampa=(False, False), expo=2.6), True)
    add(membro("bracadeira_baixa", fa, ha, [(.74, .052, .058), (.75, .070, .076), (.90, .068, .074), (.91, .046, .052)], n_seg=12, mats="ouro", pesos=fo, tampa=(False, False), expo=2.6), True)
    lado = unit(X - unit(ha - fa) * unit(ha - fa)[0])
    add(pena("bracadeira_ponta", fa + (ha - fa) * .30 + lado * .076, fa + (ha - fa) * .74 + lado * .062, .024, lado, mats="ouro", pesos=fo), True)
    add(mao(ha, J["dedos_1.R"], J["dedos_2.R"], MAO, luva="luva", dedo="luva", grosso=1.22), True)

    # ------------------------------------------------------------ pescoço e cabeça
    add(loft("pescoco", [(v3(0, y, z), X * r, Z * r * 1.03, 2) for y, r, z in ((1.585, .074, -.012), (1.635, .062, -.010), (1.72, .060, .002))], n_seg=10, mats="pele", pesos=[{"chest": .7, "neck": .3}, {"neck": 1}, {"neck": .3, "head": .7}]))
    R_ = [(1.662, .034, .030, .062), (1.674, .060, .056, .046), (1.704, .086, .086, .028), (1.745, .100, .106, .014), (1.790, .106, .117, .007), (1.840, .109, .121, .003), (1.895, .105, .117, -.004), (1.940, .084, .094, -.010), (1.970, .040, .050, -.012)]
    add(loft("cabeca", [(v3(0, y, cz), X * rx, Z * rz, 2.35) for y, rx, rz, cz in R_], n_seg=20, mats="pele", pesos=head))
    rosto = lambda x, y: np.interp(y, [r[0] for r in R_], [r[3] for r in R_]) + np.interp(y, [r[0] for r in R_], [r[2] for r in R_]) * (1 - min(.97, abs(x) / np.interp(y, [r[0] for r in R_], [r[1] for r in R_])) ** 2.35) ** (1 / 2.35)
    add(loft("nariz", [(v3(0, 1.825, .114), X * .010, Y * .010, 2), (v3(0, 1.790, .130), X * .013, v3(0, .010, .005), 2), (v3(0, 1.768, .138), X * .017, v3(0, .010, .004), 2.4), (v3(0, 1.755, .124), X * .014, Y * .006, 2)], n_seg=8, mats="pele", pesos=head))
    add(pena("orelha", v3(.104, 1.775, .000), v3(.122, 1.825, -.026), .020, v3(1, 0, .4), curva=.004, mats="pele", pesos=head), True)
    for s in (1, -1):
        add(mecha("sobrancelha", [v3(x * s, y, rosto(x, y) + .003) for x, y in ((.014, 1.822), (.036, 1.834), (.058, 1.838), (.076, 1.826))], .0085, .007, Z, n=6, mats="barba", pesos=head, perfil=((0, .8), (.4, 1), (1, .15))))
    # barba: casca justa no queixo, bigode e pontas
    us = np.linspace(-1, 1, 19)

    def barba(u, t, h=.010):
        x_topo = 1.752 + .052 * max(0, abs(u) - .55) / .45 - .020 * np.exp(-(u / .20) ** 2)
        y = x_topo + (1.654 - x_topo) * t
        y_ = max(y, 1.664)
        rx, rz, cz = (np.interp(y_, [r[0] for r in R_], [r[i] for r in R_]) for i in (1, 2, 3))
        a = np.radians(104 * u)
        s, c_ = np.sin(a), np.cos(a)
        k_ = (abs(s) ** 2.35 + abs(c_) ** 2.35) ** (-1 / 2.35)
        return v3(s * k_ * (rx + h), y - .012 * t * max(0, c_), cz + c_ * k_ * (rz + h + .006 * t))
    add(pano_em_volta("barba", np.array([[barba(u, t, .003 + .012 * np.sin(np.pi * min(1, t + .22) * .8)) for t in (0, .25, .5, .75, 1)] for u in us]), .012, ("barba", "barba"), lambda i, j: head))
    for i, u in enumerate((-.52, -.34, -.17, 0, .17, .34, .52)):
        b = barba(u, .62, .010)
        add(pena("barba_tufo%d" % i, b, b + v3(np.sin(u) * .010, -.060 - .020 * np.cos(u * 2.6), .012), .022, unit(v3(np.sin(1.8 * u), .1, np.cos(1.8 * u))), curva=.006, mats="barba", pesos=head))
    for s in (1, -1):
        add(mecha("bigode", [v3(.002 * s, 1.743, .131), v3(.022 * s, 1.740, .129), v3(.040 * s, 1.722, .112), v3(.046 * s, 1.698, .096)], .0095, .008, v3(.2 * s, 0, 1), n=7, mats="barba", pesos=head, perfil=((0, .7), (.35, 1), (1, .1))))

    # ------------------------------------------------------------ cabelo revolto: capa, mechas grossas viradas para fora, mecha branca
    centro = v3(0, 1.82, -.02)
    fora = lambda c: c - centro
    add(loft("cabelo_capa", [(v3(0, y, cz), X * rx, Z * rz, 2.1) for y, rx, rz, cz in ((1.70, .098, .075, -.052), (1.76, .114, .098, -.044), (1.83, .121, .112, -.032), (1.90, .120, .118, -.024), (1.955, .102, .105, -.020), (1.990, .066, .072, -.016), (2.006, .024, .028, -.014))], n_seg=16, mats="cabelo", pesos=head))
    rng = np.random.default_rng(12)
    ondas = []
    for fila, (n_, t0, L, l) in enumerate(((9, .10, 1.02, .040), (8, .02, .78, .040), (7, -.06, .55, .038))):
        for i in range(n_):
            u = -1.02 + 2.04 * (i + (.5 if fila % 2 else 0)) / (n_ - (0 if fila % 2 else 1))
            ondas.append((u, t0, L * (1 + rng.uniform(-.10, .10)), l, rng.uniform(-1, 1), fila))
    for i, (u, t0, L, l, g, fila) in enumerate(ondas):
        f = np.radians(100 * u)
        d = v3(np.sin(f), 0, -np.cos(f))
        lat = v3(np.cos(f), 0, np.sin(f)) * (1 if g > 0 else -1)
        pts = []
        for t in np.linspace(0, 1, 6):
            q = cabelo_ponto(u, max(0, t0 + t * L), .012 + .014 * fila)
            if t0 + t * L < 0:
                q = q + v3(0, -.32 * (t0 + t * L), 0) - d * .02
            pts.append(q + d * (.050 * t ** 3 + .012 * np.sin(t * 6)) + lat * .030 * np.sin(t * 4.5 + g) * t + Y * .040 * t ** 4)
        add(mecha("cabelo_onda%d" % i, pts, l, .023, fora, n=9, mats="cabelo" if i % 4 else "cabelo_claro", pesos=lambda c_, t, u=u, L=L, t0=t0: peso_cabelo(np.clip(u, -1, 1), np.clip(t0 + t * L, 0, 1)), perfil=((0, .7), (.35, 1.0), (.65, .9), (1, .04))))
    # topo: mechas que sobem da testa e caem para trás e para os lados
    topo = [((.012, 1.950, .086), (.030, 2.030, .070), (.050, 2.050, .000), (.060, 2.010, -.080), .036, "cabelo"), ((.045, 1.940, .080), (.085, 2.010, .060), (.118, 2.000, .000), (.150, 1.930, -.050), .036, "cabelo"),
            ((.066, 1.920, .070), (.118, 1.960, .062), (.150, 1.900, .030), (.172, 1.830, .030), .034, "cabelo_claro"), ((-.052, 1.945, .072), (-.090, 2.012, .040), (-.112, 2.010, -.030), (-.128, 1.950, -.100), .036, "cabelo"),
            ((-.010, 1.960, .070), (-.022, 2.040, .040), (-.026, 2.052, -.030), (-.030, 2.000, -.120), .038, "cabelo"), ((.030, 1.985, .000), (.040, 2.045, -.030), (.040, 2.020, -.100), (.036, 1.940, -.160), .038, "cabelo_claro"),
            ((-.070, 1.930, .068), (-.125, 1.955, .050), (-.152, 1.890, .024), (-.176, 1.815, .034), .034, "cabelo"), ((.074, 1.905, .060), (.124, 1.900, .070), (.134, 1.830, .064), (.150, 1.755, .072), .028, "cabelo"),
            ((.030, 1.955, .088), (.060, 1.985, .110), (.092, 1.940, .118), (.106, 1.865, .110), .026, "cabelo"), ((-.078, 1.900, .058), (-.126, 1.890, .064), (-.136, 1.820, .056), (-.150, 1.745, .064), .028, "cabelo"),
            # mecha branca: nasce no meio da testa e varre para o lado -X
            ((-.004, 1.955, .092), (-.030, 2.018, .106), (-.078, 1.990, .110), (-.17, 1.655, .126), .036, "mecha"), ((-.016, 1.950, .094), (-.034, 1.985, .126), (-.086, 1.945, .132), (-.141, 1.705, .14), .027, "mecha"),
            ((-.020, 1.965, .070), (-.052, 2.036, .062), (-.100, 2.020, .040), (-.150, 1.950, .010), .030, "mecha")]
    for i, (*pts, l, m) in enumerate(topo):
        add(mecha("cabelo_topo%d" % i, [v3(*q) for q in pts], l, .021, fora, n=10, mats=m, pesos=head, perfil=((0, .6), (.3, 1), (.7, .85), (1, .04))))

    # ------------------------------------------------------------ emblema das costas: estrela com aro e ponta comprida
    c = corpo(180, 1.350, .15)
    n = -Z
    e = np.cross(Y, n)
    add(chapa("anel_estrela", estrela(8, .20, (1.0, .74)), c, e * .118, Y * .118, .012, pesos=chest, chanfro=.45))
    add(aro("anel_aro", c + n * .004, e * .072, Y * .072, .010, pesos=chest, n=26))
    add(chapa("anel_miolo", circulo(12, 1), c + n * .010, e * .024, Y * .024, .010, mats="luz", pesos=chest))
    add(pena("anel_ponta", c - Y * .070 + n * .004, c - Y * .215 + n * .004, .020, n, mats="ouro", pesos=chest))
    # ------------------------------------------------------------ espada-ponteiro (malha única, na mão +X)
    espada(add)
    return P


def espada(add):
    """Guarda alada e dois mostradores. Uma única arma, toda no osso do arremesso."""
    m, w = PUNHO, {"espada.R": 1}

    def haste(nome, secoes, mat, n=8):
        add(loft("espada_" + nome, [(m + Z*z, Y*l, X*g, 2.) for z,l,g in secoes],
                 n_seg=n, mats=mat, pesos=w))

    haste("cabo", [(-.19,.022,.022),(-.13,.027,.027),(.08,.025,.025),(.135,.031,.031)], "luva")
    for z in (-.158, .104):
        haste("virola", [(z-.015,.026,.026),(z,.036,.036),(z+.015,.029,.029)], "ouro")
    # Seção em diamante, nervura central e biséis afiados. A ponta mantém o alcance visual antigo.
    haste("lamina", [(.25,.054,.026),(.352,.107,.044),(.404,.089,.036),
                     (.887,.076,.033),(1.038,.072,.027),(1.2,.001,.001)], "lamina", 4)
    haste("nervura", [(.28,.008,.04),(.326,.033,.054),(.46,.014,.043),(.945,.001,.029)], "ouro", 4)
    for s in (-1, 1):
        def aba(nome, secoes, mat):
            add(loft("espada_" + nome, [(m+Y*y*s+Z*z, Z*larg, X*esp, 2.)
                     for y,z,larg,esp in secoes], n_seg=4, mats=mat, pesos=w))
        aba("asa", [(.052,.20,.068,.036),(.116,.193,.052,.045),
                    (.165,.216,.043,.028),(.252,.261,.002,.002)], "ouro")
        aba("pena", [(.081,.217,.032,.028),(.138,.252,.029,.026),
                     (.212,.256,.001,.001)], "lamina")
        aba("espora", [(.05,.30,.065,.033),(.095,.33,.028,.02),(.12,.38,.002,.002)], "ouro")
    for z,r in ((.205,.105),(-.206,.055)):
        c = m + Z*z
        add(chapa("espada_aro", circulo(24,1), c, Y*r, Z*r, r*.56,
                  pesos=w, furo=circulo(24,.72)))
        add(chapa("espada_face", circulo(24,1), c, Y*r*.746, Z*r*.746, r*.47,
                  pesos=w, mats="mostrador", chanfro=.06))
        for lado in (-1,1):
            centro = c+X*lado*r*.5
            for ang,comp in ((.49,.65),(2.2,.39)):
                d = Y*np.cos(ang)+Z*np.sin(ang)
                add(pena("espada_hora", centro, centro+d*comp*r, .065*r, X*lado,
                         mats="bronze", pesos=w))
            add(bulbo("espada_eixo", centro,(.065*r,.092*r,.092*r),n_seg=6,n_an=3,mats="ouro",pesos=w))
    haste("pomo", [(-.29,.002,.002),(-.257,.031,.027),(-.238,.021,.018)], "ouro",4)
