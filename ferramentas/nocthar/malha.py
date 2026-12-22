"""Malha do Nocthar: volumes grandes e limpos, silhueta pensada para a camera a 60 graus."""
import math
import numpy as np
import esqueleto as E
from formas import (PECAS, anel, ao_longo, base_de, criar, curva, esfera, losango, pano, suave, tubo)

sen, cos, pi = math.sin, math.cos, math.pi


def corrente_y(nome, ys):
    """Pesos por altura entre ossos empilhados. ys = alturas de troca, do alto para baixo."""
    def f(p):
        w = {}
        resto = 1.0
        for b, (y, banda) in zip(nome[:-1], ys):
            t = suave(y - banda, y + banda, p[1])
            w[b] = resto * t
            resto *= 1 - t
        w[nome[-1]] = resto
        return w
    return f


# ------------------------------------------------------------------ tronco
def tronco():
    pesos = corrente_y(["neck", "chest", "spine", "hips"], [(1.50, .03), (1.22, .06), (1.05, .05)])
    tubo("Jaqueta", [
        anel(0, .88, 0, .170, .125, .130), anel(0, .97, 0, .186, .136, .142), anel(0, 1.05, .005, .160, .118, .118),
        anel(0, 1.15, .010, .178, .132, .122), anel(0, 1.27, .014, .216, .156, .140), anel(0, 1.37, .008, .226, .150, .142),
        anel(0, 1.445, -.004, .165, .112, .110), anel(0, 1.49, -.004, .080, .074, .076), anel(0, 1.55, .002, .064, .064, .066),
    ], "jaqueta", pesos)
    # gola alta por dentro da pele
    pano("Gola", [[(.098 * k * sen(t), y, .098 * k * cos(t) - .004) for t in np.linspace(.42, 2 * pi - .42, 17)]
                  for y, k in ((1.47, 1.12), (1.52, .98), (1.575, 1.04))], .014, "gola", "gola", "neck")
    # pala dourada do peito, alamares e botoes
    for s in (1, -1):
        for y, x0 in ((1.265, .070), (1.205, .064), (1.145, .058)):
            zf = lambda y: .172 - max(0, (1.27 - y)) * .16
            pts = curva([(s * .004, y - .012, zf(y) + .006), (s * x0 * .6, y - .010, zf(y) + .002), (s * x0, y + .006, zf(y) - .012)], 6)
            tubo("Alamar", ao_longo(pts, [.0095] * 6, 6), "ouro", pesos, sub=0)
            esfera("Botao", (s * x0, y + .006, zf(y) - .008), .018, "ouro", pesos, 8, 5)
    # cinto
    tubo("Cinto", [anel(0, y, .004, a, b, n=20) for y, a, b in
                   ((1.005, .176, .136), (1.012, .186, .146), (1.075, .176, .136), (1.082, .166, .126))],
         "couro", lambda p: {"hips": .6, "spine": .4}, sub=0)
    for y in (1.010, 1.076):
        tubo("Filete", [anel(0, y + dy, .004, a, b, n=20) for dy, a, b in
                        ((-.009, .180, .140), (0, .191, .151), (.009, .180, .140))], "ouro",
             lambda p: {"hips": .6, "spine": .4}, sub=0)
    pc = lambda p: {"hips": .6, "spine": .4}
    losango("FivelaMoldura", (0, 1.045, .150), (0, 0, 1), .078, .066, .026, "ouro", pc)
    losango("FivelaGema", (0, 1.045, .172), (0, 0, 1), .046, .042, .026, "gema", pc, luz=True)
    for s in (1, -1):
        losango("FivelaLado", (s * .098, 1.043, .118), (s * .5, 0, 1), .024, .042, .018, "ouro", pc)
    # corrente do quadril: elos grandes, lida como corda dourada
    pts = curva([(-.095, 1.02, .135), (-.150, .945, .165), (-.205, .935, .105), (-.205, 1.015, .035)], 25)
    tubo("CorrenteQuadril", ao_longo(pts, [.014 if i % 2 else .007 for i in range(25)], 6), "ouro", "hips", sub=0)


# ------------------------------------------------------------------ pernas
def pernas():
    for l, s in (("R", 1), ("L", -1)):
        def pl(p, l=l):
            t = suave(.44, .56, p[1])
            return {"thigh." + l: t, "shin." + l: 1 - t}
        x = lambda y: s * (.098 + (.91 - y) * .024)
        tubo("Calca" + l, [anel(x(y), y, z, a, b, c) for y, z, a, b, c in (
            (.93, 0, .088, .100, .105), (.80, .002, .108, .112, .112), (.64, .006, .098, .104, .102), (.52, .012, .086, .094, .088),
            (.42, .004, .092, .096, .094), (.335, -.004, .101, .104, .104), (.285, -.008, .082, .086, .086))], "calca", pl)
        tubo("Cano" + l, [anel(x(y), y, z, a, b, c) for y, z, a, b, c in (
            (.33, -.006, .078, .082, .084), (.24, -.012, .074, .078, .078), (.15, -.020, .064, .068, .066), (.085, -.022, .066, .078, .066))],
             "bota", "shin." + l)
        for y, r, h in ((.292, .096, .024), (.150, .080, .020)):
            tubo("Argola" + l, [anel(x(y), y + dy * h, -.010, r * k, r * k * 1.04, n=14) for dy, k in ((-1, .92), (-.8, 1.06), (.8, 1.06), (1, .92))],
                 "ouro", "shin." + l, sub=0)
        losango("Joelheira" + l, (x(.155), .175, .064), (0, .1, 1), .040, .062, .020, "ouro", "shin." + l)
        # pe: secoes de tras para a frente, sola reta em y = 0
        def pp(p, l=l):
            t = suave(.085, .145, p[2])
            return {"toe." + l: t, "foot." + l: 1 - t}
        cx = s * .118
        def secao(z, a, alt, dx=0.0):
            pts = []
            for i in range(12):
                w = 2 * pi * i / 12 + pi / 2
                sx, sy = cos(w), sen(w)
                sx = math.copysign(abs(sx) ** .62, sx)
                sy = math.copysign(abs(sy) ** .62, sy)
                pts.append((cx + s * dx + a * sx, max(0.0, alt * .5 + alt * .5 * sy), z))
            return pts
        tubo("Bota" + l, [secao(-.098, .046, .088), (secao(-.080, .064, .118)), secao(-.02, .070, .150), secao(.045, .073, .118, .004),
                          secao(.115, .082, .088, .008), secao(.180, .074, .070, .010), secao(.222, .042, .046, .010)], "bota", pp)
        tubo("Biqueira" + l, [secao(.128, .086, .092, .008), secao(.140, .090, .097, .008), secao(.188, .080, .080, .010),
                              secao(.232, .046, .052, .010)], "ouro", "toe." + l)
        tubo("Salto" + l, [secao(-.104, .050, .034), secao(-.100, .068, .038), secao(-.035, .074, .038), secao(-.030, .060, .034)],
             "ouro", "foot." + l, sub=0)


# ------------------------------------------------------------------ saia, tabardo e capa
def pesos_saia(p):
    az = math.degrees(math.atan2(p[0] / .30, p[2] / .26))
    nomes = sorted(E.AZIMUTE.items(), key=lambda i: i[1])
    wa = {}
    for i, (n, a) in enumerate(nomes):
        m, b = nomes[(i + 1) % len(nomes)]
        larg = (b - a) % 360
        d = (az - a) % 360
        if d <= larg:
            t = suave(0, 1, d / larg)
            wa = {n: 1 - t, m: t}
            break
    topo = suave(.93, 1.03, p[1])
    baixo = 1 - suave(.66, .82, p[1])
    w = {"hips": topo}
    for n, t in wa.items():
        w["coat%s_1" % n] = t * (1 - topo) * (1 - baixo)
        w["coat%s_2" % n] = t * (1 - topo) * baixo
    return w


def pesos_tunica(p):
    topo = suave(.96, 1.03, p[1])
    baixo = 1 - suave(.64, .82, p[1])
    return {"hips": topo, "tunicaF_1": (1 - topo) * (1 - baixo), "tunicaF_2": (1 - topo) * baixo}


def raio_saia(y):
    ys = E.SAIA_Y[::-1]
    return np.interp(y, ys, E.SAIA_RX[::-1]), np.interp(y, ys, E.SAIA_RZ[::-1])


def saia():
    # dois panos que se cruzam atras; abertos na frente para as pernas passarem
    for nome, a0, a1 in (("R", 13, 188), ("L", -13, -188)):
        us = np.linspace(0, 1, 21)
        grade = []
        for v in np.linspace(0, 1, 9):
            linha = []
            for u in us:
                g = math.radians(a0 + (a1 - a0) * u)
                # barra em pontas: frente, lado e costas
                ponta = abs(((u * 2.5) % 1) - .5) * 2
                hem = .40 + .115 * (1 - ponta) + (.02 if u > .9 else 0)
                y = 1.045 + (hem - 1.045) * v
                rx, rz = raio_saia(max(y, .43))
                dobra = 1 + .055 * v * cos(u * 2 * pi * 5)
                sobre = .012 * v * suave(.86, 1, u) * (1 if nome == "R" else -1)
                linha.append((sen(g) * (rx * dobra + sobre), y, cos(g) * (rz * dobra + sobre)))
            grade.append(linha)
        if nome == "R":
            grade = [r[::-1] for r in grade]
        pano("Saia" + nome, grade, .013, "casaco_D" if nome == "R" else "casaco_E", "forro", pesos_saia, "ouro_barra")
    # tabardo da frente com o sol do eclipse
    grade = []
    for v in np.linspace(0, 1, 10):
        linha = []
        for u in np.linspace(-1, 1, 9):
            hem = .375 + .10 * abs(u)
            y = 1.03 + (hem - 1.03) * v
            _, rz = raio_saia(max(y, .43))
            a = .070 + .045 * v
            linha.append((u * a, y, rz + .030 - .030 * u * u + .010 * v))
        grade.append(linha)
    pano("Tabardo", grade, .014, "tabardo", "forro", pesos_tunica, "ouro_barra", 1.5)
    # tiras claras dos lados do tabardo
    for s in (1, -1):
        grade = []
        for v in np.linspace(0, 1, 7):
            linha = []
            for u in np.linspace(-1, 1, 5):
                hem = .50 + .04 * abs(u)
                y = 1.02 + (hem - 1.02) * v
                rx, rz = raio_saia(max(y, .43))
                x = s * (.088 + .062 * v) + u * (.018 + .020 * v)
                linha.append((x, y, rz * math.sqrt(max(.1, 1 - (x / rx) ** 2)) + .010))
            grade.append(linha)
        pano("Tira", grade, .010, "tira", "tira", lambda p: {k: v for k, v in pesos_saia(p).items()}, "tira")


def pesos_capa(p):
    """Tres colunas x tres elos. O alto fica no peito."""
    ab = np.interp(p[1], E.CAPA_Y[::-1], (.24 * 1.84, .24 * 1.56, .24 * 1.28, .24))
    u = np.clip(p[0] / ab, -1, 1)
    col = {"L": max(0, -u), "C": 1 - abs(u), "R": max(0, u)}
    topo = suave(1.33, 1.42, p[1])
    a = suave(.98, 1.12, p[1])
    b = suave(.62, .80, p[1])
    nivel = (a, (1 - a) * b, (1 - a) * (1 - b))
    w = {"chest": topo}
    for c, x in col.items():
        for i in range(3):
            w["cape%s_%d" % (c, i + 1)] = x * nivel[i] * (1 - topo)
    return w


def linha_capa(u, y, larg_extra=0.0, recuo=0.0):
    z = np.interp(y, E.CAPA_Y[::-1], E.CAPA_Z[::-1])
    larg = np.interp(y, (.2, .72, 1.06, 1.40, 1.46), (.50, .42, .345, .275, .235)) + larg_extra
    dobra = np.interp(y, (.2, 1.0, 1.4), (.026, .014, .004)) * cos(u * pi * 4)
    # as beiradas abracam o corpo
    return (u * larg, y, z + recuo + .17 * abs(u) ** 2.3 * np.interp(y, (.2, 1.40), (.9, .75)) + dobra)


def capa():
    # manto de baixo: roxo vivo, barra em chamas
    us = np.linspace(-1, 1, 31)
    grade = []
    for v in np.linspace(0, 1, 10):
        linha = []
        for u in us:
            f = abs(((u * 2.5 + .5) % 1) - .5) * 2         # pontas de chama
            fundo = .185 + .060 * abs(u) ** 1.2
            hem = fundo + .20 * (1 - f) ** 1.5 * (.55 + .45 * abs(u))
            linha.append(linha_capa(u, 1.40 + (hem - 1.40) * v, .012, .018))
        grade.append(linha)
    pano("CapaBaixo", grade, .013, "capa_viva", "capa_viva_dentro", pesos_capa, "capa_viva", 1.1)
    # manto de cima: escuro, barra dourada em V e o sol nas costas
    grade = []
    for v in np.linspace(0, 1, 10):
        linha = []
        for u in np.linspace(-1, 1, 25):
            hem = .455 + .20 * abs(u) ** .9 if abs(u) < .62 else .455 + .20 * .62 ** .9 - .17 * suave(.62, 1, abs(u))
            linha.append(linha_capa(u * .93, 1.44 + (hem - 1.44) * v, .0, -.016))
        grade.append(linha)
    pano("CapaCima", grade, .015, "capa", "forro", pesos_capa, "ouro_barra", 1.3)


# ------------------------------------------------------------------ mantelete e gola de pele
def pesos_mantelete(p):
    s = "R" if p[0] > 0 else "L"
    braco = suave(.17, .40, abs(p[0])) * .80
    clav = suave(.08, .22, abs(p[0])) * (1 - braco) * .55
    return {"upper_arm." + s: braco, "clavicula." + s: clav, "chest": 1 - braco - clav}


def mantelete():
    for camada, (y1, k, tinta) in enumerate(((1.175, 1.06, "mantelete_baixo"), (1.262, 1.0, "mantelete"))):
        grade = []
        for v in np.linspace(0, 1, 6):
            linha = []
            for u in np.linspace(0, 1, 25):
                g = math.radians(40 + 280 * u)
                lado = abs(sen(g))
                # perfil: sai do pescoco, passa por cima do ombro e cai
                rx = np.interp(v, (0, .3, .6, 1), (.10, .225, .325, .385 * k))
                rz = np.interp(v, (0, .3, .6, 1), (.085, .140, .185, .222 * k))
                ponta = 1 - abs(((u * 4 + .5) % 1) - .5) * 2
                yb = y1 + .055 * ponta - .045 * lado
                y = np.interp(v, (0, .3, .6, 1), (1.495, 1.480 - .012 * (1 - lado), 1.405 - .03 * (1 - lado), yb))
                linha.append((sen(g) * rx, y + .008 * (1 - camada) * -1, cos(g) * rz - .006))
            grade.append(linha)
        pano("Mantelete%d" % camada, [r[::-1] for r in grade], .015, tinta, "forro", pesos_mantelete, "ouro_barra", 1.1)


def mecha(nome, pontos, larg, grossa, tinta, pesos, n=6, m=6, perfil=None, ref=(0, 1, 0), dens=1.0):
    c = curva(pontos, m)
    t = np.linspace(0, 1, m)
    pr = perfil(t) if perfil else np.interp(t, (0, .3, .7, 1), (.72, 1, .66, .05))
    return tubo(nome, ao_longo(c, pr * larg, n, grossa / larg, ref), tinta, pesos, sub=0, densidade=dens)


def pele_ombros():
    # rolo base
    pts = []
    for g in np.linspace(24, 336, 21):
        a = math.radians(g)
        pts.append((sen(a) * .205, 1.492 + .012 * abs(sen(a)) - .020 * max(0, cos(a)), cos(a) * .142 - .010))
    pts = np.array(pts)
    tubo("PeleBase", ao_longo(pts, np.interp(np.arange(21), (0, 3, 17, 20), (.045, .078, .078, .045)), 8), "pele_bicho", "chest", sub=0)
    k = 0
    for fila, (r0, y0, comp, larg, n) in enumerate(((.262, 1.462, .185, .070, 15), (.215, 1.528, .180, .068, 14), (.150, 1.552, .140, .056, 11))):
        for g in np.linspace(26, 334, n) + (0 if fila % 2 else 0):
            a = math.radians(g)
            d = np.array((sen(a) * 1.12, 0, cos(a) * .78))
            var = .78 + .44 * ((k * 37) % 10) / 10
            k += 1
            b = np.array((0, y0 - .020 * max(0, cos(a)), -.012)) + d * r0 * .92
            lado = np.array((cos(a), 0, -sen(a))) * (.055 * (((k * 13) % 7) / 3 - 1))
            queda = (.035, .012, -.020)[fila]
            pt = [b - d * .05, b + d * comp * .42 * var + np.array((0, .022 - queda * .4, 0)),
                  b + d * comp * .95 * var + np.array((0, -.012 - queda * 1.6, 0)) + lado]
            mecha("Tufo", pt, larg * var, larg * .60, "pele_bicho", "chest", 5, 5,
                  lambda t: np.interp(t, (0, .30, .62, 1), (.8, 1, .62, .03)))


# ------------------------------------------------------------------ bracos e maos
def bracos():
    for l, s in (("R", 1), ("L", -1)):
        om, cot = E.R["upper_arm." + l][:2]
        pul = E.R["forearm." + l][1]
        d1, d2 = cot - om, pul - cot
        def pb(p, l=l, cot=cot, d1=d1, d2=d2):
            m = d1 / np.linalg.norm(d1) + d2 / np.linalg.norm(d2)
            t = suave(-.065, .065, (p - cot) @ m / np.linalg.norm(m))
            return {"upper_arm." + l: 1 - t, "forearm." + l: t}
        eixo = np.array([om - d1 * .12, om + d1 * .25, om + d1 * .62, cot - d1 * .06, cot + d2 * .16, cot + d2 * .45])
        tubo("Manga" + l, ao_longo(eixo, (.070, .083, .076, .070, .066, .058), 10, ref=(0, 0, 1)), "jaqueta", pb)
        # punho largo de sino, com forro por dentro
        dd = d2 / np.linalg.norm(d2)
        a, b = base_de(dd, (0, 0, 1))
        grade = []
        for v, t, r in ((0, .30, .060), (.33, .52, .074), (.66, .76, .094), (1, 1.00, .118)):
            grade.append([tuple(cot + d2 * t + (dd * -.030 * cos(w) if v == 1 else 0) + (a * cos(w) + b * sen(w)) * r)
                          for w in np.linspace(0, 2 * pi, 15)])
        pano("Sino" + l, [r[::-1] for r in grade], -.013, "punho", "forro", "forearm." + l, "ouro_barra", 1.2,
             eixo=[cot + d2 * t for t in (.30, .52, .76, 1.0)])
        tubo("Bracadeira" + l, ao_longo(np.array([cot + d2 * t for t in (.27, .30, .37, .40)]), (.060, .073, .075, .062), 12, ref=(0, 0, 1)),
             "ouro", "forearm." + l, sub=0)
        mao(l, s)


def mao(l, s):
    p, d, w, n = E.MAO[l]
    e = E.ESC_MAO
    tinta = "mao" if l == "L" else "luva"
    def P(a, b, c):
        return tuple(p + (d * a + w * b + n * c) * e)
    secoes = []
    for a, lb, gr, cn, cb in ((-.050, .027, .024, 0, 0), (-.005, .029, .023, 0, 0), (.030, .043, .026, .001, .003),
                              (.066, .050, .024, .000, .002), (.098, .048, .018, -.002, 0)):
        an = []
        for i in range(10):
            t = 2 * pi * i / 10 + pi / 2
            cx, sx = cos(t), sen(t)
            an.append(P(a, cb + lb * math.copysign(abs(cx) ** .75, cx), cn + gr * math.copysign(abs(sx) ** .75, sx)))
        secoes.append(an)
    def pm(q):
        t = suave(-.030, .000, (q - p) @ d)
        return {"hand." + l: t, "forearm." + l: 1 - t}
    tubo("Palma" + l, secoes, tinta, pm, densidade=1.3)
    for nome, r in (("indicador", .0150), ("medio", .0158), ("anelar", .0150), ("minimo", .0135)):
        a, b, _ = E.R["dedo_%s_1.%s" % (nome, l)]
        c = E.R["dedo_%s_2.%s" % (nome, l)][1]
        dd = (c - a) / np.linalg.norm(c - a)
        r *= e
        def pd(q, a=a, b=b, dd=dd, nome=nome):
            k = suave(-.010, .006, (q - a) @ dd)
            t = suave(-.013, .013, (q - b) @ dd)
            return {"hand." + l: 1 - k, "dedo_%s_1.%s" % (nome, l): k * (1 - t), "dedo_%s_2.%s" % (nome, l): k * t}
        pts = [a - dd * .014, a + dd * .012, b - dd * .012, b, b + dd * .012, c - dd * .012, c]
        tubo("Dedo" + l, ao_longo(np.array(pts), np.array((.9, 1, .96, 1.0, .95, .86, .45)) * r, 7, ref=tuple(w)), tinta, pd, sub=0, densidade=1.2)
    a, b, _ = E.R["polegar_1." + l]
    c = E.R["polegar_2." + l][1]
    dd = (c - a) / np.linalg.norm(c - a)
    def pt(q):
        k = suave(-.012, .008, (q - a) @ dd)
        t = suave(-.013, .013, (q - b) @ dd)
        return {"hand." + l: 1 - k, "polegar_1." + l: k * (1 - t), "polegar_2." + l: k * t}
    tubo("Polegar" + l, ao_longo(np.array([a - dd * .022, a, b - dd * .01, b + dd * .01, c - dd * .012, c]),
                                 np.array((1.0, 1.15, 1.0, 1.0, .88, .45)) * .0168 * e, 7, ref=tuple(w)), tinta, pt, sub=0, densidade=1.2)


# ------------------------------------------------------------------ cabeca
def cabeca():
    h = "head"
    ys = [(1.540, .026, .092, -.045, 0), (1.556, .052, .108, .010, 0), (1.585, .083, .112, .055, 0), (1.620, .101, .116, .092, 0),
          (1.665, .112, .116, .116, 0), (1.705, .116, .114, .124, 0), (1.750, .118, .118, .128, 0), (1.805, .110, .106, .124, 0),
          (1.850, .080, .074, .096, 0), (1.872, .040, .036, .050, 0)]
    aneis = []
    for y, a, f, t, _ in ys:
        zc = (f - t) / 2
        aneis.append(anel(0, y, zc, a, f - zc, t + zc, 16, .92))
    tubo("Rosto", aneis, "rosto", h, densidade=2.6)
    tubo("Nariz", [[(.0, 1.688, .112)] * 4] + [[(-a, y, .106), (0, y + .004, z), (a, y, .106), (0, y - .006, .108)]
                                              for y, a, z in ((1.665, .010, .124), (1.640, .017, .142), (1.628, .013, .124))], "nariz", h, sub=0)
    for s in (1, -1):
        esfera("Orelha", (s * .118, 1.665, -.012), .026, "rosto_lado", h, 8, 6, escala=(.55, 1.35, .9))
    # cabelo: calota + mechas grandes
    cal = []
    for y, a, f, t in ((1.640, .112, -.02, .128), (1.700, .130, .02, .142), (1.760, .137, .075, .148), (1.815, .131, .112, .140),
                       (1.862, .104, .092, .112), (1.892, .056, .048, .062)):
        zc = (f - t) / 2
        cal.append(anel(0, y, zc, a, f - zc, t + zc, 14))
    tubo("Calota", cal, "cabelo", h)
    def pc(b):
        def f(p):
            t = 1 - suave(1.66, 1.78, p[1])
            return {b: t * .85, "head": 1 - t * .85}
        return f
    # nuca em duas fiadas de mechas longas, cada uma com o seu desvio
    for fila, (y0, r, q, larg, gs) in enumerate(((1.838, .092, .215, .070, (-80, -40, -6, 34, 76)),
                                                 (1.745, .126, .200, .064, (-104, -72, -40, -10, 22, 54, 84, 108)))):
        for i, g in enumerate(gs):
            a = math.radians(180 + g)
            d = np.array((sen(a), 0, cos(a)))
            lado = np.array((-cos(a), 0, sen(a)))
            v = ((i * 7 + fila * 3) % 5) / 5
            vira = lado * (.050 * (v - .4) * (1 if i % 2 else -1))
            b = np.array((0, y0, -.008)) + d * r
            pt = [b - d * .02 + (0, .02, 0), b + d * .026 + (0, -q * .42, 0), b + d * (.040 + .045 * v) + vira + (0, -q * (.78 + .34 * v), 0)]
            mecha("MechaN", pt, larg, .030, "cabelo", pc("hairB_1"), 6, 6, ref=tuple(d),
                  perfil=lambda t: np.interp(t, (0, .30, .65, 1), (.75, 1, .72, .03)))
    # laterais
    for s in (1, -1):
        b = "hairR_1" if s > 0 else "hairL_1"
        for z, y0, q, x1 in ((.070, 1.80, .190, .026), (.030, 1.80, .205, .046), (-.020, 1.79, .185, .060)):
            mecha("MechaL", [(s * .100, y0, z), (s * (.132 + x1 * .4), y0 - q * .45, z + .008), (s * (.112 + x1), y0 - q, z + .012)],
                  .048, .026, "cabelo", pc(b), 6, 6, ref=(s, 0, 0))
    # franja assimetrica: cai para o lado do orbe, deixa os olhos livres
    for x0, x1, y1, z1, larg in ((.045, .112, 1.700, .092, .046), (.020, .062, 1.722, .136, .044), (-.004, .012, 1.700, .150, .042),
                                 (-.024, -.038, 1.722, .146, .042), (-.044, -.088, 1.704, .124, .046), (-.062, -.122, 1.690, .078, .042)):
        mecha("Franja", [(x0 * .8, 1.872, .040), (x0 + (x1 - x0) * .5, 1.828, .126 - abs(x1) * .25), (x1, y1, z1)], larg, .024, "cabelo", h, 6, 6, ref=(0, .3, 1))
    # topete
    mecha("Topete", [(.0, 1.875, -.02), (.030, 1.935, .012), (.082, 1.932, .060)], .030, .016, "cabelo", h, 6, 6, ref=(0, 0, 1))
    mecha("Topete", [(-.02, 1.875, -.02), (-.052, 1.925, -.012), (-.095, 1.905, .015)], .032, .018, "cabelo", h, 6, 6, ref=(0, 0, 1))
    for g in (-150, -90, -30, 35, 95, 150):
        a = math.radians(g)
        mecha("Coroa", [(sen(a) * .02, 1.885, cos(a) * .02 - .015), (sen(a) * .085, 1.882, cos(a) * .080 - .015), (sen(a) * .142, 1.822, cos(a) * .128 - .012)],
              .058, .024, "cabelo", h, 6, 5, ref=(0, 1, 0))
    chifres()


def chifres():
    for s in (1, -1):
        pts = curva([(s * .078, 1.800, .030), (s * .165, 1.812, .010), (s * .262, 1.842, -.022), (s * .325, 1.912, -.040),
                     (s * .322, 1.985, -.026), (s * .312, 2.025, .000), (s * .330, 2.055, .026)], 18)
        t = np.linspace(0, 1, 18)
        r = np.interp(t, (0, .12, .35, .65, .88, 1), (.050, .055, .049, .036, .018, .003))
        r = r * (1 + .075 * np.cos(t * 2 * pi * 7))
        tubo("Chifre", ao_longo(pts, r, 9, ref=(0, 0, 1)), "chifre", "head", sub=0, densidade=1.5)
        for k, a, b in ((1, 1.24, .012), (4, 1.18, .010)):
            c = pts[k - 1:k + 2]
            tubo("AnelChifre", ao_longo(np.array([c[0] * .5 + c[1] * .5, c[1] * .8 + c[0] * .2, c[1] * .8 + c[2] * .2, c[1] * .5 + c[2] * .5]),
                                        np.array((.96, a, a, .96)) * r[k], 9, ref=(0, 0, 1)), "ouro", "head", sub=0)


def gemas():
    ch = "chest"
    losango("BrocheMoldura", (0, 1.360, .176), (0, .12, 1), .082, .098, .030, "ouro", ch)
    losango("BrocheGema", (0, 1.361, .200), (0, .12, 1), .052, .066, .032, "gema", ch, luz=True)
    for s in (1, -1):
        losango("BrocheLado", (s * .162, 1.395, .158), (s * .45, .25, 1), .050, .062, .022, "ouro", ch)
        losango("GemaLado", (s * .168, 1.397, .175), (s * .45, .25, 1), .030, .040, .022, "gema", ch, luz=True)
        c = curva([(s * .060, 1.350, .186), (s * .110, 1.342, .190), (s * .150, 1.375, .172)], 7)
        tubo("Cordao", ao_longo(c, [.011] * 7, 6), "ouro", ch, sub=0)


# ------------------------------------------------------------------ cetro do eclipse
def cetro():
    _, d, w, n = E.MAO["L"]
    c = E.CENTRO_ORBE
    # plano do crescente: largura da mao (w) x normal da palma (n). fi = 0 e o ponto na palma.
    def no(fi, r):
        return c - n * r * cos(fi) - w * r * sen(fi)
    fis = np.radians(np.linspace(-98, 208, 35))
    g = np.degrees(fis)
    r = np.interp(g, (-98, -60, -28, 0, 28, 70, 115, 165, 208), (.006, .017, E.BARRA_R, E.BARRA_R, E.BARRA_R, .044, .054, .034, .004))
    centro = np.array([no(f, E.RC + (x - E.BARRA_R) * .55) for f, x in zip(fis, r)])
    aneis = []
    for f, x, q in zip(fis, r, centro):
        rad = -n * cos(f) - w * sen(f)
        # seccao em losango macio, mais larga no plano do crescente
        e2 = np.interp(x, (E.BARRA_R, .054), (1.0, .55))
        aneis.append([tuple(q + rad * x * cos(k) + d * x * e2 * sen(k)) for k in np.arange(8) * pi / 4])
    tubo("Crescente", aneis, "ouro_cetro", "cetro", sub=0, densidade=1.4)
    # tira de couro onde a mao fecha
    fi2 = np.radians(np.linspace(-19, 19, 9))
    tubo("Empunhadura", [[tuple(no(f, E.RC) + (-n * cos(f) - w * sen(f)) * E.BARRA_R * k * cos(t) + d * E.BARRA_R * k * sen(t))
                          for t in np.arange(8) * pi / 4] for f, k in zip(fi2, (1.0, 1.16, 1.16, 1.16, 1.16, 1.16, 1.16, 1.16, 1.0))], "couro", "cetro", sub=0)
    # estrelas de quatro pontas: topo e lados, como no sheet
    for fi, comp, r0 in ((180, .150, .205), (92, .165, .250), (-92, .150, .215)):
        f = math.radians(fi)
        rad = -n * cos(f) - w * sen(f)
        tg = n * sen(f) - w * cos(f)
        o = c + rad * r0
        pts = [o + rad * comp, o + tg * .040, o - rad * comp * .42, o - tg * .040, o + d * .026, o - d * .026]
        faces = []
        for i in range(4):
            faces += [(i, (i + 1) % 4, 4), ((i + 1) % 4, i, 5)]
        ob = criar("Estrela", [tuple(p) for p in pts], faces, [[(0, 0), (1, 0), (.5, 1)]] * 8, ["ouro"] * 8, "cetro", 0,
                   [(i, (i + 1) % 4) for i in range(4)] + [(0, 4), (0, 5)])
        ob.data.polygons.foreach_set("use_smooth", [False] * 8)
    # garras que seguram o orbe no crescente
    for fi in (32, -32, 150):
        f = math.radians(fi)
        tubo("Garra", ao_longo(np.array([no(f, E.RC), no(f * .96, (E.RC + E.ORBE_R) / 2), no(f * .90, E.ORBE_R - .006)]), (.016, .013, .006), 6),
             "ouro", "cetro", sub=0)
    esfera("Orbe", c, E.ORBE_R, "orbe", "orbe", 20, 13)
    # coroa do eclipse: linguas curtas em volta, no plano do crescente
    for i in range(11):
        f = 2 * pi * i / 11 + .2
        rad = -n * cos(f) - w * sen(f)
        tg = n * sen(f) - w * cos(f)
        k = .030 + .016 * (i % 3)
        o = c + rad * (E.ORBE_R - .012)
        ob = mecha("Chama", [o, o + rad * k * .6 + tg * .006, o + rad * k + tg * .020], .026, .016, "chama", "orbe", 5, 4,
                   lambda t: np.interp(t, (0, .5, 1), (1, .7, .05)))
        ob["luz"] = True
    # anel de saturno
    ax = (w * .97 + n * .24)
    ax /= np.linalg.norm(ax)
    ay = np.cross(ax, n * .97 - w * .24)
    ay /= np.linalg.norm(ay)
    pts = [c + (ax * cos(t) + ay * sen(t)) * .176 for t in np.linspace(0, 2 * pi, 29)]
    tubo("AnelOrbe", ao_longo(np.array(pts), [.0085] * 29, 5, ref=tuple(n)), "anel", "orbe", tampas=False, sub=0, luz=True)


def tudo():
    for f in (tronco, pernas, saia, capa, mantelete, pele_ombros, bracos, cabeca, gemas, cetro):
        f()
    return PECAS
