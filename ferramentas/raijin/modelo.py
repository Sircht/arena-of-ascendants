"""Corpo do Raijin, o lobo espectral do Sirius, peça por peça: cristal facetado, juba e cauda de lascas que o raio leva, cristal com
estrela no peito e quatro tambores em volta. Medidas em metros do jogo, frente em +Z.
Pernas de lobo de verdade: escápula solta, cotovelo para trás, punho; atrás, joelho para a frente e jarrete para trás.
Onde mudar a proporção: JUNTAS (esqueleto) e os anéis de cada peça em montar(). As formas de base são da Vesper."""
import importlib.util
import os
import numpy as np
from malha import v3, unit, loft, membro, tubo, painel, espelhar

_s = importlib.util.spec_from_file_location("modelo_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/modelo.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
suave, raios, clonar = _m.suave, _m.raios, _m.clonar

NOME = "Raijin"
MALHAS = ("Raijin_Corpo", "Raijin_Solido")               # corpo translúcido; cristal, estrela e tambores são sólidos
ARMA = ("sol",)
JUNTAS = {
    "Root": (None, (0, 0, 0)),
    "hips": ("Root", (0, 1.10, -.60)),
    "spine": ("hips", (0, 1.13, -.22)),
    "chest": ("spine", (0, 1.15, .16)),
    "neck": ("chest", (0, 1.26, .50)),
    "head": ("neck", (0, 1.50, .74)),
    "jaw": ("head", (0, 1.455, .80)),
    "escapula.R": ("chest", (.120, 1.28, .30)),
    "braco.R": ("escapula.R", (.185, .98, .46)),
    "ante.R": ("braco.R", (.195, .70, .26)),
    "punho.R": ("ante.R", (.195, .25, .36)),
    "pata.R": ("punho.R", (.195, .085, .40)),
    "coxa.R": ("hips", (.140, 1.03, -.58)),
    "perna.R": ("coxa.R", (.190, .70, -.42)),
    "jarrete.R": ("perna.R", (.195, .38, -.78)),
    "pe.R": ("jarrete.R", (.195, .085, -.70)),
}
for _b in [b for b in JUNTAS if b.endswith(".R")]:
    _p, _x = JUNTAS[_b]
    JUNTAS[_b[:-1] + "L"] = (_p.replace(".R", ".L"), (-_x[0], _x[1], _x[2]))
CAUDA = [(0, 1.12, -.80), (0, 1.00, -1.02), (0, .84, -1.24), (0, .68, -1.46)]
for _i, _q in enumerate(CAUDA):
    JUNTAS["cauda_%d" % (_i + 1)] = ("hips" if _i == 0 else "cauda_%d" % _i, _q)
JUNTAS["juba_1"] = ("neck", (0, 1.46, .46))
JUNTAS["juba_2"] = ("juba_1", (0, 1.62, .16))
N_TAMB = 4
for _i in range(N_TAMB):
    JUNTAS["tamb_%d" % (_i + 1)] = ("Root", (2.4 + .7 * _i, 1.0, 0))
OSSOS = list(JUNTAS)
J = {b: v3(*JUNTAS[b][1]) for b in OSSOS}


def troca_lado(b):
    return b[:-1] + ("L" if b[-1] == "R" else "R") if b.endswith((".R", ".L")) else b


def montar():
    P = []
    rng = np.random.default_rng(11)

    def add(p, par=False, liso=9):
        p.liso = liso
        P.append(p)
        if par:
            q = espelhar(p, troca_lado)
            q.liso = liso
            P.append(q)
        return p
    X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)

    def corpo(nome, aneis, pesos, mats="gelo", n=10, treme=.10, **kw):
        """tubo facetado cujos anéis são tortos de leve: cada plano pega a luz de um jeito, como cristal partido"""
        p = loft(nome, aneis, n_seg=n, mats=mats, pesos=pesos, **kw)
        L = n + 1
        for i in range(len(aneis)):
            c, r = np.asarray(aneis[i][0], float), rng.uniform(-treme, treme, n)
            for k in range(L):
                p.V[i * L + k] = c + (p.V[i * L + k] - c) * (1 + r[k % n])
        return p

    # ------------------------------------------------------------ tronco: peito fundo, cintura fina, garupa redonda
    T = [(-.86, 1.10, .060, .080), (-.76, 1.08, .150, .165), (-.58, 1.05, .190, .215), (-.38, 1.02, .175, .195), (-.18, 1.00, .180, .200), (.04, .985, .215, .245), (.26, .990, .240, .285), (.44, 1.03, .225, .275), (.58, 1.10, .170, .210), (.66, 1.16, .110, .140)]
    w = [{"hips": 1}, {"hips": 1}, {"hips": 1}, {"hips": .6, "spine": .4}, {"spine": 1}, {"spine": .4, "chest": .6}, {"chest": 1}, {"chest": 1}, {"chest": .7, "neck": .3}, {"chest": .4, "neck": .6}]
    add(corpo("tronco", [(v3(0, y, z), X * a, Y * b, 2.1) for z, y, a, b in T], w, n=12, fase=np.pi / 12))
    # pescoço e cabeça
    pc = [((0, 1.12, .44), .185, .230), ((0, 1.26, .56), .165, .195), ((0, 1.40, .67), .140, .160), ((0, 1.51, .74), .125, .130)]
    e_ = unit(v3(0, .8, .6))
    add(corpo("pescoco", [(v3(*c), X * a, unit(np.cross(X, e_)) * b, 2.1) for c, a, b in pc], [{"chest": .5, "neck": .5}, {"neck": 1}, {"neck": .7, "head": .3}, {"neck": .2, "head": .8}]))
    cab = [(.60, 1.535, .110, .115), (.71, 1.560, .170, .150), (.81, 1.565, .164, .134), (.90, 1.542, .122, .098), (.99, 1.522, .092, .072), (1.09, 1.515, .078, .058), (1.145, 1.510, .050, .040)]
    add(corpo("cabeca", [(v3(0, y, z), X * a, Y * b, 2.2) for z, y, a, b in cab], {"head": 1}, "gelo_claro", treme=.05))
    q = [(.74, 1.446, .108, .054), (.86, 1.434, .090, .042), (.97, 1.436, .070, .033), (1.06, 1.444, .054, .026), (1.105, 1.450, .028, .016)]
    add(corpo("queixo", [(v3(0, y, z), X * a, Y * b, 2.2) for z, y, a, b in q], {"jaw": 1}, "gelo_claro", n=8, treme=.04))
    add(loft("nariz", [(v3(0, 1.535, z), X * a, Y * b, 2) for z, a, b in ((1.120, .036, .026), (1.160, .038, .028), (1.182, .016, .012))], n_seg=6, mats="escuro", pesos={"head": 1}))
    for i, (z, l) in enumerate(((1.100, .070), (1.050, .038), (1.000, .042), (.950, .032))):
        x = np.interp(z, (.94, 1.10), (.074, .046))
        add(loft("dente%d" % i, [(v3(x, 1.482 - l * t, z), X * .010 * k, Z * .012 * k, 2) for t, k in ((-.4, 1), (.3, .8), (1, .03))], n_seg=4, mats="presa", pesos={"head": 1}), True)
        add(loft("dente_b%d" % i, [(v3(x * .86, 1.460 + l * .8 * t, z - .030), X * .009 * k, Z * .011 * k, 2) for t, k in ((-.4, 1), (.3, .8), (1, .03))], n_seg=4, mats="presa", pesos={"jaw": 1}), True)
    add(loft("olho", [(v3(.118 + h * .9, 1.582, .875 + h * .5), unit(v3(-.5, .30, .85)) * .046 * k, Y * .020 * k, 2) for h, k in ((-.012, 1), (.006, .8), (.014, .02))], n_seg=6, mats="olho", pesos={"head": 1}), True)
    add(loft("orelha", [(v3(x, y, z), X * a, Z * b, 2) for x, y, z, a, b in ((.100, 1.650, .710, .060, .046), (.118, 1.750, .690, .052, .035), (.142, 1.890, .665, .002, .002))], n_seg=5, mats="gelo_claro", pesos={"head": 1}), True)

    # ------------------------------------------------------------ pernas
    j = lambda b: J[b + ".R"]
    pw = lambda *l: [dict(zip([b + ".R" if b not in ("chest", "hips") else b for b in d[::2]], d[1::2])) for d in l]

    def perna(nome, pts, perfil, pesos):
        C = [np.asarray(x, float) for x in pts]
        an = []
        for i, (c, (a, b)) in enumerate(zip(C, perfil)):
            d = unit(C[min(i + 1, len(C) - 1)] - C[max(0, i - 1)])
            f = unit(np.cross(X, d))
            an.append((c, X * a, f * b, 2.1))
        add(corpo(nome, an, pesos, n=8, treme=.08), True)
    me = lambda a, b, t, dz=0: a + (b - a) * t + v3(0, 0, dz)
    B, A, U, F = j("braco"), j("ante"), j("punho"), j("pata")
    perna("frente", [v3(.130, 1.20, .30), v3(.175, 1.06, .40), B + v3(0, 0, .01), me(B, A, .5, .0), A + v3(0, 0, .01), me(A, U, .35), me(A, U, .8), U, F + v3(0, .03, 0)],
          [(.070, .130), (.092, .150), (.088, .118), (.080, .100), (.064, .078), (.056, .064), (.044, .048), (.048, .052), (.046, .050)],
          pw(("chest", .6, "escapula", .4), ("escapula", 1), ("escapula", .4, "braco", .6), ("braco", 1), ("braco", .5, "ante", .5), ("ante", 1), ("ante", 1), ("ante", .5, "punho", .5), ("punho", .5, "pata", .5)))
    C_, K, H, E = j("coxa"), j("perna"), j("jarrete"), j("pe")
    perna("tras", [v3(.115, 1.13, -.62), C_ + v3(.02, -.02, 0), me(C_, K, .55, .02), K, me(K, H, .4, .0), me(K, H, .82), H, me(H, E, .5), E + v3(0, .03, 0)],
          [(.080, .150), (.105, .185), (.100, .150), (.076, .100), (.060, .078), (.044, .048), (.046, .052), (.040, .044), (.044, .050)],
          pw(("hips", .6, "coxa", .4), ("hips", .2, "coxa", .8), ("coxa", 1), ("coxa", .5, "perna", .5), ("perna", 1), ("perna", 1), ("perna", .5, "jarrete", .5), ("jarrete", 1), ("jarrete", .5, "pe", .5)))
    for nome, c, b in (("pata_f", F, "pata.R"), ("pata_t", E, "pe.R")):
        add(corpo(nome, [(c + v3(0, y, z), X * a, Y * h, 2.4) for z, y, a, h in ((-.055, .000, .040, .050), (.000, -.018, .066, .064), (.070, -.036, .074, .046), (.120, -.052, .052, .028))], {b: 1}, n=8, treme=.05), True)
        for i, x in enumerate((-.045, -.015, .017, .047)):
            add(loft(nome + "_garra%d" % i, [(c + v3(x, y, z), X * a, Y * a, 2) for z, y, a in ((.095, -.046, .015), (.135, -.050, .012), (.180, -.076, .001))], n_seg=4, mats="presa", pesos={b: 1}), True)

    # ------------------------------------------------------------ pelo: lascas compridas de cristal, em camadas
    def lasca(nome, a, d, comp, larg, nn, pesos, mats="pelo", curva=.12, par=False):
        a, d, nn = np.asarray(a, float), unit(d), unit(nn)
        l = unit(np.cross(nn, d))
        an = [(a + d * comp * t + nn * curva * comp * t * t, l * larg * k, nn * larg * .42 * k, 2) for t, k in ((-.08, .5), (.22, 1), (.60, .62), (1, .015))]
        add(loft(nome, an, n_seg=4, mats=mats, pesos=pesos, tampa=(False, False)), par, 8)
    # juba: três fileiras em volta do pescoço, que correm para trás com o vento
    for f, (cy, cz, r, comp, larg, peso) in enumerate(((1.545, .690, .135, .42, .060, {"head": .6, "neck": .4}), (1.400, .600, .190, .56, .076, {"neck": .7, "juba_1": .3}), (1.270, .450, .235, .62, .084, {"neck": .3, "chest": .5, "juba_1": .2}))):
        for i, g in enumerate(np.linspace(0, 150, 6)):
            a = np.radians(g + f * 9)
            n_ = v3(np.sin(a), np.cos(a), .10)
            d = v3(np.sin(a) * .42, np.cos(a) * .40 + .10 - .30 * (g > 100), -1)
            p0 = v3(np.sin(a) * r * .78, cy + np.cos(a) * r, cz + .05 * np.cos(a))
            wf = dict(peso) if g > 60 else ({"juba_1": .6, "neck": .4} if f else {"head": .4, "juba_1": .6})
            k = comp * (1.25 - .45 * g / 150) * rng.uniform(.88, 1.12)
            lasca("juba%d_%d" % (f, i), p0, d, k, larg, n_, wf, curva=.10, par=True)
    for i, (y, z, comp, ang) in enumerate(((1.660, .70, .56, 34), (1.62, .58, .74, 30), (1.55, .46, .84, 24), (1.46, .30, .80, 18), (1.37, .10, .56, 14), (1.28, -.12, .42, 12), (1.24, -.32, .36, 12), (1.24, -.52, .32, 10))):   # crista do meio
        a = np.radians(ang)
        lasca("crista%d" % i, v3(0, y - .03, z), v3(0, np.sin(a), -np.cos(a)), comp, .070, v3(0, 1, .2),
              [{"head": .5, "juba_1": .5}, {"juba_1": 1}, {"juba_1": .5, "juba_2": .5}, {"juba_2": .5, "chest": .5}, {"chest": 1}, {"spine": 1}, {"spine": .5, "hips": .5}, {"hips": 1}][i], curva=.14)
    for i, (y, z, l) in enumerate(((1.36, .83, .24), (1.20, .75, .28), (1.02, .67, .26))):                          # peito e garganta
        lasca("peito%d" % i, v3(.085, y, z - .06), v3(.12, -1, .10), l, .062, v3(.3, .1, 1), {"neck": .5, "chest": .5} if i < 2 else {"chest": 1}, curva=-.10, par=True)
    for i, (b, p0, d, l) in enumerate((("ante.R", A + v3(0, .02, -.04), (0.1, -.25, -1), .20), ("jarrete.R", H + v3(0, .02, -.02), (.1, .15, -1), .20), ("coxa.R", v3(.20, .88, -.66), (.25, -.45, -1), .30), ("escapula.R", v3(.22, 1.08, .20), (.30, -.15, -1), .34), ("spine", v3(.17, .90, -.10), (.2, -.55, -1), .28), ("chest", v3(.20, .84, .16), (.15, -.65, -.8), .26))):
        lasca("tufo%d" % i, p0, v3(*d), l, .055, v3(1, .3, 0), {b: 1}, par=True)
    # cauda: feixe grosso que abre no fim
    cp = suave([(0, 1.12, -.78)] + CAUDA[1:] + [(0, .50, -1.72)], 9)
    wc = [{"hips": .5, "cauda_1": .5}, {"cauda_1": 1}, {"cauda_1": .6, "cauda_2": .4}, {"cauda_2": 1}, {"cauda_2": .4, "cauda_3": .6}, {"cauda_3": 1}, {"cauda_3": .5, "cauda_4": .5}, {"cauda_4": 1}, {"cauda_4": 1}]
    add(tubo("cauda", cp, raios((.060, .085, .120, .135, .110, .070, .004), 9), n_seg=8, mats="pelo", pesos=wc, cima=(1, 0, 0)))
    for i, k in enumerate((2, 3, 4, 5, 6, 6)):
        for g in ((60, 180) if i % 2 else (0, 120)):
            a = np.radians(g)
            n_ = v3(np.sin(a), np.cos(a), 0)
            dr = unit(cp[min(k + 1, 8)] - cp[k])
            lasca("cauda_l%d_%d" % (i, g), cp[k] + n_ * .07, dr + n_ * .28, .46, .062, n_, wc[k], par=g not in (0, 180))

    # ------------------------------------------------------------ sólidos: cristal com estrela no peito, tambores
    c, nn = v3(0, 1.10, .635), unit(v3(0, .25, 1))
    b = unit(np.cross(nn, X))
    b = b if b[1] > 0 else -b
    gema = [(0, 1.0), (.62, .42), (.62, -.25), (0, -1.25), (-.62, -.25), (-.62, .42)]
    add(painel("sol_cristal", gema, lambda u, v, h: c + X * u * .150 + b * v * .170 + nn * (h + .02), mats=("cristal", "cristal_beira"), pesos={"chest": 1}, moldura=.22, relevo=.020, fundo=.06, pico=.050, forro="cristal"), liso=8)
    cont = []
    for k in range(16):
        g = np.pi / 2 + k * np.pi / 8
        r = (1.0 if k % 4 == 0 else .55) if k % 2 == 0 else .20
        cont.append((np.cos(g) * r, np.sin(g) * r * (1.25 if k % 8 == 0 else 1)))
    add(painel("sol_estrela", cont, lambda u, v, h: c + X * u * .095 + b * v * .100 + nn * (h + .070), mats=("ouro", "ouro"), pesos={"chest": 1}, moldura=.5, relevo=.005, fundo=.012, pico=.020, forro="ouro"), liso=12)
    o, w = J["tamb_1"], {"tamb_1": 1}
    q8 = lambda y, r: (o + Y * y * .78, X * r * .78, Z * r * .78, 2)
    add(loft("sol_casco", [q8(-.080, .088), q8(0, .100), q8(.080, .088)], n_seg=10, mats="tambor", pesos=w, tampa=(False, False)), liso=20)
    for i, y in enumerate((-.074, .074)):
        add(loft("sol_aro%d" % i, [q8(y - .018, .086), q8(y - .018, .104), q8(y + .018, .104), q8(y + .018, .086)], n_seg=10, mats="ouro", pesos=w, tampa=(False, False)), liso=20)
        add(loft("sol_pele%d" % i, [q8(y + (.010 if i else -.010), .088), q8(y + (.012 if i else -.012), .001)], n_seg=10, mats="couro_luz", pesos=w, tampa=(False, False)), liso=20)
    base = [p for p in P if p.nome.startswith(("sol_casco", "sol_aro", "sol_pele"))]
    for i in range(1, N_TAMB):
        for p in base:
            q = clonar(p, p.nome + "_c%d" % i, np.eye(3), v3(.7 * i, 0, 0), 1.0, {"tamb_%d" % (i + 1): 1})
            q.liso = p.liso
            P.append(q)
    return P
