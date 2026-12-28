"""Corpo da Aurelia, peça por peça, lido da folha "Aurelia, Dawnbound Paladin" (frente, lado, costas, maça, escudo e asas).
Medidas em metros do jogo. As formas de base são da Vesper (ferramentas/vesper/malha.py) e a placa curva é do Mori.
Tudo aqui é desenhado com a maça em +X e o escudo em -X; gerar.py espelha o resultado no fim, porque na folha a maça
fica na mão direita dela. Onde mudar a proporção: JUNTAS (esqueleto) e os números de cada peça em montar().
Maça e escudo são desenhados afastados do corpo: quem põe os dois na mão é a pose (poses.py)."""
import importlib.util
import os
import numpy as np
from malha import v3, unit, loft, membro, tubo, bulbo, painel, pano, pena, espelhar

_s = importlib.util.spec_from_file_location("modelo_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/modelo.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
casca, suave, raios, losango, juntar, clonar = _m.casca, _m.suave, _m.raios, _m.losango, _m.juntar, _m.clonar

NOME = "Aurelia"
MALHAS = ("Aurelia_Corpo", "Aurelia_Armas", "Aurelia_Asas")

JUNTAS = {
    "Root": (None, (0, 0, 0)),
    "hips": ("Root", (0, 1.02, 0)),
    "spine": ("hips", (0, 1.16, 0)),
    "chest": ("spine", (0, 1.32, 0)),
    "head": ("chest", (0, 1.585, -.005)),
    "ombreira.R": ("chest", (.205, 1.475, -.015)),
    "upper_arm.R": ("chest", (.205, 1.475, -.015)),
    "forearm.R": ("upper_arm.R", (.300, 1.215, -.030)),
    "hand.R": ("forearm.R", (.375, .965, .025)),
    "thigh.R": ("hips", (.105, .985, 0)),
    "shin.R": ("thigh.R", (.150, .570, .012)),
    "foot.R": ("shin.R", (.172, .150, -.025)),
}
for _b in [b for b in JUNTAS if b.endswith(".R")]:
    _p, _x = JUNTAS[_b]
    JUNTAS[_b[:-1] + "L"] = (_p.replace(".R", ".L"), (-_x[0], _x[1], _x[2]))
PEGA = v3(.010, -.075, .018)                                # do pulso ao meio do punho fechado
JUNTAS["maca"] = ("hand.R", (1.15, 1.20, .10))
JUNTAS["escudo"] = ("hand.L", (-1.15, 1.05, .10))
OSSO_ARMA = "maca"                                          # a pose do Mori chama este osso de "pa"
# medidas que a pose usa para nada furar o chão
PA = dict(pomo=-.21, haste=.40, centro=.56, meia_l=.280, meia_h=.280)      # ao longo do cabo, a partir da mão
ESCUDO = dict(meia_l=.285, meia_h=.50, frente=.10)
PE = dict(meia=.075, tras=-.12, frente=.235, alto=.150)

# correntes de pano e cabelo: nome -> (osso pai, pontos em repouso). Viram ossos nome_1, nome_2...
CORRENTES = {
    "hair": ("head", [(0, 1.690, -.125), (0, 1.560, -.225), (0, 1.400, -.285), (0, 1.235, -.310), (0, 1.080, -.300)]),
    "capa_c": ("chest", [(0, 1.500, -.135), (0, 1.260, -.235), (0, .990, -.300), (0, .700, -.360)]),
    "faixa_r": ("chest", [(.150, 1.500, -.115), (.300, 1.330, -.225), (.420, 1.130, -.310), (.500, .930, -.380), (.540, .730, -.430)]),
    "faixa_l": ("chest", [(-.150, 1.500, -.115), (-.300, 1.330, -.225), (-.420, 1.130, -.310), (-.500, .930, -.380), (-.540, .730, -.430)]),
    "aba": ("hips", [(0, 1.080, .150), (0, .860, .205), (0, .600, .245)]),
}
for _n, (_pai, _pts) in CORRENTES.items():
    for _i, _q in enumerate(_pts[:-1]):
        JUNTAS["%s_%d" % (_n, _i + 1)] = (_pai if _i == 0 else "%s_%d" % (_n, _i), _q)
# asas e auréola: só aparecem na ult; quem abre e fecha é arena3d/heroi_visual_3d.gd
ASA = [(.075, 1.400, -.165), (.260, 1.610, -.265), (.520, 1.790, -.340), (.800, 1.900, -.380), (1.020, 2.030, -.400)]
for _l, _x in (("R", 1), ("L", -1)):
    JUNTAS["asa_1." + _l] = ("chest", (.075 * _x, 1.400, -.165))
    JUNTAS["asa_2." + _l] = ("asa_1." + _l, (.520 * _x, 1.790, -.340))
JUNTAS["halo"] = ("head", (0, 2.150, -.020))

OSSOS = list(JUNTAS)
J = {b: v3(*JUNTAS[b][1]) for b in OSSOS}
ARMA = ("mc_", "es_")                                       # segunda malha: maça e escudo
ASAS = ("asa_", "halo")                                     # terceira malha: some fora da ult
GRUPOS = (ARMA, ASAS)
GEMA = J["escudo"] + v3(0, .055, .165)


def troca_lado(b):
    if b.endswith((".R", ".L")):
        return b[:-1] + ("L" if b[-1] == "R" else "R")
    return b.replace("faixa_r", "faixa_#").replace("faixa_l", "faixa_r").replace("faixa_#", "faixa_l")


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


def para_fora(p, fora):
    """vira a peça se a face da frente (primeira ilha) olha para dentro: a placa curva só confere um canto."""
    soma = sum(np.cross(p.V[q[1]] - p.V[q[0]], p.V[q[2]] - p.V[q[0]]) @ fora(p.V[list(q)].mean(0)) for q in p.F if p.C[q[0]] == 0)
    if soma < 0:
        p.F = [q[::-1] for q in p.F]
    return p


def sol(nome, c, n, r0, r1, larg, esp, mats, pesos, pontas=8, menor=.72, giro=0.0):
    """raios de sol em volta de c, no plano de normal n: pontas grandes e pequenas alternadas."""
    n = unit(n)
    a = unit(np.cross((0, 1, 0) if abs(n[1]) < .9 else (0, 0, 1), n))
    b = np.cross(n, a)
    ps = []
    for k in range(pontas):
        g = np.radians(360 / pontas * k + giro)
        d = a * np.cos(g) + b * np.sin(g)
        lado = np.cross(n, d)
        q = 1 if k % 2 == 0 else menor
        m = r0 + (r1 - r0) * .30 * q
        an = [(c + d * r0, lado * larg * .55, n * esp * .7, 2), (c + d * m, lado * larg * q, n * esp, 2), (c + d * (r0 + (r1 - r0) * q), lado * .003, n * .003, 2)]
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

    # ------------------------------------------------------------ couraça branca, sol dourado no peito
    T = [(1.120, .132, .102, .0), (1.170, .120, .094, .002), (1.220, .118, .092, .004), (1.262, .130, .102, .006)]
    add(loft("cintura", anel(T), n_seg=18, mats="pano", pesos=[hips, {"hips": .5, "spine": .5}, spine, {"spine": .6, "chest": .4}]))
    T = [(1.235, .124, .098, .006), (1.238, .143, .115, .008), (1.262, .147, .119, .010), (1.266, .140, .112, .010), (1.310, .150, .122, .014), (1.370, .164, .140, .018), (1.420, .168, .142, .014),
         (1.470, .160, .118, .000), (1.515, .124, .092, -.008), (1.548, .072, .066, -.010)]
    add(loft("couraca", anel(T, 2.4), n_seg=22, mats=["ouro", "ouro", "ouro"] + ["placa"] * 6, pesos=[{"spine": .4, "chest": .6}] * 4 + [chest] * 6))
    for s in (-1, 1):
        add(bulbo("busto%d" % s, (s * .066, 1.390, .092), (.076, .068, .070), n_seg=12, n_an=6, mats="placa", pesos=chest))
        add(tubo("couraca_filete%d" % s, suave([(s * .148, 1.440, .078), (s * .110, 1.325, .128), (s * .052, 1.285, .140), (0, 1.262, .142)], 8), raios((.008, .012, .012, .012), 8), n_seg=5, mats="ouro", pesos=chest))
    add(sol("sol_peito", v3(0, 1.415, .150), (0, .12, 1), .014, .072, .013, .012, "ouro", chest, 8, .66))
    add(bulbo("sol_peito_meio", (0, 1.415, .152), (.022, .022, .017), n_seg=10, n_an=4, mats="ouro", pesos=chest))
    # gorjal: gola alta de placa, aro dourado
    pg = [chest, chest, {"chest": .75, "head": .25}, {"chest": .6, "head": .4}, {"chest": .6, "head": .4}]
    add(loft("gorjal", [(v3(0, y, cz), X * r, Z * r * .96) for y, r, cz in ((1.505, .118, -.008), (1.540, .092, -.008), (1.590, .078, -.004), (1.604, .082, -.004), (1.606, .060, -.004))], n_seg=16,
             mats=["placa", "placa", "ouro", "ouro"], pesos=pg, tampa=(False, False)))
    add(loft("pescoco", anel([(1.54, .054, .054, -.006), (1.66, .054, .054, .0)], 2), n_seg=10, mats="malha", pesos=[chest, head]))

    # ------------------------------------------------------------ cintos de couro cruzados, fivela de sol, bolsas
    add(loft("quadril", anel([(.880, .080, .085, 0), (.930, .142, .122, 0), (1.000, .165, .134, 0), (1.070, .156, .124, 0), (1.130, .134, .104, 0)], 2.4), n_seg=16, mats="malha", pesos=hips))
    for i, (y, til, e) in enumerate(((1.105, .035, 0), (1.085, -.030, .008))):
        cin = lambda dy, r: (v3(0, y + dy, .003), X * (.146 + e + r) - Y * til, Z * (.118 + e + r) - Y * .012, 2.4)
        add(loft("cinto%d" % i, [cin(-.022, .0), cin(-.024, .020), cin(.022, .016), cin(.024, .0)], n_seg=20, mats="couro", pesos=hips, tampa=(False, False)))
    fv = v3(.030, 1.085, .152)
    add(sol("fivela_raios", fv, (.1, 0, 1), .022, .066, .013, .010, "ouro", hips, 10, .74))
    add(bulbo("fivela", fv + (0, 0, .004), (.028, .028, .017), n_seg=10, n_an=4, mats="ouro", pesos=hips))
    for i, (g, y, w_, h_, p_, peso) in enumerate(((-52, 1.030, .058, .062, .036, "thigh.L"), (-150, 1.025, .072, .064, .042, "thigh.L"), (140, 1.035, .058, .056, .036, "thigh.R"))):
        a = np.radians(g)
        d = v3(np.sin(a), 0, np.cos(a))
        t = np.cross(Y, d)
        c = d * v3(.176, 0, .150) + Y * y
        wq = {"hips": .75, peso: .25}
        add(loft("bolsa%d" % i, [(c + Y * dy * h_, t * w_ * q, d * p_ * q, 3.6) for dy, q in ((-1, .55), (-.93, .86), (-.3, 1.05), (.5, 1.0), (.85, .86), (.95, .5))], n_seg=12, mats="couro", pesos=wq, fase=np.pi / 12))
        add(loft("bolsa_aba%d" % i, [(c + d * .004 + Y * dy * h_, t * w_ * q, d * p_ * q, 3.6) for dy, q in ((.02, 1.02), (.0, 1.14), (.55, 1.14), (.95, .98), (1.08, .5))], n_seg=12, mats="couro_claro", pesos=wq, fase=np.pi / 12, tampa=(False, True)))
        add(bulbo("bolsa_botao%d" % i, c + d * p_ * 1.13 + Y * h_ * .12, (.012, .012, .012), n_seg=6, n_an=3, mats="ouro", pesos=wq))
    for i, (x, l) in enumerate(((-.070, .190), (-.108, .150))):                                       # tiras penduradas com ponteira
        c = v3(x, 1.085, .142 - abs(x) * .25)
        add(loft("tira%d" % i, [(c + v3(-.006 * u, -l * u, .030 * u + .016), X * .017 * q, Z * .008, 4) for u, q in ((0, 1), (.5, 1), (.8, 1), (.82, 1.25), (1.0, 1.25), (1.08, .4))], n_seg=6,
                 mats=["couro_claro", "couro_claro", "ouro", "ouro", "ouro"], pesos={"hips": .6, "aba_1": .4}))

    # ------------------------------------------------------------ saia: pano azul por baixo, tabardo branco de pontas por cima
    def saia(ang, meia, alto, comp, abre, base=(.158, .130)):
        def s(u, v, h):
            t = (1 - v) / 2
            a = np.radians(ang + u * meia * (1 + .12 * t))
            return v3(np.sin(a) * (base[0] + abre * t ** .8 + h), alto - comp * t, np.cos(a) * (base[1] + abre * t ** .8 + h))
        return s
    for s in (1, -1):
        nu, nv = 15, 5
        G = np.zeros((nu, nv, 3))
        ponta = np.array([.0, .05, .10, .03, .0, .06, .11, .05, .0, .04, .10, .04, .0, .05, .02])
        for i, a in enumerate(np.linspace(16, 166, nu)):
            for j, t in enumerate(np.linspace(0, 1, nv)):
                q = saia(a * s, 0, 1.060, .400 + ponta[i], .120, (.146, .120))(0, 1 - 2 * t, .010 * np.sin(i * 2.1) * t)
                G[i, j] = q
        co = "thigh.R" if s > 0 else "thigh.L"
        add(pano("saia_azul%d" % s, G[::-s], .010, ("azul", "azul"), lambda i, j, co=co: {"hips": 1 - .62 * j / 4, co: .02 + .62 * j / 4}))
    lados = [(-1, 1), (0, 1), (1, 1), (1.02, .35), (1.05, -.20), (.92, -.62), (.30, -.92), (0, -1.06), (-.30, -.92), (-.92, -.62), (-1.05, -.20), (-1.02, .35)]
    kw = dict(mats=("pano", "ouro"), moldura=.17, relevo=.010, fundo=.010, forro="pano_dentro")
    pa = lambda u, v: (lambda t: {"hips": 1 - t / .1 * .6, "aba_1": .001 + t / .1 * .6} if t < .1 else peso_corrente("aba", t))(np.clip((1 - v / 1.0) / 2, 0, 1))
    add(painel("tab_frente", lados, saia(2, 30, 1.080, .480, .125), pesos=pa, **kw))
    for s, l in ((1, "R"), (-1, "L")):
        q = lambda u, v, l=l: {"hips": 1 - .55 * np.clip((1 - v) / 2, 0, 1), "thigh." + l: .01 + .55 * np.clip((1 - v) / 2, 0, 1)}
        ladof = [(-1, 1), (0, 1), (1, 1), (1.02, .30), (1.0, -.20), (.72, -.70), (.28 * s, -1.05), (-.2, -.86), (-.9, -.52), (-1.02, .1)]
        add(painel("tab_lado%d" % s, ladof, saia(62 * s, 27, 1.075, .395, .130), pesos=q, **kw))
        add(painel("tab_tras%d" % s, ladof, saia(116 * s, 26, 1.075, .420, .135), pesos=q, **kw))
        q = lambda u, v, l=l: {"hips": 1 - .30 * np.clip((1 - v) / 2, 0, 1), "thigh." + l: .01 + .30 * np.clip((1 - v) / 2, 0, 1)}
        add(painel("tab_costa%d" % s, lados, saia(162 * s, 20, 1.078, .450, .135), pesos=q, **kw))

    # ------------------------------------------------------------ pernas: malha escura, joelheira, greva branca, bota
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    pw = [{"hips": .7, "thigh.R": .3}, {"hips": .2, "thigh.R": .8}, {"thigh.R": 1}, {"thigh.R": .85, "shin.R": .15}, {"thigh.R": .4, "shin.R": .6}]
    add(membro("coxa", q + (0, .05, 0), k - (0, .04, 0), [(0, .092, .102), (.25, .102, .110), (.6, .088, .096), (.88, .068, .076), (1, .064, .070)], n_seg=14, mats="malha", pesos=pw, expo=2.1), True)
    add(membro("panturrilha", k, ft, [(-.06, .064, .068), (.10, .064, .072, 0, -.010), (.35, .070, .080, 0, -.016), (.70, .054, .060, 0, -.008), (1, .050, .054)], n_seg=12, mats="couro", pesos=[{"thigh.R": .4, "shin.R": .6}] + [{"shin.R": 1}] * 4, expo=2.1), True)
    for i, t in enumerate((.02, .16)):                                                                  # duas faixas brancas atrás do joelho
        add(membro("faixa_perna%d" % i, k, ft, [(t - .035, .060, .066, 0, -.006), (t - .035, .074, .080, 0, -.006), (t + .035, .076, .083, 0, -.008), (t + .035, .062, .068, 0, -.008)], n_seg=12, mats="pano", pesos={"shin.R": 1}, tampa=(False, False)), True)

    def greva(s_, t, h):                                                                                 # s ao longo da perna, t em volta
        b = np.radians(-104 + 208 * t)
        c = k + (ft - k) * (.20 + .76 * s_)
        r = np.interp(s_, (0, .15, .45, .8, 1), (.092, .094, .090, .070, .076))
        bico = .050 * max(0, 1 - s_ / .18) * max(0, 1 - abs(b) / .7)
        return c + v3(np.sin(b) * r, bico * 1.6, np.cos(b) * r * 1.14 + .012 * max(0, np.cos(b)) ** 4) + unit(v3(np.sin(b), 0, np.cos(b))) * h
    eixo_p = lambda c: c - (k + (ft - k) * np.clip((k[1] - c[1]) / (k[1] - ft[1]), 0, 1))
    add(para_fora(casca("greva", greva, 6, 9, ("placa", "ouro", "couro"), {"shin.R": 1}, borda=(.07, .07), relevo=.010, esp=.012), eixo_p), True)

    def joelho(u, v, h):
        return k + v3(u * .082, .020 + v * .105, .098 - abs(u) ** 1.7 * .062 + (1 - abs(v)) * .014) + Z * h
    add(painel("joelheira", [(-.75, .72), (0, 1.08), (.75, .72), (1, .1), (.62, -.55), (0, -1.0), (-.62, -.55), (-1, .1)], joelho, mats=("placa", "ouro"), pesos={"thigh.R": .4, "shin.R": .6}, moldura=.26, relevo=.014, fundo=.024, pico=.026, forro="couro"), True)
    add(membro("joelho_tira", q, k, [(.86, .064, .070), (.86, .080, .086), (.92, .078, .084), (.92, .062, .068)], n_seg=12, mats="couro", pesos={"thigh.R": .85, "shin.R": .15}, tampa=(False, False)), True)
    bx = ft[0] + .004
    an = []
    for z, rx, h, ex in ((-.112, .044, .090, 2.8), (-.100, .060, .118, 3), (-.040, .068, .150, 2.8), (.030, .070, .146, 2.6), (.090, .077, .118, 2.7), (.155, .076, .098, 2.7), (.205, .058, .078, 2.4), (.222, .024, .050, 2.2)):
        an.append((v3(bx, .026 + h / 2, ft[2] + z), X * rx, Y * h / 2, ex))
    add(loft("bota", an, n_seg=14, mats="placa", pesos={"foot.R": 1}, fase=np.pi / 14), True)
    an = []
    for z, rx, h in ((-.128, .040, .040), (-.118, .066, .050), (-.040, .072, .044), (.030, .076, .044), (.110, .086, .046), (.180, .082, .046), (.226, .058, .046), (.244, .024, .038)):
        an.append((v3(bx, .046 - h / 2, ft[2] + z), X * rx, Y * h / 2, 4))
    add(loft("bota_sola", an, n_seg=12, mats="couro", pesos={"foot.R": 1}, fase=np.pi / 12), True)
    add(loft("tornozelo", [(v3(bx, y, ft[2] - .002), X * r, Z * r * 1.14) for y, r in ((.120, .058), (.118, .074), (.146, .084), (.180, .080), (.186, .056))], n_seg=12, mats=["ouro", "ouro", "couro_claro", "ouro"], pesos={"foot.R": .7, "shin.R": .3}, tampa=(False, False)), True)
    for i, (z, rx, h) in enumerate(((.030, .072, .150), (.085, .079, .124))):
        add(loft("bota_tira%d" % i, [(v3(bx, .026 + h * .5, ft[2] + z + dz), X * (rx + e), Y * (h * .5 + e), 2.7) for dz, e in ((-.016, -.012), (-.015, .008), (.013, .006), (.014, -.014))], n_seg=12, mats=("ouro", "couro_claro")[i], pesos={"foot.R": 1}, fase=np.pi / 12, tampa=(False, False)), True)

    # ------------------------------------------------------------ braços: ombro à mostra, braçal branco, luva de couro
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    add(membro("braco", ua + (-.05, .012, 0), fa + unit(ha - fa) * .04, [(0, .050, .058), (.12, .062, .068), (.32, .061, .066), (.60, .052, .056), (.85, .045, .049), (1, .044, .048)], n_seg=12, mats="pele",
               pesos=[{"chest": .7, "upper_arm.R": .3}, {"chest": .3, "upper_arm.R": .7}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": .8, "forearm.R": .2}, {"upper_arm.R": .3, "forearm.R": .7}], expo=2.1), True)
    add(membro("bracal", fa, ha, [(-.02, .044, .048), (-.05, .074, .080), (.03, .080, .086), (.08, .072, .078), (.30, .066, .072), (.68, .053, .058), (.70, .062, .066), (.80, .064, .068), (.82, .046, .050)], n_seg=16,
               mats=["ouro", "ouro", "placa", "placa", "placa", "ouro", "ouro", "ouro"], pesos={"forearm.R": 1}, tampa=(False, False), expo=2.2), True)
    u2 = unit(ha - fa)
    fora = unit(v3(1, 0, -.25) - u2 * (v3(1, 0, -.25) @ u2))

    def asa_bracal(u, v, h):                                                                             # ponta da braçadeira que sobe pelo cotovelo
        c = fa + (ha - fa) * (.18 - v * .36)
        return c + np.cross(fora, u2) * u * .062 + fora * (.074 - u * u * .034 + (v + 1) * .012 + h)
    add(painel("bracal_bico", [(-.8, -.9), (0, -1.05), (.8, -.9), (1, .0), (.55, .62), (0, 1.15), (-.55, .62), (-1, .0)], asa_bracal, mats=("placa", "ouro"), pesos={"forearm.R": 1}, moldura=.30, relevo=.009, fundo=.012, pico=.008, forro="couro"), True)
    E = .56                                                                                                # punho fechado em volta de um cabo no eixo Z
    mt = ha + PEGA
    an = [(mt + v3(dx, -t, 0) * E, X * rx * E, Z * rz * E, 3.0) for t, rx, rz, dx in ((-.19, .080, .092, .0), (-.10, .100, .118, .026), (-.03, .088, .134, .072), (.05, .080, .138, .086), (.10, .062, .130, .074), (.128, .030, .110, .055))]
    add(loft("dorso_mao", an, n_seg=12, mats="couro", pesos=[{"forearm.R": .4, "hand.R": .6}] + [{"hand.R": 1}] * 5), True)
    add(membro("punho_luva", fa, ha, [(.74, .046, .050), (.90, .047, .051), (1.03, .046, .050), (1.12, .040, .046)], n_seg=12, mats="couro",      # cano da luva: tapa o vão entre o braçal e a mão
               pesos=[{"forearm.R": 1}, {"forearm.R": .85, "hand.R": .15}, {"forearm.R": .5, "hand.R": .5}, {"hand.R": 1}], tampa=(False, False)), True)
    for i in range(4):
        z = -.105 + .070 * i
        cur, ra = [], []
        for a, r in ((-38, .038), (-66, .044), (-98, .042), (-134, .039), (-170, .040), (-205, .035), (-226, .026)):
            a = np.radians(a)
            rr = .084 * (1.10 if r == .044 else 1)
            cur.append(mt + v3(np.cos(a) * rr, np.sin(a) * rr, z) * E)
            ra.append(r * E)
        add(tubo("dedo%d" % i, cur, ra, n_seg=6, achata=(.93, 1.0), expo=2.6, mats=["couro"] * 3 + ["pele"] * 3, pesos={"hand.R": 1}), True)
    add(tubo("polegar", [mt + v3(*q) * E for q in ((.02, .115, .09), (-.058, .090, .120), (-.112, .022, .118), (-.116, -.052, .090), (-.095, -.080, .070))], [r * E for r in (.044, .047, .044, .038, .022)], n_seg=6, expo=2.6, mats=["couro", "couro", "pele", "pele"], pesos={"hand.R": 1}), True)

    # ------------------------------------------------------------ ombreiras: domo branco de barra dourada; a do lado da maça é maior
    for s, esc, l in ((1, 1.0, "R"), (-1, .84, "L")):
        o0 = J["upper_arm." + l]

        def ombro(camada, s=s, esc=esc, o0=o0):
            a0, a1, Rx, Ry, Rz, dx, dy = ((-48, 88, .150, .128, .162, .000, .012), (70, 118, .138, .140, .146, .004, .004))[camada]

            def f(s_, t, h):
                onda = .13 * np.exp(-((t - .5) / .18) ** 2) * max(0, s_ - .5) * 2
                a = np.radians(a0 + (a1 - a0) * (s_ + onda))
                b = np.radians(-82 + 164 * t)
                cb, sb = np.cos(b) ** .7, np.sign(np.sin(b)) * abs(np.sin(b)) ** .9
                n = v3(np.sin(a) * cb, np.cos(a) * cb, sb)
                fl = 1 + (.12, .08)[camada] * max(0, s_ - .6) ** 1.2
                q = v3(dx, dy, 0) + n * (v3(Rx * fl, Ry, Rz) * esc + h)
                return o0 + q * (s, 1, 1)
            return f
        add(casca("ombreira_baixo%s" % l, ombro(1), 3, 9, ("placa", "ouro", "couro"), {"ombreira." + l: .4, "upper_arm." + l: .6}, borda=(.32, .07), relevo=.009, esp=.010, lados="ftb"))
        add(casca("ombreira%s" % l, ombro(0), 6, 11, ("placa", "ouro", "couro"), {"ombreira." + l: 1}, borda=(.15, .075), relevo=.013, esp=.016, lados="ftb"))
    add(sol("sol_ombro", ua + v3(.128, .098, .0), (.75, .66, 0), .010, .052, .011, .010, "ouro", {"ombreira.R": 1}, 8, .66))

    # ------------------------------------------------------------ elmo fechado: casco branco, viseira dourada em cunha, crista
    c = -.010
    H = [(1.640, .118, .126, c), (1.690, .130, .146, c), (1.750, .138, .156, c), (1.810, .139, .158, c), (1.865, .130, .150, c), (1.915, .108, .126, c), (1.952, .070, .084, c), (1.972, .022, .028, c)]
    add(loft("elmo", anel(H, 2.1), n_seg=24, mats="placa", pesos=head))
    fresta = lambda b: 1.748 + .034 * abs(b) / 1.2                                                       # a fenda sobe para os lados

    def rosto(y, b, h):
        m = abs(b) / 1.42
        cunha = .052 * max(0, 1 - m) ** 1.25
        k_ = np.interp(y, (1.570, 1.640, 1.740, 1.830, 1.900, 1.960), (.80, .92, 1.0, 1.0, .88, .62))
        n = unit(v3(np.sin(b), 0, np.cos(b)))
        return v3(np.sin(b) * .148 * k_, y, c + np.cos(b) * .164 * k_ + cunha * np.interp(y, (1.57, 1.70, 1.80, 1.93), (.55, 1.0, 1.0, .35))) + n * h
    ang = lambda t: np.radians(-82 + 164 * t)
    add(casca("viseira_baixo", lambda s_, t, h: rosto(fresta(ang(t)) - .010 - s_ * (.122 + .050 * max(0, 1 - abs(ang(t)) / .7)), ang(t), h), 5, 15, ("ouro_claro", "ouro", "escuro"), head, borda=(.10, .05), relevo=.007, esp=.012, lados="ftb"))
    add(casca("viseira_cima", lambda s_, t, h: rosto(fresta(ang(t)) + .010 + s_ * (.056 + .110 * max(0, 1 - abs(ang(t)) / 1.0) ** 1.2), ang(t), h), 5, 15, ("ouro_claro", "ouro", "escuro"), head, borda=(.13, .05), relevo=.009, esp=.012, lados="iftb"))
    add(casca("fresta", lambda s_, t, h: rosto(1.700 + .115 * s_, ang(t) * .97, h - .014), 3, 13, ("escuro", "escuro", "escuro"), head, relevo=.0, esp=.006, lados=""))
    add(tubo("viseira_quilha", [rosto(y, 0, .008) for y in (1.905, 1.850, 1.800, 1.765)], (.006, .012, .013, .010), n_seg=5, mats="ouro", pesos=head, cima=(1, 0, 0)))
    add(tubo("viseira_quilha_baixo", [rosto(y, 0, .006) for y in (1.730, 1.680, 1.620, 1.575)], (.008, .011, .010, .005), n_seg=5, mats="ouro", pesos=head, cima=(1, 0, 0)))
    add(bulbo("viseira_pino", (.148, 1.800, .012), (.016, .026, .026), n_seg=8, n_an=4, mats="ouro", pesos=head), True)
    add(loft("elmo_aro", [(v3(0, y, c), X * (.137 + e), Z * (.156 + e) - Y * -.012, 2.1) for y, e in ((1.780, -.004), (1.780, .012), (1.806, .012), (1.806, -.004))], n_seg=24, mats="ouro", pesos=head, tampa=(False, False)))
    cri = [(0, 1.905, .118), (0, 1.968, .070), (0, 1.990, .0), (0, 1.966, -.075), (0, 1.900, -.140), (0, 1.810, -.172)]
    cur = suave(cri, 11)
    add(tubo("elmo_crista", cur, raios((.012, .022, .024, .022, .018, .012), 11), n_seg=6, achata=(1.0, .9), mats="ouro", pesos=head, cima=(1, 0, 0)))
    for s in (-1, 1):
        add(tubo("elmo_nervura%d" % s, suave([(s * .055, 1.920, .085), (s * .070, 1.956, .0), (s * .062, 1.915, -.105), (s * .068, 1.810, -.150)], 8), [.010] * 8, n_seg=5, mats="ouro", pesos=head, cima=(1, 0, 0)))
    add(loft("elmo_ponta", [(v3(0, y, z), X * w_, Z * d_, 2) for y, z, w_, d_ in ((1.945, .060, .020, .040), (1.985, .052, .027, .040), (2.030, .036, .015, .022), (2.062, .026, .002, .003))], n_seg=6, mats="ouro", pesos=head))

    def nuca(s_, t, h):                                                                                 # aba da nuca, aberta para fora
        b = np.radians(88 + 184 * t)
        r = .004 + .060 * s_ ** 1.5
        costas = max(0, -np.cos(b))
        return v3(np.sin(b) * (.140 + r), 1.735 - (.120 + .020 * costas) * s_, c + np.cos(b) * (.158 + r)) + unit(v3(np.sin(b), .3, np.cos(b))) * h
    add(casca("elmo_nuca", nuca, 4, 13, ("placa", "ouro", "escuro"), head, borda=(.20, .05), relevo=.008, esp=.010, lados="ftb"))

    # ------------------------------------------------------------ cabelo loiro comprido, saindo por baixo do elmo
    ch = suave(CORRENTES["hair"][1], 40)
    ph = lambda t: {"head": 1 - t / .1 * .6, "hair_1": .001 + t / .1 * .6} if t < .1 else peso_corrente("hair", min(t, 1))
    rng = np.random.default_rng(5)
    ponta = lambda t: ch[int(np.clip(t, 0, 1) * 39)]
    for i, (x, fim, r, solta, tras) in enumerate(((0, 1.0, .060, .02, .02), (.055, .96, .058, .05, .00), (-.055, .98, .058, .06, .01), (.110, .88, .054, .09, -.02), (-.110, .92, .054, .08, -.02), (.150, .72, .044, .13, -.05),
                                                  (-.150, .78, .044, .14, -.05), (.028, .90, .054, .03, -.05), (-.030, .86, .054, -.03, -.05), (.085, .80, .050, .10, -.07), (-.085, .84, .050, .09, -.06))):
        n = 9
        cur, ws = [], []
        for t in np.linspace(0, fim, n):
            u = t / fim
            q = ponta(t) + v3(x * (.72 + .75 * np.sin(np.pi * min(1, u * .62)) * .9) + np.sign(x if x else 1) * solta * u ** 3, 0, -tras * np.sin(np.pi * u) + .55 * x * x * -np.sign(-1) * (1 - u))
            q[0] += .016 * np.sin(u * 8 + i * 1.7) * u
            q[2] += .014 * np.sin(u * 7 + i * 2.3) * u
            q[1] += .030 * max(0, u - .8) / .2 * (1 if i % 2 else .3) + .010 * np.sin(u * 6 + i)
            q[2] -= .045 * max(0, u - .75) / .25
            cur.append(q)
            ws.append(ph(t))
        add(tubo("mecha%d" % i, cur, raios((r * .75, r * 1.05, r * 1.1, r * .95, r * .60, .003), n), n_seg=7, achata=(1.0, .62), cima=(0, .2, 1), expo=2.0, mats="cabelo", pesos=ws))
    for i, (s, x, y1, z1, r) in enumerate(((-1, .150, 1.395, .070, .030), (-1, .185, 1.430, .020, .032), (1, .150, 1.440, .060, .026))):   # mechas que caem pela frente dos ombros
        cur = suave([(s * .120, 1.665, -.050), (s * (x - .010), 1.590, -.005), (s * x, 1.510, z1 * .8), (s * (x - .02), y1, z1 + .050), (s * (x + .02), y1 - .070, z1 + .060)], 9)
        add(tubo("mecha_lado%d" % i, cur, raios((r * .7, r, r * 1.05, r * .7, .003), 9), n_seg=6, achata=(1.0, .7), cima=(0, .1, 1), expo=2.0, mats="cabelo", pesos=[{"head": 1 - u, "chest": .001 + u} for u in np.linspace(0, .75, 9)]))

    # ------------------------------------------------------------ capa curta de três pontas e as duas faixas dos ombros
    def tira(nome, corrente, nu, nv, larg, ponta_, eixo, onda, raiz, filete=.010):
        C = suave(CORRENTES[corrente][1], nv)
        G = np.zeros((nu, nv, 3))
        for i, u in enumerate(np.linspace(-1, 1, nu)):
            for j in range(nv):
                t = j / (nv - 1)
                l = np.interp(t, *larg)
                e = unit(np.array(eixo(t), float))
                G[i, j] = C[j] + e * u * l + unit(np.cross(e, C[min(j + 1, nv - 1)] - C[max(j - 1, 0)])) * onda(u, t)
                G[i, j, 1] += ponta_(u) * max(0, t - .72) / .28
        w_ = lambda i, j: raiz if j == 0 else peso_corrente(corrente, j / (nv - 1))
        add(para_fora(pano(nome, G[::-1], .010, ("pano", "pano_dentro"), w_), lambda c: v3(np.sign(c[0]) * .5 if nu < 9 else 0, .3, -1)))
        idx = [(0, j) for j in range(nv)] + [(i, nv - 1) for i in range(1, nu)] + [(nu - 1, j) for j in range(nv - 2, -1, -1)]
        add(tubo(nome + "_filete", [G[a] for a in idx], [filete] * len(idx), n_seg=5, mats="ouro", pesos=[w_(*a) for a in idx], cima=(.05, .1, 1)))
    tira("capa", "capa_c", 13, 9, ((0, .3, 1), (.125, .150, .225)), lambda u: .15 * abs(np.sin(u * np.pi * 1.5)) * (1 if abs(u) > .33 else 1.1) + .03 * abs(u), lambda t: (1, 0, 0), lambda u, t: .020 * np.sin(u * 7) * t + .040 * u * u * -1, chest)
    for s, l in ((1, "r"), (-1, "l")):
        tira("faixa_" + l, "faixa_" + l, 5, 13, ((0, .35, .82, 1), (.055, .085, .105, .006)), lambda u: 0, lambda t, s=s: (s * (.55 - .1 * t), .60 - .45 * t, -.42), lambda u, t, s=s: .016 * np.sin(u * 3 + t * 8), chest, .009)

    # ------------------------------------------------------------ maça de sol: cabo de couro, aro, miolo e oito pontas
    g0, wm = J["maca"], {"maca": 1}
    ao = lambda s: g0 - Y * s
    hs = lambda nome, lst, m, n=10, e=2.0, fase=0.0: add(loft("mc_" + nome, [(ao(s), X * r, Z * r, e) for s, r in lst], n_seg=n, mats=m, pesos=wm, fase=fase))
    hs("cabo", ((-.17, .025), (.0, .026), (.20, .028), (.36, .030)), "couro", 9)
    hs("pomo", ((-.225, .008), (-.212, .032), (-.185, .040), (-.165, .034), (-.160, .024)), "ouro", 8)
    for i, (a, b) in enumerate(((-.10, -.085), (.085, .110), (.200, .230))):
        hs("anel%d" % i, ((a, .024), (a, .038), (b, .038), (b, .024)), "ouro", 10)
    hs("gola", ((.285, .028), (.290, .046), (.330, .052), (.345, .040), (.395, .050), (.400, .03)), "ouro", 8)
    ce = ao(PA["centro"])
    n = 24
    an = [(ce + v3(np.sin(a), np.cos(a), 0) * .150, v3(np.sin(a), np.cos(a), 0) * .025, Z * .034, 3.5) for a in np.linspace(0, 2 * np.pi, n + 1)]
    add(loft("mc_aro", an, n_seg=8, mats="ouro", pesos=wm, tampa=(False, False), fase=np.pi / 8))
    add(sol("mc_raios", ce, Z, .150, .310, .050, .038, "ouro_claro", wm, 8, .80, 22.5))
    for k_ in range(4):                                                                                 # braços do aro até o miolo
        a = np.radians(45 * k_)
        d = v3(np.sin(a), np.cos(a), 0)
        add(loft("mc_braco%d" % k_, [(ce + d * t, np.cross(Z, d) * .015, Z * .020, 4) for t in (-.150, 0, .150)], n_seg=6, mats="ouro", pesos=wm, tampa=(False, False)))
    disco = [(-.075, .012), (-.070, .040), (-.056, .046), (-.054, .066), (-.040, .086), (.040, .086), (.054, .066), (.056, .046), (.070, .040), (.075, .012)]
    add(loft("mc_miolo", [(ce + Z * z, X * r, Y * r, 2) for z, r in disco], n_seg=16, mats=["brasa", "brasa", "ouro", "ouro", "ouro_claro", "ouro", "ouro", "brasa", "brasa"], pesos=wm))

    # ------------------------------------------------------------ escudo de gota: aço azulado, aro dourado, sol com gema verde
    e0, ew = J["escudo"], {"escudo": 1}
    cont = []
    for a in np.linspace(0, 2 * np.pi, 25)[:-1]:
        x, y = np.sin(a), np.cos(a)
        cont.append((x * (1 if y > 0 else (1 - abs(y) ** 2.6 * .38)) * (1 if y > -.98 else 0), y))
    es = lambda u, v, h: e0 + v3(u * ESCUDO["meia_l"], v * ESCUDO["meia_h"], ESCUDO["frente"] + h - .085 * u * u - .050 * v * v)
    add(painel("es_face", cont, es, mats=("aco", "ouro"), pesos=ew, moldura=.13, relevo=.022, fundo=.022, pico=.014, forro="couro"))
    add(tubo("es_alca", [e0 + v3(-.11, 0, .055), e0 + v3(-.07, 0, 0), e0, e0 + v3(.07, 0, 0), e0 + v3(.11, 0, .055)], (.013, .014, .015, .014, .013), n_seg=6, mats="couro", pesos=ew, cima=(0, 1, 0)))
    fc = lambda x, y, h: es(x / ESCUDO["meia_l"], y / ESCUDO["meia_h"], h)
    ps = []
    for k_ in range(8):
        a = np.radians(45 * k_)
        d = v3(np.sin(a), np.cos(a), 0)
        r1 = (.200, .150, .185, .150, .400, .150, .185, .150)[k_]
        l0, l1 = (.026, .040) if k_ != 4 else (.022, .018)
        lado = v3(d[1], -d[0], 0)
        ps.append(loft("p", [(fc(*(d * r + v3(0, .055, 0))[:2], .012), lado * w_, Z * .017, 5) for r, w_ in ((.055, l0), (r1 * .55, (l0 + l1) / 2), (r1, l1), (r1 + .018, l1 * .55))], n_seg=6, mats="ouro", pesos=ew))
    ps.append(loft("p", [(fc(x, -.235, .022), Y * .020, Z * .016, 4) for x in (-.060, 0, .060)], n_seg=6, mats="ouro", pesos=ew))
    add(juntar("es_sol", ps))
    cg = GEMA - Z * .042
    add(loft("es_miolo", [(cg + Z * z, X * r, Y * r, 2) for z, r in ((-.010, .084), (.018, .084), (.026, .074), (.026, .060), (.034, .056), (.034, .036))], n_seg=16, mats="ouro", pesos=ew))
    add(loft("es_gema", [(cg + Z * z, X * r * .74, Y * r, 2) for z, r in ((.026, .056), (.040, .052), (.062, .026), (.064, .004))], n_seg=6, mats="gema", pesos=ew))
    for i, (x, y, g) in enumerate(((.165, .235, 40), (-.165, .235, -40), (.205, -.060, 0), (-.205, -.060, 0), (.120, -.265, -20), (-.120, -.265, 20), (0, .375, 0))):
        g = np.radians(g)
        d = v3(np.sin(g), np.cos(g), 0) * .045
        q_ = losango("es_losango%d" % i, fc(x - d[0], y - d[1], .006), fc(x + d[0], y + d[1], .006), .024, Z, .014, "ouro")
        q_.W = [ew] * len(q_.V)
        add(q_)

    # ------------------------------------------------------------ asas de luz: três camadas de penas em leque
    raiz_ = lambda x: (lambda f: {"asa_1.R": 1 - f, "asa_2.R": .001 + f})(np.clip((x - .36) / .34, 0, 1))
    B = suave(ASA, 60)
    PONTA = suave([(1.360, 2.610, -.430), (1.600, 2.330, -.450), (1.690, 2.040, -.460), (1.640, 1.760, -.450), (1.500, 1.510, -.440), (1.290, 1.310, -.420), (1.040, 1.170, -.390), (.780, 1.080, -.350), (.520, 1.030, -.310), (.290, 1.060, -.270)], 60)
    pega_b, pega_p = (lambda t: B[int(np.clip(t, 0, 1) * 59)]), (lambda t: PONTA[int(np.clip(t, 0, 1) * 59)])
    for cam, (n, comp, larg, dz, mat) in enumerate(((15, 1.06, .068, .0, "pena"), (13, .66, .062, -.020, "pena_meio"), (13, .66, .062, .020, "pena_meio"), (12, .38, .050, -.036, "pena_raiz"), (12, .38, .050, .036, "pena_raiz"))):
        for i in range(n):
            t = i / (n - 1)
            a = pega_b(1 - t * .96)
            b = a + (pega_p(t) - a) * comp * (1 - (.06 if i % 2 else 0)) + (0, .0, dz * .6)
            a = a + (0, 0, dz)
            d = unit(b - a)
            sobe = unit(np.cross(Z, d)) * -1
            m = np.linalg.norm(b - a)
            cur = [a, a + (b - a) * .35 - sobe * m * .035, a + (b - a) * .72 - sobe * m * .040, b + sobe * m * .045]
            cur = suave(cur, 5)
            l = larg * (1.12 - .30 * t)
            add(tubo("asa_p%d_%02d" % (cam, i), cur, (l * .35, l * .95, l * 1.06, l * .80, .003), n_seg=4, achata=(1.0, .16), cima=(0, 0, 1), expo=2.0, mats=mat, pesos=[raiz_(q_[0]) for q_ in (a, a, a, a, a)], tampa=(False, False)), True)
    cur = suave(ASA, 12)
    add(tubo("asa_osso", cur, raios((.040, .062, .062, .052, .040, .012), 12), n_seg=7, achata=(1.0, .80), mats="pena_raiz", pesos=[raiz_(q_[0]) for q_ in cur], cima=(0, 0, 1)), True)
    # auréola: aro chato que brilha, com oito pontinhas
    hw, hc = {"halo": 1}, J["halo"]
    an = [(hc + v3(np.sin(a), 0, np.cos(a)) * .205, v3(np.sin(a), 0, np.cos(a)) * .032, Y * .011, 3) for a in np.linspace(0, 2 * np.pi, 33)]
    add(loft("halo_aro", an, n_seg=6, mats="luz", pesos=hw, tampa=(False, False)))
    add(sol("halo_raios", hc, Y, .226, .300, .016, .008, "luz", hw, 16, .55))
    return P
