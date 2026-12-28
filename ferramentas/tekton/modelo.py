"""Corpo do Tekton, peça por peça, lido da folha de personagem dele: cristal com três anéis no lugar da cabeça, armadura índigo
de beira dourada, luz azul nas juntas, saia em folhas, duas fitas compridas e três obeliscos pequenos atrás dos ombros.
Medidas em metros do jogo. Mãos e dedos são os do Gravion (ferramentas/gravion/modelo.py), as formas de base são da Vesper.
Onde mudar a proporção: JUNTAS (esqueleto) e os números de cada peça em montar(). Obeliscos (obe_1 a obe_3), cristal e anéis
são ossos soltos: quem os arruma é a pose (poses.py). O obelisco grande da partida é o obe_1 recortado e ampliado."""
import importlib.util
import os
import numpy as np
from malha import v3, unit, loft, membro, tubo, bulbo, painel, pano, espelhar

_s = importlib.util.spec_from_file_location("modelo_gravion", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../gravion/modelo.py"))
_g = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_g)
casca, suave, raios, clonar = _g.casca, _g.suave, _g.raios, _g.clonar
F0, R0, DEDOS = _g.F0, _g.R0, _g.DEDOS

NOME = "Tekton"
MALHAS = ("Tekton_Corpo", "Tekton_Obelisco")
ARMA = ("obe",)
SOLTOS = ("aba", "lado", "lam")
JUNTAS = {b: x for b, x in _g.JUNTAS.items() if not b.startswith(SOLTOS)}
CRISTAL = (0, 1.955, 0)
JUNTAS["cristal"] = ("head", CRISTAL)
ANEIS = ["anel_1", "anel_2", "anel_3"]
for _b in ANEIS:
    JUNTAS[_b] = ("head", CRISTAL)
# base das fitas: fica no antebraço, mas só acompanha parte do giro dele (poses.py), para o pano sempre cair
JUNTAS["fbase.R"] = ("forearm.R", (.395, 1.110, -.012))
JUNTAS["fbase.L"] = ("forearm.L", (-.395, 1.110, -.012))

_FITA = [(.395, 1.140, -.012), (.470, 1.010, -.070), (.500, .850, -.130), (.560, .690, -.170), (.660, .530, -.190), (.690, .360, -.215), (.620, .200, -.250), (.560, .060, -.290)]
_LADO = [(.120, 1.060, .000), (.215, .880, .010), (.290, .660, .000), (.350, .430, -.020)]
_m = lambda pts: [(-x, y, z) for x, y, z in pts]
CORRENTES = {
    "fita_r": ("fbase.R", _FITA), "fita_l": ("fbase.L", _m(_FITA)),
    "saia_r": ("hips", _LADO), "saia_l": ("hips", _m(_LADO)),
    "frente": ("hips", [(0, 1.050, .110), (0, .880, .165), (0, .670, .185), (0, .450, .185), (0, .230, .170)]),
    "tras": ("hips", [(0, 1.050, -.095), (0, .870, -.165), (0, .640, -.205), (0, .400, -.225), (0, .180, -.235)]),
}
for _n, (_pai, _pts) in CORRENTES.items():
    for _i, _q in enumerate(_pts[:-1]):
        JUNTAS["%s_%d" % (_n, _i + 1)] = (_pai if _i == 0 else "%s_%d" % (_n, _i), _q)
# obeliscos desenhados longe do corpo, para a sombra de contato não manchar ninguém
OBELISCOS = ["obe_1", "obe_2", "obe_3"]
for _i, _n in enumerate(OBELISCOS):
    JUNTAS[_n] = ("Root", (2.0 + .8 * _i, 1.0, 0))
OSSOS = list(JUNTAS)
J = {b: v3(*JUNTAS[b][1]) for b in OSSOS}


def troca_lado(b):
    if b.endswith((".R", ".L")):
        return b[:-1] + ("L" if b[-1] == "R" else "R")
    for a in ("fita", "saia"):
        if b.startswith(a + "_r"):
            return b.replace(a + "_r", a + "_l")
        if b.startswith(a + "_l"):
            return b.replace(a + "_l", a + "_r")
    return b


def peso_corrente(nome, t):
    n = len(CORRENTES[nome][1]) - 1
    g = np.clip(t * n - .5, 0, n - 1)
    a = min(n - 1, int(g))
    f = g - a
    d = {"%s_%d" % (nome, a + 1): 1 - f}
    if f > 1e-3 and a + 1 < n:
        d["%s_%d" % (nome, a + 2)] = f
    return d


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

    # ------------------------------------------------------------ luz por dentro: aparece nas frestas da armadura
    add(loft("nucleo", anel([(1.06, .085, .070, 0), (1.14, .082, .068, 0), (1.22, .088, .070, .002), (1.32, .104, .076, .004), (1.42, .110, .078, .002)]), n_seg=14, mats="energia", pesos=[hips, {"hips": .5, "spine": .5}, spine, {"spine": .4, "chest": .6}, chest]))
    add(loft("gola_luz", anel([(1.500, .062, .058, -.008), (1.575, .052, .050, -.006), (1.655, .026, .026, -.002), (1.700, .004, .004, 0)]), n_seg=10, mats="energia", pesos=[chest, chest, {"chest": .4, "head": .6}, head]))

    # ------------------------------------------------------------ peito: couraça larga em cima, que termina em V sobre a cintura
    n = 20

    def corte(nome, linhas, mats, peso, forro=False):
        """anéis cuja altura muda em volta do corpo: y(ang) = base + bico na frente"""
        an, L = [], n + 1
        p = loft(nome, [(v3(0, y, cz), X * rx, Z * rz, 2.35) for y, rx, rz, cz, _ in linhas], n_seg=n, mats=mats, pesos=peso, tampa=(False, False), fase=np.pi / 2)
        for i, (y, rx, rz, cz, bico) in enumerate(linhas):
            for k in range(L):
                q = p.V[i * L + k]
                f = max(0, (q[2] - cz) / rz)
                q[1] += bico * f ** 3 * max(0, 1 - abs(q[0]) / (rx * .85))
        return p
    pw = [{"spine": .3, "chest": .7}] * 3 + [chest] * 6
    add(corte("peito", [(1.352, .110, .080, .004, -.055), (1.348, .142, .108, .004, -.060), (1.372, .146, .112, .004, -.058), (1.376, .140, .106, .004, -.056), (1.415, .168, .124, .006, -.020), (1.470, .182, .126, .004, 0), (1.520, .160, .108, -.004, 0), (1.548, .100, .080, -.008, 0), (1.552, .072, .066, -.008, 0)],
              ["ouro", "ouro", "ouro", "anil", "anil", "anil", "anil_claro", "ouro"], pw))
    # faixa solta da cintura: cruza torta entre as duas frestas de luz
    fx = corte("faixa", [(1.196, .086, .070, .002, .0), (1.192, .120, .096, .002, .0), (1.206, .122, .098, .002, 0), (1.210, .116, .092, .002, 0), (1.262, .124, .097, .003, 0), (1.266, .130, .103, .003, 0), (1.280, .130, .103, .003, 0), (1.284, .092, .072, .003, 0)], ["ouro", "ouro", "ouro", "anil", "ouro", "ouro", "ouro"], spine)
    fx.V[:, 1] += fx.V[:, 0] * .30
    add(fx)

    def gema(nome, c, nn, r, esp, pesos, miolo="cristal", seg=10):
        nn = unit(nn)
        a = unit(np.cross(Y, nn))
        b = np.cross(nn, a)
        add(loft(nome, [(c + nn * h, a * r * q, b * r * q, 2) for h, q in ((-.012, .92), (.004, 1), (esp, .92), (esp, .66), (esp * .5, .60))], n_seg=seg, mats="ouro", pesos=pesos, tampa=(True, False)))
        add(loft(nome + "_miolo", [(c + nn * h, a * r * q, b * r * q, 2) for h, q in ((esp * .4, .62), (esp * 1.15, .44), (esp * 1.45, .02))], n_seg=seg, mats=miolo, pesos=pesos, tampa=(False, False)))
    gema("gema_peito", v3(0, 1.448, .126), (0, .15, 1), .040, .020, chest)
    for s in (-1, 1):                                       # nervuras de ouro que saem da gema e abraçam o peito
        add(tubo("nerv_a%d" % s, suave([(s * .034, 1.462, .134), (s * .085, 1.505, .112), (s * .135, 1.530, .060), (s * .160, 1.530, -.010)], 7), raios((.010, .012, .010), 7), n_seg=5, mats="ouro", pesos=chest, cima=(0, 0, 1)))
        add(tubo("nerv_b%d" % s, suave([(s * .030, 1.425, .134), (s * .080, 1.395, .122), (s * .130, 1.385, .078), (s * .150, 1.392, .010)], 7), raios((.009, .011, .007), 7), n_seg=5, mats="ouro", pesos=chest, cima=(0, 0, 1)))
    # gola em duas folhas: abre na frente e sobe atrás
    nu, nv = 15, 4
    G = np.zeros((nu, nv, 3))
    for i, a in enumerate(np.linspace(-150, 150, nu)):
        g, k = np.radians(180 + a), abs(a) / 150
        for j, t in enumerate(np.linspace(0, 1, nv)):
            r = .078 + .030 * t
            G[i, j] = v3(np.sin(g) * r, 1.528 + (.105 - .040 * k + .030 * np.exp(-((k - .85) / .14) ** 2)) * t - .012 * k, -.008 + np.cos(g) * r * .92)
    pp = pano("gola", G, .012, ("anil", "anil_escuro"), lambda i, j: chest)
    if np.cross(pp.V[pp.F[0][1]] - pp.V[pp.F[0][0]], pp.V[pp.F[0][2]] - pp.V[pp.F[0][0]]) @ (pp.V[pp.F[0][0]] * (1, 0, 1)) < 0:
        G = G[::-1]
        pp = pano("gola", G, .012, ("anil", "anil_escuro"), lambda i, j: chest)
    add(pp)
    idx = [(0, j) for j in range(nv)] + [(i, nv - 1) for i in range(1, nu)] + [(nu - 1, j) for j in range(nv - 2, -1, -1)]
    add(tubo("gola_filete", [G[q] for q in idx], [.009] * len(idx), n_seg=5, mats="ouro", pesos=chest, cima=(0, .3, 1)))

    # ------------------------------------------------------------ ombreiras: duas folhas pontudas, viradas para cima e para fora
    for nome, base, ponta, larg, alto, w in (("ombro_a", (.120, 1.535, -.005), (.405, 1.640, -.030), .135, .046, {"chest": .55, "upper_arm.R": .45}),
                                             ("ombro_b", (.150, 1.475, .000), (.365, 1.480, -.015), .112, .036, {"chest": .3, "upper_arm.R": .7})):
        A, B = v3(*base), v3(*ponta)
        e = B - A
        sobe = unit(np.cross(Z, e))

        def folha(u, v, h, A=A, e=e, sobe=sobe, larg=larg, alto=alto):
            t = (v + 1) / 2
            return A + e * t + Z * u * larg * (1 - .10 * t) + sobe * (alto * (1 - u * u) * (1.15 - .8 * t) - .070 * abs(u) ** 1.6 * (1 - .4 * t) + h)
        add(painel(nome, [(-.80, -1), (0, -1.05), (.80, -1), (1, -.45), (.80, .20), (.42, .62), (0, 1.0), (-.42, .62), (-.80, .20), (-1, -.45)], folha, mats=("anil", "ouro"), pesos=w, moldura=.13, relevo=.012, fundo=.016, pico=.016, forro="anil_escuro"), True)

    # ------------------------------------------------------------ quadril: concha escura, cinto em V e pétalas rígidas por cima da saia
    add(loft("quadril", anel([(.880, .075, .075, 0), (.930, .125, .100, 0), (1.000, .148, .116, 0), (1.060, .142, .108, 0), (1.100, .118, .092, 0)]), n_seg=16, mats="anil_escuro", pesos=hips))
    c = corte("cinto", [(1.076, .118, .092, 0, -.070), (1.070, .150, .120, .002, -.075), (1.090, .154, .124, .002, -.072), (1.118, .148, .118, .002, -.050), (1.136, .142, .112, .002, -.045), (1.138, .110, .086, .002, -.040)], ["ouro", "ouro", "ouro_escuro", "ouro", "ouro"], hips)
    add(c)
    gema("fivela", v3(0, 1.052, .134), (0, .0, 1), .034, .018, hips, "energia", 4)

    def folha_saia(nome, nu, nv, larg, eixo, barriga, tomba=0.0):
        C = suave(CORRENTES[nome][1], nv)
        G = np.zeros((nu, nv, 3))
        for j in range(nv):
            t = j / (nv - 1)
            l, e = np.interp(t, *larg), unit(np.array(eixo(t), float))
            d = unit(C[min(j + 1, nv - 1)] - C[max(j - 1, 0)])
            nn = unit(np.cross(e, d))
            for i, u in enumerate(np.linspace(-1, 1, nu)):
                G[i, j] = C[j] + e * l * (u + tomba * t) + nn * barriga * (1 - u * u) * (1 - t * .5)
        return G

    def vestir(nome, G, fora, par, mats=("anil", "anil_escuro"), esp=.011, fio=(.010, .011, .010, .006), livre=False):
        nu, nv = G.shape[:2]
        pai = CORRENTES[nome][0]
        w = lambda i, j: ({pai: 1} if j == 0 else peso_corrente(nome, j / (nv - 1)))
        p = pano(nome, G, esp, mats, w)
        f0 = p.F[0]
        if np.cross(p.V[f0[1]] - p.V[f0[0]], p.V[f0[2]] - p.V[f0[0]]) @ v3(*fora) < 0:
            G = G[::-1]
            p = pano(nome, G, esp, mats, w)
        add(p, par)
        for k, lin in enumerate((0, nu - 1)):
            add(tubo(nome + "_filete%d" % k, G[lin], raios(fio, nv), n_seg=4, mats="ouro", pesos=[w(0, j) for j in range(nv)], cima=(.2, .1, 1)), par)
    vestir("frente", folha_saia("frente", 7, 13, ((0, .3, .68, .86, 1), (.062, .092, .100, .070, .004)), lambda t: (1, 0, 0), -.020), (0, .1, 1), False)
    vestir("tras", folha_saia("tras", 7, 13, ((0, .3, .68, .86, 1), (.090, .130, .135, .090, .004)), lambda t: (-1, 0, 0), -.022), (0, .1, -1), False)
    vestir("saia_r", folha_saia("saia_r", 7, 11, ((0, .3, .66, .86, 1), (.105, .135, .118, .070, .004)), lambda t: (.10, 0, -1), .024, .15), (1, .1, 0), True)
    # pétalas curtas de placa: abrem em leque sobre a saia
    for i, (g, comp, larg, y0) in enumerate(((46, .400, .108, 1.085), (98, .440, .112, 1.095), (146, .400, .108, 1.095))):
        a = np.radians(g)
        fora = v3(np.sin(a), 0, np.cos(a))
        lado = v3(np.cos(a), 0, -np.sin(a))

        def petala(u, v, h, fora=fora, lado=lado, comp=comp, larg=larg, y0=y0):
            t = (1 - v) / 2
            r = v3(fora[0] * .150, 0, fora[2] * .120)
            return r + Y * (y0 - comp * t) + fora * (.012 + .30 * comp * max(t, 0) ** 1.3 + h - .028 * u * u) + lado * u * larg
        add(painel("petala%d" % i, [(-.62, .95), (0, 1.05), (.62, .95), (.95, .30), (.80, -.30), (.40, -.75), (0, -1.05), (-.40, -.75), (-.80, -.30), (-.95, .30)], petala, mats=("anil", "ouro"), pesos=hips, moldura=.13, relevo=.010, fundo=.014, pico=.012, forro="anil_escuro"), True)

    # ------------------------------------------------------------ pernas: osso de luz com placas soltas por cima
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    add(membro("perna_luz", q, k, [(0, .064, .066), (.5, .056, .060), (1.0, .046, .050)], n_seg=8, mats="energia", pesos=[{"thigh.R": 1}] * 2 + [{"thigh.R": .5, "shin.R": .5}], expo=2.1), True)
    add(membro("canela_luz", k, ft, [(-.02, .046, .050), (.5, .044, .050), (1.0, .036, .040), (1.10, .034, .036)], n_seg=8, mats="energia", pesos=[{"thigh.R": .5, "shin.R": .5}, {"shin.R": 1}, {"shin.R": .6, "foot.R": .4}, {"foot.R": 1}], expo=2.1), True)
    add(membro("coxa_a", q + (0, .05, 0), k, [(0, .088, .092), (.22, .092, .100), (.44, .080, .090), (.46, .058, .064)], n_seg=12, mats="anil", pesos=[{"hips": .6, "thigh.R": .4}] + [{"thigh.R": 1}] * 3, expo=2.1), True)
    cb = membro("coxa_b", q, k, [(.50, .056, .062), (.51, .076, .086), (.70, .068, .078), (.86, .062, .070), (.87, .046, .050)], n_seg=12, mats=["anil_escuro", "anil", "anil", "ouro"], pesos={"thigh.R": 1}, tampa=(False, False), expo=2.1)
    cb.V[:, 1] += (cb.V[:, 0] - q[0]) * .5                                                                   # fresta torta, como rachadura
    add(cb, True)

    def joelho(u, v, h):
        return k + v3(u * .056, .030 + v * .112, .066 - abs(u) ** 1.5 * .046 + (1 - abs(v)) * .018 + h)
    add(painel("joelheira", [(-.6, .45), (0, 1.2), (.6, .45), (1, 0), (.50, -.55), (0, -1.05), (-.50, -.55), (-1, 0)], joelho, mats=("ouro", "ouro"), pesos={"thigh.R": .4, "shin.R": .6}, moldura=.28, relevo=.012, fundo=.022, pico=.026, forro="ouro_escuro"), True)
    add(membro("greva", k, ft, [(.10, .044, .048), (.11, .066, .076), (.30, .066, .080), (.62, .052, .062), (.63, .058, .068), (.68, .058, .068), (.69, .034, .038)], n_seg=12, mats=["anil_escuro", "anil", "anil", "ouro", "ouro", "ouro"], pesos={"shin.R": 1}, tampa=(False, False), expo=2.1), True)

    def bico_greva(u, v, h):
        c = k + (ft - k) * (.30 - v * .24)
        return c + v3(u * .050, 0, .086 - u * u * .030 + h)
    add(painel("greva_bico", [(-.55, .55), (0, 1.1), (.55, .55), (.9, -.1), (0, -1.15), (-.9, -.1)], bico_greva, mats=("anil_claro", "ouro"), pesos={"shin.R": 1}, moldura=.24, relevo=.009, fundo=.012, pico=.010, forro="anil_escuro"), True)
    # pé: sapatilha de ponta, com bico de ouro
    bx, an = ft[0], []
    for z, rx, h, y0, ex in ((-.078, .020, .040, .070, 2.2), (-.060, .040, .078, .050, 2.4), (-.010, .046, .120, .024, 2.4), (.050, .044, .092, .014, 2.4), (.110, .040, .062, .010, 2.3)):
        an.append((v3(bx, y0 + h / 2, ft[2] + z), X * rx, Y * h / 2, ex))
    add(loft("pe", an, n_seg=12, mats="anil", pesos={"foot.R": 1}), True)
    an = [(v3(bx, y0 + h / 2, ft[2] + z), X * rx, Y * h / 2, 2.2) for z, rx, h, y0 in ((.092, .036, .060, .010), (.094, .046, .076, .004), (.130, .040, .060, .004), (.200, .022, .034, .006), (.262, .003, .006, .010))]
    add(loft("pe_bico", an, n_seg=10, mats="ouro", pesos={"foot.R": 1}, tampa=(True, False)), True)
    add(loft("tornozeleira", [(v3(bx, y, ft[2] - .004), X * r, Z * r * 1.1, 2) for y, r in ((.118, .040), (.116, .054), (.142, .056), (.144, .040))], n_seg=10, mats="ouro", pesos={"foot.R": 1}, tampa=(False, False)), True)
    for s in (1,):                                                                                            # aletas do tornozelo
        add(tubo("aleta", [(bx + .046, .135, ft[2]), (bx + .072, .185, ft[2] - .030), (bx + .078, .250, ft[2] - .070)], (.020, .016, .002), n_seg=4, achata=(1, .5), mats="ouro", pesos={"foot.R": 1}, cima=(1, 0, 0)), True)

    # ------------------------------------------------------------ braços: luz no cotovelo, braçal e pulseira de ouro
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    add(membro("braco_luz", ua, fa, [(0, .040, .042), (.6, .040, .042), (1.05, .036, .038)], n_seg=8, mats="energia", pesos=[{"upper_arm.R": 1}] * 2 + [{"upper_arm.R": .5, "forearm.R": .5}], expo=2), True)
    add(membro("ante_luz", fa, ha, [(-.05, .036, .038), (.5, .036, .038), (1.0, .028, .032)], n_seg=8, mats="energia", pesos=[{"upper_arm.R": .5, "forearm.R": .5}] + [{"forearm.R": 1}] * 2, expo=2), True)
    add(membro("braco", ua, fa, [(-.10, .050, .056), (.02, .060, .066), (.34, .056, .062), (.42, .050, .056), (.43, .060, .066), (.54, .060, .066), (.55, .042, .046)], n_seg=12, mats=["anil", "anil", "anil", "ouro", "ouro", "ouro"],
               pesos=[{"chest": .5, "upper_arm.R": .5}, {"chest": .15, "upper_arm.R": .85}] + [{"upper_arm.R": 1}] * 5, expo=2.1), True)
    add(membro("braco_b", ua, fa, [(.62, .040, .044), (.63, .052, .056), (.82, .048, .052), (.83, .036, .038)], n_seg=10, mats=["anil_escuro", "anil", "anil_escuro"], pesos={"upper_arm.R": 1}, tampa=(False, False), expo=2.1), True)
    add(membro("bracal", fa, ha, [(.12, .036, .040), (.10, .066, .070), (.17, .066, .070), (.20, .056, .060), (.52, .050, .054), (.74, .044, .048), (.75, .056, .060), (.86, .056, .060), (.87, .034, .038)], n_seg=14,
               mats=["ouro", "ouro", "ouro", "anil", "anil", "ouro", "ouro", "ouro"], pesos={"forearm.R": 1}, tampa=(False, False), expo=2.1), True)
    u2 = unit(ha - fa)
    fora = unit(v3(1, 0, -.25) - u2 * (v3(1, 0, -.25) @ u2))

    def bico(u, v, h):
        c = fa + (ha - fa) * (.20 - v * .40)
        return c + np.cross(fora, u2) * u * .046 + fora * (.066 - u * u * .024 + (v + 1) * .014 + h)
    add(painel("cotovelo_bico", [(-.6, -.55), (0, -1.0), (.6, -.55), (.9, .1), (0, 1.25), (-.9, .1)], bico, mats=("ouro", "ouro"), pesos={"forearm.R": 1}, moldura=.28, relevo=.009, fundo=.010, pico=.012, forro="ouro_escuro"), True)
    # mãos: as do Gravion, vestidas de anil
    for p in _g.montar():
        if p.nome.startswith(("palma", "dedo_", "pulso")):
            p.M = ["mao"] * len(p.M)
            P.append(p)

    # ------------------------------------------------------------ fitas: presas no antebraço, caem até perto do chão
    C = suave(CORRENTES["fita_r"][1], 22)
    G = np.zeros((5, 22, 3))
    for j in range(22):
        t = j / 21
        d = unit(C[min(j + 1, 21)] - C[max(j - 1, 0)])
        e = unit(np.cross(d, unit(v3(-.35, .1, 1))))                                                         # a largura olha para a câmera
        nn, l = unit(np.cross(e, d)), np.interp(t, (0, .10, .45, .74, .90, 1), (.050, .074, .112, .128, .078, .003))
        for i, u in enumerate(np.linspace(-1, 1, 5)):
            G[i, j] = C[j] + e * l * u + nn * .012 * np.sin(u * 2.2 + t * 5)
    vestir("fita_r", G, (.3, .1, 1), True, ("pano", "pano"), .008, (.009, .010, .010, .005))
    add(membro("fita_laco", fa, ha, [(.24, .046, .050), (.23, .072, .078), (.34, .076, .082), (.46, .066, .072), (.47, .046, .050)], n_seg=12, mats="pano", pesos={"forearm.R": 1}, tampa=(False, False), expo=2.1), True)

    # ------------------------------------------------------------ cabeça: cristal facetado e três anéis de ouro
    c = v3(*CRISTAL)
    add(loft("cristal", [(c + Y * h, X * r, Z * r, 2) for h, r in ((-.185, .002), (-.010, .132), (.010, .132), (.185, .002))], n_seg=4, mats="cristal", pesos={"cristal": 1}, tampa=(False, False)))
    for i, (b, r) in enumerate(zip(ANEIS, (.300, .272, .244))):
        nn, an = 32, []
        for a in np.linspace(0, 2 * np.pi, nn + 1):
            rad = v3(np.cos(a), 0, np.sin(a))
            an.append((c + rad * r, rad * .0085, Y * .021, 4))
        add(loft("anel%d" % i, an, n_seg=4, mats="anel", pesos={b: 1}, tampa=(False, False), fase=np.pi / 4))

    # ------------------------------------------------------------ obelisco: tronco de pirâmide, frisos, capuz de ouro e luz embaixo
    o, w = J["obe_1"], {"obe_1": 1}
    f = np.pi / 4
    q4 = lambda y, r: (o + Y * y, X * r, Z * r, 200)                                                          # quadrado de quina viva
    add(loft("obe", [q4(-.150, .088), q4(.150, .056)], n_seg=4, mats="face", pesos=w, tampa=(False, False), fase=f, expo=200))
    add(loft("obe_base", [q4(-.172, .070), q4(-.180, .098), q4(-.146, .098), q4(-.140, .086)], n_seg=4, mats="ouro", pesos=w, tampa=(False, False), fase=f, expo=200))
    add(loft("obe_friso", [q4(-.118, .083), q4(-.118, .091), q4(-.106, .090), q4(-.106, .080)], n_seg=4, mats="ouro", pesos=w, tampa=(False, False), fase=f, expo=200))
    add(loft("obe_capuz", [q4(.142, .050), q4(.142, .067), q4(.158, .067), q4(.162, .058), q4(.262, .001)], n_seg=4, mats="ouro", pesos=w, tampa=(False, False), fase=f, expo=200))
    for i, (sx, sz) in enumerate(((1, 1), (1, -1), (-1, 1), (-1, -1))):                                        # quinas de ouro
        add(tubo("obe_quina%d" % i, [o + v3(sx * .086, -.146, sz * .086), o + v3(sx * .057, .146, sz * .057)], (.0085, .0070), n_seg=4, mats="ouro", pesos=w, tampa=(False, False)))
    add(loft("obe_luz", [q4(-.174, .070), q4(-.186, .064), q4(-.232, .001)], n_seg=4, mats="energia", pesos=w, tampa=(False, False), fase=f, expo=200))
    base = [p for p in P if p.nome.startswith("obe")]
    for i in (1, 2):
        for p in base:
            P.append(clonar(p, p.nome + "_c%d" % i, np.eye(3), v3(.8 * i, 0, 0), 1.0, {"obe_%d" % (i + 1): 1}))
    return P
