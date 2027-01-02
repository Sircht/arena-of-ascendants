"""Skin Grand Circus do Tekton: globo de cristal com o céu dentro no lugar da cabeça, casaca vermelha de cauda azul, dragonas,
guizo, calça listrada, sapato de bico enrolado, luvas brancas e três malabares no lugar dos obeliscos.
Mesmo esqueleto, mesmos clipes e mesmos tempos do normal. Só os malabares se movem de outro jeito: giram em roda atrás dele.
Gerar: python ferramentas/tekton/gerar.py --circo. Cores: PALETA de ferramentas/grand_circus/linha.py. Peças: montar()."""
import os
import sys
import numpy as np
from scipy import ndimage
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../grand_circus"))
import linha
import modelo
from linha import mistura, lapidar, listra, estrela4, PALETA
from malha import v3, unit, loft, membro, tubo, bulbo, painel, pano, espelhar
from modelo import J, CORRENTES, suave, raios, clonar, troca_lado, peso_corrente

X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
GLOBO, RAIO = v3(0, 1.868, .004), .236
MATS = list(PALETA)
PRIOR = {"globo": 1.5, "obe": 2.7, "casaca": 1.35, "colete": 1.2, "coxa": .95, "canela": .95, "cauda": 1.0, "saia": 1.0, "fita": .95, "gola": 1.0, "drag_franja": .5, "dedo": .75, "palma": .75, "quadril": .7, "sapato": 1.1, "pescoco": .4}


def preparar():
    """Chame antes de importar geometria, glb e animacao."""
    base = modelo.montar
    modelo.montar = lambda: montar(base())
    import poses
    normal = poses.resolver

    def resolver(p, erros):
        R, T = normal(p, erros)
        G = R["Root"]
        for i, b in enumerate(modelo.OBELISCOS):
            # roda de malabares atrás dos ombros: uma volta por ciclo (a1 vai de 0 a 360), cada um com a sua vez
            f = np.radians(p["a1"] + p["og"] + 120 * i)
            roda = G @ (v3(np.cos(f) * (.60 + p["ol"]) * p["oa"], 1.70 + .40 * np.sin(f) + p["os"], -.30 - p["ol"] * .5) + v3(p["hx"], p["hy"] * .8, p["hz"]))
            cai = np.clip(-p["o%d" % (i + 1)] * 1.2, 0, 1)                                                 # na morte caem onde os obeliscos caem
            T[b] = roda * (1 - cai) + T[b] * cai
            R[b] = G @ poses.rot((0, 0, 1), p["a1"] * 2 + p["og"] + 120 * i) @ poses.rot((1, 0, 0), -12)
        return R, T
    poses.resolver = resolver


def _peso(y):
    """osso do tronco pela altura"""
    for a, b, oa, ob in ((1.08, 1.17, "hips", "spine"), (1.24, 1.36, "spine", "chest")):
        if y < a:
            return {oa: 1}
        if y < b:
            k = (y - a) / (b - a)
            return {oa: 1 - k, ob: k}
    return {"chest": 1}


TRONCO = ((1.03, .158, .124, 0), (1.08, .150, .116, 0), (1.14, .134, .104, .001), (1.20, .129, .101, .002), (1.28, .144, .112, .003), (1.37, .174, .130, .005), (1.45, .190, .133, .004), (1.51, .172, .118, -.002), (1.548, .110, .086, -.007), (1.566, .078, .070, -.008))


def corpo(y, folga=0.0):
    t = np.array(TRONCO)
    return tuple(np.interp(y, t[:, 0], t[:, k]) + (folga if k < 3 else 0) for k in (1, 2, 3))


def montar(base):
    P = [p for p in base if p.nome.startswith(("palma", "dedo_", "pulso"))]
    for p in P:
        p.M = ["branco"] * len(p.M)

    def add(p, par=False):
        P.append(p)
        if par:
            P.append(espelhar(p, troca_lado))
        return p
    hips, chest, head = {"hips": 1}, {"chest": 1}, {"head": 1}

    # ------------------------------------------------------------ globo e pescoço
    an = []
    for k in range(13):
        t = -np.cos(np.pi * (.012 + .976 * k / 12))
        q = np.sqrt(1 - t * t)
        an.append((GLOBO + Y * RAIO * t, X * RAIO * q, Z * RAIO * q, 2))
    add(loft("globo", an, n_seg=22, mats="globo", pesos=head, fase=-np.pi / 2))
    add(loft("pescoco", [(v3(0, y, -.006), X * r, Z * r, 2) for y, r in ((1.535, .068), (1.60, .060), (1.625, .088), (1.660, .104), (1.668, .060))], n_seg=12, mats=["anil", "ouro", "ouro", "ouro_escuro"], pesos=[chest, {"chest": .5, "head": .5}, head, head, head]))

    # ------------------------------------------------------------ colete, camisa e casaca aberta na frente
    add(loft("colete", [(v3(0, y, corpo(y)[2]), X * corpo(y, -.013)[0], Z * corpo(y, -.013)[1], 2.3) for y in (1.05, 1.12, 1.20, 1.28, 1.36, 1.44, 1.50, 1.545, 1.56)], n_seg=18, mats="anil", pesos=[_peso(y) for y in (1.05, 1.12, 1.20, 1.28, 1.36, 1.44, 1.50, 1.545, 1.56)], fase=np.pi / 2))
    nu, nv = 25, 11
    ys = np.linspace(1.045, 1.562, nv)
    abre = np.interp(ys, (1.04, 1.13, 1.22, 1.32, 1.45, 1.56), (36, 21, 13, 19, 30, 46))
    G = np.zeros((nu, nv, 3))
    for j, y in enumerate(ys):
        rx, rz, cz = corpo(y, .006)
        for i, g in enumerate(np.linspace(abre[j], 360 - abre[j], nu)):
            a = np.radians(g)
            s, c = np.sin(a), np.cos(a)
            bico = max(0, c) ** 2 * .040 * (1 - j / (nv - 1)) ** 2
            G[i, j] = v3(np.sign(s) * abs(s) ** .87 * rx, y - bico, cz + np.sign(c) * abs(c) ** .87 * rz)
    w = lambda i, j: _peso(ys[j])
    p = pano("casaca", G, .014, ("vermelho", "azul"), w)
    if np.cross(p.V[p.F[0][1]] - p.V[p.F[0][0]], p.V[p.F[0][2]] - p.V[p.F[0][0]]) @ (p.V[p.F[0][0]] * (1, 0, 1)) < 0:
        G = G[::-1]
        p = pano("casaca", G, .014, ("vermelho", "azul"), w)
    add(p)
    for k in (0, nu - 1):                                                                                     # lapela e barra de ouro
        add(tubo("casaca_fio%d" % k, G[k] + Z * .003, np.interp(ys, (1.04, 1.25, 1.42, 1.56), (.011, .010, .017, .012)), n_seg=5, mats="ouro", pesos=[w(0, j) for j in range(nv)], cima=(0, 0, 1)))
    add(tubo("casaca_barra", G[:, 0], [.010] * nu, n_seg=5, mats="ouro", pesos=hips, cima=(0, 1, .1)))
    for k, y in enumerate((1.185, 1.245)):                                                                      # fechos que cruzam a abertura
        rx, rz, cz = corpo(y)
        add(tubo("fecho%d" % k, [(x, y - .010 * np.cos(x * 22), cz + rz * np.sqrt(max(0, 1 - (x / rx) ** 2)) + .014) for x in (-.060, -.032, 0, .032, .060)], (.010, .008, .008, .008, .010), n_seg=5, mats="ouro", pesos=_peso(y), cima=(0, 0, 1)))
        for s in (-1, 1):
            add(bulbo("fecho_bola%d%d" % (k, s), (s * .064, y, cz + rz * .88 + .010), (.018, .018, .014), 7, 3, mats="ouro", pesos=_peso(y)))
    for y in (1.125, 1.315, 1.365, 1.415):
        add(bulbo("botao%d" % (y * 1000), (0, y, corpo(y)[2] + corpo(y, -.013)[1] + .004), (.012, .012, .008), 6, 2, mats="ouro", pesos=_peso(y)))
    for s in (-1, 1):                                                                                         # colete termina em dois bicos de ouro
        def bicol(u, v, h, s=s):
            return v3(s * .043 + u * .040, 1.045 + v * .052, .121 + h - abs(u) * .006)
        add(painel("colete_bico%d" % s, [(-1, .9), (0, .9), (1, .9), (1, -.1), (0, -1.1), (-1, -.1)], bicol, mats=("ouro", "ouro"), pesos=hips, moldura=.2, relevo=.006, fundo=.008, pico=.006))
    # medalhão no laço de ouro
    add(tubo("cordao", suave([(-.062, 1.560, .062), (-.040, 1.510, .112), (0, 1.478, .130), (.040, 1.510, .112), (.062, 1.560, .062)], 9), [.0065] * 9, n_seg=4, mats="ouro", pesos=chest))
    add(bulbo("medalhao", (0, 1.458, .134), (.026, .030, .012), 10, 4, mats="ouro", pesos=chest))

    # gola branca alta, aberta, com duas pontas para fora
    nu2, nv2 = 19, 4
    G = np.zeros((nu2, nv2, 3))
    for i, a in enumerate(np.linspace(-154, 154, nu2)):
        g, k = np.radians(180 + a), abs(a) / 154
        for j, t in enumerate(np.linspace(0, 1, nv2)):
            r = .088 + t ** 1.2 * (.088 + .075 * np.exp(-((k - .88) / .13) ** 2))
            G[i, j] = v3(np.sin(g) * r * 1.12, 1.540 + t * (.150 - .030 * k + .010 * np.exp(-((k - .84) / .12) ** 2)) - .010 * k, -.006 + np.cos(g) * r * .95)
    p = pano("gola", G, .012, ("branco", "branco"), lambda i, j: {"chest": 1 - .25 * j / 3, "head": .25 * j / 3 + 1e-6})
    if np.cross(p.V[p.F[0][1]] - p.V[p.F[0][0]], p.V[p.F[0][2]] - p.V[p.F[0][0]]) @ (p.V[p.F[0][0]] * (1, 0, 1)) < 0:
        p = pano("gola", G[::-1], .012, ("branco", "branco"), lambda i, j: {"chest": 1 - .25 * j / 3, "head": .25 * j / 3 + 1e-6})
    p.liso = 24
    add(p)

    # ------------------------------------------------------------ dragonas com franja e o guizo
    wo = {"chest": .5, "upper_arm.R": .5}
    so, inc = v3(.222, 1.548, -.008), .34                                                                         # inclina para fora
    eixo, sobe = unit(v3(1, -inc, 0)), unit(v3(inc, 1, 0))
    add(loft("drag", [(so + sobe * h, eixo * .105 * q, Z * .092 * q, 2.3) for h, q in ((-.014, .90), (-.010, 1.06), (.012, 1.06), (.018, .92), (.036, .62), (.044, .08))], n_seg=14, mats=["ouro_escuro", "ouro", "ouro", "ouro_escuro", "ouro"], pesos=wo), True)
    for k, g in enumerate(np.linspace(-115, 115, 12)):
        a = np.radians(g)
        d = eixo * np.cos(a) * .102 + Z * np.sin(a) * .090
        q = so + d - sobe * .006
        add(loft("drag_franja%d" % k, [(q, X * .0155, Z * .0155, 2), (q + unit(d) * .014 - Y * .040, X * .017, Z * .017, 2), (q + unit(d) * .014 - Y * .078, X * .005, Z * .005, 2)], n_seg=4, mats="ouro", pesos=wo, tampa=(False, True)), True)
    g0 = v3(-.170, 1.478, .128)
    add(bulbo("guizo", g0, (.046, .046, .046), 10, 6, mats="ouro", pesos=chest))
    add(loft("guizo_cinta", [(g0 + Y * h, X * r, Z * r, 2) for h, r in ((-.008, .045), (-.008, .051), (.008, .051), (.008, .045))], n_seg=10, mats="ouro_escuro", pesos=chest, tampa=(False, False)))
    add(tubo("guizo_alca", [g0 + Y * .040, g0 + v3(0, .066, -.012), g0 + v3(-.01, .080, -.045)], (.012, .010, .010), n_seg=5, mats="ouro", pesos=chest))

    # ------------------------------------------------------------ cauda da casaca e mangas compridas
    def folha(curva, nu, nv, larg, eixo_, barriga, tomba=0.0):
        C = suave(curva, nv)
        G = np.zeros((nu, nv, 3))
        for j in range(nv):
            t = j / (nv - 1)
            l, e = np.interp(t, *larg), unit(np.array(eixo_(t), float))
            d = unit(C[min(j + 1, nv - 1)] - C[max(j - 1, 0)])
            n = unit(np.cross(e, d))
            for i, u in enumerate(np.linspace(-1, 1, nu)):
                G[i, j] = C[j] + e * l * (u + tomba * t) + n * barriga * (1 - u * u) * (1 - t * .5)
        return G

    def vestir(nome, corrente, G, fora, fio, esp=.011, mats=("vermelho", "azul")):
        nu, nv = G.shape[:2]
        pai = CORRENTES[corrente][0]
        w = lambda i, j: ({pai: 1} if j == 0 else peso_corrente(corrente, j / (nv - 1)))
        p = pano(nome, G, esp, mats, w)
        f = p.F[0]
        if np.cross(p.V[f[1]] - p.V[f[0]], p.V[f[2]] - p.V[f[0]]) @ v3(*fora) < 0:
            G = G[::-1]
            p = pano(nome, G, esp, mats, w)
        add(p, True)
        for k, lin in enumerate((0, nu - 1)):
            add(tubo(nome + "_filete%d" % k, G[lin], raios(fio, nv), n_seg=4, mats="ouro", pesos=[w(0, j) for j in range(nv)], cima=(.2, .1, 1)), True)
    lado = [(x, y + .010, z - .012) for x, y, z in CORRENTES["saia_r"][1]]
    lado[-1] = (.385, .360, -.050)
    vestir("saia_r", "saia_r", folha(lado, 6, 11, ((0, .3, .66, .86, 1), (.100, .125, .105, .062, .004)), lambda t: (.14, 0, -1), .026, .30), (1, .1, 0), (.011, .013, .012, .006))
    # duas caudas atrás, cada uma com a sua ponta; o vão no meio mostra a calça
    tras = [(x + .070 + .11 * k ** 1.4, y + .010 - .03 * k, z + .010) for k, (x, y, z) in zip(np.linspace(0, 1, 5), CORRENTES["tras"][1])]
    vestir("cauda", "tras", folha(tras, 6, 13, ((0, .35, .68, .86, 1), (.078, .092, .092, .060, .004)), lambda t: (-1, 0, -.35), -.020, -.1), (.2, .1, -1), (.011, .013, .012, .006))
    C = suave(CORRENTES["fita_r"][1], 20)
    G = np.zeros((5, 20, 3))
    for j in range(20):
        t = j / 19
        d = unit(C[min(j + 1, 19)] - C[max(j - 1, 0)])
        e = unit(np.cross(d, unit(v3(-.35, .1, 1))))
        n, l = unit(np.cross(e, d)), np.interp(t, (0, .10, .40, .66, .86, 1), (.060, .088, .126, .134, .072, .003))
        for i, u in enumerate(np.linspace(-1, 1, 5)):
            G[i, j] = C[j] + e * l * u + n * .016 * np.sin(u * 2.2 + t * 5)
    vestir("fita_r", "fita_r", G, (.3, .1, 1), (.011, .013, .012, .005), .009)

    # ------------------------------------------------------------ braços: manga, boca larga com forro azul, punho de babado
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    add(membro("manga", ua, fa, [(-.18, .050, .060), (-.02, .070, .078), (.30, .066, .072), (.70, .060, .066), (1.0, .062, .066), (1.10, .058, .062)], n_seg=12, mats="vermelho",
               pesos=[{"chest": .6, "upper_arm.R": .4}, {"chest": .2, "upper_arm.R": .8}, {"upper_arm.R": 1}, {"upper_arm.R": .9, "forearm.R": .1}, {"upper_arm.R": .5, "forearm.R": .5}, {"upper_arm.R": .3, "forearm.R": .7}], expo=2.1), True)
    add(membro("manga_boca", fa, ha, [(-.12, .058, .062), (.20, .070, .078), (.55, .092, .108), (.80, .116, .138), (.805, .124, .147), (.87, .126, .150), (.875, .110, .132), (.60, .070, .080), (.55, .030, .034)], n_seg=14,
               mats=["vermelho", "vermelho", "vermelho", "ouro", "ouro", "ouro", "azul", "azul"], pesos=[{"upper_arm.R": .4, "forearm.R": .6}] + [{"forearm.R": 1}] * 8, tampa=(False, False), expo=2.1), True)
    add(membro("babado", fa, ha, [(.60, .034, .038), (.84, .046, .052), (.93, .072, .082), (1.00, .066, .076), (.97, .034, .038)], n_seg=12, mats="branco", pesos=[{"forearm.R": 1}] * 2 + [{"forearm.R": .6, "hand.R": .4}] * 3, tampa=(False, False), expo=2), True)

    # ------------------------------------------------------------ calça listrada
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    add(loft("quadril", [(v3(0, y, 0), X * rx, Z * rz, 2.3) for y, rx, rz in ((.885, .090, .078), (.93, .140, .104), (1.00, .152, .114), (1.07, .140, .106), (1.10, .120, .092))], n_seg=18, mats="creme", pesos=hips, fase=np.pi / 2))
    add(membro("coxa", q + (0, .05, 0), k, [(0, .084, .090), (.20, .092, .100), (.50, .082, .090), (.80, .069, .076), (1.0, .064, .072)], n_seg=14, mats="creme", pesos=[{"hips": .6, "thigh.R": .4}, {"hips": .1, "thigh.R": .9}, {"thigh.R": 1}, {"thigh.R": .9, "shin.R": .1}, {"thigh.R": .5, "shin.R": .5}], tampa=(False, False), expo=2.1), True)
    add(membro("canela", k, ft, [(-.07, .058, .066), (.03, .0645, .0725), (.25, .066, .078), (.60, .054, .062), (.92, .046, .052)], n_seg=14, mats="creme", pesos=[{"thigh.R": .6, "shin.R": .4}, {"thigh.R": .4, "shin.R": .6}, {"shin.R": 1}, {"shin.R": 1}, {"shin.R": .8, "foot.R": .2}], tampa=(False, False), expo=2.1), True)

    # ------------------------------------------------------------ sapato: cano aberto em bicos, fivela, salto e bico enrolado
    bx, fw = ft[0], {"foot.R": 1}
    n, L = 12, 13
    c = loft("sapato_cano", [(v3(bx, y, ft[2] - .004), X * r, Z * r * 1.12, 2) for y, r in ((.085, .050), (.140, .060), (.205, .082), (.222, .088), (.216, .074), (.150, .046))], n_seg=n, mats=["sapato", "sapato", "ouro", "ouro", "sapato"], pesos=[fw] * 2 + [{"foot.R": .7, "shin.R": .3}] * 4, tampa=(False, False), fase=np.pi / 2)
    for a in (2, 3, 4):
        for i in range(L):
            c.V[a * L + i, 1] += .030 * abs(np.cos(2 * np.pi * i / n)) - .012
    add(c, True)
    an = [(v3(bx, y0 + h / 2, ft[2] + z), X * rx, Y * h / 2, e) for z, rx, h, y0, e in ((-.080, .030, .060, .046, 2.3), (-.060, .050, .094, .034, 2.4), (-.005, .056, .122, .022, 2.5), (.060, .058, .096, .016, 2.5), (.120, .056, .074, .014, 2.4), (.165, .044, .058, .018, 2.2))]
    add(loft("sapato", an, n_seg=12, mats="sapato", pesos=fw), True)
    curva = suave([(bx, .046, ft[2] + .155), (bx, .050, ft[2] + .215), (bx, .088, ft[2] + .262), (bx, .140, ft[2] + .258), (bx, .158, ft[2] + .218), (bx, .132, ft[2] + .200)], 11)
    add(tubo("sapato_bico", curva, np.interp(np.linspace(0, 1, 11), (0, .35, .7, 1), (.040, .027, .016, .007)), n_seg=8, mats=["sapato"] * 7 + ["ouro"] * 3, pesos=fw, cima=(1, 0, 0)), True)
    add(loft("sapato_sola", [(v3(bx, .012, ft[2] + z), X * rx, Y * .012, 3) for z, rx in ((-.030, .050), (.060, .063), (.130, .060), (.180, .040))], n_seg=8, mats="sola", pesos=fw), True)
    add(loft("sapato_salto", [(v3(bx, y, ft[2] - .050), X * r, Z * r, 2.6) for y, r in ((.0, .036), (.044, .046))], n_seg=8, mats="ouro", pesos=fw), True)
    add(loft("sapato_tira", [(v3(bx, .074 - (z - .03) * .25, ft[2] + z), X * .061, Y * .057, 2.5) for z in (.028, .062)], n_seg=12, mats="sola", pesos=fw, tampa=(False, False)), True)
    for s, (x0, z0) in enumerate(((-.024, 0), (.024, 0), (0, -.022), (0, .022))):                                          # fivela quadrada
        m = v3(bx + x0, .131 - z0 * .30, ft[2] + .046 + z0)
        d = (X * .029) if s > 1 else v3(0, -.008, .027)
        add(tubo("sapato_fivela%d" % s, [m - d, m + d], (.0075, .0075), n_seg=4, mats="ouro", pesos=fw, cima=(0, 1, 0)), True)

    # ------------------------------------------------------------ malabar: bulbo para cima, punho e bola de ouro
    o, w1 = J["obe_1"], {"obe_1": 1}
    faixa = [(-.236, .006, "ouro"), (-.229, .020, "ouro"), (-.212, .026, "ouro"), (-.196, .019, "ouro"), (-.190, .0135, "creme"), (-.080, .021, "ouro"), (-.080, .028, "ouro"), (-.060, .031, "ouro"), (-.058, .027, "vermelho"), (-.005, .057, "creme"),
             (.055, .081, "ouro"), (.056, .086, "ouro"), (.068, .087, "ouro"), (.070, .083, "vermelho"), (.118, .083, "creme"), (.205, .046, "ouro"), (.206, .053, "ouro"), (.222, .054, "ouro"), (.226, .047, "ouro"), (.250, .048, "ouro"), (.262, .036, "ouro"), (.262, .002, "ouro")]
    p = loft("obe", [(o + Y * y, X * r, Z * r, 2) for y, r, _ in faixa], n_seg=12, mats=[m for _, _, m in faixa[:-1]], pesos=w1, tampa=(False, False))
    p.liso = 26
    P.append(p)
    for i in (1, 2):
        P.append(clonar(p, "obe_c%d" % i, np.eye(3), v3(.8 * i, 0, 0), 1.0, {"obe_%d" % (i + 1): 1}))
    return P


def pintar(G):
    import pintura
    from geometria import TAM
    HEX, Ruido = pintura.HEX, pintura.Ruido
    B, ID, PC = pintura._m.rasterizar(G, MATS)
    m = ID >= 0
    P, N = B[m][:, :3].astype(float), B[m][:, 3:6].astype(float)
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, id_ = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), ID[m]
    nomes = G["nomes"][PC[m]].astype(str)
    eh = lambda *n: np.isin(id_, [MATS.index(x) for x in n])
    peca = lambda *n: np.any([np.char.startswith(nomes, x) for x in n], axis=0)
    r1, r2 = Ruido(23), Ruido(41)
    larga = r1(P, 6.0) * .6 + r1(P, 13.0) * .4 - .5
    pinc = r2(P * np.array([1, .35, 1]), 48.0) - .5
    cor, emi = np.zeros((len(P), 3)), np.zeros((len(P), 3))

    def sombrear(s, nome):
        base, esc, luz = (np.tile(HEX(h), (s.sum(), 1)) for h in PALETA[nome])
        v = .54 + .28 * N[s][:, 1] + .08 * N[s][:, 2] + .20 * larga[s] + .10 * pinc[s] + .75 * (ao[s] - .80)
        c = np.where((v < .5)[:, None], mistura(esc, base, v * 2), mistura(base, luz, (v - .5) * 1.5))
        c = mistura(c, luz, np.clip(bo[s] * 1.1 - .16 + pinc[s] * .30, 0, .7))
        return mistura(c, esc, np.clip(-bo[s] * 1.1, 0, .5))
    for k, nome in enumerate(MATS):
        s = id_ == k
        if s.any() and nome != "globo":
            cor[s] = sombrear(s, nome)

    def trocar(s, nome, quanto):
        """pinta outro material por cima: quanto = máscara só dos pontos de s"""
        cor[s] = mistura(cor[s], sombrear(s, nome), quanto)

    # camisa branca no decote, colete anil embaixo
    s = peca("colete") & eh("anil")
    abre = np.interp(P[s][:, 1], (1.27, 1.56), (.0, .11))
    trocar(s, "branco", np.clip((abre - np.abs(P[s][:, 0])) / .003, 0, 1) * (P[s][:, 2] > 0) * (P[s][:, 1] > 1.27))
    cor[s] *= (1 - .35 * (np.abs(P[s][:, 0]) < .0022) * (P[s][:, 2] > 0))[:, None]
    # calça: listras que descem a perna, mais estreitas embaixo
    s = eh("creme") & peca("coxa", "canela", "quadril")
    q, k, f = J["thigh.R"], J["shin.R"], J["foot.R"]
    y = P[s][:, 1]
    cx = np.interp(y, (f[1], k[1], q[1]), (f[0], k[0], q[0]))
    cz = np.interp(y, (f[1], k[1], q[1]), (f[2], k[2], q[2]))
    a = np.arctan2(np.abs(P[s][:, 0]) - cx, P[s][:, 2] - cz) / (2 * np.pi)
    meio = (np.abs(P[s][:, 0]) < .030) & (P[s][:, 1] > .86)                                                     # o meio do quadril fica claro
    trocar(s, "vermelho", listra(a + .06 + larga[s] * .006, 9, .50, .06) * ~meio)
    # caudas e mangas compridas: cacos azuis no vermelho por fora, cacos roxos no azul por dentro
    for nome_, outro, corte in (("vermelho", "azul", .60), ("azul", "anil", .62)):
        s = eh(nome_) & peca("saia", "cauda", "fita")
        tom, _ = linha.celulas(P[s] * np.array([1, .45, 1]), .115)
        trocar(s, outro, np.clip((tom - corte) * 60, 0, 1))
    # lapidado, para o pano ter os planos da arte
    for mat, passo, forca in (("vermelho", .066, .15), ("azul", .074, .17), ("anil", .050, .16), ("creme", .060, .09), ("branco", .045, .09), ("sapato", .050, .20), ("ouro", .034, .15), ("ouro_escuro", .03, .12)):
        lapidar(cor, eh(mat), P, passo, forca)
    # ouro: faixa clara e sombra quente
    s = eh("ouro", "ouro_escuro")
    fx = np.exp(-((N[s][:, 1] - .32 - larga[s] * .7) / .22) ** 2)
    cor[s] = mistura(cor[s], HEX("fff0b0"), fx * .42)
    cor[s] = mistura(cor[s], HEX("7c4420"), np.clip(-N[s][:, 1] - .12 + larga[s] * .6, 0, .5))
    # vermelho e sapato pegam uma luz roxa por baixo, como na arte
    s = eh("vermelho", "sapato", "ouro", "azul")
    cor[s] = mistura(cor[s], HEX("5030d0"), np.clip(-N[s][:, 1] * .9 - .15 + larga[s] * .5, 0, 1) * .26)
    # guizo: fenda e dois furos
    s = peca("guizo") & eh("ouro") & (nomes == "guizo")
    d = P[s] - v3(-.170, 1.478, .128)
    fenda = np.minimum(np.where(d[:, 1] < -.014, np.abs(d[:, 0]), 9), np.hypot(d[:, 0], d[:, 1] + .016) - .005) < .0045
    cor[s] = mistura(cor[s], HEX("2a140c"), fenda * (d[:, 2] > 0) * .95)

    # globo: nebulosa em camadas, pó de estrelas, beira dourada do vidro e os dois olhos
    s = eh("globo")
    d = (P[s] - GLOBO) / RAIO
    tor = np.stack([r1(d, 1.7), r1(d + 3.1, 1.7), r1(d + 7.7, 1.7)], 1) - .5
    nu = r2(d + tor * 1.3, 2.2) * .6 + r1(d + tor * 1.1, 5.0) * .4
    c = mistura(np.tile(HEX("1a0e5c"), (s.sum(), 1)), HEX("4a25bc"), (nu - .30) * 3.2)
    c = mistura(c, HEX("8a55f0"), (nu - .53) * 4.0)
    c = mistura(c, HEX("2c50e0"), np.clip((r1(d + tor + 5.5, 2.4) - .55) * 4, 0, .8))
    c = mistura(c, HEX("e0b0ff"), np.clip((nu - .68) * 5, 0, .6))
    c *= (.82 + .30 * d[:, 1])[:, None]
    tom, em = linha.celulas(d, .36)
    c = np.clip(c * (1 + .18 * (tom * 2 - 1))[:, None], 0, 1)
    brilho = c * .62
    po = np.zeros(s.sum())
    g = np.random.default_rng(12)
    for v in g.normal(size=(150, 3)):
        v = unit(v)
        po = np.maximum(po, np.clip(1.5 - np.linalg.norm(d - v, axis=1) / g.uniform(.008, .022), 0, 1))
    c, brilho = mistura(c, HEX("fff2e0"), po), mistura(brilho, HEX("fff0d8"), po * .9)
    for lado in (-1, 1):
        # estrelas deitadas na frente da esfera, um pouco acima do meio para a câmera alta ver
        az, al = np.arctan2(d[:, 0], d[:, 2]) - lado * .44, np.arcsin(np.clip(d[:, 1], -1, 1)) - .40
        halo = np.exp(-(az ** 2 + al ** 2) / .030)
        c, brilho = mistura(c, HEX("ffb040"), halo * .55), mistura(brilho, HEX("ff9a30"), halo * .45)
        e = np.maximum(estrela4(az, al, .44, .50), np.clip((.085 - np.hypot(az, al)) * 30, 0, 1))
        c, brilho = mistura(c, HEX("ffe9a8"), e), mistura(brilho, HEX("ffdf90"), e)
        n = estrela4(az, al, .27, .55)
        c, brilho = mistura(c, HEX("ffffff"), n), mistura(brilho, HEX("ffffff"), n)
    cor[s], emi[s] = c, brilho

    # o sol da arena bate de cima e lava a cor: segura o que é claro
    for nomes_, peso in (("branco creme", .86), ("ouro", .90)):
        s = eh(*nomes_.split())
        cor[s] *= (1 - (1 - peso) * (.45 + .55 * np.clip(N[s][:, 1], 0, 1)))[:, None]
    img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)
