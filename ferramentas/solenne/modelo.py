"""Corpo da Solenne, peça por peça, lido da folha "Solenne" (frente, lado, costas, rosto, espingarda e frasco).
Medidas em metros do jogo. Formas de base da Vesper (ferramentas/vesper/malha.py); rosto e dedos nas medidas da Vorana;
placa curva do Mori. Lado +X é o esquerdo dela: a mão do gatilho e os frascos ficam em -X (".L" no repositório).
Onde mudar a proporção: JUNTAS (esqueleto), GUN (espingarda) e os números de cada peça em montar().
A espingarda é desenhada ao lado do corpo: quem põe na mão é a pose (poses.py)."""
import importlib.util
import os
import numpy as np
from malha import v3, unit, loft, membro, tubo, bulbo, painel, pano, espelhar

_s = importlib.util.spec_from_file_location("modelo_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/modelo.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
casca, suave, raios, juntar = _m.casca, _m.suave, _m.raios, _m.juntar

NOME = "Solenne"
MALHAS = ("Solenne_Corpo", "Solenne_Espingarda")

JUNTAS = {
    "Root": (None, (0, 0, 0)),
    "hips": ("Root", (0, 1.04, 0)),
    "spine": ("hips", (0, 1.17, 0)),
    "chest": ("spine", (0, 1.31, 0)),
    "head": ("chest", (0, 1.575, -.005)),
    "ombreira.R": ("chest", (.185, 1.445, -.01)),
    "upper_arm.R": ("chest", (.185, 1.445, -.01)),
    "forearm.R": ("upper_arm.R", (.300, 1.215, -.02)),
    "hand.R": ("forearm.R", (.405, .995, .0)),
    "thigh.R": ("hips", (.100, .985, 0)),
    "shin.R": ("thigh.R", (.142, .575, .012)),
    "foot.R": ("shin.R", (.160, .140, -.02)),
}
# mão: f = para onde os dedos apontam, r = lado do indicador, n = para onde a palma olha (tudo no descanso)
H0 = v3(*JUNTAS["hand.R"][1])
F0 = unit(H0 - v3(*JUNTAS["forearm.R"][1]))
F0 = unit(F0 - v3(0, 0, 1) * F0[2])
R0 = v3(0, 0, 1)
N0 = np.cross(R0, F0)
N0 = N0 if N0[0] < 0 else -N0
S = 1.16
mao = lambda f, r, n: H0 + (F0 * f + R0 * r + N0 * n) * S
DEDOS = {"indicador": (.092, .034, (.048, .050), .0135), "medio": (.098, .010, (.046, .040), .0135),
         "anelar": (.094, -.014, (.043, .037), .013), "minimo": (.084, -.036, (.034, .030), .0115)}
for _d, (_f, _r, _l, _) in DEDOS.items():
    JUNTAS[_d + "_1.R"] = ("hand.R", tuple(mao(_f, _r, 0)))
    JUNTAS[_d + "_2.R"] = (_d + "_1.R", tuple(mao(_f + _l[0], _r, 0)))
POLEGAR = (mao(.030, .040, .006), mao(.062, .072, .012), mao(.100, .084, .014))
JUNTAS["polegar_1.R"] = ("hand.R", tuple(POLEGAR[0]))
JUNTAS["polegar_2.R"] = ("polegar_1.R", tuple(POLEGAR[1]))
for _b in [b for b in JUNTAS if b.endswith(".R")]:
    _p, _x = JUNTAS[_b]
    JUNTAS[_b[:-1] + "L"] = (_p.replace(".R", ".L"), (-_x[0], _x[1], _x[2]))
# espingarda: medidas ao longo do cano (+Z), a partir da mão do gatilho
GUN = dict(coronha=-.40, dobra=.175, boca=.68, telha=.36, eixo=.045)
G0 = v3(-1.10, 1.20, 0)
JUNTAS["arma"] = ("hand.L", tuple(G0))
JUNTAS["canos"] = ("arma", tuple(G0 + v3(0, .010, GUN["dobra"])))
JUNTAS["boca"] = ("canos", tuple(G0 + v3(0, GUN["eixo"], GUN["boca"])))

# correntes de pano e cabelo: nome -> (osso pai, pontos em repouso). Viram ossos nome_1, nome_2...
CABECA = 1.10
CORRENTES = {
    "hair": ("head", [(-.005, 1.925, -.085), (-.050, 2.050, -.200), (-.125, 2.040, -.350), (-.190, 1.870, -.465), (-.220, 1.640, -.510), (-.225, 1.420, -.505)]),
    "capa_c": ("chest", [(0, 1.500, -.130), (0, 1.200, -.235), (0, .860, -.300), (0, .420, -.375)]),
    "capa_r": ("chest", [(.150, 1.480, -.110), (.225, 1.200, -.200), (.300, .860, -.240), (.385, .420, -.280)]),
    "capa_l": ("chest", [(-.150, 1.480, -.110), (-.225, 1.200, -.200), (-.300, .860, -.240), (-.385, .420, -.280)]),
    "aba": ("hips", [(.040, 1.070, .150), (.045, .850, .205), (.050, .590, .240)]),
}
CORRENTES_MOLDE = dict(CORRENTES)                          # onde as peças são desenhadas, antes de crescer a cabeça
CORRENTES["hair"] = ("head", [tuple(v3(0, 1.60, 0) + (v3(*q) - v3(0, 1.60, 0)) * CABECA) for q in CORRENTES["hair"][1]])
for _n, (_pai, _pts) in CORRENTES.items():
    for _i, _q in enumerate(_pts[:-1]):
        JUNTAS["%s_%d" % (_n, _i + 1)] = (_pai if _i == 0 else "%s_%d" % (_n, _i), _q)

OSSOS = list(JUNTAS)
J = {b: v3(*JUNTAS[b][1]) for b in OSSOS}
ARMA = ("gun_",)                                            # segunda malha: a espingarda


def troca_lado(b):
    return b[:-1] + ("L" if b[-1] == "R" else "R") if b.endswith((".R", ".L")) else b


def peso_corrente(nome, t):
    """t de 0 (raiz) a 1 (ponta): cada elo manda no seu trecho, com passagem macia."""
    n = len(CORRENTES[nome][1]) - 1
    g = np.clip(t * n - .5, 0, n - 1)
    a = min(n - 1, int(g))
    f = g - a
    d = {"%s_%d" % (nome, a + 1): 1 - f}
    if f > 1e-3 and a + 1 < n:
        d["%s_%d" % (nome, a + 2)] = f
    return d


def sol(nome, c, n, cima, r0, r1, larg, esp, mats, pesos, k=9, abre=180, menor=.68):
    """meio sol dourado em relevo: raios grandes e pequenos em leque, em volta de cima."""
    n, cima = unit(n), unit(cima)
    lado = np.cross(cima, n)
    ps = []
    for i in range(k):
        g = np.radians(-abre / 2 + abre * i / (k - 1))
        d = cima * np.cos(g) + lado * np.sin(g)
        w = np.cross(n, d)
        r = r0 + (r1 - r0) * (1 if i % 2 == 0 else menor)
        ps.append(loft("p", [(c + d * r0, w * larg * .6, n * esp, 2), (c + d * (r0 + (r - r0) * .4), w * larg, n * esp, 2), (c + d * r, w * .002, n * .002, 2)], n_seg=4, mats=mats, pesos=pesos, tampa=(False, False)))
    m = [(c + (cima * np.cos(a) + lado * np.sin(a)) * r0 * .82, n * esp * 1.1, unit(cima * np.cos(a) + lado * np.sin(a)) * r0 * .16, 2) for a in np.radians(np.linspace(-abre / 2, abre / 2, 9))]
    ps.append(loft("p", m, n_seg=5, mats=mats, pesos=pesos))
    return juntar(nome, ps)


def para_fora(p, fora):
    """vira a peça se a face da frente (primeira ilha) olha para dentro."""
    if sum(np.cross(p.V[q[1]] - p.V[q[0]], p.V[q[2]] - p.V[q[0]]) @ fora(p.V[list(q)].mean(0)) for q in p.F if p.C[q[0]] == 0) < 0:
        p.F = [q[::-1] for q in p.F]
    return p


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

    # ------------------------------------------------------------ túnica verde acolchoada, gola alta de ouro, broche de sol
    T = [(1.08, .146, .112, .0), (1.14, .124, .097, .002), (1.20, .115, .092, .006), (1.26, .124, .098, .008), (1.32, .143, .114, .014), (1.37, .156, .128, .018), (1.41, .158, .128, .014),
         (1.455, .152, .110, .002), (1.495, .120, .088, -.006), (1.53, .068, .062, -.008)]
    w = [hips, {"hips": .6, "spine": .4}, spine, {"spine": .7, "chest": .3}, {"spine": .3, "chest": .7}] + [chest] * 5
    add(loft("tunica", anel(T, 2.35), n_seg=20, mats="verde", pesos=w))
    for s in (-1, 1):
        add(bulbo("busto%d" % s, (s * .064, 1.385, .092), (.068, .060, .058), n_seg=12, n_an=6, mats="verde", pesos=chest))
    pg = [chest, chest, {"chest": .75, "head": .25}, {"chest": .6, "head": .4}, {"chest": .6, "head": .4}]
    add(loft("gola", [(v3(0, y, cz), X * r, Z * r * .98 - Y * t) for y, r, cz, t in ((1.500, .108, -.006, .012), (1.535, .080, -.006, .010), (1.592, .072, -.002, .020), (1.606, .076, -.002, .022), (1.600, .058, -.002, .020))], n_seg=16,
             mats=["verde", "verde", "ouro", "ouro"], pesos=pg, tampa=(False, False)))
    add(tubo("gola_filete", suave([(0, 1.590, .074), (.010, 1.530, .086), (.030, 1.480, .118), (.010, 1.440, .142)], 7), [.007] * 7, n_seg=5, mats="ouro", pesos=chest))
    add(loft("gola_base", [(v3(0, y, cz), X * rx, Z * rz - Y * .020, 2.2) for y, rx, rz, cz in ((1.500, .112, .094, -.004), (1.502, .126, .106, -.004), (1.516, .118, .100, -.004), (1.516, .096, .080, -.004))], n_seg=16, mats="ouro", pesos=chest, tampa=(False, False)))
    add(loft("pescoco", anel([(1.54, .049, .049, -.004), (1.66, .047, .047, .004)], 2), n_seg=10, mats="pele", pesos=[chest, head]))
    # lapela creme cruzada, tira de couro com fivela e broche de meio sol
    fr = lambda x, y, h=0: v3(x, y, np.interp(y, (1.12, 1.20, 1.28, 1.34, 1.39, 1.44, 1.49), (.106, .102, .122, .148, .152, .126, .092)) * np.sqrt(max(.05, 1 - (abs(x) / .185) ** 2.4)) + .010 + h)
    G = np.array([[fr(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, .004) for t in np.linspace(0, 1, 7)] for (x0, y0), (x1, y1) in (((.052, 1.500), (-.050, 1.262)), ((.074, 1.492), (-.018, 1.262)), ((.096, 1.482), (.012, 1.262)))])
    add(pano("lapela", G, .008, ("creme", "creme_dentro"), lambda i, j: chest if j < 5 else {"spine": .4, "chest": .6}))
    for k in (0, -1):
        add(tubo("lapela_filete%d" % k, G[k] + (0, 0, .002), [.0055] * 7, n_seg=5, mats="ouro", pesos=chest))
    cur = [v3(-.120, 1.330, -.060), v3(-.150, 1.312, .010), fr(-.128, 1.294, .014)] + [fr(x, y, .016) for x, y in ((-.090, 1.273), (-.040, 1.252), (.030, 1.226), (.080, 1.206))] + [v3(.122, 1.190, .046), v3(.118, 1.178, -.030)]
    add(tubo("tira_peito", cur, [.017] * 9, n_seg=6, achata=(.45, 1.0), cima=(0, 0, 1), expo=4, mats="couro", pesos={"spine": .6, "chest": .4}))
    add(loft("tira_fivela", [(fr(-.010, 1.241, .012 + z), unit(v3(.9, -.42, 0)) * .024 * q, unit(v3(.42, .9, 0)) * .024 * q, 5) for z, q in ((0, .9), (.006, 1), (.012, .8))], n_seg=8, mats="ouro", pesos={"spine": .6, "chest": .4}, fase=np.pi / 8))
    add(sol("broche", fr(.086, 1.415, .010), (.45, .1, 1), (-.1, 1, 0), .013, .044, .007, .006, "ouro", chest, 7))

    # ------------------------------------------------------------ cintos de couro, fivela, três frascos acesos no lado -X
    add(loft("quadril", anel([(.885, .070, .080, 0), (.93, .138, .120, 0), (1.00, .163, .132, 0), (1.07, .155, .122, 0), (1.12, .134, .104, 0)], 2.4), n_seg=16, mats="calca", pesos=hips))
    cin = lambda y, e, til, r: (v3(0, y, .002), X * (.140 + e + r) - Y * til, Z * (.110 + e + r) + Y * .008, 2.4)
    for i, (y, e, til, h, m) in enumerate(((1.132, -.012, 0, .026, "couro"), (1.062, .022, -.022, .022, "couro_claro"))):
        add(loft("cinto%d" % i, [cin(y - h, e, til, 0), cin(y - h, e, til, .018), cin(y + h, e - .004, til, .016), cin(y + h, e, til, 0)], n_seg=20, mats=m, pesos=hips, tampa=(False, False)))
    add(loft("fivela", [(v3(.004, 1.132, z), X * .034 * q, Y * .032 * q, 5) for z, q in ((.112, .9), (.116, 1), (.126, 1), (.129, .72))], n_seg=8, mats="ouro", pesos=hips, fase=np.pi / 8))
    add(loft("fivela_miolo", [(v3(.004, 1.132, z), X * .019, Y * .018, 5) for z in (.120, .1305)], n_seg=8, mats="couro", pesos=hips, fase=np.pi / 8))
    for i, (g, y) in enumerate(((-86, 1.010), (-54, .995), (-24, .985))):
        a = np.radians(g)
        d = v3(np.sin(a), 0, np.cos(a))
        c = d * v3(.198, 0, .182) + Y * y
        wq = {"hips": .72, "thigh.L": .28}
        r = .046
        perfil = [(-.052, .30), (-.046, .55), (-.034, .84), (-.012, 1.0), (.012, .94), (.032, .66), (.042, .44)]
        add(loft("frasco%d" % i, [(c + Y * t, X * r * q, Z * r * q, 2) for t, q in perfil], n_seg=12, mats="vidro", pesos=wq))
        ps = []
        for k in range(6):                                  # gomos de ouro em volta do vidro
            b = np.radians(60 * k + 15)
            e = v3(np.sin(b), 0, np.cos(b))
            ps.append(tubo("p", [c + Y * t + e * r * q * 1.02 for t, q in perfil], [.0042] * 7, n_seg=4, mats="ouro", pesos=wq, tampa=(False, False)))
        add(juntar("frasco%d_gomos" % i, ps))
        add(loft("frasco%d_topo" % i, [(c + Y * t, X * q, Z * q, 2) for t, q in ((.034, .020), (.036, .030), (.046, .030), (.049, .019), (.070, .019), (.072, .027), (.092, .027), (.095, .014))], n_seg=10, mats="ouro", pesos=wq))
        add(loft("frasco%d_pe" % i, [(c + Y * t, X * q, Z * q, 2) for t, q in ((-.058, .010), (-.058, .021), (-.049, .024), (-.044, .020))], n_seg=10, mats="ouro", pesos=wq))
        add(loft("frasco%d_alca" % i, [(c - d * .014 + Y * t, np.cross(Y, d) * .013, d * .006, 4) for t in (.052, .110)], n_seg=6, mats="couro", pesos=wq))
    for i, (g, y, w_, h_, p_) in enumerate(((70, 1.010, .046, .046, .030),)):     # bolsinha do outro lado
        a = np.radians(g)
        d, wq = v3(np.sin(a), 0, np.cos(a)), {"hips": .75, "thigh.R": .25}
        t, c = np.cross(Y, d), d * v3(.182, 0, .160) + Y * y
        add(loft("bolsa", [(c + Y * dy * h_, t * w_ * q, d * p_ * q, 3.6) for dy, q in ((-1, .55), (-.9, .9), (0, 1.05), (.7, .95), (.95, .5))], n_seg=10, mats="couro_claro", pesos=wq))
        add(bulbo("bolsa_botao", c + d * p_ * 1.08 + Y * .008, (.010, .010, .010), n_seg=6, n_an=3, mats="ouro", pesos=wq))

    # ------------------------------------------------------------ saia verde curta (mais comprida do lado dos frascos) e tabardo creme com o sol
    def saia(a0, a1, comp, nome, coxa):
        nu, nv = 13, 5
        G = np.zeros((nu, nv, 3))
        for i, a in enumerate(np.linspace(a0, a1, nu)):
            r = np.radians(a)
            c = comp(i / (nu - 1))
            for j, t in enumerate(np.linspace(0, 1, nv)):
                ab = .085 * t ** .8 + .010 * np.sin(i * 1.9) * t
                G[i, j] = v3(np.sin(r) * (.158 + ab), 1.065 - c * t, np.cos(r) * (.128 + ab * 1.1))
        w_ = lambda i, j: {"hips": 1 - .60 * j / 4, coxa: .02 + .60 * j / 4}
        G_ = G if a1 > a0 else G[::-1]
        p = pano(nome, G_[::-1], .010, ("verde_saia", "verde_dentro"), w_)
        s = sum(np.cross(p.V[q[1]] - p.V[q[0]], p.V[q[2]] - p.V[q[0]]) @ (p.V[q[0]] * (1, 0, 1)) for q in p.F if p.C[q[0]] == 0)
        if s < 0:
            p.F = [q[::-1] for q in p.F]
        add(p)
        b = np.vstack([G[0, 1:], G[1:-1, -1], G[-1, :0:-1]])
        ix = [j for j in range(1, 5)] + [4] * (nu - 2) + [j for j in range(4, 0, -1)]
        add(tubo(nome + "_filete", b, [.0085] * len(b), n_seg=5, mats="ouro", pesos=[w_(0, j) for j in ix], cima=(0, 1, .1)))
    saia(-2, -150, lambda t: .10 + .20 * np.sin(np.pi * min(1, .15 + t * .75)), "saia_l", "thigh.L")
    saia(30, 150, lambda t: .11 + .12 * np.sin(np.pi * min(1, .1 + t * .8)), "saia_r", "thigh.R")
    nv = 9
    C = suave(CORRENTES["aba"][1], nv)
    G = np.array([[C[j] + X * u * np.interp(j / 8, (0, .3, 1), (.050, .066, .084)) + v3(0, .085 * abs(u) * max(0, j / 8 - .72) / .28, -.05 * u * u + .006 * np.sin(j * 1.1 + u * 3)) for j in range(nv)] for u in np.linspace(-1, 1, 7)])
    wt = lambda i, j: hips if j == 0 else peso_corrente("aba", j / (nv - 1))
    p = pano("tabardo", G, .010, ("creme", "creme_dentro"), wt)
    if np.cross(p.V[p.F[0][1]] - p.V[p.F[0][0]], p.V[p.F[0][2]] - p.V[p.F[0][0]])[2] < 0:
        p = pano("tabardo", G[::-1], .010, ("creme", "creme_dentro"), wt)
    add(p)
    idx = [(0, j) for j in range(nv)] + [(i, nv - 1) for i in range(1, 7)] + [(6, j) for j in range(nv - 2, -1, -1)]
    add(tubo("tabardo_filete", [G[a] for a in idx], [.0085] * len(idx), n_seg=5, mats="ouro", pesos=[wt(*a) for a in idx], cima=(.05, .1, 1)))

    # ------------------------------------------------------------ pernas: calça acolchoada, tira de couro, joelheira, greva e bota de marfim
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    pw = [{"hips": .7, "thigh.R": .3}, {"hips": .2, "thigh.R": .8}, {"thigh.R": 1}, {"thigh.R": .85, "shin.R": .15}, {"thigh.R": .4, "shin.R": .6}]
    add(membro("coxa", q + (0, .05, 0), k - (0, .04, 0), [(0, .088, .100), (.25, .098, .108), (.6, .082, .092), (.88, .063, .072), (1, .060, .066)], n_seg=14, mats="calca", pesos=pw, expo=2.1), True)
    add(membro("panturrilha", k, ft, [(-.06, .060, .064), (.10, .060, .068, 0, -.010), (.35, .066, .076, 0, -.016), (.70, .050, .056, 0, -.008), (1, .046, .050)], n_seg=12, mats="calca", pesos=[{"thigh.R": .4, "shin.R": .6}] + [{"shin.R": 1}] * 4, expo=2.1), True)
    add(membro("tira_coxa", q, k, [(.52, .082, .092), (.52, .098, .108), (.60, .094, .104), (.60, .078, .088)], n_seg=14, mats="couro_claro", pesos={"thigh.R": 1}, tampa=(False, False), expo=2.2), True)
    add(loft("tira_coxa_fivela", [(q + (k - q) * .56 + Z * z, X * .020 * e, Y * .019 * e, 5) for z, e in ((.098, .9), (.102, 1), (.110, 1), (.113, .7))], n_seg=8, mats="ouro", pesos={"thigh.R": 1}, fase=np.pi / 8), True)

    def greva(s_, t, h):                                    # s ao longo da perna, t em volta
        b = np.radians(-150 + 300 * t)
        c = k + (ft - k) * (.17 + .80 * s_)
        r = np.interp(s_, (0, .15, .45, .8, 1), (.088, .088, .084, .064, .070))
        bico = .055 * max(0, 1 - s_ / .20) * max(0, 1 - abs(b) / .7)
        return c + v3(np.sin(b) * r, bico * 1.5, np.cos(b) * r * 1.12 - .008 + .012 * max(0, np.cos(b)) ** 4) + unit(v3(np.sin(b), 0, np.cos(b))) * h
    add(para_fora(casca("greva", greva, 6, 12, ("marfim", "ouro", "couro"), {"shin.R": 1}, borda=(.07, .05), relevo=.009, esp=.010), lambda c: (c - k) * (1, 0, 1)), True)

    def joelho(u, v, h):
        return k + v3(u * .080, .034 + v * .118, .094 - abs(u) ** 1.7 * .060 + (1 - abs(v)) * .014) + Z * h
    add(painel("joelheira", [(-.80, .55), (-.30, .72), (0, 1.12), (.30, .72), (.80, .55), (1, 0), (.62, -.55), (0, -1.0), (-.62, -.55), (-1, 0)], joelho, mats=("marfim", "ouro"), pesos={"thigh.R": .4, "shin.R": .6}, moldura=.24, relevo=.013, fundo=.022, pico=.024, forro="couro"), True)
    bx = ft[0] + .004
    an = []
    for z, rx, h, ex in ((-.108, .042, .090, 2.8), (-.096, .056, .118, 3), (-.040, .064, .150, 2.8), (.030, .065, .146, 2.6), (.090, .070, .118, 2.7), (.150, .068, .096, 2.7), (.196, .050, .076, 2.4), (.212, .020, .050, 2.2)):
        an.append((v3(bx, .034 + h / 2, ft[2] + z), X * rx, Y * h / 2, ex))
    add(loft("bota", an, n_seg=14, mats="marfim", pesos={"foot.R": 1}, fase=np.pi / 14), True)
    an = []                                                 # sola com salto
    for z, rx, h in ((-.124, .038, .050), (-.114, .058, .062), (-.052, .062, .062), (-.046, .058, .040), (.020, .062, .036), (.040, .070, .044), (.110, .078, .046), (.176, .074, .046), (.216, .050, .046), (.232, .020, .036)):
        an.append((v3(bx, .062 - h / 2, ft[2] + z), X * rx, Y * h / 2, 4))
    add(loft("bota_sola", an, n_seg=12, mats="sola", pesos={"foot.R": 1}, fase=np.pi / 12), True)
    for i, (z, rx, h) in enumerate(((.028, .067, .152), (.092, .073, .124))):
        add(loft("bota_tira%d" % i, [(v3(bx, .034 + h * .5, ft[2] + z + dz), X * (rx + e), Y * (h * .5 + e), 2.7) for dz, e in ((-.013, -.012), (-.012, .007), (.010, .006), (.011, -.012))], n_seg=12, mats="ouro", pesos={"foot.R": 1}, fase=np.pi / 12, tampa=(False, False)), True)
    add(loft("tornozelo", [(v3(bx, y, ft[2] - .004), X * r, Z * r * 1.14) for y, r in ((.128, .054), (.126, .068), (.150, .078), (.186, .074), (.192, .052))], n_seg=12, mats=["ouro", "marfim", "marfim", "ouro"], pesos={"foot.R": .6, "shin.R": .4}, tampa=(False, False)), True)

    # ------------------------------------------------------------ braços: manga acolchoada, braçal de marfim, mão nua com anel de ouro no pulso
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    add(membro("manga", ua + (-.045, .012, 0), fa + unit(ha - fa) * .05, [(0, .050, .058), (.12, .062, .066), (.32, .062, .066), (.60, .055, .060), (.85, .050, .054), (1, .048, .052)], n_seg=12, mats="calca",
               pesos=[{"chest": .7, "upper_arm.R": .3}, {"chest": .3, "upper_arm.R": .7}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": .8, "forearm.R": .2}, {"upper_arm.R": .3, "forearm.R": .7}], expo=2.1), True)
    add(membro("bracal", fa, ha, [(.00, .050, .054), (-.02, .078, .084), (.05, .080, .086), (.10, .072, .078), (.34, .066, .072), (.70, .050, .055), (.72, .058, .062), (.80, .058, .062), (.81, .050, .054), (.88, .050, .054), (.89, .056, .060), (.95, .056, .060), (.96, .040, .044)], n_seg=16,
               mats=["ouro", "ouro", "marfim", "marfim", "marfim", "ouro", "ouro", "ouro", "marfim", "ouro", "ouro", "ouro"], pesos={"forearm.R": 1}, tampa=(False, False), expo=2.2), True)
    u2 = unit(ha - fa)
    fora = unit(v3(1, 0, -.25) - u2 * (v3(1, 0, -.25) @ u2))

    def bico(u, v, h):                                      # ponta do braçal que cobre o cotovelo
        c = fa + (ha - fa) * (.20 - v * .40)
        return c + np.cross(fora, u2) * u * .062 + fora * (.076 - u * u * .034 + (v + 1) * .010 + h)
    add(painel("bracal_bico", [(-.8, -.9), (0, -1.05), (.8, -.9), (1, .0), (.55, .62), (0, 1.10), (-.55, .62), (-1, .0)], bico, mats=("marfim", "ouro"), pesos={"forearm.R": 1}, moldura=.28, relevo=.009, fundo=.012, pico=.008, forro="couro"), True)
    add(loft("pulso", [(fa + u2 * t, np.cross(Z, u2) * r, Z * r) for t, r in ((.190, .034), (.232, .031), (.252, .034))], n_seg=10, mats="pele", pesos=[{"forearm.R": 1}, {"forearm.R": .6, "hand.R": .4}, {"hand.R": 1}], expo=2.1), True)
    mp = lambda f, larg, esp, dn=0, dr=0: (mao(f, dr, dn), R0 * larg * S, N0 * esp * S, 2.8)
    add(loft("palma", [mp(-.010, .028, .026), mp(.012, .036, .028, .002), mp(.050, .046, .027, .002, .001), mp(.084, .047, .022, 0, -.001), mp(.102, .043, .016, 0, -.001)], n_seg=12, mats="pele", pesos=[{"forearm.R": .35, "hand.R": .65}] + [{"hand.R": 1}] * 4), True)
    for d, (f0, r0, l, ra) in DEDOS.items():
        ps = [f0 - .012, f0 + .010, f0 + l[0] * .55, f0 + l[0], f0 + l[0] + l[1] * .55, f0 + sum(l) - .004, f0 + sum(l) + .006]
        rr = [ra * 1.05, ra * 1.10, ra * 1.0, ra * 1.02, ra * .95, ra * .80, ra * .35]
        b1, b2 = d + "_1.R", d + "_2.R"
        w = [{"hand.R": .8, b1: .2}, {b1: 1}, {b1: 1}, {b1: .5, b2: .5}, {b2: 1}, {b2: 1}, {b2: 1}]
        add(loft("dedo_" + d, [(mao(x, r0, 0), R0 * r * S, N0 * r * S, 2.2) for x, r in zip(ps, rr)], n_seg=7, mats="pele", pesos=w), True)
    p0, p1, p2 = POLEGAR
    d1, d2 = unit(p1 - p0), unit(p2 - p1)
    cur = [p0 - d1 * .012, p0 + d1 * .014, p1 - d1 * .012, p1 + d2 * .008, p2 - d2 * .010, p2 + d2 * .004]
    w = [{"hand.R": .7, "polegar_1.R": .3}, {"polegar_1.R": 1}, {"polegar_1.R": .9, "polegar_2.R": .1}, {"polegar_1.R": .3, "polegar_2.R": .7}, {"polegar_2.R": 1}, {"polegar_2.R": 1}]
    add(tubo("dedo_polegar", cur, [x * S for x in (.018, .018, .015, .0145, .0125, .006)], n_seg=7, cima=tuple(N0), mats="pele", pesos=w), True)

    # ------------------------------------------------------------ ombreiras: três folhas de marfim com barra de ouro e meio sol em cima
    def ombro(camada):
        a0, a1, Rx, Ry, Rz, dx, dy = ((-40, 74, .122, .112, .138, .000, .016), (56, 100, .122, .124, .130, .006, .004), (84, 124, .112, .128, .116, .008, -.010))[camada]

        def f(s_, t, h):
            onda = (.10, .16, .20)[camada] * np.exp(-((t - .5) / .20) ** 2) * max(0, s_ - .5) * 2
            a = np.radians(a0 + (a1 - a0) * (s_ + onda))
            b = np.radians(-82 + 164 * t)
            cb, sb = np.cos(b) ** .7, np.sign(np.sin(b)) * abs(np.sin(b)) ** .9
            n = v3(np.sin(a) * cb, np.cos(a) * cb, sb)
            fl = 1 + (.10, .14, .16)[camada] * max(0, s_ - .5) ** 1.2
            return ua + v3(dx, dy, 0) + n * (v3(Rx * fl, Ry, Rz) + h)
        return f
    for i, (mist, b) in enumerate(((1, .15), (.6, .26), (.3, .26))):
        add(casca("ombreira%d" % i, ombro(i), (6, 3, 3)[i], 11, ("marfim", "ouro", "couro"), {"ombreira.R": mist, "upper_arm.R": 1 - mist + 1e-4}, borda=(b, .07), relevo=(.011, .008, .008)[i], esp=.011, lados="ftb"), True)
    add(sol("ombreira_sol", ua + v3(.092, .092, .0), (.72, .70, 0), (-.70, .72, 0), .024, .072, .009, .007, "ouro", {"ombreira.R": 1}, 9, 170), True)

    # ------------------------------------------------------------ capa comprida: miolo verde, lados creme, sol dourado na barra (pintura), gola creme dobrada
    nu, nv = 25, 13
    Cc, Cr = suave(CORRENTES["capa_c"][1], nv), suave(CORRENTES["capa_r"][1], nv)
    us = np.linspace(-1, 1, nu)
    G = np.zeros((nu, nv, 3))
    for i, u in enumerate(us):
        for j in range(nv):
            t, a = j / (nv - 1), abs(u)
            q_ = Cc[j] + (Cr[j] - Cc[j]) * np.clip(a / .78, 0, 1) if a <= .78 else Cr[j] + (Cr[j] - Cr[0] + v3(.35, 0, .30 + .25 * t)) * (a - .78) * (.10 + .75 * t)
            q_ = q_ * (np.sign(u) if u else 1, 1, 1)
            q_[2] += -.046 * np.cos(u * 14) * t ** .8 * (1 - .3 * a) - .015 * (1 - a) * (1 - t)
            q_[1] += (.085 * max(0, a - .72) / .28 * (1 if a < .93 else .85) - .060 * max(0, 1 - a / .55)) * max(0, t - .6) / .4
            G[i, j] = q_

    def pcapa(i, j):
        t, u = j / (nv - 1), us[i]
        if j == 0:
            return chest
        k_ = np.clip(abs(u) / .70, 0, 1)
        o = {}
        for nome, fz in (("capa_c", 1 - k_), ("capa_r" if u > 0 else "capa_l", k_)):
            for b, x in peso_corrente(nome, t).items():
                o[b] = o.get(b, 0) + x * fz
        o["chest"] = max(0, 1 - t / .25)
        return {b: x for b, x in o.items() if x > .01}
    p = pano("capa", G, .012, ("verde", "verde_dentro"), pcapa)
    if np.cross(p.V[p.F[0][1]] - p.V[p.F[0][0]], p.V[p.F[0][2]] - p.V[p.F[0][0]])[2] > 0:
        G, us = G[::-1], us[::-1]
        p = pano("capa", G, .012, ("verde", "verde_dentro"), pcapa)
    n_ = (nu - 1) * (nv - 1)
    for a in range(2 * n_):
        i = (a // 2) // (nv - 1)
        if i < 3 or i >= nu - 4:
            p.M[a] = "creme" if a % 2 == 0 else "creme_dentro"
    add(p)
    idx = [(0, j) for j in range(nv)] + [(i, nv - 1) for i in range(1, nu)] + [(nu - 1, j) for j in range(nv - 2, -1, -1)]
    add(tubo("capa_filete", [G[a] for a in idx], [.0105] * len(idx), n_seg=5, mats="ouro", pesos=[pcapa(*a) for a in idx], cima=(.05, .1, 1)))
    for i in (3, nu - 4):
        add(tubo("capa_emenda%d" % i, G[i] + (0, 0, -.004), [.007] * nv, n_seg=4, mats="ouro", pesos=[pcapa(i, j) for j in range(nv)], cima=(1, 0, 0)))
    an = [(v3(0, 1.515 - .10 * np.cos(a) ** 2 * (1 if np.cos(a) > 0 else 0), 0) + v3(np.sin(a) * .150, .012, -np.cos(a) * .125 - .012), unit(v3(np.sin(a), .5, -np.cos(a))) * .030 * (1 + .5 * max(0, np.cos(a))), Y * .030 * (1 + .9 * max(0, np.cos(a)))) for a in np.radians(np.linspace(-112, 112, 17))]
    add(loft("capa_gola", an, n_seg=8, mats="creme", pesos=chest, expo=2.0))

    # ------------------------------------------------------------ cabeça: rosto, orelha, argola
    H = [(1.592, .022, .025, .082), (1.604, .042, .043, .070), (1.632, .068, .073, .042), (1.672, .089, .100, .020), (1.72, .101, .115, .008), (1.775, .105, .121, .000), (1.83, .100, .118, -.006), (1.875, .078, .094, -.010), (1.902, .036, .044, -.012)]
    add(loft("rosto", [(v3(0, y, cz), X * rx, Z * rz) for y, rx, rz, cz in H], n_seg=20, mats="rosto", pesos=head, expo=2.15, fase=np.pi / 2))
    add(loft("nariz", [(v3(0, y, z), X * r, Z * r * 1.1) for y, z, r in ((1.724, .118, .003), (1.700, .125, .009), (1.688, .126, .013), (1.681, .119, .006))], n_seg=6, mats="pele", pesos=head))
    add(bulbo("orelha", (.108, 1.715, -.008), (.014, .030, .020), n_seg=7, mats="pele", pesos=head), True)
    an = [(v3(.116, 1.655, .000) + v3(0, np.cos(a), np.sin(a)) * .026, v3(0, np.cos(a), np.sin(a)) * .0062, X * .0062, 2) for a in np.linspace(0, 2 * np.pi, 13)]
    add(loft("argola", an, n_seg=5, mats="ouro", pesos=head, tampa=(False, False)), True)
    # cabelo: casco trançado rente, faixa de ouro no alto e as tranças soltas
    cs = [(1.722, .1105, .130, .098), (1.735, .117, .138, .100), (1.790, .119, .140, .072), (1.848, .110, .131, .038), (1.896, .084, .102, .014), (1.926, .042, .050, .004), (1.934, .012, .014, 0)]
    add(loft("cabelo", [(v3(0, y, -.012), X * rx, Z * rz + Y * til, 2.1) for y, rx, rz, til in cs], n_seg=18, mats="cabelo", pesos=head))
    C = np.array(CORRENTES_MOLDE["hair"][1], float)
    d = unit(C[1] - C[0])
    a1 = unit(np.cross(d, X))
    b1 = np.cross(d, a1)
    c0, raio = v3(0, 1.800, -.012), v3(.121, .137, .143)

    def tranca(nome, pts, r, n, w, cima=(0, 1, .3), nos=1.0, ach=(1.0, .9), seg=6):
        """trança: tubo de gomos (a pintura risca as duas pernas por cima)."""
        cur = suave(pts, n)
        rr = raios(r, n) * (1 + .15 * np.where(np.arange(n) % 2 == 0, 1, -1) * nos)
        return tubo(nome, cur, rr, n_seg=seg, achata=ach, cima=cima, expo=2.0, mats="cabelo", pesos=w if isinstance(w, dict) else [w(x) for x in np.linspace(0, 1, n)])
    for i, g in enumerate(np.linspace(-150, 150, 13)):      # rente à cabeça: da testa e da nuca até a faixa
        a = np.radians(g)
        ini = v3(np.sin(a) * .115, 1.726 + .098 * np.cos(a), -.012 + np.cos(a) * .135)
        fim = C[0] - d * .012 + (a1 * np.cos(a) + b1 * np.sin(a) * -1) * .044
        u0, u1 = (ini - c0) / raio, (fim - c0) / raio
        pts = [c0 + unit(u0 + (u1 - u0) * t) * raio * (np.linalg.norm(u0) * (1 - t) + np.linalg.norm(u1) * t) * (1 + .03 * np.sin(np.pi * t)) for t in np.linspace(0, 1, 5)]
        add(tranca("rente%02d" % i, pts, (.006, .017, .020, .017, .013), 11, head, cima=tuple(unit(np.cross(pts[-1] - pts[0], pts[2] - c0))), nos=.8))
    add(loft("faixa_cabelo", [(C[0] + d * t, a1 * r, b1 * r, 2.1) for t, r in ((-.024, .050), (-.022, .072), (-.012, .076), (-.006, .068), (.020, .069), (.026, .078), (.036, .075), (.038, .050))], n_seg=16,
             mats=["ouro", "ouro", "ouro", "ouro_escuro", "ouro", "ouro", "ouro"], pesos={"head": .75, "hair_1": .25}))
    curva = suave(C, 30)
    Tg = np.gradient(curva, axis=0)
    rng = np.random.default_rng(12)
    ph = lambda ini, fim: (lambda x: {"head": .3, "hair_1": .7} if ini + (fim - ini) * x < .06 else peso_corrente("hair", min(1, ini + (fim - ini) * x)))
    for i in range(19):                                     # rabo de tranças: miolo e volta de fora, comprimentos diferentes
        ang = i * 137.5 + 20
        dentro = np.sqrt((i + .6) / 19)
        fim = 1.03 - .34 * ((i * 7) % 5) / 4 * (.4 + .6 * dentro)
        pts = []
        for m, t in enumerate(np.linspace(.0, fim, 6)):
            f = min(1, t) * 29
            c = np.array([np.interp(f, range(30), curva[:, x]) for x in range(3)])
            tg = unit([np.interp(f, range(30), Tg[:, x]) for x in range(3)])
            c = c + tg * max(0, t - 1) * .9
            a = unit(np.cross(tg, v3(1, .1, .2)))
            b = np.cross(tg, a)
            g = np.radians(ang + 14 * m)
            rr = np.interp(t, (0, .16, .4, .7, 1), (.036, .098, .150, .165, .150)) * dentro
            pts.append(c + (a * np.cos(g) + b * np.sin(g)) * (rr + (.05 * dentro if m == 5 else 0)) + v3(0, .02, 0) * (m == 5) * (i % 3 - .5))
        r = .0255 + .005 * ((i * 5) % 3) / 2
        add(tranca("tranca%02d" % i, pts, (r * .8, r * 1.1, r * 1.12, r * 1.0, r * .85, r * .35), 23, ph(0, fim), cima=(1, 0, .15)))
        if i in (4, 9, 13, 17):                             # contas de ouro
            cur = suave(pts, 23)
            m = 15
            t_ = unit(cur[m + 1] - cur[m - 1])
            a = unit(np.cross(t_, v3(1, .1, .2)))
            add(loft("conta%02d" % i, [(cur[m] + t_ * z, a * rr, np.cross(t_, a) * rr, 2) for z, rr in ((-.016, r * .9), (-.015, r * 1.32), (.015, r * 1.30), (.016, r * .9))], n_seg=8, mats="ouro", pesos=ph(0, fim)(m / 22), tampa=(False, False)))
    add(tranca("solta_frente", [(.092, 1.815, .092), (.124, 1.750, .092), (.130, 1.670, .088), (.120, 1.590, .098), (.128, 1.545, .104)], (.010, .013, .013, .011, .004), 13, head, cima=(1, 0, 0)), True)
    # cabeça 10% maior que a real: é por ela que se reconhece a heroína de cima
    o = v3(0, 1.60, 0)
    for p in P:
        for i, w in enumerate(p.W):
            if w.get("head", 0) + sum(x for b, x in w.items() if b.startswith("hair")) > .9:
                p.V[i] = o + (p.V[i] - o) * CABECA

    # ------------------------------------------------------------ espingarda de dois canos lado a lado
    wa, wc = {"arma": 1}, {"canos": 1}
    g = lambda x, y, z: G0 + v3(x, y, z)
    ret = lambda nome, lst, m, w, n=12, e=3.0: add(loft("gun_" + nome, [(g(0, y, z), X * lx, Y * ly, e) for z, y, lx, ly in lst], n_seg=n, mats=m, pesos=w, fase=np.pi / n))
    c = GUN["coronha"]
    ret("coronha", ((c + .012, -.062, .036, .088), (c + .06, -.056, .038, .086), (c + .14, -.042, .036, .070), (c + .23, -.022, .031, .050), (-.09, -.006, .026, .034), (-.02, .004, .026, .031), (.05, .014, .032, .040), (.09, .020, .036, .046)), "madeira", wa, 14, 2.5)
    ret("soleira", ((c - .012, -.063, .030, .080), (c - .006, -.063, .041, .097), (c + .020, -.062, .042, .097), (c + .024, -.061, .034, .086)), "ouro", wa, 14, 2.8)
    for s in (-1, 1):
        add(sol("gun_sol%d" % s, g(s * .036, -.085, c + .100), (s, 0, 0), (0, 1, 0), .017, .058, .0085, .005, "ouro", wa, 9, 170))
    ret("culatra", ((.060, .018, .030, .040), (.066, .020, .046, .054), (.092, .024, .052, .060), (.098, .026, .066, .058), (.150, .030, .070, .060), (.172, .030, .070, .058), (.176, .030, .050, .040)), "ouro_escuro", wa, 14, 3.4)
    add(tubo("gun_guarda", [g(0, y, z) for y, z in ((-.022, -.030), (-.070, -.016), (-.088, .024), (-.076, .070), (-.032, .096))], (.008, .009, .009, .009, .008), n_seg=6, mats="ouro", pesos=wa, cima=(1, 0, 0)))
    add(tubo("gun_gatilho", [g(0, y, z) for y, z in ((-.022, .040), (-.050, .034), (-.066, .044))], (.007, .006, .004), n_seg=5, mats="ouro", pesos=wa, cima=(1, 0, 0)))
    add(tubo("gun_alavanca", [g(0, y, z) for y, z in ((.070, .150), (.088, .120), (.080, .075), (.090, .050))], (.012, .012, .010, .013), n_seg=6, mats="ouro", pesos=wa, cima=(1, 0, 0)))
    ey = GUN["eixo"]
    for s in (-1, 1):                                       # câmara de cristal, cano de marfim que abre, boca de ouro
        x = lambda t: s * np.interp(t, (.18, .34, .68), (.043, .045, .082))
        cano = lambda nome, lst, m, n=12, e=2.0: add(loft("gun_%s%d" % (nome, s), [(g(x(z), ey, z), X * r, Y * r, e) for z, r in lst], n_seg=n, mats=m, pesos=wc, fase=np.pi / n, fora=-1 if nome == "boca" else 1, tampa=(nome != "boca", nome not in ("cano", "boca"))))
        cano("camara", ((.186, .040), (.200, .049), (.250, .052), (.300, .049), (.314, .040)), "cristal", 8)
        cano("aro", ((.176, .036), (.178, .056), (.198, .056), (.200, .043)), "ouro", 14)
        cano("aro2", ((.300, .043), (.302, .057), (.326, .057), (.328, .043)), "ouro", 14)
        cano("cano", ((.320, .045), (.400, .048), (.480, .055), (.560, .066), (.620, .078), (.655, .088)), "marfim", 14)
        cano("boca", ((.640, .076), (.644, .097), (.668, .103), (.682, .102), (.684, .085), (.660, .078), (.560, .058)), ["ouro", "ouro", "ouro", "ouro", "escuro", "escuro"], 14)
        cano("fundo", ((.500, .040), (.585, .066)), "escuro", 14)
        for k_ in range(5):                                 # pontas de ouro que descem da boca pelo cano
            a = np.radians(-60 + 60 * k_) if s > 0 else np.radians(120 + 60 * k_)
            e = v3(np.cos(a), np.sin(a), 0)
            t = np.cross(e, Z)
            r = lambda z: np.interp(z, (.32, .48, .56, .62, .655), (.045, .055, .066, .078, .088))
            add(loft("gun_ponta%d_%d" % (s, k_), [(g(x(z), ey, z) + e * (r(z) + .001), t * l, e * .006, 2) for z, l in ((.655, .028), (.600, .020), (.490, .002))], n_seg=4, mats="ouro", pesos=wc, tampa=(False, False)))
    for i, (z0, z1) in enumerate(((.206, .222), (.280, .296))):       # cintas por cima das duas câmaras
        add(loft("gun_cinta%d" % i, [(g(0, ey, z), X * l, Y * h, 3.2) for z, l, h in ((z0, .084, .046), (z0 + .001, .103, .065), (z1 - .001, .103, .065), (z1, .084, .046))], n_seg=16, mats="ouro_escuro", pesos=wc, tampa=(False, False), fase=np.pi / 16))
    ret("mira", ((.205, .110, .014, .012), (.212, .113, .024, .018), (.290, .113, .024, .018), (.297, .110, .014, .012)), "ouro", wc, 8, 4)
    ret("telha", ((.190, -.010, .048, .024), (.230, -.016, .060, .034), (.340, -.016, .060, .034), (.440, -.010, .054, .030), (.530, -.004, .032, .016)), "madeira", wc, 12, 2.6)
    add(sol("gun_sol_cima", g(0, ey + .055, .420), (0, 1, -.08), (0, .08, 1), .022, .085, .011, .007, "ouro", wc, 9, 170))
    ret("trilho", ((.330, ey + .040, .016, .014), (.420, ey + .044, .016, .014), (.640, ey + .076, .013, .014)), "ouro_escuro", wc, 6, 3)
    return P
