"""Corpo do Sirius, peça por peça, lido da folha de personagem dele: casaco marinho e roxo de filete dourado, ombreiras em ponta,
coroa alta, capa rasgada, cajado com cabeça de lobo e um aro de tambores atrás dos ombros. Medidas em metros do jogo.
Rosto, mãos, pernas e gola saem do Gravion (ferramentas/gravion/modelo.py), vestidos com as cores daqui; as formas são da Vesper.
Onde mudar a proporção: JUNTAS (esqueleto) e os números de cada peça em montar(). Cajado, cristal e tambores (tamb_1 a tamb_8)
são ossos soltos: quem os arruma é a pose (poses.py)."""
import importlib.util
import os
import numpy as np
from malha import v3, unit, loft, membro, tubo, painel, pano, espelhar

_s = importlib.util.spec_from_file_location("modelo_gravion", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../gravion/modelo.py"))
_g = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_g)
suave, raios, clonar, CABECA = _g.suave, _g.raios, _g.clonar, _g.CABECA
F0, R0, DEDOS = _g.F0, _g.R0, _g.DEDOS

NOME = "Sirius"
MALHAS = ("Sirius_Corpo", "Sirius_Cajado", "Sirius_Tambores")
ARMA = ("caj",)
GRUPOS = (("caj",), ("tamb",))
SOLTOS = ("aba", "lado", "lam")
JUNTAS = {b: x for b, x in _g.JUNTAS.items() if not b.startswith(SOLTOS)}
# longe do corpo, para a sombra de contato não manchar ninguém
JUNTAS["cajado"] = ("Root", (2.0, 1.25, 0))
JUNTAS["cristal"] = ("cajado", (2.0, 2.02, .105))
# aro de tambores: em repouso ele fica inteiro longe do corpo; poses.py o traz para trás dos ombros
N_TAMB = 8
RAIO_ARO = .56
CENTRO_ARO = v3(3.6, 1.2, 0)
TAMBORES = ["tamb_%d" % (i + 1) for i in range(N_TAMB)]


def no_aro(i, raio=RAIO_ARO):
    """ponto do aro: 0 = em cima, uma volta = N_TAMB"""
    a = 2 * np.pi * i / N_TAMB
    return CENTRO_ARO + v3(np.sin(a), np.cos(a), 0) * raio


for _i, _b in enumerate(TAMBORES):
    JUNTAS[_b] = ("Root", tuple(no_aro(_i)))

_CL = [(.200, 1.520, -.100), (.300, 1.200, -.235), (.390, .860, -.330), (.480, .520, -.420), (.560, .200, -.500)]
_ABA = [(.125, 1.050, .085), (.200, .820, .125), (.265, .580, .120), (.320, .330, .090)]
_m = lambda pts: [(-x, y, z) for x, y, z in pts]
CORRENTES = {
    "capa_c": ("chest", [(0, 1.560, -.130), (0, 1.200, -.270), (0, .860, -.370), (0, .520, -.460), (0, .200, -.550)]),
    "capa_r": ("chest", _CL), "capa_l": ("chest", _m(_CL)),
    "aba_r": ("hips", _ABA), "aba_l": ("hips", _m(_ABA)),
}
for _n, (_pai, _pts) in CORRENTES.items():
    for _i, _q in enumerate(_pts[:-1]):
        JUNTAS["%s_%d" % (_n, _i + 1)] = (_pai if _i == 0 else "%s_%d" % (_n, _i), _q)
OSSOS = list(JUNTAS)
J = {b: v3(*JUNTAS[b][1]) for b in OSSOS}

# peças do Gravion que servem aqui e a cor nova de cada material
DO_GRAVION = ("rosto", "nariz", "orelha", "pescoco", "gola", "palma", "dorso", "dedo_", "pulso", "coxa", "canela", "greva", "joelheira", "bota", "manopla")
TROCA = {"azul": "marinho", "azul_escuro": "roxo", "aco": "armad", "aco_claro": "ouro", "luva": "pele", "couro": "couro", "calca": "calca", "ouro": "ouro", "pele": "pele", "rosto": "rosto"}


def troca_lado(b):
    if b.endswith((".R", ".L")):
        return b[:-1] + ("L" if b[-1] == "R" else "R")
    for a in ("aba", "capa"):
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

    def add(p, par=False, liso=None):
        if liso:
            p.liso = liso
        P.append(p)
        if par:
            q = espelhar(p, troca_lado)
            if liso:
                q.liso = liso
            P.append(q)
        return p
    X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)
    hips, spine, chest, head = {"hips": 1}, {"spine": 1}, {"chest": 1}, {"head": 1}
    anel = lambda lst, e=2.3: [(v3(0, y, cz), X * rx, Z * rz, e) for y, rx, rz, cz in lst]

    # ------------------------------------------------------------ do Gravion: rosto, mãos, pernas, manoplas e gola
    for p in _g.montar():
        if p.nome.startswith(DO_GRAVION):
            p.M = [TROCA.get(m, m) for m in p.M]
            if p.nome.startswith(("dorso", "dedo_")):
                p.M = ["pele"] * len(p.M)
            if p.nome.startswith(("joelheira", "greva", "bota", "manopla_bico")):
                p.liso = 20
            P.append(p)

    # ------------------------------------------------------------ tronco: casaco fechado, lapelas roxas e zíper em raio (pintura)
    add(loft("casaco", anel([(1.050, .148, .116, .000), (1.130, .138, .106, .001), (1.220, .146, .110, .002), (1.320, .178, .130, .004), (1.420, .202, .144, .004), (1.490, .196, .132, .000), (1.540, .140, .104, -.006), (1.575, .080, .076, -.008)]),
             n_seg=24, mats="marinho", pesos=[hips, {"hips": .4, "spine": .6}, spine, {"spine": .3, "chest": .7}, chest, chest, chest, chest], fase=np.pi / 2))

    def estrela(nome, c, nn, r, esp, pesos, pontas=8, alto=1.0):
        nn = unit(nn)
        a = unit(np.cross(Y, nn))
        b = np.cross(nn, a)
        cont = []
        for k in range(pontas * 2):
            g = np.pi / 2 + k * np.pi / pontas
            q = (1.0 if k % 4 == 0 else .62) if k % 2 == 0 else .27
            cont.append((np.cos(g) * q, np.sin(g) * q * (alto if k % 8 == 4 else 1)))
        add(painel(nome, cont, lambda u, v, h: c + a * u * r + b * v * r + nn * (h + esp), mats=("ouro", "ouro"), pesos=pesos, moldura=.5, relevo=.006, fundo=esp, pico=esp, forro="ouro_escuro"), liso=20)
    # cinto largo de couro, estrela no meio e duas pendentes
    add(loft("cinto", [(v3(0, y, .002), X * rx, Z * rz, 2.4) for y, rx, rz in ((1.034, .150, .120), (1.030, .170, .140), (1.128, .158, .128), (1.130, .134, .106))], n_seg=20, mats="couro", pesos=hips, tampa=(False, False)))
    for k, y in enumerate((1.036, 1.120)):
        add(loft("cinto_fio%d" % k, [(v3(0, y + d, .002), X * (.166 - k * .011 + e), Z * (.136 - k * .011 + e), 2.4) for d, e in ((-.009, -.004), (-.008, .008), (.008, .008), (.009, -.004))], n_seg=20, mats="ouro", pesos=hips, tampa=(False, False)))
    estrela("fivela", v3(0, 1.082, .140), (0, .05, 1), .098, .018, hips, alto=1.35)
    for s in (-1, 1):
        estrela("pend%d" % s, v3(s * .085, .965, .150), (s * .25, .1, 1), .055, .012, {"hips": .7, "aba_%s_1" % ("r" if s > 0 else "l"): .3}, alto=1.8)
    add(loft("quadril", anel([(.880, .080, .085, 0), (.930, .136, .114, 0), (1.000, .156, .126, 0), (1.060, .150, .118, 0)]), n_seg=16, mats="calca", pesos=hips))

    # ------------------------------------------------------------ ombreiras: três folhas em ponta, viradas para fora
    for nome, base, ponta, larg, alto, mat, w in (("ombro_a", (.085, 1.600, -.010), (.490, 1.655, -.035), .175, .060, "marinho", {"chest": .55, "upper_arm.R": .45}),
                                                  ("ombro_b", (.130, 1.525, .000), (.440, 1.500, -.020), .150, .048, "roxo", {"chest": .3, "upper_arm.R": .7}),
                                                  ("ombro_c", (.180, 1.450, .000), (.400, 1.365, -.010), .120, .036, "marinho", {"chest": .1, "upper_arm.R": .9})):
        A, B = v3(*base), v3(*ponta)
        e = B - A
        sobe = unit(np.cross(Z, e))

        def folha(u, v, h, A=A, e=e, sobe=sobe, larg=larg, alto=alto):
            t = (v + 1) / 2
            return A + e * t + Z * u * larg * (1 - .10 * t) + sobe * (alto * (1 - u * u) * (1.15 - .8 * t) - .080 * abs(u) ** 1.6 * (1 - .4 * t) + h)
        add(painel(nome, [(-.80, -1), (0, -1.05), (.80, -1), (1, -.45), (.84, .15), (.40, .48), (0, 1.0), (-.40, .48), (-.84, .15), (-1, -.45)], folha, mats=(mat, "ouro"), pesos=w, moldura=.16, relevo=.014, fundo=.018, pico=.020, forro="marinho_escuro"), True, liso=24)

    # ------------------------------------------------------------ mangas
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    add(membro("manga", ua + (-.055, .010, 0), fa + unit(ha - fa) * .06, [(0, .062, .072), (.12, .082, .088), (.30, .080, .086), (.60, .070, .076), (.85, .064, .068), (1, .062, .066)], n_seg=12, mats="marinho",
               pesos=[{"chest": .7, "upper_arm.R": .3}, {"chest": .3, "upper_arm.R": .7}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": .7, "forearm.R": .3}, {"upper_arm.R": .25, "forearm.R": .75}], expo=2.1), True)

    # ------------------------------------------------------------ abas da frente: folhas compridas de beira dourada
    nome, nu, nv = "aba_r", 7, 11
    C = suave(CORRENTES[nome][1], nv)
    G = np.zeros((nu, nv, 3))
    for j in range(nv):
        t = j / (nv - 1)
        l, e = np.interp(t, (0, .3, .66, .86, 1), (.105, .125, .110, .062, .004)), unit(v3(.62 + .1 * t, .04, -.62))
        nn = unit(np.cross(e, unit(C[min(j + 1, nv - 1)] - C[max(j - 1, 0)])))
        for i, u in enumerate(np.linspace(-1, 1, nu)):
            G[i, j] = C[j] + e * l * (u + .25 * t) + nn * .016 * (1 - u * u)
    pab = lambda i, j: hips if j == 0 else peso_corrente(nome, j / (nv - 1))
    p = pano(nome, G, .011, ("marinho", "roxo"), pab)
    f0 = p.F[0]
    if np.cross(p.V[f0[1]] - p.V[f0[0]], p.V[f0[2]] - p.V[f0[0]]) @ v3(.6, .1, 1) < 0:
        G = G[::-1]
        p = pano(nome, G, .011, ("marinho", "roxo"), pab)
    add(p, True)
    for k, lin in enumerate((0, nu - 1)):
        add(tubo("aba_r_filete%d" % k, G[lin], raios((.010, .012, .012, .007), nv), n_seg=4, mats="ouro", pesos=[pab(0, j) for j in range(nv)], cima=(.2, .1, 1)), True)

    # ------------------------------------------------------------ capa: três correntes e barra em pontas rasgadas
    nu, nv = 21, 13
    us = np.linspace(-1, 1, nu)
    cs = {n: suave(CORRENTES[n][1], 60) for n in ("capa_l", "capa_c", "capa_r")}
    # comprimento de cada coluna: pontas compridas e rasgos fundos, nunca iguais
    comp = np.array([.98, .74, 1.0, .70, .90, .66, .95, .72, .88, .60, .80, .62, .90, .70, .97, .68, .88, .72, 1.0, .76, .96])
    G, TT = np.zeros((nu, nv, 3)), np.zeros((nu, nv))
    for i, u in enumerate(us):
        lado = cs["capa_r"] if u > 0 else cs["capa_l"]
        for j in range(nv):
            t = j / (nv - 1)
            t = t * (1 + (comp[i] - 1) * t ** 2)
            TT[i, j] = t
            k = t * 59
            a = int(min(58, k))
            q = lambda c: c[a] + (c[a + 1] - c[a]) * (k - a)
            au = abs(u) * 1.12
            G[i, j] = q(cs["capa_c"]) + (q(lado) - q(cs["capa_c"])) * au + Z * (.050 * np.sin(u * 9 + .6) * t - .035 * (1 - u * u) * t)

    def pcapa(i, j):
        if j == 0:
            return chest
        k = min(1, abs(us[i]))
        d = {b: w * (1 - k) for b, w in peso_corrente("capa_c", TT[i, j]).items()}
        for b, w in peso_corrente("capa_r" if us[i] > 0 else "capa_l", TT[i, j]).items():
            d[b] = d.get(b, 0) + w * k
        return {b: w for b, w in d.items() if w > 1e-4}
    p = pano("capa", G, .014, ("capa", "capa_dentro"), pcapa)
    f0 = p.F[len(p.F) // 4 * 2 // 2]
    if np.cross(p.V[f0[1]] - p.V[f0[0]], p.V[f0[2]] - p.V[f0[0]]) @ v3(0, .1, -1) < 0:
        p = pano("capa", G, .014, ("capa_dentro", "capa"), pcapa)
    add(p)
    add(tubo("capa_barra", G[:, -1], [.011] * nu, n_seg=4, mats="ouro", pesos=[pcapa(i, nv - 1) for i in range(nu)], cima=(0, .2, 1)))
    for k, i in enumerate((0, nu - 1)):
        add(tubo("capa_beira%d" % k, G[i], [.011] * nv, n_seg=4, mats="ouro", pesos=[pcapa(i, j) for j in range(nv)], cima=(1, 0, .2)))

    # ------------------------------------------------------------ cabelo branco para trás e coroa alta
    mecha = lambda nome, pts, perfil, cima=(0, 0, 1), ach=(1.0, .60), n=8: add(tubo(nome, suave(pts, n), raios(perfil, n), n_seg=6, achata=ach, cima=cima, expo=2.0, mats="cabelo", pesos=head))
    add(loft("cabelo", [(v3(0, y + .035, -.018), X * rx + Y * 0, Z * rz + Y * til, 2.1) for y, rx, rz, til in ((1.770, .108, .118, .060), (1.800, .114, .130, .058), (1.850, .112, .132, .040), (1.905, .092, .112, .020), (1.940, .054, .066, .006), (1.952, .012, .014, 0))], n_seg=18, mats="cabelo", pesos=head))
    for s in (-1, 1):
        mecha("lado_a%d" % s, [(s * .100, 1.900, .070), (s * .122, 1.860, .000), (s * .130, 1.810, -.090), (s * .170, 1.790, -.210)], (.024, .040, .040, .003), cima=(1, 0, 0))
        mecha("lado_b%d" % s, [(s * .102, 1.850, .060), (s * .118, 1.800, .000), (s * .118, 1.740, -.090), (s * .150, 1.700, -.190)], (.018, .034, .036, .003), cima=(1, 0, 0))
        mecha("lado_c%d" % s, [(s * .070, 1.960, .020), (s * .100, 1.940, -.080), (s * .130, 1.900, -.180), (s * .200, 1.900, -.290)], (.030, .046, .038, .003), cima=(1, 0, .3))
        mecha("cost%d" % s, [(s * .070, 1.900, .096), (s * .100, 1.850, .076), (s * .106, 1.780, .058), (s * .102, 1.735, .056)], (.012, .018, .016, .003), cima=(1, 0, 0), n=6)
    for i, (x, y1, z1) in enumerate(((-.075, 1.730, -.260), (.000, 1.690, -.290), (.075, 1.740, -.270), (-.040, 1.860, -.330), (.045, 1.850, -.340))):
        mecha("nuca%d" % i, [(x * .6, 1.945, -.050), (x, 1.900, -.150), (x * 1.3, 1.810, -.190), (x * 1.8, y1, z1)], (.040, .054, .046, .003))
    cy, cz, rx, rz = 1.905, -.005, .118, .136
    add(loft("coroa", [(v3(0, cy + h, cz), X * (rx + e), Z * (rz + e) + Y * .022, 2.1) for h, e in ((-.026, -.010), (-.028, .010), (.000, .016), (.030, .012), (.032, -.008))], n_seg=24, mats="ouro", pesos=head, tampa=(False, False)), liso=30)
    for i, (g, h, r) in enumerate(((0, .330, .040), (30, .190, .032), (-30, .190, .032), (60, .250, .034), (-60, .250, .034), (100, .150, .028), (-100, .150, .028), (140, .180, .030), (-140, .180, .030), (180, .200, .032))):
        a = np.radians(g)
        f, l = v3(np.sin(a), 0, np.cos(a)), v3(np.cos(a), 0, -np.sin(a))
        c = v3(np.sin(a) * rx * 1.06, cy + .010 + .022 * np.cos(a), cz + np.cos(a) * rz * 1.06)
        add(loft("coroa_p%d" % i, [(c + Y * h * t + f * (.022 * np.sin(t * 2.6)), l * r * q, f * r * .55 * q, 2) for t, q in ((-.06, .7), (.12, .95), (.30, .55), (.42, .72), (1, .02))], n_seg=4, mats="ouro", pesos=head, tampa=(True, False)), liso=18)
    add(loft("coroa_gema", [(v3(0, cy + .034, cz + rz * 1.06 + .022 + h), X * .017 * q, Y * .030 * q, 2) for h, q in ((0, 1), (.012, .6), (.018, .01))], n_seg=4, mats="cristal", pesos=head), liso=15)

    # ------------------------------------------------------------ cajado: haste torta de madeira, colar de ouro e cabeça de lobo de boca aberta
    o, w = J["cajado"], {"cajado": 1}
    curva = [o + v3(.010 * np.sin(y * 7), y, .008 * np.cos(y * 5)) for y in np.linspace(-1.18, .52, 12)]
    add(tubo("caj_haste", curva, raios((.020, .023, .022, .025, .024, .028), 12), n_seg=7, mats="madeira", pesos=w, cima=(0, 0, 1)), liso=30)
    q4 = lambda y, r, k=1.0: (o + Y * y, X * r, Z * r * k, 2)
    add(loft("caj_pe", [q4(-1.06, .026), q4(-1.08, .046), q4(-1.13, .050), q4(-1.24, .002)], n_seg=6, mats="ouro", pesos=w), liso=18)
    add(loft("caj_colar", [q4(.30, .026), q4(.32, .050), q4(.36, .036), q4(.40, .062), q4(.45, .040), q4(.50, .076), q4(.55, .050), q4(.57, .036)], n_seg=6, mats="ouro", pesos=w), liso=18)
    for i, (y, g, r) in enumerate(((.24, 40, .10), (.14, 200, .09), (.40, 120, .12), (.42, 300, .12))):
        a = np.radians(g)
        d = v3(np.sin(a), 0, np.cos(a))
        add(tubo("caj_farpa%d" % i, [o + Y * y + d * .015, o + Y * (y + .035) + d * r * .6, o + Y * (y + .10) + d * r], (.018, .014, .001), n_seg=4, mats="ouro", pesos=w, cima=(0, 1, .1)), liso=18)
    c = o + v3(0, .77, 0)                                    # meio da boca: a cabeça olha para +Z
    # crânio e focinho de cima, maxilar de baixo, nuca que os junta
    cr = lambda lst: [(c + v3(0, y, z), X * a, Y * b + Z * inc, 2.2) for z, y, a, b, inc in lst]
    add(loft("caj_cranio", cr([(-.205, .040, .030, .040, 0), (-.150, .075, .105, .105, 0), (-.060, .118, .128, .088, 0), (.040, .140, .104, .066, 0), (.120, .148, .072, .050, 0), (.215, .150, .056, .044, 0), (.262, .150, .030, .028, 0)]), n_seg=8, mats="lobo", pesos=w), liso=12)
    add(loft("caj_queixo", cr([(-.170, -.020, .050, .060, 0), (-.090, -.090, .094, .060, 0), (.010, -.128, .080, .040, 0), (.110, -.142, .058, .030, 0), (.190, -.140, .034, .022, 0)]), n_seg=8, mats="lobo", pesos=w), liso=12)
    add(loft("caj_nuca", [(c + v3(0, y, z), X * a, Z * b, 2.2) for y, z, a, b in ((-.215, -.010, .042, .044), (-.150, -.060, .075, .070), (-.040, -.120, .098, .066), (.080, -.120, .092, .070))], n_seg=8, mats="lobo", pesos=w), liso=12)
    for s in (-1, 1):
        add(loft("caj_orelha%d" % s, [(c + v3(s * x, y, z), X * a, Z * b, 2) for x, y, z, a, b in ((.070, .150, -.090, .040, .050), (.092, .260, -.105, .034, .040), (.118, .420, -.130, .018, .020), (.140, .560, -.150, .001, .001))], n_seg=4, mats="lobo", pesos=w), liso=12)
        add(loft("caj_orfio%d" % s, [(c + v3(s * x, y, z), X * a, Z * b, 2) for x, y, z, a, b in ((.074, .150, -.050, .018, .010), (.096, .262, -.072, .012, .010), (.120, .400, -.112, .002, .002))], n_seg=4, mats="ouro", pesos=w), liso=12)
        add(loft("caj_olho%d" % s, [(c + v3(s * (.088 + h), .150, .050), Z * .026 * q, Y * .012 * q, 2) for h, q in ((-.01, 1), (.012, .7), (.016, .02))], n_seg=4, mats="cristal", pesos=w))
        for i, (y, z, g, l) in enumerate(((.110, -.120, 35, .130), (.010, -.130, 0, .150), (-.090, -.090, -35, .120))):       # juba de espinhos de ouro
            a = np.radians(g)
            d = v3(s * np.cos(a), np.sin(a), -.35)
            b0 = c + v3(s * .070, y, z)
            add(tubo("caj_juba%d%d" % (s, i), [b0, b0 + d * l * .5, b0 + d * l + Y * .02], (.028, .020, .001), n_seg=4, mats="ouro", pesos=w, cima=(0, .2, 1)), liso=12)
        for i, (z, l) in enumerate(((.225, .085), (.165, .045), (.105, .050), (.045, .040))):                                   # presas de cima e de baixo
            x = s * np.interp(z, (.0, .215), (.080, .038))
            add(loft("caj_presa%d%d" % (s, i), [(c + v3(x, .112 - l * t, z), X * .013 * q, Z * .014 * q, 2) for t, q in ((-.25, 1), (.3, .8), (1, .03))], n_seg=4, mats="ouro", pesos=w), liso=15)
            z2 = z - .040
            x = s * np.interp(z2, (.0, .19), (.066, .030))
            add(loft("caj_dente%d%d" % (s, i), [(c + v3(x, -.118 + l * .85 * t, z2), X * .012 * q, Z * .013 * q, 2) for t, q in ((-.25, 1), (.3, .8), (1, .03))], n_seg=4, mats="ouro", pesos=w), liso=15)
    k = J["cristal"]
    add(loft("caj_cristal", [(k + Y * h, X * r, Z * r, 2) for h, r in ((-.115, .002), (-.030, .052), (.035, .056), (.115, .002))], n_seg=6, mats="cristal", pesos={"cristal": 1}, tampa=(False, False)), liso=8)

    # ------------------------------------------------------------ aro: disco com moldura de ouro e pele pintada dos dois lados
    o, w = J["tamb_1"], {"tamb_1": 1}
    volta = [(np.cos(g), np.sin(g)) for g in np.linspace(0, 2 * np.pi, 14, endpoint=False)]
    for lado, nome in ((1, "tamb_pele0"), (-1, "tamb_pele1")):
        add(painel(nome, volta, lambda u, v, h, s=lado: o + X * u * .165 * s + Y * v * .165 + Z * s * (.020 + h), mats=("couro_luz", "ouro"), pesos=w, moldura=.13, relevo=.016, fundo=.021, pico=.006), liso=25)
    base = [p for p in P if p.nome.startswith("tamb")]
    for i in range(1, N_TAMB):
        for p in base:
            q = clonar(p, p.nome + "_c%d" % i, np.eye(3), J[TAMBORES[i]] - o, 1.0, {TAMBORES[i]: 1})
            if hasattr(p, "liso"):
                q.liso = p.liso
            P.append(q)
    # a cinta que liga os discos: ouro com um sulco escuro no meio, cada trecho preso aos dois vizinhos
    for i in range(N_TAMB):
        ts = np.linspace(.26, .74, 5)
        pes = [{TAMBORES[i]: 1 - t, TAMBORES[(i + 1) % N_TAMB]: t} for t in ts]
        for nome, larg, fundo_, mat in (("tamb_cinta", .034, .015, "ouro"), ("tamb_sulco", .012, .019, "tambor")):
            aneis = [(no_aro(i + t), (no_aro(i + t) - CENTRO_ARO) / RAIO_ARO * larg, Z * fundo_, 6) for t in ts]
            add(loft("%s%d" % (nome, i), aneis, n_seg=4, mats=mat, pesos=pes, tampa=(False, False), fase=np.pi / 4), liso=20)
    return P
