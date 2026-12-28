"""Corpo do Gravion, peça por peça, lido do conceito aprovado (casaco azul sem manga, abas em ponta, seis lâminas em leque).
Medidas em metros do jogo. As formas de base são da Vesper (ferramentas/vesper/malha.py) e a placa curva é do Mori.
Onde mudar a proporção: JUNTAS (esqueleto) e os números de cada peça em montar(). As lâminas são ossos soltos
(lam_1 a lam_6): quem as arruma em volta dele é a pose (poses.py)."""
import importlib.util
import os
import numpy as np
from malha import v3, unit, loft, membro, tubo, bulbo, painel, pano, espelhar

_s = importlib.util.spec_from_file_location("modelo_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/modelo.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
casca, suave, raios, clonar = _m.casca, _m.suave, _m.raios, _m.clonar

NOME = "Gravion"
MALHAS = ("Gravion_Corpo", "Gravion_Laminas")

JUNTAS = {
    "Root": (None, (0, 0, 0)),
    "hips": ("Root", (0, 1.04, 0)),
    "spine": ("hips", (0, 1.18, 0)),
    "chest": ("spine", (0, 1.34, 0)),
    "head": ("chest", (0, 1.615, -.005)),
    "upper_arm.R": ("chest", (.225, 1.490, -.015)),
    "forearm.R": ("upper_arm.R", (.335, 1.245, -.025)),
    "hand.R": ("forearm.R", (.430, 1.010, .0)),
    "thigh.R": ("hips", (.105, .985, 0)),
    "shin.R": ("thigh.R", (.150, .570, .012)),
    "foot.R": ("shin.R", (.172, .140, -.025)),
}
# mão: f = para onde os dedos apontam, r = lado do indicador, n = para onde a palma olha (tudo no descanso)
H0 = v3(*JUNTAS["hand.R"][1])
F0 = unit(H0 - v3(*JUNTAS["forearm.R"][1]))
F0 = unit(F0 - v3(0, 0, 1) * F0[2])
R0 = v3(0, 0, 1)
N0 = np.cross(R0, F0)
N0 = N0 if N0[0] < 0 else -N0
S = 1.30                                                    # mão maior que a real: é ela que manda nas lâminas
mao = lambda f, r, n: H0 + (F0 * f + R0 * r + N0 * n) * S
DEDOS = {"indicador": (.092, .034, (.050, .050), .0140), "medio": (.098, .010, (.050, .044), .0140),
         "anelar": (.094, -.014, (.046, .040), .0135), "minimo": (.084, -.036, (.036, .032), .0120)}
for _d, (_f, _r, _l, _) in DEDOS.items():
    JUNTAS[_d + "_1.R"] = ("hand.R", tuple(mao(_f, _r, 0)))
    JUNTAS[_d + "_2.R"] = (_d + "_1.R", tuple(mao(_f + _l[0], _r, 0)))
POLEGAR = (mao(.030, .040, .006), mao(.062, .072, .012), mao(.100, .084, .014))
JUNTAS["polegar_1.R"] = ("hand.R", tuple(POLEGAR[0]))
JUNTAS["polegar_2.R"] = ("polegar_1.R", tuple(POLEGAR[1]))
for _b in [b for b in JUNTAS if b.endswith(".R")]:
    _p, _x = JUNTAS[_b]
    JUNTAS[_b[:-1] + "L"] = (_p.replace(".R", ".L"), (-_x[0], _x[1], _x[2]))

# abas do casaco: nome -> (osso pai, pontos em repouso). Viram ossos nome_1, nome_2...
CORRENTES = {
    "aba_r": ("hips", [(.120, 1.120, -.075), (.215, .930, -.190), (.300, .730, -.300), (.375, .520, -.390), (.430, .330, -.440)]),
    "aba_l": ("hips", [(-.120, 1.120, -.075), (-.215, .930, -.190), (-.300, .730, -.300), (-.375, .520, -.390), (-.430, .330, -.440)]),
    "lado_r": ("hips", [(.150, 1.110, .055), (.225, .930, .085), (.280, .740, .080), (.315, .560, .050)]),
    "lado_l": ("hips", [(-.150, 1.110, .055), (-.225, .930, .085), (-.280, .740, .080), (-.315, .560, .050)]),
}
for _n, (_pai, _pts) in CORRENTES.items():
    for _i, _q in enumerate(_pts[:-1]):
        JUNTAS["%s_%d" % (_n, _i + 1)] = (_pai if _i == 0 else "%s_%d" % (_n, _i), _q)
# lâminas desenhadas deitadas longe do corpo, para a sombra de contato não manchar ninguém. Ponta para +Z, fio para -X.
LAMINAS = ["lam_%d" % (i + 1) for i in range(6)]
for _i, _n in enumerate(LAMINAS):
    JUNTAS[_n] = ("Root", (2.0 + .6 * _i, 1.0, 0))

OSSOS = list(JUNTAS)
J = {b: v3(*JUNTAS[b][1]) for b in OSSOS}
ARMA = ("lam",)
CABECA = 1.08


def troca_lado(b):
    if b.endswith((".R", ".L")):
        return b[:-1] + ("L" if b[-1] == "R" else "R")
    for a in ("aba", "lado"):
        if b.startswith(a + "_r"):
            return b.replace(a + "_r", a + "_l")
        if b.startswith(a + "_l"):
            return b.replace(a + "_l", a + "_r")
    return b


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


def montar():
    P = []

    def add(p, par=False):
        P.append(p)
        if par:
            P.append(espelhar(p, troca_lado))
        return p
    X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
    hips, spine, chest, head = {"hips": 1}, {"spine": 1}, {"chest": 1}, {"head": 1}
    anel = lambda lst, e=2.4: [(v3(0, y, cz), X * rx, Z * rz, e) for y, rx, rz, cz in lst]

    # ------------------------------------------------------------ tronco: camisa escura por baixo, casaco justo sem manga
    T = [(1.11, .134, .104, .0), (1.17, .128, .098, .002), (1.24, .136, .102, .004), (1.32, .160, .114, .006), (1.40, .178, .126, .006), (1.47, .174, .114, .0), (1.525, .124, .090, -.008), (1.565, .066, .064, -.010)]
    w = [hips, {"hips": .5, "spine": .5}, spine, {"spine": .4, "chest": .6}, chest, chest, chest, chest]
    add(loft("camisa", anel(T), n_seg=18, mats="escuro", pesos=w))
    nu, nv = 21, 8
    G = np.zeros((nu, nv, 3))
    for i, a in enumerate(np.linspace(1, -1, nu)):
        for j, t in enumerate(np.linspace(0, 1, nv)):
            y = 1.535 - .425 * t
            abre = np.interp(t, (0, .30, .55, .85, 1), (38, 26, 13, 9, 15))         # V do peito: abre em cima e na barra
            g = np.radians(180 - (180 - abre) * a) if a >= 0 else np.radians(180 + (180 - abre) * -a)
            rx, rz = np.interp(y, (1.11, 1.17, 1.24, 1.32, 1.40, 1.47, 1.535), (.146, .140, .148, .174, .192, .186, .128)), np.interp(y, (1.11, 1.17, 1.24, 1.32, 1.40, 1.47, 1.535), (.116, .110, .114, .128, .142, .128, .098))
            G[i, j] = v3(np.sin(g) * rx, y, .002 + np.cos(g) * rz)
    pc = lambda i, j: w[int(np.clip(np.searchsorted([-1.47, -1.32, -1.24, -1.17, -1.10], -G[i, j][1]), 0, 4))] if False else ({"chest": 1} if G[i, j][1] > 1.36 else {"chest": .5, "spine": .5} if G[i, j][1] > 1.27 else {"spine": 1} if G[i, j][1] > 1.19 else {"spine": .4, "hips": .6})
    p = pano("casaco", G, .012, ("azul", "azul_escuro"), pc)
    if np.cross(p.V[p.F[0][1]] - p.V[p.F[0][0]], p.V[p.F[0][2]] - p.V[p.F[0][0]]) @ (p.V[p.F[0][0]] * (1, 0, 1)) < 0:
        G = G[::-1]
        p = pano("casaco", G, .012, ("azul", "azul_escuro"), pc)
    add(p)
    for k, lin in enumerate((0, nu - 1)):
        add(tubo("casaco_filete%d" % k, G[lin], [.0085] * nv, n_seg=5, mats="ouro", pesos=[pc(lin, j) for j in range(nv)], cima=(1, 0, .2)))
    # gola alta aberta: a silhueta dele de cima
    nu, nv = 17, 4
    G = np.zeros((nu, nv, 3))
    for i, a in enumerate(np.linspace(-138, 138, nu)):
        g = np.radians(180 + a)
        k = abs(a) / 138
        for j, t in enumerate(np.linspace(0, 1, nv)):
            alto = .150 - .020 * k + .045 * np.exp(-((k - .78) / .16) ** 2)
            r = .118 + .062 * t ** 1.2 + .030 * k * t
            G[i, j] = v3(np.sin(g) * r, 1.505 - .030 * k ** 2 + alto * t, -.010 + np.cos(g) * r * .90)
    pg = lambda i, j: {"chest": 1 - .10 * j, "head": .001 + .10 * j}
    p = pano("gola", G, .014, ("azul", "azul_escuro"), pg)
    if np.cross(p.V[p.F[0][1]] - p.V[p.F[0][0]], p.V[p.F[0][2]] - p.V[p.F[0][0]]) @ (p.V[p.F[0][0]] * (1, 0, 1)) < 0:
        G = G[::-1]
        p = pano("gola", G, .014, ("azul", "azul_escuro"), pg)
    add(p)
    idx = [(0, j) for j in range(nv)] + [(i, nv - 1) for i in range(1, nu)] + [(nu - 1, j) for j in range(nv - 2, -1, -1)]
    add(tubo("gola_filete", [G[q] for q in idx], [.0095] * len(idx), n_seg=5, mats="ouro", pesos=[pg(*q) for q in idx], cima=(0, .3, 1)))
    # tira que passa no ombro nu
    for s, l in ((1, "R"), (-1, "L")):
        cava = [v3(s * .150, 1.545, -.030), v3(s * .196, 1.525, -.010), v3(s * .212, 1.470, .040), v3(s * .196, 1.395, .068), v3(s * .196, 1.370, -.040), v3(s * .212, 1.450, -.085), v3(s * .180, 1.530, -.060)]
        add(tubo("cava%s" % l, suave(cava, 14), [.013] * 14, n_seg=5, mats="azul", pesos={"chest": .8, "upper_arm." + l: .2}, cima=(1, 0, 0)))

    def diamante(nome, c, n, r, esp, pesos, miolo="gema"):
        """emblema: losango de ouro com miolo escuro facetado"""
        n = unit(n)
        a = unit(np.cross(Y, n))
        b = np.cross(n, a)
        add(loft(nome, [(c + n * h, a * r * q, b * r * 1.32 * q, 2) for h, q in ((-.010, .9), (.004, 1.0), (esp, .90), (esp, .62), (esp * .5, .56))], n_seg=4, mats="ouro", pesos=pesos, tampa=(True, False)))
        add(loft(nome + "_miolo", [(c + n * h, a * r * q, b * r * 1.32 * q, 2) for h, q in ((esp * .35, .60), (esp * 1.0, .34), (esp * 1.45, .01))], n_seg=4, mats=miolo, pesos=pesos, tampa=(False, False)))
    diamante("emblema", v3(0, 1.400, .152), (0, .10, 1), .072, .022, chest)
    # peitoral: duas faixas de couro que seguram o emblema
    for s in (-1, 1):
        add(tubo("faixa_peito%d" % s, suave([(s * .165, 1.490, .070), (s * .110, 1.460, .128), (s * .040, 1.415, .150)], 6), [.016] * 6, n_seg=5, achata=(1, .5), mats="couro", pesos=chest, cima=(0, 0, 1)))

    # ------------------------------------------------------------ quadril, cinto, fivela
    add(loft("quadril", anel([(.880, .080, .085, 0), (.930, .140, .120, 0), (1.000, .160, .132, 0), (1.070, .154, .122, 0), (1.130, .138, .106, 0)]), n_seg=16, mats="calca", pesos=hips))
    add(loft("cinto", [(v3(0, y, .001), X * rx, Z * rz, 2.4) for y, rx, rz in ((1.080, .146, .116), (1.078, .166, .136), (1.132, .160, .130), (1.134, .136, .106))], n_seg=18, mats="couro", pesos=hips, tampa=(False, False)))
    diamante("fivela", v3(0, 1.106, .134), (0, .05, 1), .046, .020, hips)

    # ------------------------------------------------------------ abas do casaco: folhas compridas que terminam em lâmina de ouro
    def aba(nome, nu, nv, larg, eixo, barriga):
        C = suave(CORRENTES[nome][1], nv)
        G = np.zeros((nu, nv, 3))
        for j in range(nv):
            t = j / (nv - 1)
            l = np.interp(t, *larg)
            e = unit(np.array(eixo(t), float))
            d = unit(C[min(j + 1, nv - 1)] - C[max(j - 1, 0)])
            n = unit(np.cross(e, d))
            for i, u in enumerate(np.linspace(-1, 1, nu)):
                G[i, j] = C[j] + e * l * (u + .30 * t * (1 if nome.startswith("aba") else .4)) + n * barriga * (1 - u * u) * (1 - t * .5)
        return G
    pa = lambda nome, nv: (lambda i, j: {"hips": 1} if j == 0 else peso_corrente(nome, j / (nv - 1)))
    for nome, nu, nv, larg, eixo, bar in (("aba_r", 7, 13, ((0, .25, .62, .86, 1), (.105, .112, .098, .060, .004)), lambda t: (.88 - .2 * t, .05, .48 + .2 * t), .020),
                                          ("lado_r", 5, 9, ((0, .3, .68, .88, 1), (.070, .078, .066, .038, .004)), lambda t: (-.45, .04, .90), .012)):
        G = aba(nome, nu, nv, larg, eixo, bar)
        fora = v3(.4, .1, -1) if nome.startswith("aba") else v3(1, .1, 0)
        p = pano(nome, G, .011, ("azul", "azul_escuro"), pa(nome, nv))
        f0 = p.F[0]
        if np.cross(p.V[f0[1]] - p.V[f0[0]], p.V[f0[2]] - p.V[f0[0]]) @ fora < 0:
            G = G[::-1]
            p = pano(nome, G, .011, ("azul", "azul_escuro"), pa(nome, nv))
        add(p, True)
        for k, lin in enumerate((0, nu - 1)):
            add(tubo(nome + "_filete%d" % k, G[lin], raios((.010, .012, .012, .007), nv), n_seg=5, mats="ouro", pesos=[pa(nome, nv)(0, j) for j in range(nv)], cima=(.2, .1, 1)), True)

    # ------------------------------------------------------------ pernas: calça justa com tiras, joelheira, bota de placa
    q, k, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    pw = [{"hips": .7, "thigh.R": .3}, {"hips": .2, "thigh.R": .8}, {"thigh.R": 1}, {"thigh.R": .85, "shin.R": .15}, {"thigh.R": .4, "shin.R": .6}]
    add(membro("coxa", q + (0, .05, 0), k - (0, .04, 0), [(0, .094, .104), (.25, .104, .114), (.6, .088, .098), (.88, .066, .076), (1, .062, .070)], n_seg=14, mats="calca", pesos=pw, expo=2.1), True)
    for i, (t, r, til) in enumerate(((.34, .102, .020), (.52, .094, -.018))):
        a, b = X * 1.0, Z * 1.08
        c = q + (k - q) * t + v3(0, .02, 0)
        add(loft("coxa_tira%d" % i, [(c + Y * dy, a * (r + e) - Y * til, b * (r + e) + Y * til * .5, 2.1) for dy, e in ((-.016, -.012), (-.016, .010), (.016, .010), (.016, -.012))], n_seg=14, mats="couro", pesos={"thigh.R": 1}, tampa=(False, False)), True)
    add(membro("canela", k, ft, [(-.06, .062, .068), (.10, .062, .072, 0, -.010), (.35, .068, .080, 0, -.016), (.70, .054, .060, 0, -.008), (1, .050, .054)], n_seg=12, mats="couro", pesos=[{"thigh.R": .4, "shin.R": .6}] + [{"shin.R": 1}] * 4, expo=2.1), True)

    def greva(s_, t, h):
        b = np.radians(-112 + 224 * t)
        c = k + (ft - k) * (.16 + .82 * s_)
        r = np.interp(s_, (0, .12, .40, .8, 1), (.098, .092, .088, .068, .074))
        bico = .060 * max(0, 1 - s_ / .20) * max(0, 1 - abs(b) / .6)
        return c + v3(np.sin(b) * r, bico * 1.6, np.cos(b) * r * 1.16 + .016 * max(0, np.cos(b)) ** 5) + unit(v3(np.sin(b), 0, np.cos(b))) * h
    add(casca("greva", greva, 6, 9, ("aco", "aco_claro", "couro"), {"shin.R": 1}, borda=(.07, .07), relevo=.010, esp=.012), True)

    def joelho(u, v, h):
        return k + v3(u * .078, .024 + v * .120, .096 - abs(u) ** 1.5 * .060 + (1 - abs(v)) * .020) + Z * h
    add(painel("joelheira", [(-.55, .55), (0, 1.15), (.55, .55), (1, .05), (.50, -.55), (0, -1.0), (-.50, -.55), (-1, .05)], joelho, mats=("aco", "ouro"), pesos={"thigh.R": .4, "shin.R": .6}, moldura=.24, relevo=.012, fundo=.024, pico=.030, forro="couro"), True)
    bx = ft[0] + .004
    an = []
    for z, rx, h, ex in ((-.112, .044, .090, 2.8), (-.100, .060, .118, 3), (-.040, .066, .150, 2.8), (.030, .068, .142, 2.6), (.090, .072, .112, 2.5), (.160, .066, .086, 2.3), (.220, .042, .062, 2.1), (.258, .008, .036, 2.0)):
        an.append((v3(bx, .022 + h / 2, ft[2] + z), X * rx, Y * h / 2, ex))
    add(loft("bota", an, n_seg=14, mats="aco", pesos={"foot.R": 1}, fase=np.pi / 14), True)
    an = []
    for z, rx, h in ((-.126, .040, .036), (-.116, .064, .042), (-.040, .068, .036), (.030, .072, .036), (.110, .078, .038), (.180, .066, .038), (.236, .034, .036), (.272, .006, .026)):
        an.append((v3(bx, .040 - h / 2, ft[2] + z), X * rx, Y * h / 2, 4))
    add(loft("bota_sola", an, n_seg=12, mats="couro", pesos={"foot.R": 1}, fase=np.pi / 12), True)
    for i, (z, rx, h) in enumerate(((.020, .068, .146), (.120, .072, .106))):                                  # duas divisas de ouro no peito do pé
        add(loft("bota_ouro%d" % i, [(v3(bx, .022 + h * .5, ft[2] + z + dz), X * (rx + e) - Z * 0, Y * (h * .5 + e) - Z * .030, 2.5) for dz, e in ((-.010, -.012), (-.009, .008), (.011, .006), (.012, -.014))], n_seg=12, mats="ouro", pesos={"foot.R": 1}, fase=np.pi / 12, tampa=(False, False)), True)

    # ------------------------------------------------------------ braços: ombro e bíceps à mostra, manopla de aço com ponta no cotovelo
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    add(membro("braco", ua + (-.055, .010, 0), fa + unit(ha - fa) * .05, [(0, .056, .066), (.12, .074, .080), (.30, .074, .078), (.44, .064, .068), (.60, .064, .070), (.80, .052, .056), (1, .046, .050)], n_seg=14, mats="pele",
               pesos=[{"chest": .7, "upper_arm.R": .3}, {"chest": .3, "upper_arm.R": .7}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": .8, "forearm.R": .2}, {"upper_arm.R": .3, "forearm.R": .7}], expo=2.1), True)
    add(membro("manopla", fa, ha, [(.06, .046, .050), (.05, .074, .080), (.12, .080, .086), (.16, .072, .078), (.42, .066, .072), (.74, .054, .060), (.76, .062, .068), (.90, .062, .068), (.92, .044, .048)], n_seg=16,
               mats=["aco_claro", "ouro", "aco", "aco", "aco", "aco_claro", "ouro", "aco"], pesos={"forearm.R": 1}, tampa=(False, False), expo=2.2), True)
    u2 = unit(ha - fa)
    fora = unit(v3(1, 0, -.25) - u2 * (v3(1, 0, -.25) @ u2))

    def bico(u, v, h):
        c = fa + (ha - fa) * (.34 - v * .46)
        return c + np.cross(fora, u2) * u * .064 + fora * (.076 - u * u * .034 + (v + 1) * .016 + h)
    add(painel("manopla_bico", [(-.45, -.75), (0, -1.1), (.45, -.75), (1, .0), (.50, .55), (0, 1.25), (-.50, .55), (-1, .0)], bico, mats=("aco", "aco_claro"), pesos={"forearm.R": 1}, moldura=.28, relevo=.010, fundo=.012, pico=.012, forro="couro"), True)
    add(membro("pulso", fa, ha, [(.86, .042, .046), (1.02, .040, .044), (1.10, .040, .044)], n_seg=10, mats="luva", pesos=[{"forearm.R": 1}, {"forearm.R": .5, "hand.R": .5}, {"hand.R": 1}], expo=2.1), True)
    mp = lambda f, larg, esp, dn=0, dr=0: (mao(f, dr, dn), R0 * larg * S, N0 * esp * S, 2.8)
    add(loft("palma", [mp(-.010, .028, .026), mp(.012, .036, .028, .002), (mp(.050, .046, .028, .002, .001)), mp(.084, .048, .024, 0, -.001), mp(.102, .044, .017, 0, -.001)], n_seg=12, mats="luva", pesos=[{"forearm.R": .35, "hand.R": .65}] + [{"hand.R": 1}] * 4), True)
    add(loft("dorso", [(mao(.050, .000, -.026 - h), F0 * r * 1.25 * S, R0 * r * S, 2) for h, r in ((0, .036), (.008, .034), (.018, .006))], n_seg=4, mats="aco_claro", pesos={"hand.R": 1}), True)
    for d, (f0, r0, l, ra) in DEDOS.items():
        ps = [f0 - .012, f0 + .010, f0 + l[0] * .55, f0 + l[0], f0 + l[0] + l[1] * .55, f0 + sum(l) + .004, f0 + sum(l) + .026]
        rr = [ra * 1.12, ra * 1.18, ra * 1.02, ra * 1.10, ra * .98, ra * .80, ra * .10]                      # dedo termina em garra
        b1, b2 = d + "_1.R", d + "_2.R"
        wd = [{"hand.R": .8, b1: .2}, {b1: 1}, {b1: 1}, {b1: .5, b2: .5}, {b2: 1}, {b2: 1}, {b2: 1}]
        add(loft("dedo_" + d, [(mao(x, r0, 0), R0 * r * S, N0 * r * S, 2.2) for x, r in zip(ps, rr)], n_seg=7, mats=["luva"] * 3 + ["aco"] * 3, pesos=wd), True)
    p0, p1, p2 = POLEGAR
    d1, d2 = unit(p1 - p0), unit(p2 - p1)
    cur = [p0 - d1 * .012, p0 + d1 * .014, p1 - d1 * .012, p1 + d2 * .008, p2 - d2 * .010, p2 + d2 * .016]
    wd = [{"hand.R": .7, "polegar_1.R": .3}, {"polegar_1.R": 1}, {"polegar_1.R": .9, "polegar_2.R": .1}, {"polegar_1.R": .3, "polegar_2.R": .7}, {"polegar_2.R": 1}, {"polegar_2.R": 1}]
    add(tubo("dedo_polegar", cur, [x * S for x in (.019, .019, .016, .0155, .0135, .003)], n_seg=7, cima=tuple(N0), mats=["luva", "luva", "luva", "aco", "aco"], pesos=wd), True)

    # ------------------------------------------------------------ cabeça: queixo firme, lado raspado, franja caída para o outro
    add(loft("pescoco", [(v3(0, y, z), X * r, Z * r, 2) for y, r, z in ((1.52, .066, -.010), (1.58, .060, -.008), (1.68, .058, .002))], n_seg=12, mats="pele", pesos=[chest, {"chest": .5, "head": .5}, head]))
    dy = .035
    H = [(1.588, .028, .024, .088), (1.602, .050, .046, .072), (1.630, .076, .076, .042), (1.672, .092, .100, .020), (1.72, .101, .114, .008), (1.775, .104, .120, .000), (1.83, .099, .117, -.006), (1.875, .078, .094, -.010), (1.902, .036, .044, -.012)]
    add(loft("rosto", [(v3(0, y + dy, cz), X * rx, Z * rz) for y, rx, rz, cz in H], n_seg=20, mats="rosto", pesos=head, expo=2.2, fase=np.pi / 2))
    add(loft("nariz", [(v3(0, y + dy, z), X * r, Z * r * 1.15) for y, z, r in ((1.734, .116, .004), (1.704, .126, .009), (1.690, .128, .011), (1.681, .119, .005))], n_seg=6, mats="pele", pesos=head))
    add(bulbo("orelha", (.107, 1.750, -.010), (.014, .032, .021), n_seg=7, mats="pele", pesos=head), True)
    add(loft("raspado", [(v3(0, y + dy, cz), X * rx, Z * rz, 2.15) for y, rx, rz, cz in ((1.690, .098, .100, -.026), (1.735, .1085, .118, -.018), (1.790, .110, .1235, -.012), (1.840, .105, .121, -.012), (1.880, .085, .100, -.014))], n_seg=20, mats="raspado", pesos=head, tampa=(False, False)))
    cs = [(1.800, .112, .128, .040), (1.822, .119, .138, .038), (1.858, .116, .136, .026), (1.905, .096, .114, .014), (1.940, .056, .066, .004), (1.952, .014, .016, 0)]
    add(loft("cabelo", [(v3(-.004, y + dy, -.012), X * rx + Y * .012, Z * rz + Y * til, 2.1) for y, rx, rz, til in cs], n_seg=18, mats="cabelo", pesos=head))
    mecha = lambda nome, pts, perfil, cima=(0, 0, 1), ach=(1.0, .60), n=8: add(tubo(nome, suave([(x, y + dy, z) for x, y, z in pts], n), raios(perfil, n), n_seg=6, achata=ach, cima=cima, expo=2.0, mats="cabelo", pesos=head))
    # franja: tudo varrido para +X; o lado -X é o raspado
    mecha("franja_a", [(-.050, 1.915, .070), (.000, 1.905, .140), (.050, 1.850, .152), (.082, 1.785, .136), (.088, 1.738, .128)], (.030, .046, .042, .026, .002))
    mecha("franja_b", [(-.020, 1.925, .060), (.050, 1.905, .118), (.100, 1.850, .110), (.126, 1.780, .086), (.140, 1.720, .078)], (.030, .046, .044, .030, .002))
    mecha("franja_c", [(-.070, 1.905, .070), (-.055, 1.900, .136), (-.024, 1.855, .160), (.006, 1.808, .152), (.020, 1.776, .146)], (.026, .036, .034, .020, .002))
    mecha("franja_d", [(-.085, 1.895, .060), (-.092, 1.890, .112), (-.082, 1.856, .136), (-.070, 1.822, .132)], (.022, .028, .022, .002), n=6)
    mecha("lado_a", [(.070, 1.920, .010), (.128, 1.880, .030), (.142, 1.810, .024), (.138, 1.745, .034)], (.034, .044, .034, .002), cima=(1, 0, 0), n=7)
    mecha("lado_b", [(.064, 1.915, -.050), (.128, 1.870, -.050), (.144, 1.800, -.050), (.150, 1.735, -.060)], (.036, .046, .036, .002), cima=(1, 0, 0), n=7)
    for i, (x0, z0, x1, y1, z1, r) in enumerate(((-.050, .040, -.120, 1.965, .050, .044), (.000, .040, .050, 1.990, .095, .050), (.050, .010, .150, 1.945, .020, .048), (-.020, -.030, -.070, 1.995, -.060, .052),
                                                 (.030, -.050, .120, 1.960, -.120, .052), (-.040, -.080, -.110, 1.935, -.175, .052), (.010, -.100, .020, 1.915, -.220, .054), (.070, -.090, .165, 1.880, -.150, .046), (-.075, -.030, -.150, 1.915, -.050, .038))):
        m = v3((x0 + x1) / 2, (1.915 + y1) / 2 + .018, (z0 + z1) / 2)
        mecha("espeto%d" % i, [(x0, 1.905, z0), tuple(m), (x1, y1, z1)], (r, r * 1.05, r * .70, .002), cima=(1, 0, .3), ach=(1, .75), n=6)
    for i, x in enumerate((-.055, .0, .055)):
        mecha("nuca%d" % i, [(x, 1.840, -.125), (x * 1.1, 1.760, -.142), (x * 1.3, 1.690, -.140)], (.040, .036, .002), n=5)

    # ------------------------------------------------------------ lâmina: aço claro facetado, fio de luz roxa na curva de fora, guarda em losango
    o = J["lam_1"]
    wl = {"lam_1": 1}
    zs = np.linspace(0, 1, 9)
    fio_x = lambda t: -.075 - .110 * np.sin(np.pi * np.clip(t, 0, 1) * .55) ** 1.1 + .245 * t ** 2.2 * .90        # curva de fora
    an, luz = [], []
    for t in zs:
        z = .10 + .78 * t
        ext, dor = fio_x(t), np.interp(t, (0, .10, .5, .85, 1), (.052, .064, .022, .018, .040))
        c, meia = (ext + dor) / 2, max(.003, (dor - ext) / 2 * (1 if t < .99 else .05))
        an.append((o + v3(c, 0, z), X * meia, Y * np.interp(t, (0, .5, 1), (.024, .018, .003)), 1.35))
        luz.append(o + v3(c - meia * .97, 0, z))
    add(loft("lam", an, n_seg=8, mats="lamina", pesos=wl, tampa=(True, False)))
    add(tubo("lam_fio", np.array(luz[1:] + [o + v3(.052, 0, .935)]), raios((.012, .021, .024, .022, .004), 9), n_seg=4, achata=(1.15, .62), cima=(0, 1, 0), mats="fio", pesos=wl))
    add(loft("lam_guarda", [(o + v3(0, h, .045), X * .082 * q_, Z * .112 * q_, 2) for h, q_ in ((-.034, .60), (-.022, 1.0), (.022, 1.0), (.034, .60))], n_seg=4, mats="ouro", pesos=wl))
    for s in (1, -1):
        add(loft("lam_gema%d" % s, [(o + v3(0, s * h, .045), X * .046 * q_, Z * .064 * q_, 2) for h, q_ in ((.030, 1), (.042, .55), (.046, .01))], n_seg=4, mats="gema", pesos=wl))
    add(loft("lam_cauda", [(o + v3(x, 0, z), X * a, Y * b, 1.6) for x, z, a, b in ((.0, -.03, .034, .020), (.010, -.10, .042, .020), (.004, -.17, .024, .014), (-.012, -.255, .002, .002))], n_seg=6, mats="aco", pesos=wl))
    base = [p for p in P if p.nome.startswith("lam")]
    for i in range(1, 6):
        for p in base:
            P.append(clonar(p, p.nome + "_c%d" % i, np.eye(3), v3(.6 * i, 0, 0), 1.0, {"lam_%d" % (i + 1): 1}))
    # cabeça um pouco maior que a real: é por ela que se reconhece o herói de cima
    c0 = v3(0, 1.635, 0)
    for p in P:
        for i, w_ in enumerate(p.W):
            if w_.get("head", 0) > .9:
                p.V[i] = c0 + (p.V[i] - c0) * CABECA
    return P
