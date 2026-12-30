"""BOREAS COVEIRO ESPECTRAL - roupa, chapéu, braço de osso e lanterna da skin, no mesmo esqueleto do Boreas.
Uso: python ferramentas/blender/boreas/gerar.py --espectral
Onde mudar: CORES (paleta), as funções de peça (formas) e as t_<tinta> (pintura)."""
import math
import random

import numpy as np

import malha as M
import pintura as T
from malha import V, dir_az, esp, gema, grade, mecha, misto, norm, pano, ponto_saia, rampa, so, tubo

pi = math.pi
CORES = dict(
    casaco="742c2a", casaco_esc="4a1c22", beira="b06c40", forro="33161c", colete="34323c", camisa="8d8683", lenco="8c2630",
    couro="75482f", couro_esc="3c2620", calca="2b2930", bota="64402b", prata="c9ccd2", prata_esc="6b6a74", ferro="57504f",
    ferro_luz="9a8c82", ferro_esc="2c282c", osso="c8f7e4", osso_som="52bfa8", alma="5ff0d2", chapeu="33241f", chapeu_luz="553a2d",
    pele="e0a880", pele_som="b87560", cabelo="d3d8e4", cabelo_luz="fbfcff", cabelo_som="8d95ae", pelo="efe6da", pelo_som="b3a090",
    olho="3aa7a4", noite="231d22", branco="ece6e0", cristal="45dcc4", cristal_luz="dcfff4", cristal_som="138f8c", azul="4a1c22")


# ------------------------------------------------------------------ formas
def corpo():
    M.tronco()
    # lenço do pescoço: anel gordo e a ponta que cai no peito
    C = [dir_az(a) * r + V([0, 0, z]) for a, r, z in [(g, .088 + .018 * max(0, math.cos(math.radians(g))), 1.555 - .022 * math.cos(math.radians(g))) for g in range(180, 541, 30)]]
    tubo("lenco", "lenco", C, [(.026, .030)] * len(C), so("chest"), 6, ref=(0, 0, 1), dens=.7)
    G = [[(x * w, y - .012 * (1 - abs(x)), z) for x in (-1, -.4, .4, 1)] for z, w, y in [(1.55, .088, -.098), (1.49, .074, -.128), (1.43, .040, -.150), (1.385, .006, -.152)]]
    grade("lenco_ponta", "lenco", G, False, so("chest"), dens=.9)
    gema("broche", (0, -.172, 1.462), (0, -1, .12), .034, .046, so("chest"))


def cinto():
    G = [M.anel(z, r + .152, r + .118, r + .116, 18, .9) for z, r in [(1.055, .020), (1.064, .034), (1.128, .034), (1.137, .020)]]
    grade("cinto", "cinto", G, True, so("hips"))
    d = V([0, -1, 0])
    tubo("fivela", "fivela", [V([0, y, 1.096]) for y in (-.140, -.166, -.172)], [.060, .060, .046], so("hips"), 10, ref=(0, 0, 1), dens=1.5)
    gema("fivela_g", (0, -.170, 1.096), d, .016, .034, so("hips"))
    d = norm([-.62, -.78, 0])
    c = V([-.150, -.196, .930])
    lado = norm(np.cross((0, 0, 1), d))
    M.caixa("bolsa", "bolsa", c, (lado, d, (0, 0, 1)), (.068, .034, .082), so("hips"), .22, dens=1.3)
    M.caixa("bolsa_aba", "bolsa_aba", c + d * .008 + V([0, 0, .052]), (lado, d, (0, 0, 1)), (.074, .036, .034), so("hips"), .25)
    gema("bolsa_g", c + d * .045 + V([0, 0, .026]), d, .013, .017, so("hips"))


def _rasgo(rnd, n, fundo):
    """Barra rasgada: dentes grandes e tortos, nunca dois iguais."""
    return [(rnd.uniform(.5, 1.25) if j % 2 else rnd.uniform(-.55, .10)) * fundo for j in range(n)]


def casaco():
    rnd = random.Random(23)

    def folha(nome, a0, a1, topo, barra, fora, nu, fundo, tras=0.0, ni=7, tinta="casaco"):
        r = _rasgo(rnd, nu, fundo)
        G = []
        for i in range(ni):
            t = i / (ni - 1)
            ln = []
            for j in range(nu):
                az = a0 + (a1 - a0) * j / (nu - 1)
                hem = barra - r[j] - tras * max(0, -math.cos(math.radians(az)))
                torto = (rnd.uniform(-1.6, 1.6) if 0 < j < nu - 1 else 0) * t
                prega = .016 * t * math.cos(j * pi)
                ln.append(ponto_saia(az + torto, topo + (hem - topo) * t, fora * (.3 + .7 * t) + prega))
            G.append(ln)
        pano(nome, tinta, G, .012, M.p_saia, malha="tecido", dens=1.05)
    # uma folha longa aberta na frente e duas mais curtas por cima, como as camadas do desenho
    folha("aba", 27, 333, 1.10, .40, .030, 29, .15, .07, 8)
    folha("camada_d", 62, 150, 1.105, .70, .062, 11, .14)
    folha("camada_e", 298, 210, 1.105, .70, .062, 11, .14)
    folha("costas", 146, 214, 1.13, .60, .085, 7, .10, .06, 6, "costas")


def capa():
    rnd = random.Random(5)
    for k, (z0, comp, larg, nj) in enumerate(((1.555, .325, .0, 27), (1.560, .205, .030, 23))):
        r = _rasgo(rnd, nj, .078)
        G = []
        ni = 6
        for i in range(ni):
            t = i / (ni - 1)
            ln = []
            for j in range(nj):
                az = 26 + 308 * j / (nj - 1)
                a = math.radians(az)
                hem = z0 - comp - r[j] * (1 if k else .9) - .10 * max(0.0, 1 - abs(az - 180) / 42) * (1 - k)
                z = z0 + (hem - z0) * t
                q = float(np.clip((z0 - z) / .31, 0, 1))
                rx, ry = .140 + (.366 + larg) * q ** .46, .110 + (.116 + larg) * q ** .6
                if z < 1.24:
                    ry += (1.24 - z) * .10
                rr = 1 / math.sqrt((math.sin(a) / rx) ** 2 + (math.cos(a) / ry) ** 2)
                p = dir_az(az) * rr
                ln.append((p[0], p[1], z))
            G.append(ln)
        pano(f"capa{k}", "capa", G, .014, M.p_capelet, malha="tecido")
    for s in (1, -1):
        gema(f"presilha{s}", (s * .150, -.235, 1.418), (s * .5, -1, .25), .036, .046, so("chest"))


def pele():
    antes = len(M.PECAS)
    M.pelagem()
    for p in M.PECAS[antes:]:      # gola mais cheia que a do Boreas, como na folha
        c = V([0, .012, 1.535])
        p.P = c + (p.P - c) * V([1.16, 1.14, 1.10])


def bracos():
    for n, s in (("R", 1), ("L", -1)):
        def pt(t):
            return esp(M.OMBRO + M.DB * t, s)
        pb = M.p_braco(n)
        fim = .30 if n == "R" else .345
        perfil = [(-.07, .058), (-.02, .078), (.06, .078), (.16, .070), (fim - .05, .068), (fim, .072)]
        tubo("manga_" + n, "manga", [pt(t) for t, _ in perfil], [r for _, r in perfil], pb, 10, dens=.8)
        pu = [(fim - .055, .070), (fim - .045, .092), (fim + .02, .096), (fim + .028, .080)]
        tubo("dobra_" + n, "dobra", [pt(t) for t, _ in pu], [r for _, r in pu], pb, 10, dens=.9)
    # esquerdo: camisa arregaçada e luva de couro
    def pl(t):
        return esp(M.OMBRO + M.DB * t, -1)

    def pw(p, u=0, v=0):
        k = float(rampa(np.dot(esp(p, -1) - M.PUNHO, M.DB), -.03, .015))
        return misto([("forearm.L", 1 - k), ("hand.L", k)])
    cam = [(.355, .062), (.40, .068), (.435, .060), (.44, .050)]
    tubo("camisa_L", "camisa", [pl(t) for t, _ in cam], [r for _, r in cam], so("forearm.L"), 10)
    lu = [(.425, .056), (.43, .064), (.462, .058), (.468, .050), (.51, .045), (.545, .040)]
    tubo("luva_L", "luva", [pl(t) for t, _ in lu], [r for _, r in lu], pw, 10)
    osso_braco()


OSSO = dict(malha="corpo", material=1)


def osso_braco():
    """Rádio e ulna acesos, com as pontas grossas: o braço que segura a lanterna."""
    D, F, S, N = M.DB, M.MAO_F, M.MAO_S, M.MAO_N
    so_ = so("forearm.R")
    for k, lado in enumerate((1, -1)):
        C, R = [], []
        for t, r, ab in [(-.01, .026, .020), (.03, .017, .024), (.12, .0125, .030), (.20, .014, .025), (.238, .024, .021), (.256, .016, .018)]:
            C.append(M.COTOVELO + D * t + S * lado * ab + N * .006 * lado)
            R.append(r)
        tubo(f"radio{k}", "osso", C, R, so_, 7, ref=S, ilha="radio", dens=.9, **OSSO)
    # punho e mão fechada no cabo, falange por falange
    tubo("carpo", "osso", [M.PUNHO - F * .012, M.PUNHO + F * .008, M.PUNHO + F * .030], [(.022, .018), (.036, .024), (.030, .020)], so("hand.R"), 8, ref=N, dens=.8, **OSSO)
    rd = .0165
    R0 = M.RAIO_CABO + rd * .9
    for q in range(4):
        s0 = -.050 + q * .033
        a = math.radians(28)
        ini = M.PEGA + S * s0 + (-N * math.cos(a) + F * math.sin(a)) * R0
        C = [M.PUNHO + F * .022 + S * s0 * .55, (M.PUNHO + F * .022 + S * s0 * .55) * .45 + ini * .55 - N * .004]
        R = [.013, .0095]
        for th, r in ((28, 1.25), (62, .72), (98, 1.18), (134, .70), (170, 1.05), (206, .66), (236, .55)):
            a = math.radians(th)
            C.append(M.PEGA + S * s0 + (-N * math.cos(a) + F * math.sin(a)) * R0)
            R.append(rd * r)
        tubo(f"falange{q}", "osso", C, R, so("hand.R"), 6, ref=S, dens=.9, ilha=f"falange_i{q % 2}", **OSSO)
    C = [M.PUNHO + F * .020 + S * .024]
    for th in (-52, -92, -132, -165):
        a = math.radians(th)
        C.append(M.PEGA + S * .072 + (-N * math.cos(a) + F * math.sin(a)) * (R0 + .002))
    tubo("falange_p", "osso", C, [.014, .020, .012, .018, .009], so("hand.R"), 6, ref=S, dens=.9, ilha="falange_i0", **OSSO)
    # fogo-fátuo enrolado no antebraço
    for k in range(2):
        C = []
        for i in range(8):
            t = i / 7
            a = t * 2.1 * pi + k * pi
            C.append(M.COTOVELO + D * (-.03 + .25 * t) + (S * math.cos(a) + N * math.sin(a)) * (.080 - .022 * t + .02 * math.sin(pi * t)))
        _fita(f"fatuo{k}", C, [.004, .015, .020, .020, .018, .014, .009, .002], so_, "corpo")


def _fita(nome, C, L, pesos, m):
    """Fita de alma: três lados, leve, acesa."""
    tubo(nome, "alma", C, [(r, r * .45) for r in L], pesos, 4, ref=(0, 0, 1), malha=m, material=1, ilha="fatuo_" + m, dens=.5)


def mao_esquerda():
    antes = len(M.PECAS)
    M.maos()
    M.PECAS[antes:] = [p for p in M.PECAS[antes:] if "_L" in p.nome]
    for p in M.PECAS[antes:]:
        if p.nome == "palma_L":
            p.ilha = "palma_L"


def pernas():
    antes = len(M.PECAS)
    M.pernas()
    M.PECAS[antes:] = [p for p in M.PECAS[antes:] if not p.nome.startswith(("joelheira", "caneleira"))]
    J, Q = M.JOELHO, M.TORNOZELO
    for n, s in (("R", 1), ("L", -1)):
        def pc(p, u=0, v=0, n=n):
            k = .5 * float(rampa(p[2], .15, .09))
            return misto([("shin." + n, 1 - k), ("foot." + n, k)])
        C, R = [], []
        for t, r in [(.34, .078), (.35, .100), (.52, .094), (.53, .080), (.80, .076), (1.0, .072), (1.06, .062)]:
            C.append(J + (Q - J) * t)
            R.append((r, r * 1.08))
        tubo("cano_" + n, "cano", [esp(c, s) for c in C], R, pc, 12)
        # espora: estrela de oito pontas no calcanhar
        c = V([M.TORNOZELO[0], .165, .085])
        tubo("espora_h" + n, "prata", [esp(c + V([0, -.075, 0]), s), esp(c, s)], [.016, .010], so("foot." + n), 5, dens=.5)
        an = [[c + V([x, math.sin(2 * pi * j / 12) * r, math.cos(2 * pi * j / 12) * r]) for j in range(12) for r in [(.048 if j % 2 == 0 else .022) * k]] for x, k in ((-.007, .8), (.007, .8))]
        grade("espora_" + n, "prata", [[esp(p, s) for p in l] for l in an], True, so("foot." + n), True, True, chapada=True, dens=.6)


def cabelo():
    """O cabelo do Boreas sem o topo, que fica embaixo do chapéu, e com a nuca mais comprida."""
    antes = len(M.PECAS)
    M.cabelo()
    fica = []
    for p in M.PECAS[antes:]:
        if p.nome == "rebelde":
            continue
        if p.nome.startswith("mecha_"):
            k = int(p.nome[6:])
            if 12 <= k <= 21:      # as duas voltas de cima
                continue
        # o que sobe por dentro do chapéu encolhe para não furar a copa
        k = np.sqrt((p.P[:, 0] / .108) ** 2 + ((p.P[:, 1] - .006) / .124) ** 2)
        dentro = rampa(p.P[:, 2], 1.812, 1.838)
        enc = 1 + (1 / np.maximum(1, k) - 1) * dentro
        p.P[:, 0] *= enc
        p.P[:, 1] = .006 + (p.P[:, 1] - .006) * enc
        p.P[:, 2] = np.minimum(p.P[:, 2], 1.90)
        fica.append(p)
    M.PECAS[antes:] = fica
    for k, (x, comp, larg) in enumerate(((-.085, .19, .034), (-.045, .25, .040), (.0, .22, .042), (.05, .26, .040), (.088, .18, .034))):
        C = [(x * .9, .120, 1.76), (x, .160, 1.69), (x * 1.1, .180, 1.69 - comp * .45), (x * 1.25, .205, 1.69 - comp * .8), (x * 1.3, .235, 1.69 - comp)]
        mecha(f"nuca{k}", "cabelo", C, [larg * .7, larg, larg * .9, larg * .55, .003], [.022, .026, .022, .014, .002], (0, 1, .3), so("head"), f"cabelo_i{k % 6}", dens=1.1)


def chapeu():
    """Chapéu de vaqueiro: aba larga dobrada dos lados, copa vincada, fita e pedra."""
    z0, n = 1.842, 24
    hd = so("head")

    def aba(r, dz):
        ln = []
        for j in range(n):
            a = 2 * pi * j / n
            sx, sy = math.sin(a), math.cos(a)
            x, y = sx * (.125 + r * 1.10), sy * (.142 + r * .95) + .006
            sobe = .115 * (max(0, r) / .175) ** 1.7 * abs(sx) ** 2.2 - .030 * (r / .175) * abs(sy) ** 2
            ln.append((x, y, z0 + sobe + dz))
        return ln
    G = [aba(.0, .016), aba(.07, .012), aba(.14, .010), aba(.178, .010), aba(.182, .0), aba(.176, -.009), aba(.09, -.008), aba(-.004, -.004)]
    grade("aba_chapeu", "chapeu_aba", G, True, hd, malha="cabelo", dens=1.1)
    G = []
    for z, rx, ry in [(.0, .128, .146), (.034, .124, .141), (.036, .121, .137), (.090, .112, .128), (.130, .100, .118), (.150, .082, .100), (.146, .050, .070)]:
        ln = []
        for j in range(n):
            a = 2 * pi * j / n
            x, y = math.sin(a) * rx, math.cos(a) * ry + .006
            t = max(0, (z - .08) / .07)
            ln.append((x * (1 - .16 * t * max(0, -math.cos(a))), y, z0 + z - .034 * t * math.exp(-(x / .034) ** 2) + .012 * t * abs(math.sin(a))))
        G.append(ln)
    grade("copa", "chapeu", G, True, hd, False, (0, 0, -.030), malha="cabelo", dens=1.0)
    gema("chapeu_g", (0, -.146, z0 + .042), (0, -1, .1), .026, .038, hd, "cabelo")


def olho_aceso():
    C = [(.046, -.128, 1.753), (.075, -.128, 1.757), (.118, -.085, 1.772), (.165, -.035, 1.752), (.215, .030, 1.782), (.275, .085, 1.765), (.335, .150, 1.800)]
    _fita("olhar", [V(c) for c in C], [.007, .010, .013, .013, .011, .007, .002], so("head"), "cabelo")


def lanterna():
    st, S = so("staff"), M.MAO_S
    A, B = V([1.0, 0, 0]), V([0, 0, 1.0])
    kw = dict(malha="cajado")

    def pt(s, a=0.0, b=0.0):
        return M.PEGA + S * s + A * a + B * b

    def torno(nome, tinta, perf, n=8, **k):
        tubo(nome, tinta, [pt(s) for s, _ in perf], [r for _, r in perf], st, n, ref=(1, 0, 0), **{**kw, **k})
    r = M.RAIO_CABO
    torno("haste", "ferro_haste", [(-.72, r * .9), (-.35, r), (.05, r), (.45, r), (.80, r)], 8)
    for s0 in (-.60, .16, .66):
        torno(f"anel{s0}", "ferro", [(s0 - .024, r), (s0 - .016, r + .014), (s0 + .016, r + .014), (s0 + .024, r)], 8, dens=.6)
    torno("garra_pe", "ferro", [(-.80, r * .8), (-.77, .040), (-.70, .034), (-.66, r)], 6, chapada=True)
    M.cristal("cristal_pe", pt(-.77), -S, .19, .036, st)
    # taça de baixo, grades, tampa e agulha
    torno("base", "ferro", [(.76, r), (.80, .045), (.83, .062), (.855, .112), (.885, .122), (.90, .112)], 12, dens=.9)
    torno("aro", "ferro", [(1.155, .125), (1.165, .150), (1.195, .150), (1.205, .132)], 12, dens=.8)
    torno("tampa", "ferro", [(1.195, .138), (1.235, .108), (1.285, .062), (1.31, .034), (1.34, .040), (1.365, .024), (1.44, .003)], 12, dens=.9)
    M.cristal("alma", pt(.885), S, .285, .070, st, meio=.40)
    for k in range(6):
        a = 2 * pi * (k + .5) / 6
        d = A * math.cos(a) + B * math.sin(a)
        tubo(f"grade{k}", "ferro", [pt(.885) + d * .108, pt(1.02) + d * .130, pt(1.165) + d * .136], [.0095] * 3, st, 4, ref=S, p0=False, p1=False, ilha="grade_i", dens=.7, **kw)
    for k in range(4):
        a = 2 * pi * (k + .5) / 4
        d = A * math.cos(a) + B * math.sin(a)
        mecha(f"chifre{k}", "ferro", [pt(1.18) + d * .140, pt(1.18) + d * .178, pt(1.215) + d * .200, pt(1.262) + d * .192], [.017, .015, .011, .002], [.014, .013, .009, .002], S, st, "chifre_i", "cajado", dens=.7)
    for s in (1, -1):      # correntes com pingente dos dois lados
        d = A * s * .205
        for k in range(4):
            c = pt(1.150 - k * .040) + d
            e = A if k % 2 else B
            tubo(f"elo{s}{k}", "ferro", [c + S * .024, c + e * .010, c - S * .024, c - e * .010, c + S * .024], [.0055] * 5, st, 4, ref=np.cross(S, e), p0=False, p1=False, ilha="elo_i", dens=.6, **kw)
        M.cristal(f"pingente{s}", pt(.985) + d, -S, .075, .017, st, tinta="ferro", n=4)
        M.PECAS[-1].material = 0
    for k in range(2):      # fogo-fátuo em volta da lanterna
        C = []
        for i in range(9):
            t = i / 8
            a = t * 1.7 * pi + k * pi + .5
            C.append(pt(.72 + .60 * t) + (A * math.cos(a) + B * math.sin(a)) * (.10 + .125 * math.sin(pi * min(1, t * 1.15)) + .05 * t))
        _fita(f"fatuo_l{k}", C, [.003, .014, .020, .024, .024, .020, .015, .009, .002], st, "cajado")


RIGIDAS = M.RIGIDAS + ("dobra", "camisa", "radio", "carpo", "falange", "fatuo")
CABECA = (M.cabeca, cabelo, chapeu, olho_aceso)


def montar():
    T.PALETA.update({k: T.hexa(v) for k, v in CORES.items()})
    for n, f in list(globals().items()):
        if n.startswith("t_"):
            setattr(T, n, f)
    M.PECAS.clear()
    for f in (corpo, cinto, casaco, capa, pele, bracos, mao_esquerda, pernas, M.cabeca, cabelo, chapeu, olho_aceso, lanterna):
        antes = len(M.PECAS)
        f()
        for p in M.PECAS[antes:]:
            p.P0 = p.P.copy()
            p.W = [p.pesos(v) for v in p.P0]
            p.P = M.proporcao(p.P0, p.malha == "cajado" or p.nome.startswith(RIGIDAS), f in CABECA)
    return M.PECAS


# ------------------------------------------------------------------ pintura
C = T.PALETA
cheio, faixa, mix, losango = T.cheio, T.faixa, T.mix, T.losango


def _arabesco(x, y, r):
    """Cruz de pontas finas com volutas, o bordado de prata do casaco."""
    m = np.maximum(losango(x, y, r * .11, r), losango(x, y - r * .30, r * .46, r * .09))
    m = np.maximum(m, losango(x, y - r * .30, r * .20, r * .24) - losango(x, y - r * .30, r * .12, r * .15))
    for s in (1, -1):
        d = np.hypot(x - s * r * .25, y + r * .12)
        m = np.maximum(m, faixa(d, r * .16, r * .022, r * .02) * (s * (x - s * r * .25) > -r * .06))
    return np.clip(m, 0, 1)


def _pano(d, larg=.016):
    v, p = d["v"], d["peca"]
    c = mix(C["casaco"] * 1.10, C["casaco_esc"], rampa(v, .15, 1.0) * .55)
    # dobras largas que descem, e a beira queimada em tom de couro
    f = np.sin(d["u"] * pi * 13 + np.sin(v * 5) * .8)
    c = c * (1 - .24 * rampa(-f, .1, .9) * rampa(v, .05, .5))[..., None]
    c = mix(c, C["casaco"] * 1.45, rampa(f, .75, 1) * rampa(v, .1, .5) * .35)
    e = (1 - v) * p.alt
    l = np.minimum(d["u"], 1 - d["u"]) * p.larg * (.45 + .55 * v)
    return mix(c, C["beira"], np.maximum(1 - rampa(e, larg - .005, larg + .006), 1 - rampa(l, .010, .016)))


def t_casaco(d):
    c, P = _pano(d), d["P"]
    az = np.degrees(np.arctan2(P[..., 0], -P[..., 1])) % 360
    for g in (44, 316):      # bordado nas duas pontas da frente
        c = mix(c, C["prata"], _arabesco(np.radians(az - g) * .36, P[..., 2] - .50, .105) * .85)
    return c


def t_costas(d):
    c, P = _pano(d), d["P"]
    return mix(c, C["prata"], _arabesco(P[..., 0], P[..., 2] - .83, .17))


def t_capa(d):
    c, P = _pano(d), d["P"]
    c = mix(c, C["prata"], _arabesco(P[..., 0], P[..., 2] - 1.27, .14) * (P[..., 1] > .1) * (d["peca"].nome == "capa0"))
    for s in (1, -1):
        t = np.array([math.cos(1.33) * s, math.sin(1.33), 0])
        q = P - np.array([.36 * s, -.06, 1.42])
        c = mix(c, C["prata"], _arabesco((q * t).sum(-1), q[..., 2], .075) * (P[..., 0] * s > .2) * .8)
    return c


def t_forro(d):
    return mix(C["forro"], C["casaco_esc"], d["v"])


def t_colete(d):
    P, x, z = d["P"], np.abs(d["P"][..., 0]), d["P"][..., 2]
    fr = P[..., 1] < .02
    c = cheio(d, C["colete"])
    c = mix(c, C["camisa"], fr * rampa((z - 1.40) * .62 - x, 0, .006))
    c = mix(c, C["colete"] * 1.7, fr * faixa(x - np.maximum(0, (z - 1.40) * .62), .010, .006, .003))
    for b in (1.18, 1.25, 1.32, 1.39):
        c = mix(c, C["prata"], fr * rampa(1 - np.hypot(P[..., 0] - .002, z - b) / .0125, 0, .2))
    c = mix(c, C["prata_esc"], fr * faixa(np.abs(x - .085) + np.abs(z - 1.22) * .5, .030, .003, .002) * .8)
    return c


def t_gola(d):
    return mix(C["camisa"], C["camisa"] * .7, d["v"])


def t_lenco(d):
    return mix(C["lenco"] * 1.1, C["lenco"] * .7, rampa(np.abs(np.sin(d["u"] * 9 + d["v"] * 14)), .5, 1) * .7)


def t_cinto(d):
    c = cheio(d, C["couro"])
    return mix(c, C["beira"], np.maximum(faixa(d["v"], .27, .04), faixa(d["v"], .74, .04)))


def t_fivela(d):
    P = d["P"]
    x, z = P[..., 0], P[..., 2] - 1.096
    c = mix(C["prata_esc"], C["prata"], rampa(.056 - np.hypot(x, z), .006, .010))
    return mix(c, C["prata_esc"], np.maximum(losango(x, z, .012, .044), losango(x, z, .044, .012)) * .7)


def t_bolsa_aba(d):
    return mix(cheio(d, C["couro"] * 1.15), C["beira"], faixa(d["v"], .22, .05))


def t_manga(d):
    c = mix(C["colete"] * 1.15, C["colete"] * .8, d["v"])
    for q, f in ((.45, .5), (.66, 2.1), (.84, 3.6)):
        c = mix(c, C["noite"], faixa(d["v"] - q - .035 * np.sin(d["u"] * 12.6 + f), 0, .016, .016) * .6)
    return c


def t_dobra(d):
    return mix(cheio(d, C["casaco"]), C["beira"], np.maximum(faixa(d["v"], .22, .05), faixa(d["v"], .80, .05)))


def t_camisa(d):
    return mix(C["branco"] * .95, C["camisa"], rampa(np.sin(d["u"] * 25 + d["v"] * 6), .3, 1) * .5)


def t_luva(d):
    return mix(cheio(d, C["couro_esc"] * 1.2), C["beira"], faixa(d["v"], .22, .04) * .8)


def t_luva_mao(d):
    return mix(C["couro_esc"] * 1.1, C["couro_esc"] * 1.5, d["v"])


def t_luva_dedo(d):
    return mix(C["couro_esc"] * 1.5, C["couro_esc"], d["v"])


def t_calca(d):
    v = d["v"]
    c = cheio(d, C["calca"])
    return mix(c, C["calca"] * 1.6, faixa(v - .02 * np.sin(d["u"] * 19), .47, .010, .012) * .8 + faixa(v + .03 * np.sin(d["u"] * 13), .62, .012, .012) * .6)


def t_cano(d):
    v, u = d["v"], d["u"]
    c = mix(C["bota"] * 1.05, C["bota"] * .72, v)
    c = mix(c, C["beira"], np.maximum(faixa(v, .07, .022), faixa(v, .40, .022)))
    f = np.abs(u - .5) * d["peca"].larg
    return mix(c, C["prata"], (faixa(f - .012 - .012 * np.sin(v * 24), 0, .004, .003) * (v > .48) * (v < .92)) * .8 + losango(f, (v - .24) * d["peca"].alt, .018, .045) * .8)


def t_bota(d):
    y, z = d["P"][..., 1], d["P"][..., 2]
    c = mix(C["bota"] * .8, C["bota"] * 1.15, rampa(z, .03, .11))
    c = mix(c, C["couro_esc"], np.maximum(faixa(y, -.085, .006, .003), faixa(y, .02, .006, .003)))
    return mix(c, C["beira"], rampa(-y, .150, .162) * .55)


def t_sola(d):
    return cheio(d, C["couro_esc"] * .8)


def t_chapeu(d):
    z = d["P"][..., 2] - 1.842
    c = mix(C["chapeu"], C["chapeu_luz"], rampa(z, .05, .16) * .7)
    f = rampa(.034 - z, -.002, .002)
    c = mix(c, C["couro"] * .9, f)
    return mix(c, C["beira"], faixa(z, .034, .004, .002) * .8)


def t_chapeu_aba(d):
    v = d["v"]
    c = mix(C["chapeu"], C["chapeu_luz"], rampa(v, .05, .45) * .6)
    c = mix(c, C["couro_esc"] * .9, rampa(v, .56, .60))
    ponto = (np.sin(d["u"] * 2 * pi * 40) > -.2) * faixa(v, .37, .010, .004)
    return mix(mix(c, C["beira"], ponto * .9), C["beira"], faixa(v, .50, .035, .012))


def t_osso(d):
    c = mix(C["osso"], C["osso_som"], rampa(np.abs(np.sin(d["v"] * 11)), .72, 1) * .55)
    return mix(c, C["osso_som"], rampa(-d["N"][..., 2], .1, .9) * .75)


def t_alma(d):
    return mix(C["alma"], C["cristal_luz"], rampa(np.sin(d["v"] * 9 + d["u"] * 6), .2, 1) * .6)


def t_ferro(d):
    c = mix(C["ferro_esc"], C["ferro"], rampa(d["N"][..., 2], -.6, .2))
    c = mix(c, C["ferro_luz"], rampa(d["N"][..., 2], .45, 1) * .7)
    return mix(c, C["ferro_luz"], faixa(d["v"], .62, .03, .02) * .5)


def t_ferro_haste(d):
    a = (d["v"] * 9 + d["u"]) % 1
    c = mix(C["ferro"], C["ferro_esc"], faixa(a, .5, .14, .06))
    return mix(c, C["ferro_luz"], faixa(a, .27, .05, .04) * .8)


_rosto = T.t_rosto


def t_rosto(d):
    """O rosto do Boreas, mais queimado de sol, com o olho direito tomado pela alma."""
    c, P = _rosto(d), d["P"]
    x, z, fr = P[..., 0], P[..., 2], P[..., 1] < -.02
    r = np.hypot((x - .040) / 1.45, z - 1.752)
    c = mix(c, C["alma"], fr * (1 - rampa(r, .012, .030)) * .8)
    return mix(c, np.array([.93, 1, .98]), fr * (1 - rampa(r, .008, .013)))
