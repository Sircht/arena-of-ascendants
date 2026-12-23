"""Corpo da Vorana, peça por peça, lido da folha "Vorana, Faísca Errante" (turnaround e splash).
Medidas em metros do jogo. As formas de base (tubo, placa, pano) são as mesmas da Vesper: ferramentas/vesper/malha.py.
Onde mudar a proporção: JUNTAS (esqueleto) e os números de cada peça em montar().
Lado do fogo = +X (".R" no repositório): perna escura com chama, frasco grande, cauda do quadril e mão de tiro."""
import numpy as np
from malha import v3, unit, loft, membro, tubo, bulbo, painel, pano, espelhar

NOME = "Vorana"
MALHAS = ("Vorana_Corpo", "Vorana_Frascos")

JUNTAS = {
    "Root": (None, (0, 0, 0)),
    "hips": ("Root", (0, 1.04, 0)),
    "spine": ("hips", (0, 1.17, 0)),
    "chest": ("spine", (0, 1.31, 0)),
    "head": ("chest", (0, 1.575, -.005)),
    "upper_arm.R": ("chest", (.185, 1.445, -.01)),
    "forearm.R": ("upper_arm.R", (.300, 1.215, -.02)),
    "hand.R": ("forearm.R", (.405, .995, .0)),
    "thigh.R": ("hips", (.105, .985, 0)),
    "shin.R": ("thigh.R", (.165, .575, .012)),
    "foot.R": ("shin.R", (.190, .140, -.02)),
}
# mão: f = para onde os dedos apontam, r = lado do indicador, n = para onde a palma olha (tudo no descanso)
H0 = v3(*JUNTAS["hand.R"][1])
F0 = unit(H0 - v3(*JUNTAS["forearm.R"][1]))
F0 = unit(F0 - v3(0, 0, 1) * F0[2])
R0 = v3(0, 0, 1)
N0 = np.cross(R0, F0)
N0 = N0 if N0[0] < 0 else -N0
S = 1.22                                                    # mão um pouco maior que a real: o gesto precisa ler de cima
mao = lambda f, r, n: H0 + (F0 * f + R0 * r + N0 * n) * S
# dedo: (raiz f, raiz r), falanges, raio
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

# correntes de pano e cabelo: nome -> (osso pai, pontos em repouso). Viram ossos nome_1, nome_2...
CABECA = 1.10
CORRENTES = {
    "hair": ("head", [(.015, 1.905, -.115), (.055, 2.025, -.215), (.125, 1.995, -.345), (.180, 1.840, -.435), (.205, 1.650, -.460)]),
    "cape_c": ("chest", [(0, 1.500, -.130), (0, 1.350, -.205), (0, 1.170, -.245)]),
    "cape_r": ("chest", [(.150, 1.490, -.060), (.245, 1.410, -.090), (.275, 1.320, -.105)]),
    "cape_l": ("chest", [(-.150, 1.490, -.060), (-.245, 1.410, -.090), (-.275, 1.320, -.105)]),
    "skirt_r": ("hips", [(.150, 1.110, -.075), (.205, .960, -.165), (.235, .800, -.235), (.250, .650, -.280)]),
}
CORRENTES_MOLDE = dict(CORRENTES)                          # onde as peças são desenhadas, antes de crescer a cabeça
CORRENTES["hair"] = ("head", [tuple(v3(0, 1.60, 0) + (v3(*q) - v3(0, 1.60, 0)) * CABECA) for q in CORRENTES["hair"][1]])
for _n, (_pai, _pts) in CORRENTES.items():
    for _i, _q in enumerate(_pts[:-1]):
        JUNTAS["%s_%d" % (_n, _i + 1)] = (_pai if _i == 0 else "%s_%d" % (_n, _i), _q)

OSSOS = list(JUNTAS)
J = {b: v3(*JUNTAS[b][1]) for b in OSSOS}
ARMA = ("frasco",)                                          # peças da segunda malha: os frascos de fogo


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


def perto(nome, p):
    """posição (0 a 1) do ponto mais perto na corrente."""
    P = np.array(CORRENTES_MOLDE[nome][1], float)
    m, res = 9e9, 0.0
    for i in range(len(P) - 1):
        d = P[i + 1] - P[i]
        k = np.clip((p - P[i]) @ d / (d @ d), 0, 1)
        q = np.linalg.norm(p - P[i] - d * k)
        if q < m:
            m, res = q, (i + k) / (len(P) - 1)
    return res


def suave(P, n):
    """curva macia (Catmull-Rom) por cima de poucos pontos."""
    P = np.array(P, float)
    P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    for t in np.linspace(0, len(P) - 3 - 1e-6, n):
        i, u = int(t), t - int(t)
        a, b, c, d = P[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    return np.array(out)


def raios(perfil, n):
    x = np.linspace(0, 1, len(perfil))
    return np.interp(np.linspace(0, 1, n), x, perfil)


def montar():
    P = []

    def add(p, par=False):
        P.append(p)
        if par:
            P.append(espelhar(p, troca_lado))
        return p
    X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
    hips, spine, chest, head = {"hips": 1}, {"spine": 1}, {"chest": 1}, {"head": 1}

    # ------------------------------------------------------------ tronco: barriga à mostra, top curto
    T = [(1.10, .128, .098, .0), (1.16, .112, .088, .002), (1.22, .108, .084, .006), (1.28, .122, .092, .006), (1.33, .138, .100, .004)]
    w = [hips, {"hips": .5, "spine": .5}, spine, {"spine": .6, "chest": .4}, chest]
    add(loft("barriga", [(v3(0, y, cz), X * rx, Z * rz) for y, rx, rz, cz in T], n_seg=16, mats="pele", pesos=w, expo=2.3))
    T = [(1.285, .131, .101, .006), (1.292, .143, .112, .008), (1.312, .146, .117, .010), (1.318, .141, .112, .010), (1.36, .152, .128, .016), (1.40, .156, .132, .014),
         (1.445, .150, .112, .002), (1.49, .118, .088, -.006), (1.53, .062, .060, -.008)]
    w = [{"spine": .55, "chest": .45}] * 4 + [chest] * 5
    add(loft("top", [(v3(0, y, cz), X * rx, Z * rz) for y, rx, rz, cz in T], n_seg=18, mats=["couro", "couro", "couro", "top", "top", "top", "top", "top"], pesos=w, expo=2.4))
    for s in (-1, 1):
        add(bulbo("busto%d" % s, (s * .064, 1.388, .098), (.066, .058, .054), n_seg=10, n_an=5, mats="top", pesos=chest))
    # V dourado com o cristal claro no meio
    for s in (-1, 1):
        add(tubo("vdourado%d" % s, [(s * .086, 1.432, .128), (s * .042, 1.396, .158), (0, 1.345, .150)], (.007, .011, .009), n_seg=5, mats="ouro", pesos=chest))
    add(loft("cristal", [(v3(0, 1.350 + y, .146), X * r, Z * r * .7) for y, r in ((0, .003), (.028, .019), (.066, .002))], n_seg=4, mats="cristal", pesos=chest))
    add(loft("pescoco", [(v3(0, y, z), X * r, Z * r) for y, r, z in ((1.50, .056, -.008), (1.54, .050, -.006), (1.562, .049, -.004), (1.566, .045, -.003), (1.64, .046, .004))], n_seg=10,
             mats=["top", "top", "top", "pele"], pesos=[chest, chest, {"chest": .6, "head": .4}, {"chest": .5, "head": .5}, head], expo=2))

    # bolero vinho aberto na frente, barra dourada
    nu, nv = 15, 4
    G = np.zeros((nu, nv, 3))
    for i, a in enumerate(np.linspace(42, 318, nu)):
        a = np.radians(a)
        for j, t in enumerate(np.linspace(0, 1, nv)):
            y = 1.470 - (.205 + .015 * np.cos(a)) * t
            G[i, j] = v3(np.sin(a) * (.158 + .022 * t), y, .004 + np.cos(a) * (.126 + .018 * t))
    add(pano("bolero", G[::-1], .012, ("vinho", "vinho_escuro"), lambda i, j: chest))
    beira = np.vstack([G[0], G[1:, -1], G[-1, ::-1][1:]])
    add(tubo("bolero_filete", beira, [.010] * len(beira), n_seg=5, mats="ouro", pesos=chest, cima=(0, .3, 1)))

    # ------------------------------------------------------------ cintos, quadril, frascos
    add(loft("quadril", [(v3(0, y, 0), X * rx, Z * rz) for y, rx, rz in ((.885, .070, .080), (.93, .140, .122), (1.00, .166, .134), (1.07, .158, .124), (1.13, .134, .104))], n_seg=16, mats="escuro",
             pesos=[hips] * 5, expo=2.4))
    add(loft("cinto", [(v3(0, y, .001), X * rx, Z * rz) for y, rx, rz in ((1.112, .130, .102), (1.112, .146, .116), (1.158, .136, .108), (1.158, .116, .090))], n_seg=18, mats="couro", pesos=hips, tampa=(False, False), expo=2.4))
    add(loft("fivela", [(v3(0, 1.135, z), X * .026 * q, Y * .024 * q, 5) for z, q in ((.108, .9), (.112, 1), (.122, 1), (.126, .7))], n_seg=8, mats="ouro", pesos=hips, fase=np.pi / 8))
    add(loft("cinto_largo", [(v3(0, y, .002), X * rx - Y * .040, Z * rz + Y * .014) for y, rx, rz in ((1.030, .162, .134), (1.030, .180, .150), (1.036, .183, .153), (1.076, .176, .146), (1.082, .172, .142), (1.082, .150, .122))],
             n_seg=18, mats=["couro_claro", "ouro", "couro_claro", "ouro", "couro_claro"], pesos=hips, tampa=(False, False), expo=2.4))
    for i, (x, z, y, g, l, r, tom) in enumerate(((.142, .118, 1.022, 16, .150, .034, 1), (-.158, .098, 1.060, -12, .100, .024, 0))):
        d = unit(v3(np.sin(np.radians(g)), -1, .18))
        a = unit(np.cross(d, Z))
        b = np.cross(d, a)
        c = v3(x, y + .035, z)
        wq = {"hips": .75, ("thigh.R" if x > 0 else "thigh.L"): .25}
        ring = lambda pares: [(c + d * l * t, a * r * q, b * r * q, 2) for t, q in pares]
        add(loft("frasco%d" % i, ring(((.10, .86), (.14, .88), (.86, .88), (.90, .86))), n_seg=10, mats="fogo", pesos=wq))
        add(loft("frasco%d_topo" % i, ring(((-.26, .30), (-.24, .46), (-.10, .46), (-.08, .72), (-.04, 1.12), (.12, 1.12), (.15, .90))), n_seg=10, mats=["couro", "couro", "ouro", "ouro", "ouro", "ouro"], pesos=wq))
        add(loft("frasco%d_base" % i, ring(((.83, .90), (.86, 1.14), (.98, 1.14), (1.04, .80), (1.06, .30))), n_seg=10, mats="ouro", pesos=wq))
        for k in range(3):
            q = np.radians(120 * k + 35)
            e = a * np.cos(q) + b * np.sin(q)
            add(tubo("frasco%d_haste%d" % (i, k), [c + d * l * t + e * r * 1.02 for t in (.08, .5, .90)], [.0055] * 3, n_seg=4, mats="ouro", pesos=wq))
    add(bulbo("bolsinha", (.060, 1.052, .146), (.034, .032, .022), n_seg=8, mats="couro_claro", pesos=hips))

    # placa pontuda de cada lado (painel vinho no lado claro, tira creme no lado do fogo) e cauda do quadril
    def lado_quadril(ang, meia, alto, comp, abre):
        def s(u, v, h):
            t = (1 - v) / 2
            a = np.radians(ang + u * meia * (1 - .25 * t))
            return v3(np.sin(a) * (.170 + abre * t + h), alto - comp * t, np.cos(a) * (.140 + abre * t + h))
        return s
    cont = [(-1, 1), (0, 1), (1, 1), (1, .1), (.9, -.35), (.15, -1.06), (-.75, -.45), (-1, 0)]
    add(painel("placa_L", cont, lado_quadril(-68, 34, 1.055, .30, .085), mats=("vinho", "ouro"), pesos={"hips": .45, "thigh.L": .55}, moldura=.20, relevo=.010, fundo=.010, forro="vinho_escuro"))
    add(painel("placa_R", [(-.8, 1), (0, 1), (.8, 1), (.9, .2), (.45, -.55), (0, -1.1), (-.45, -.5), (-.9, .2)], lado_quadril(24, 15, 1.045, .32, .075), mats=("creme", "ouro"), pesos={"hips": .45, "thigh.R": .55},
               moldura=.26, relevo=.010, fundo=.010, forro="escuro"))
    nu, nv = 9, 12
    G = np.zeros((nu, nv, 3))
    C = suave(CORRENTES["skirt_r"][1], nv)
    for j in range(nv):
        t = j / (nv - 1)
        larg = np.interp(t, (0, .25, .6, .85, 1), (.165, .160, .105, .045, .004))
        eixo = unit(v3(.62, .10 * (1 - t), .78))              # abraça o quadril: da lateral para as costas
        for i in range(nu):
            u = i / (nu - 1) * 2 - 1
            q = C[j] + eixo * larg * u
            q += unit(v3(.75, 0, -.65)) * (.030 * (1 - u * u) + .010 * np.sin(u * 5 + 1) * t)
            q[1] += .055 * u * (1 - t)                        # sobe na frente, onde prende no cinto
            G[i, j] = q
    add(pano("capa_cauda", G[::-1], .012, ("vinho_escuro", "cauda"), lambda i, j: {"hips": 1} if j == 0 else peso_corrente("skirt_r", j / (nv - 1))))
    for k, lin in enumerate((G[0], G[-1])):
        add(tubo("cauda_filete%d" % k, lin, raios((.010, .012, .010, .006), nv), n_seg=5, mats="ouro", pesos=[{"hips": 1} if j == 0 else peso_corrente("skirt_r", j / (nv - 1)) for j in range(nv)], cima=(1, .2, 0)))

    # ------------------------------------------------------------ pernas: calça-balão, canela, bota de sola grossa
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    fim = v3(.183, .385, .000)
    perfil = [(0, .108, .112, .000), (.12, .128, .132, .006), (.32, .146, .150, .016), (.55, .162, .166, .026), (.72, .168, .172, .030), (.85, .156, .160, .024), (.94, .124, .128, .012), (1, .082, .086, 0)]
    pesos = [{"hips": .75, "thigh.R": .25}, {"hips": .35, "thigh.R": .65}, {"thigh.R": 1}, {"thigh.R": .82, "shin.R": .18}, {"thigh.R": .5, "shin.R": .5}, {"thigh.R": .2, "shin.R": .8}, {"shin.R": 1}, {"shin.R": 1}]
    A = q + (0, .035, 0)
    for s, mat in ((1, "calca_escura"), (-1, "creme")):
        an = []
        for t, ra, rb, fora in perfil:
            c = A + (fim - A) * t + v3(fora, 0, .004)
            an.append((c * (s, 1, 1), X * ra, Z * rb))
        add(loft("calca_%s" % ("R" if s > 0 else "L"), an, n_seg=16, mats=mat, pesos=pesos if s > 0 else [{troca_lado(b): x for b, x in d.items()} for d in pesos], expo=2.25))
    add(loft("barra_calca", [(fim + v3(.001, y, 0), X * r, Z * r * 1.04) for y, r in ((.022, .080), (.022, .102), (.012, .106), (-.028, .098), (-.036, .092), (-.036, .060))], n_seg=12, mats="ouro", pesos={"shin.R": 1}, tampa=(False, False), expo=2.4), True)
    add(membro("canela", v3(.184, .39, .0), ft, [(0, .054, .058, 0, -.004), (.35, .053, .060, 0, -.010), (.75, .043, .047, 0, -.004), (1, .042, .045)], n_seg=10, mats="pele", pesos={"shin.R": 1}, expo=2.1), True)
    bx = ft[0] + .006
    add(loft("bota_cano", [(v3(bx, y, -.022 + z), X * r, Z * r * 1.12) for y, r, z in ((.085, .066, 0), (.150, .058, 0), (.196, .060, 0), (.196, .046, 0))], n_seg=12, mats="bota", pesos=[{"foot.R": 1}, {"foot.R": .8, "shin.R": .2}, {"foot.R": .5, "shin.R": .5}, {"foot.R": .5, "shin.R": .5}], expo=2.4, tampa=(False, True)), True)
    add(loft("bota_gola", [(v3(bx, y, -.024), X * r, Z * r * 1.12 - Y * .014) for y, r in ((.170, .060), (.168, .072), (.205, .082), (.228, .088), (.226, .078), (.196, .056))], n_seg=10, mats="ouro", pesos={"foot.R": .55, "shin.R": .45}, tampa=(False, False), expo=2.6), True)
    an = []
    for z, rx, h, ex in ((-.112, .044, .090, 2.8), (-.100, .060, .118, 3), (-.040, .066, .150, 2.8), (.030, .068, .148, 2.6), (.090, .074, .122, 2.7), (.150, .072, .098, 2.7), (.190, .052, .078, 2.4)):
        an.append((v3(bx, .030 + h / 2, ft[2] + z), X * rx, Y * h / 2, ex))
    add(loft("bota", an, n_seg=12, mats="bota", pesos={"foot.R": 1}, fase=np.pi / 12), True)
    an = []                                                  # sola grossa dourada com salto
    for z, rx, h in ((-.130, .040, .040), (-.120, .064, .056), (-.050, .070, .056), (-.044, .064, .040), (.020, .068, .040), (.030, .076, .054), (.110, .084, .056), (.180, .078, .058), (.222, .054, .056), (.238, .022, .044)):
        an.append((v3(bx, .058 - h / 2, ft[2] + z), X * rx, Y * h / 2, 4))
    add(loft("bota_sola", an, n_seg=12, mats="sola", pesos={"foot.R": 1}, fase=np.pi / 12), True)
    an = []                                                  # biqueira
    for z, rx, h in ((.128, .072, .094), (.134, .081, .104), (.165, .078, .096), (.198, .067, .080), (.228, .044, .062), (.240, .014, .036)):
        an.append((v3(bx, .022 + h / 2, ft[2] + z), X * rx, Y * h / 2, 2.6))
    add(loft("biqueira", an, n_seg=12, mats="ouro", pesos={"foot.R": 1}, fase=np.pi / 12), True)
    add(loft("bota_tira", [(v3(bx, .030 + h * .5, ft[2] + z), X * rx, Y * h * .5, 2.7) for z, rx, h in ((.030, .068, .146), (.034, .077, .160), (.062, .079, .148), (.066, .070, .132))], n_seg=12, mats="ouro", pesos={"foot.R": 1}, fase=np.pi / 12), True)

    # ------------------------------------------------------------ braços: ombro à mostra, manga-balão com punho largo
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    add(membro("ombro", ua + (-.045, .012, 0), fa, [(0, .046, .054), (.10, .057, .062), (.28, .056, .060), (.5, .048, .052), (.8, .042, .045)], n_seg=10, mats="pele",
               pesos=[{"chest": .7, "upper_arm.R": .3}, {"chest": .3, "upper_arm.R": .7}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": .8, "forearm.R": .2}], expo=2.1), True)
    u1, u2 = unit(fa - ua), unit(ha - fa)
    pontos = [ua + u1 * .070, ua + u1 * .074, ua + u1 * .110, ua + (fa - ua) * .66, fa + u1 * .002, fa + u2 * .060, fa + u2 * .118, fa + u2 * .160, fa + u2 * .186]
    R_ = [(.050, 0), (.071, 0), (.074, 0), (.078, .004), (.093, .010), (.112, .016), (.117, .014), (.100, .008), (.066, 0)]
    pw = [{"upper_arm.R": 1}] * 3 + [{"upper_arm.R": .85, "forearm.R": .15}, {"upper_arm.R": .45, "forearm.R": .55}, {"upper_arm.R": .1, "forearm.R": .9}] + [{"forearm.R": 1}] * 3
    an = []
    for i, (c, (r, cai)) in enumerate(zip(pontos, R_)):
        d = u1 if i < 4 else (unit(u1 + u2) if i == 4 else u2)
        a = unit(np.cross(Z, d))
        an.append((c + N0 * cai * -.3 + v3(0, -cai * .6, 0), a * r, np.cross(d, a) * r * 1.04))
    add(loft("manga", an, n_seg=14, mats=["ouro", "ouro"] + ["manga"] * 6, pesos=pw, expo=2.15), True)
    a = unit(np.cross(Z, u2))
    b = np.cross(u2, a)
    add(loft("punho", [(fa + u2 * t, a * r, b * r * 1.04) for t, r in ((.166, .066), (.164, .096), (.174, .101), (.204, .091), (.212, .084), (.210, .046))], n_seg=14, mats="ouro", pesos={"forearm.R": 1}, tampa=(False, False), expo=2.2), True)
    add(loft("pulso", [(fa + u2 * t, a * r, b * r) for t, r in ((.150, .036), (.215, .035), (.244, .036))], n_seg=10, mats="luva", pesos=[{"forearm.R": 1}, {"forearm.R": .7, "hand.R": .3}, {"hand.R": 1}], expo=2.1), True)
    # luva sem dedos: palma, bracelete, disco no dorso; dedos com a pele à mostra
    mp = lambda f, larg, esp, dn=0, dr=0: (mao(f, dr, dn), R0 * larg * S, N0 * esp * S, 2.8)
    add(loft("palma", [mp(-.010, .028, .026), mp(.012, .036, .028, .002), (mp(.050, .046, .028, .002, .001)), mp(.084, .048, .024, 0, -.001), mp(.102, .044, .017, 0, -.001)], n_seg=12, mats="luva", pesos=[{"forearm.R": .35, "hand.R": .65}] + [{"hand.R": 1}] * 4), True)
    add(loft("bracelete", [mp(-.022, .030, .028), mp(-.022, .040, .037), mp(.004, .041, .038), mp(.004, .032, .030)], n_seg=12, mats="ouro", pesos={"hand.R": .7, "forearm.R": .3}, tampa=(False, False)), True)
    add(loft("disco", [(mao(.050, .002, -.024 - h), F0 * r * S, R0 * r * S, 2) for h, r in ((0, .020), (.008, .020), (.011, .012))], n_seg=8, mats="ouro", pesos={"hand.R": 1}), True)
    for d, (f0, r0, l, ra) in DEDOS.items():
        ps = [f0 - .012, f0 + .010, f0 + l[0] * .55, f0 + l[0], f0 + l[0] + l[1] * .55, f0 + sum(l) - .004, f0 + sum(l) + .006]
        rr = [ra * 1.12, ra * 1.16, ra * 1.02, ra * 1.04, ra * .98, ra * .84, ra * .35]
        b1, b2 = d + "_1.R", d + "_2.R"
        w = [{"hand.R": .8, b1: .2}, {b1: 1}, {b1: 1}, {b1: .5, b2: .5}, {b2: 1}, {b2: 1}, {b2: 1}]
        add(loft("dedo_" + d, [(mao(x, r0, 0), R0 * r * S, N0 * r * S, 2.2) for x, r in zip(ps, rr)], n_seg=7, mats=["luva", "luva"] + ["pele_dedo"] * 4, pesos=w), True)
    p0, p1, p2 = POLEGAR
    d1, d2 = unit(p1 - p0), unit(p2 - p1)
    cur = [p0 - d1 * .012, p0 + d1 * .014, p1 - d1 * .012, p1 + d2 * .008, p2 - d2 * .010, p2 + d2 * .004]
    w = [{"hand.R": .7, "polegar_1.R": .3}, {"polegar_1.R": 1}, {"polegar_1.R": .9, "polegar_2.R": .1}, {"polegar_1.R": .3, "polegar_2.R": .7}, {"polegar_2.R": 1}, {"polegar_2.R": 1}]
    add(tubo("dedo_polegar", cur, [x * S for x in (.019, .019, .016, .0155, .0135, .006)], n_seg=7, cima=tuple(N0), mats=["luva", "luva", "pele_dedo", "pele_dedo", "pele_dedo"], pesos=w), True)

    # ------------------------------------------------------------ capelete vermelho: curto na frente, ponta nas costas
    nu, nv = 25, 6
    us = np.linspace(-1, 1, nu)
    G = np.zeros((nu, nv, 3))
    for i, u in enumerate(us):
        a = np.radians(148 * u)                              # 0 = costas
        s, c = np.sin(a), np.cos(a)
        topo = v3(s * .098, 1.525 + .010 * (1 - c), -.012 - c * .088)
        ombro = 1.408 - .02 * max(0, c)
        baixo = ombro - .235 * max(0, 1 - abs(u) / .42) ** .9 * (1 if abs(u) < .42 else 0)
        frente = max(0, -c)
        barra = v3(s * (.285 - .05 * frente), baixo + .012 * frente, -.012 - c * (.200 - .030 * frente))
        for j, t in enumerate(np.linspace(0, 1, nv)):
            q = topo + (barra - topo) * t
            q[1] = topo[1] + (barra[1] - topo[1]) * t ** 1.55
            q += unit(v3(s, .4, -c)) * (.028 * np.sin(np.pi * t) + .008 * np.sin(u * 13) * t)
            G[i, j] = q

    def pcape(i, j):
        t, u = j / (nv - 1), us[i]
        if t < .25:
            return {"chest": 1}
        lado = "cape_r" if u > 0 else "cape_l"
        k = np.clip(abs(u) / .40, 0, 1)
        o = {}
        for nome, fz in (("cape_c", 1 - k), (lado, k)):
            for b, x in peso_corrente(nome, t).items():
                o[b] = o.get(b, 0) + x * fz
        o["chest"] = max(0, 1 - (t - .25) / .5)
        return {b: x for b, x in o.items() if x > .01}
    add(pano("capa_ombro", G[::-1], .012, ("capa_dentro", "capa"), pcape))
    beira = np.vstack([G[0, 2:], G[1:, -1], G[-1, ::-1][1:4]])
    idx = [(0, j) for j in range(2, nv)] + [(i, nv - 1) for i in range(1, nu)] + [(nu - 1, j) for j in range(nv - 2, nv - 5, -1)]
    add(tubo("capa_filete", beira, [.0125] * len(beira), n_seg=5, mats="ouro", pesos=[pcape(*q) for q in idx], cima=(0, 1, .2)))
    # gola-cachecol: duas dobras grandes, aberta e caída na frente
    pg = [chest, chest, chest, {"chest": .85, "head": .15}, {"chest": .8, "head": .2}, {"chest": .85, "head": .15}]
    for i, (dy, k_, queda) in enumerate(((-.040, 1.08, .062), (.004, 1.0, .036))):
        an = [(v3(0, y + dy, cz), X * rx * k_, Z * rz * k_ - Y * queda * q_, 2.1) for y, rx, rz, cz, q_ in
              ((1.470, .100, .092, .000, .8), (1.480, .142, .126, .006, 1), (1.520, .160, .142, .008, 1), (1.568, .170, .150, .008, 1), (1.586, .158, .138, .006, .9), (1.540, .090, .082, .004, .6))]
        add(loft("gola%d" % i, an, n_seg=18, mats="gola", pesos=pg, tampa=(False, False)))

    # ------------------------------------------------------------ cabeça
    H = [(1.592, .024, .026, .082), (1.604, .044, .044, .070), (1.632, .070, .074, .042), (1.672, .091, .100, .020), (1.72, .102, .115, .008), (1.775, .105, .121, .000), (1.83, .100, .118, -.006), (1.875, .078, .094, -.010), (1.902, .036, .044, -.012)]
    add(loft("rosto", [(v3(0, y, cz), X * rx, Z * rz) for y, rx, rz, cz in H], n_seg=20, mats="rosto", pesos=head, expo=2.15, fase=np.pi / 2))
    add(loft("nariz", [(v3(0, y, z), X * r, Z * r * 1.1) for y, z, r in ((1.724, .118, .003), (1.700, .125, .008), (1.688, .126, .010), (1.681, .119, .004))], n_seg=6, mats="pele", pesos=head))
    add(bulbo("orelha", (.108, 1.715, -.008), (.014, .030, .020), n_seg=7, mats="pele", pesos=head), True)
    # cabelo: casco, franja repartida, mechas laterais, nuca
    cs = [(1.722, .112, .130, .086), (1.735, .122, .140, .090), (1.790, .124, .142, .066), (1.848, .114, .133, .036), (1.896, .088, .104, .014), (1.926, .044, .052, .004), (1.934, .012, .014, 0)]
    add(loft("cabelo", [(v3(0, y, -.012), X * rx, Z * rz + Y * til, 2.1) for y, rx, rz, til in cs], n_seg=18, mats="cabelo", pesos=head, tampa=(True, True)))
    mecha = lambda nome, pts, perfil, cima=(0, 0, 1), ach=(1.0, .55), n=8, pesos=head, par=False: add(tubo(nome, suave(pts, n), raios(perfil, n), n_seg=6, achata=ach, cima=cima, expo=2.0, mats="cabelo", pesos=pesos), par)
    mecha("franja_a", [(.012, 1.868, .112), (.052, 1.838, .138), (.100, 1.782, .122), (.140, 1.708, .086), (.176, 1.690, .064)], (.022, .042, .044, .030, .002))
    mecha("franja_b", [(.006, 1.870, .112), (-.040, 1.842, .140), (-.088, 1.790, .128), (-.128, 1.722, .094), (-.160, 1.716, .076)], (.022, .040, .042, .028, .002))
    mecha("franja_c", [(-.004, 1.862, .118), (-.022, 1.818, .140), (-.050, 1.768, .138), (-.066, 1.736, .128)], (.018, .026, .018, .002), n=6)
    mecha("lateral", [(.104, 1.800, .050), (.122, 1.735, .052), (.126, 1.660, .056), (.112, 1.590, .070)], (.026, .034, .026, .002), cima=(1, 0, 0), n=7, par=True)
    for i, x in enumerate((-.070, -.012, .056)):
        mecha("nuca%d" % i, [(x, 1.690, -.115), (x * 1.15, 1.640, -.128), (x * 1.5, 1.600, -.150)], (.030, .024, .002), n=5)
    # faixa vermelha, óculos de latão na testa
    add(loft("faixa", [(v3(0, y, -.012), X * rx, Z * rz + Y * .024, 2.1) for y, rx, rz in ((1.826, .112, .132), (1.826, .128, .148), (1.862, .122, .142), (1.862, .100, .118))], n_seg=20, mats="gola", pesos=head, tampa=(False, False)))
    add(loft("tira_oculos", [(v3(0, y, -.012), X * rx, Z * rz + Y * .026, 2.1) for y, rx, rz in ((1.836, .120, .140), (1.836, .1335, .1535), (1.856, .131, .151), (1.856, .110, .130))], n_seg=20, mats="couro_claro", pesos=head, tampa=(False, False)))
    dl = unit(v3(.20, .50, .85))
    al = unit(np.cross(Y, dl))
    bl = np.cross(dl, al)
    cl = v3(.056, 1.872, .124)
    add(loft("oculos", [(cl + dl * t, al * r * 1.12, bl * r, 2.2) for t, r in ((-.014, .040), (.004, .049), (.022, .050), (.030, .044), (.030, .035), (.022, .034))], n_seg=12, mats=["couro", "couro_claro", "ouro", "ouro", "ouro"], pesos=head, tampa=(True, False)), True)
    add(loft("lente", [(cl + dl * t, al * r * 1.12, bl * r, 2.2) for t, r in ((.018, .036), (.026, .034), (.032, .020))], n_seg=12, mats="lente", pesos=head), True)
    add(tubo("ponte", [(-.020, 1.882, .152), (0, 1.886, .156), (.020, 1.882, .152)], (.010, .012, .010), n_seg=6, mats="ouro", pesos=head))
    # laço vermelho e rabo de cavalo: volume maior que a cabeça, jogado para trás e para +X
    C = np.array(CORRENTES_MOLDE["hair"][1], float)
    d = unit(C[1] - C[0])
    a = unit(np.cross(d, X))
    b = np.cross(d, a)
    add(loft("laco", [(C[0] + d * t, a * r, b * r, 2.2) for t, r in ((-.030, .050), (-.020, .076), (.012, .083), (.040, .076), (.050, .056))], n_seg=14, mats="gola", pesos={"head": .6, "hair_1": .4}))
    curva = suave(C, 14)
    ph = lambda pts: [{"head": .4, "hair_1": .6} if perto("hair", q) < .03 else peso_corrente("hair", perto("hair", q)) for q in pts]
    add(tubo("rabo", curva, raios((.050, .112, .150, .162, .150, .112, .010), 14), n_seg=12, achata=(1.0, .82), cima=(1, 0, .2), mats="cabelo", pesos=ph(curva), expo=2.0))
    rng = np.random.default_rng(4)
    T_ = np.gradient(curva, axis=0)
    for i, (ang, ini, fimt, r, vira) in enumerate(((0, .10, .72, .088, .13), (60, .06, .92, .090, .11), (120, .10, .80, .088, .13), (180, .08, 1.0, .092, .10), (240, .12, .84, .088, .13),
                                                   (300, .06, .96, .090, .11), (30, .45, 1.06, .074, .12), (150, .45, 1.10, .076, .11), (270, .45, 1.04, .074, .13))):
        ts = np.linspace(ini, fimt, 5)
        pts = []
        for m, t in enumerate(ts):
            f = min(1, t) * 13
            c0 = np.array([np.interp(f, range(14), curva[:, x]) for x in range(3)])
            tg = unit([np.interp(f, range(14), T_[:, x]) for x in range(3)])
            c0 = c0 + tg * max(0, t - 1) * .7
            a = unit(np.cross(tg, v3(1, .1, .2)))
            b = np.cross(tg, a)
            g = np.radians(ang + 12 * m)
            rr = np.interp(t, (0, .17, .4, .6, .8, 1), (.026, .070, .104, .106, .090, .062))
            pts.append(c0 + (a * np.cos(g) + b * np.sin(g)) * (rr + (vira if m == 4 else .012 if m == 3 else 0)) + (tg * .05 + v3(0, .015, 0) if m == 4 else 0))
        n = 10
        cur = suave(pts, n)
        eixo = unit(np.cross(pts[2] - curva[int(ts[2] * 13)], pts[3] - pts[1]))
        add(tubo("mecha%d" % i, cur, raios((r * .5, r * .95, r * 1.05, r * .92, r * .52, .003), n), n_seg=7, achata=(.70, 1.0), cima=tuple(eixo), expo=2.0, mats="cabelo", pesos=ph(cur)))
    # tufo que sobe do laço, como na folha
    for i, (x, z, y) in enumerate(((-.075, -.105, 2.080), (-.030, -.150, 2.125))):
        pts = [(.010, 1.930, -.130), (x * .45, 2.010, -.135), (x, y, z)]
        cur = suave(pts, 7)
        add(tubo("tufo%d" % i, cur, raios((.046, .056, .044, .003), 7), n_seg=6, achata=(1, .7), expo=2.0, mats="cabelo", pesos={"head": .5, "hair_1": .5}))
    # cabeça 10% maior que a real: é por ela que se reconhece a heroína de cima
    o = v3(0, 1.60, 0)
    for p in P:
        for i, w in enumerate(p.W):
            if w.get("head", 0) + sum(x for b, x in w.items() if b.startswith("hair")) > .9:
                p.V[i] = o + (p.V[i] - o) * CABECA
    return P
