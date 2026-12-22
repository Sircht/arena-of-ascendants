"""O corpo do Atlas, peça por peça, a partir da arte oficial (assets/atlas/arte/atlas_splash_selecao_hub.png):
golem de pedra facetada, cabeça pequena entre ombros enormes, punhos gigantes, globo do céu nas costas,
selo dourado no peito, toga azul com barra dourada. Onde mudar forma: cada pedra tem centro, meia medida e giro."""
import json
import os
import numpy as np
from scipy.spatial import ConvexHull
from malha import (Peca, aro, bloco, euler, pano, pedra, poliedro, prisma, rot, unit, v3, varre)

RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
CFG = json.load(open(os.path.join(RAIZ, "data/atlas_3d.json"), encoding="utf-8"))

# osso: (pai, posição no mundo em repouso). Mesmos nomes do rig antigo; capeC_* e tunica_* entram na
# física de tecido que o jogo já tem (arena3d/heroi_visual_3d.gd).
TORSO = v3(0, 1.13, 0)
GLOBO = TORSO + v3(0, CFG["globo"]["centro_y_torso_m"], CFG["globo"]["centro_z_torso_m"])
RAIO = CFG["globo"]["raio_m"]
FOLGA = CFG["toga"]["afastamento_m"]
JUNTAS = {
    "raiz": (None, v3(0, 0, 0)), "quadril": ("raiz", v3(0, 1.04, 0)), "torso": ("quadril", TORSO),
    "cabeca": ("torso", v3(0, 1.93, .03)),
    "suporte": ("torso", v3(0, 1.62, -.36)), "aneis": ("suporte", GLOBO), "esfera": ("aneis", GLOBO),
    "capeC_1": ("torso", v3(0, 1.80, -.40)), "capeC_2": ("capeC_1", v3(0, 1.40, -.45)), "capeC_3": ("capeC_2", v3(0, 1.00, -.48)),
    "tunica_1": ("quadril", v3(-.12, 1.14, .30)), "tunica_2": ("tunica_1", v3(-.12, .82, .38)),
}
for s, l in ((1, "dir"), (-1, "esq")):
    JUNTAS.update({
        "ombreira_" + l: ("torso", v3(.62 * s, 1.74, -.02)), "ombro_" + l: ("torso", v3(.62 * s, 1.74, -.02)), "cotovelo_" + l: ("ombro_" + l, v3(.80 * s, 1.31, -.02)),
        "punho_" + l: ("cotovelo_" + l, v3(.86 * s, .92, .05)),
        "coxa_" + l: ("quadril", v3(.25 * s, 1.00, 0)), "joelho_" + l: ("coxa_" + l, v3(.28 * s, .61, .02)),
        "pe_" + l: ("joelho_" + l, v3(.29 * s, .23, -.02))})
OSSOS = list(JUNTAS)
J = {b: JUNTAS[b][1] for b in OSSOS}


def frente(pedras, x, y, minimo=.05):
    """z da superfície da frente das pedras em (x, y): o tecido assenta por cima, sem atravessar."""
    z = minimo
    for p in pedras:
        N, D = p.planos
        r = D - N[:, 0] * x - N[:, 1] * y
        f, t = N[:, 2] > .02, N[:, 2] < -.02
        lado = np.abs(N[:, 2]) <= .02
        zf, zt = (r[f] / N[f, 2]).min(), (r[t] / N[t, 2]).max()
        if zf > zt and (r[lado] > 0).all():
            z = max(z, zf)
    return z


def montar():
    P = []
    a = P.append
    # ---------------------------------------------------------------- tronco em V
    tq = []
    t = tq.append
    t(pedra("peito_alto", (0, 1.70, .02), (.50, .185, .30), "torso", (-4, 0, 0), 11, afina=-.10, corte=(.18, .32), canto=(.3, .6)))
    t(pedra("peito_baixo", (.01, 1.43, .02), (.43, .15, .285), "torso", (3, 0, 0), 12, afina=-.16, corte=(.18, .34)))
    t(pedra("barriga", (0, 1.22, .01), (.335, .12, .235), "torso", (0, 0, 0), 13, afina=-.08))
    t(pedra("trapezio_dir", (.33, 1.90, -.05), (.21, .13, .21), "torso", (6, 0, -22), 14))
    t(pedra("trapezio_esq", (-.33, 1.91, -.05), (.21, .13, .21), "torso", (6, 0, 22), 15))
    t(pedra("pescoco", (0, 1.93, .00), (.17, .13, .16), "torso", (0, 0, 0), 16))
    t(pedra("espadua_dir", (.24, 1.66, -.25), (.23, .25, .10), "torso", (8, 8, -6), 17))
    t(pedra("espadua_esq", (-.24, 1.65, -.25), (.23, .25, .10), "torso", (8, -8, 6), 18))
    t(pedra("lombo", (0, 1.33, -.20), (.27, .15, .10), "torso", (-6, 0, 0), 19))
    P += tq
    bacia = [pedra("bacia", (0, 1.05, 0), (.33, .13, .24), "quadril", (0, 0, 0), 21, afina=.10),
             pedra("bacia_frente", (.02, .97, .12), (.15, .13, .13), "quadril", (0, 0, 0), 22, afina=-.25)]
    P += bacia
    # ---------------------------------------------------------------- cabeça
    c = lambda *k, **q: a(pedra(*k, **q))
    c("cranio", (0, 2.235, .03), (.200, .225, .205), "cabeca", (-3, 0, 0), 31, afina=.07, corte=(.25, .5), canto=(.4, .8), quina=.010)
    c("testa", (.015, 2.365, .115), (.165, .085, .125), "cabeca", (-10, 0, 2), 32, quina=.009)
    c("topete", (-.075, 2.465, .02), (.085, .070, .105), "cabeca", (8, 12, 24), 33, corte=(.3, .6), quina=.009)
    c("topete2", (.075, 2.435, -.045), (.095, .055, .110), "cabeca", (-10, -8, -12), 34, corte=(.3, .6), quina=.009)
    c("nuca", (0, 2.14, -.115), (.155, .155, .10), "cabeca", (8, 0, 0), 35, quina=.010)
    for s, l in ((1, "dir"), (-1, "esq")):
        c("sobrancelha_" + l, (.103 * s, 2.318, .232), (.088, .036, .058), "cabeca", (10, 14 * s, 11 * s), 36 + s, corte=(.2, .4), quina=.007)
        c("orelha_" + l, (.212 * s, 2.205, .03), (.047, .075, .070), "cabeca", (0, 0, -6 * s), 40 + s, quina=.008)
        c("maca_" + l, (.125 * s, 2.145, .185), (.078, .066, .070), "cabeca", (-6, 24 * s, -16 * s), 43 + s, quina=.008)
        c("barba_" + l, (.112 * s, 2.015, .195), (.088, .118, .080), "cabeca", (-8, 22 * s, -16 * s), 46 + s, afina=-.18, corte=(.2, .45), quina=.009)
        a(poliedro("olho_" + l, [(n, d + n @ v3(.094 * s, 2.252, .222)) for n, d in
                                 ((v3(0, 0, 1), .020), (v3(0, 0, -1), .06), (v3(s * 1, .12, 0), .054), (v3(-s, .3, 0), .044),
                                  (v3(-.22 * s, 1, 0), .030), (v3(.10 * s, -1, 0), .021))], v3(.094 * s, 2.252, .222), "cabeca", "ciano", .004, 5))
    c("nariz", (.004, 2.200, .262), (.043, .090, .058), "cabeca", (-9, 0, 0), 50, afina=.30, corte=(.2, .4), quina=.007)
    c("bigode_dir", (.066, 2.098, .262), (.072, .042, .050), "cabeca", (0, 16, -20), 51, quina=.007)
    c("bigode_esq", (-.066, 2.098, .262), (.072, .042, .050), "cabeca", (0, -16, 20), 52, quina=.007)
    c("barba_meio", (.010, 1.945, .272), (.078, .150, .060), "cabeca", (-10, 0, 1), 53, afina=-.10, corte=(.15, .35), quina=.009)
    # ---------------------------------------------------------------- braços
    for s, l in ((1, "dir"), (-1, "esq")):
        o, k, w = "ombro_" + l, "cotovelo_" + l, "punho_" + l
        g = 1.0 if s > 0 else 1.05         # o braço do manto é um pouco maior, como na arte
        i = 60 if s > 0 else 80
        c("ombreira_" + l, (.735 * s, 1.885, -.03), (.285 * g, .150 * g, .285 * g), "ombreira_" + l, (4, 0, -17 * s), i, corte=(.25, .5), canto=(.4, .9), quina=.016)
        c("ombreira_frente_" + l, (.735 * s, 1.715, .130), (.225 * g, .115 * g, .165 * g), "ombreira_" + l, (12, 8 * s, -12 * s), i + 1, quina=.014)
        c("ombreira_costas_" + l, (.745 * s, 1.705, -.165), (.210 * g, .125 * g, .145 * g), "ombreira_" + l, (-10, 0, -10 * s), i + 2, quina=.014)
        c("biceps_" + l, (.790 * s, 1.490, -.015), (.188 * g, .175, .195 * g), o, (0, 0, 9 * s), i + 3, quina=.013)
        c("cotovelo_p_" + l, (.815 * s, 1.300, -.035), (.178 * g, .095, .190 * g), k, (0, 0, 6 * s), i + 4, quina=.012)
        c("antebraco_" + l, (.850 * s, 1.105, .015), (.232 * g, .205 * g, .235 * g), k, (-5, 0, 4 * s), i + 5, corte=(.28, .52), canto=(.45, .9), quina=.016)
        c("pulso_" + l, (.862 * s, .925, .045), (.178 * g, .07, .180 * g), k, (0, 0, 0), i + 6, quina=.010)
        # punho fechado: dorso, quatro dedos dobrados e polegar por cima
        c("dorso_" + l, (.868 * s, .770, .045), (.225 * g, .155 * g, .205 * g), w, (-6, 0, 3 * s), i + 7, corte=(.20, .40), canto=(.3, .6), quina=.015)
        for d in range(4):
            x = (.868 + (d - 1.5) * .107 * g) * s
            c("dedo%d_%s" % (d, l), (x, .655 - (.014 if d in (1, 2) else 0), .110), (.055 * g, .155, .150), w,
              (-8, 0, (d - 1.5) * 1.6 * s), i + 8 + d, corte=(.16, .34), canto=(.25, .5), inclina=3, quina=.010)
        c("polegar_" + l, (.868 * s - .215 * g * s, .700, .155), (.062, .110, .085), w, (-14, 10 * s, 10 * s), i + 13, quina=.009)
        a(bloco("bracadeira_" + l, (.955 * s, 1.655, .085), (.052, .070, .078), "ombreira_" + l, (8, 0, 10 * s), .35))
        # ------------------------------------------------------------ pernas
        h, j, q = "coxa_" + l, "joelho_" + l, "pe_" + l
        i += 100
        c("coxa_alta_" + l, (.245 * s, .945, .00), (.170, .095, .185), h, (0, 0, 6 * s), i, quina=.012)
        c("coxa_p_" + l, (.272 * s, .790, .010), (.190, .135, .200), h, (2, 0, 3 * s), i + 1, corte=(.25, .5), quina=.014)
        c("joelheira_" + l, (.283 * s, .612, .055), (.165, .090, .175), j, (0, 0, 0), i + 2, quina=.011)
        c("canela_" + l, (.288 * s, .420, .005), (.198, .165, .205), j, (3, 0, -2 * s), i + 3, afina=-.06, corte=(.25, .5), quina=.014)
        c("tornozelo_" + l, (.290 * s, .235, -.015), (.145, .07, .155), q, (0, 0, 0), i + 4, quina=.010)
        c("peito_pe_" + l, (.300 * s, .112, .035), (.190, .112, .235), q, (0, 6 * s, 0), i + 5, afina=.35, afina_z=.55, fundo_reto=True, quina=.013)
        for d in range(4):
            x = (.300 + (d - 1.5) * .096) * s + .03 * s
            c("artelho%d_%s" % (d, l), (x, .064, .268 - abs(d - 1.2) * .018), (.044, .064, .085), q, (0, 6 * s, 0), i + 6 + d,
              afina_z=.35, fundo_reto=True, inclina=4, quina=.008)
    # ---------------------------------------------------------------- selo do peito
    pb = tq[:2]
    cx, cy = .125, 1.585
    z0 = max(frente(pb, cx + dx, cy + dy) for dx in (-.13, 0, .13) for dy in (-.13, 0, .13))
    cs = v3(cx, cy, z0 + .004)
    n = unit(v3(.02, .02, 1))
    a(prisma("selo_fundo", cs - n * .030, .178, .034, n, "torso", 20, .3, "pedra_escura", .005))
    a(aro("selo_aro", cs + n * .012, .158, n, .016, .021, "torso", 40))
    a(aro("selo_aro2", cs + n * .010, .098, n, .013, .017, "torso", 32))
    for s in (-1, 1):
        a(bloco("selo_barra%d" % s, cs + v3(s * .152, 0, .010), (.100, .012, .016), "torso", mat="pedra_clara", quina=.004))
    for k, (r0, r1) in enumerate(((.060, .017), (.036, .017))):
        g_ = 45 * k
        for e in (0, 90):
            R = rot(n, e + g_)
            a(poliedro("selo_gema%d%d" % (k, e), [(R @ v3(sx / r0, sy / r1, sz * .55 / .02), 1 + (R @ v3(sx / r0, sy / r1, sz * .55 / .02)) @ (cs + n * .012))
                                                    for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)], cs + n * .012, "torso", "ciano", .002, k))
    # ---------------------------------------------------------------- toga
    corpo = tq + bacia
    W = lambda **k: k
    # faixa do peito: do broche no ombro até a cintura, com três dobras
    def faixa(u, v):
        x0, y0 = -.300 + .02 * v, 1.905 - .72 * v
        larg = .235 + .03 * v
        x = x0 + (u - .5) * larg + .13 * v
        y = y0 + (u - .5) * .10
        z = max(frente(corpo, x + e, y + f, .20) for e in (-.03, 0, .03) for f in (-.05, 0, .05))
        dob = .014 * np.cos(u * np.pi * 5) - .010 * abs(u - .5)
        return v3(x, y, z + FOLGA * .33 + dob)
    fx = pano("toga_peito", faixa, 10, 10, .024, lambda u, v: {"torso": 1.0})
    Gs = fx.G.copy()
    # alisa: a faixa é tecido, não cópia da pedra
    P.append(_pano_liso("toga_peito", Gs, 10, 10, .024, lambda u, v: {"torso": 1.0} if v < .85 else {"torso": .6, "quadril": .4}))
    # por cima do ombro até as costas
    def ombro(u, v):
        t_ = v * np.pi * .98
        x = -.300 + (u - .5) * .24 - .02 * np.sin(t_)
        return v3(x, 1.880 + (.165 + .030 * np.cos(u * np.pi * 5) * .5) * np.sin(t_) + (u - .5) * -.09, .255 * np.cos(t_) * 1.12 - .055)
    P.append(_pano_liso("toga_ombro", np.array([[ombro(u, v) for v in np.linspace(0, 1, 9)] for u in np.linspace(0, 1, 9)]), 8, 8, .024,
                        lambda u, v: {"torso": 1.0}, 0))
    # faixas torcidas da cintura
    for k, (y, r_, fase, inc) in enumerate(((1.235, .046, 0, .030), (1.175, .050, 2.1, -.022), (1.118, .044, 4.0, .018))):
        ang = np.linspace(0, 2 * np.pi, 33)[:-1]
        pts = [v3((.372 + .010 * np.sin(3 * t_ + fase)) * np.cos(t_), y + inc * np.cos(t_ - .6 + k), .285 * np.sin(t_) + .012) for t_ in ang]
        lad = [rot(unit(np.cross((0, 1, 0), (np.cos(t_), 0, np.sin(t_)))), 18 * np.sin(2 * t_ + fase)) @ v3(0, 1, 0) for t_ in ang]
        b_ = varre("cinta%d" % k, pts, lad, r_, .026, "quadril", "tecido", True, tom=(-.4, .3, -.1)[k],
                   pesos=[{"quadril": .5, "torso": .5} if k == 0 else {"quadril": 1.0}] * 32)
        b_.folha = "toga"
        a(b_)
    ang = np.linspace(0, 2 * np.pi, 33)[:-1]
    a(varre("cinto_ouro", [v3(.392 * np.cos(t_), 1.068 + .012 * np.cos(t_), .305 * np.sin(t_) + .012) for t_ in ang], [v3(0, 1, 0)] * 32, .016, .012, "quadril", "ouro", True))
    a(bloco("fivela", (.135, 1.155, .335), (.076, .080, .055), "quadril", (0, 6, 4), .42, quina=.010))
    # broche
    bz = frente(tq, -.215, 1.80) + FOLGA * .33 + .035
    cb = v3(-.225, 1.815, bz)
    a(prisma("broche", cb, .080, .022, (0, .12, 1), "torso", 8, .4, "ouro", .006, raios=(1.0, .80), fase=np.pi / 8))
    for i_ in range(4):
        q = np.pi / 2 * i_ + np.pi / 4
        a(bloco("broche_p%d" % i_, cb + v3(np.cos(q) * .070, np.sin(q) * .070, 0), (.026, .026, .020), "torso", (0, 0, 45), .3, quina=.005))
    a(prisma("broche_gema", cb + v3(0, 0, .018), .034, .018, (0, .12, 1), "torso", 4, .5, "ciano", .004, fase=0))
    # ponta da frente: pano largo e escuro atrás, pano estampado na frente
    def cauda(xc, l0, l1, comp, z0_, dob, fase, bico):
        def S(u, v):
            y = 1.15 - comp * v - bico * v * (1 - abs(2 * u - 1)) * .5 + .02
            x = xc + (u - .5) * (l0 + (l1 - l0) * v) - .02 * v
            z = z0_ + .085 * np.sin(min(1, v * 1.6) * np.pi / 2) + dob * (.35 + v) * np.cos(u * np.pi * 3 + fase)
            return v3(x, y, z)
        return S
    pt = lambda u, v: {"quadril": max(0, 1 - v * 6), "tunica_1": min(1, v * 6) * (1 - np.clip((v - .30) * 2.6, 0, 1)), "tunica_2": min(1, v * 6) * np.clip((v - .30) * 2.6, 0, 1)}
    a(pano("toga_cauda_tras", cauda(-.105, .30, .40, .66, .270, .020, 1.2, .05), 9, 9, .022, pt))
    a(pano("toga_cauda", cauda(-.155, .17, .245, .70, .318, .018, 0.0, .10), 7, 9, .024, pt))
    # capa das costas: desce dos ombros, abre e ondula; bico no meio da barra
    def capa(u, v):
        l = .60 + .30 * v
        k = 2 * u - 1
        x = k * l / 2
        y = 1.835 - .045 * k * k - 1.20 * v - .10 * v * (1 - abs(k))
        z = -.375 - .085 * np.sin(min(1, v * 1.5) * np.pi / 2) - .045 * v + (.010 + .034 * v) * np.cos(k * np.pi * 3.0) + .06 * k * k * (1 - v * .4)
        return v3(-x, y, z)
    def pc(u, v):
        y = v * 3.0
        w = {"torso": max(0, 1 - y * 2.2), "capeC_1": 0, "capeC_2": 0, "capeC_3": 0}
        r_ = 1 - w["torso"]
        t2, t3 = np.clip(y - .75, 0, 1), np.clip(y - 1.75, 0, 1)
        w["capeC_1"], w["capeC_2"], w["capeC_3"] = r_ * (1 - t2), r_ * (t2 - t3), r_ * t3
        return w
    a(pano("toga_capa", capa, 18, 14, .024, pc))
    # ---------------------------------------------------------------- suporte e globo
    cubo = v3(0, 1.60, -.505)
    a(prisma("cubo_costas", cubo, .105, .045, (0, .1, -1), "suporte", 6, .4, "ouro", .010))
    a(prisma("cubo_gema", cubo + v3(0, 0, -.045), .058, .026, (0, .1, -1), "suporte", 6, .5, "ciano", .006))
    a(bloco("cubo_haste", (0, 1.60, -.40), (.05, .05, .10), "suporte", (0, 0, 0), .3))
    Rar = RAIO + .085
    for s in (-1, 1):
        A, B = cubo + v3(.05 * s, .04, .0), GLOBO + v3((Rar + .01) * s, -.06, .02)
        M = v3(.40 * s, 1.93, -.60)
        cur = [A, A * .45 + M * .55 + v3(.02 * s, -.03, 0), M, M * .45 + B * .55 + v3(.035 * s, -.02, .0), B]
        lat = [unit(np.cross(B - A, (0, 0, 1)))] * 5
        a(varre("braco_globo%d" % s, cur, lat, [.052, .048, .046, .044, .050], .030, "suporte"))
        a(prisma("polo%d" % s, GLOBO + v3((Rar + .015) * s, -.03, .02), .100, .058, (s, 0, 0), "aneis", 10, .35, "ouro", .010))
    a(aro("aro_vertical", GLOBO, Rar, (0, .10, 1), .058, .040, "aneis", 44))
    a(aro("aro_orbita", GLOBO, Rar + .055, unit(v3(.30, 1, -.42)), .036, .030, "aneis", 44, cima=(0, 0, 1)))
    # globo: casca de triângulos grandes e irregulares
    r = np.random.default_rng(4)
    m = 190
    k = np.arange(m) + .5
    f, th = np.arccos(1 - 2 * k / m), np.pi * (1 + 5 ** .5) * k
    X = np.stack([np.cos(th) * np.sin(f), np.cos(f), np.sin(th) * np.sin(f)], 1) + r.normal(size=(m, 3)) * .045
    X /= np.linalg.norm(X, axis=1)[:, None]
    g = Peca("globo", "globo")
    H = ConvexHull(X)
    for fi, (s_, e) in enumerate(zip(H.simplices, H.equations)):
        nn = e[:3]
        t_ = s_ if np.cross(X[s_[1]] - X[s_[0]], X[s_[2]] - X[s_[0]]) @ nn > 0 else s_[::-1]
        ct = 0 if nn[2] >= 0 else 1
        tom = r.uniform(-1, 1)
        for i_ in t_:
            q = X[i_]
            g.V.append(GLOBO + q * RAIO)
            g.N.append(unit(nn * .65 + q * .35))
            z_ = q[2] * (1 if ct == 0 else -1)
            ph = np.arctan2(q[1], q[0] * (1 if ct == 0 else -1))
            rr = np.arccos(np.clip(z_, -1, 1)) * RAIO
            g.UV.append((np.cos(ph) * rr, np.sin(ph) * rr))
            g.carta.append(ct)
            g.tom.append(tom)
            g.chanfro.append(0)
            g.faceta.append(fi)
            g.W.append({"esfera": 1.0})
        n_ = len(g.V)
        g.T.append((n_ - 3, n_ - 2, n_ - 1))
    g.folha = "globo"
    a(g.fechar())
    return P


def _pano_liso(nome, G, nu, nv, esp, pesos, voltas=2):
    G = G.copy()
    for _ in range(voltas):
        for e in (0, 1):
            Q = np.moveaxis(G, e, 0)
            Q[1:-1, :, 2] = np.maximum(Q[1:-1, :, 2] * .5 + (Q[:-2, :, 2] + Q[2:, :, 2]) * .25, Q[1:-1, :, 2] - .012)
    U, V = np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1)

    def S(u, v):
        return G[int(round(u * nu)), int(round(v * nv))]
    return pano(nome, S, nu, nv, esp, pesos)
