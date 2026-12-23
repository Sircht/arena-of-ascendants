"""Corpo do Valeron, peça por peça. Medidas em metros do jogo, lidas do sheet
"Valeron - sheet fundo cinza.jpg". Proporção: 5,9 cabeças de altura (régua normal do projeto).
Coordenadas do jogo: Y para cima, frente em +Z, lado ".R" (direita dele, mão da espada) em +X.
Onde mudar a proporção: JUNTAS (esqueleto) e os números de cada peça.

As ferramentas de forma (loft, tubo, painel...) vêm de ferramentas/brom/malha.py, só leitura:
lá cada peça tem duas formas (Brom e Colosso); aqui as duas são iguais."""
import os
import sys
import numpy as np
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../brom"))
import malha as M
from malha import v3, unit

X, Y, Z = v3(1, 0, 0), v3(0, 1, 0), v3(0, 0, 1)

# osso: (pai, posição). Nomes no padrão do repositório.
JUNTAS = {
    "Root": (None, (0, 0, 0)),
    "hips": ("Root", (0, 1.06, 0)),
    "spine": ("hips", (0, 1.20, 0)),
    "chest": ("spine", (0, 1.42, 0)),
    "neck": ("chest", (0, 1.79, -.01)),
    "head": ("neck", (0, 1.87, .01)),
    "ombro.R": ("chest", (.335, 1.70, -.01)),
    "upper_arm.R": ("chest", (.335, 1.70, -.01)),
    "forearm.R": ("upper_arm.R", (.455, 1.375, -.02)),
    "hand.R": ("forearm.R", (.525, 1.055, .02)),
    "espada": ("hand.R", (.540, .955, .035)),
    "ombro.L": ("chest", (-.335, 1.70, -.01)),
    "upper_arm.L": ("chest", (-.335, 1.70, -.01)),
    "forearm.L": ("upper_arm.L", (-.455, 1.375, -.02)),
    "hand.L": ("forearm.L", (-.525, 1.055, .02)),
    "thigh.R": ("hips", (.125, 1.02, 0)),
    "shin.R": ("thigh.R", (.165, .575, .025)),
    "foot.R": ("shin.R", (.190, .135, -.02)),
    "thigh.L": ("hips", (-.125, 1.02, 0)),
    "shin.L": ("thigh.L", (-.165, .575, .025)),
    "foot.L": ("shin.L", (-.190, .135, -.02)),
    "aba_1": ("hips", (0, 1.10, .20)),
    "aba_2": ("aba_1", (0, .79, .235)),
}
# saia do casaco: um osso por pano em volta da cintura (graus, 0 = frente, + = lado +X)
SAIAS = {"saia_FR": 40, "saia_R": 88, "saia_TR": 138, "saia_FL": -40, "saia_L": -88, "saia_TL": -138}
COMP_SAIA = {"saia_FR": .44, "saia_R": .47, "saia_TR": .47, "saia_FL": .44, "saia_L": .47, "saia_TL": .47}


def cintura(ang, extra=0.0):
    a = np.radians(ang)
    s, c = np.sin(a), np.cos(a)
    e = 2 / 2.3
    return v3(np.sign(s) * abs(s) ** e * (.215 + extra), 0, np.sign(c) * abs(c) ** e * (.175 + extra))


for _n, _a in SAIAS.items():
    JUNTAS[_n] = ("hips", tuple(cintura(_a) + (0, 1.13, 0)))


def capa(u, t):
    """Superfície da capa em repouso. u de -1 (lado .L) a 1; t de 0 (ombro) a 1 (barra)."""
    x = u * (.335 + .20 * t ** .9)
    y = 1.735 - .05 * abs(u) ** 2 - 1.38 * t - .035 * np.cos(u * np.pi) * t
    z = -.185 - .265 * t ** .85 + abs(u) ** 2.2 * (.13 + .05 * t)
    z += .030 * t ** .7 * np.cos(u * np.pi * 3.0)        # dobras verticais esculpidas
    return v3(x, y, z)


# capa: 3 colunas x 4 elos. "capa_*_1..3" também recebem a mola do jogo (giro e freada);
# "pano_*_4" é a barra e só segue a física gravada nos clipes.
COLS = {"r": .78, "c": 0.0, "l": -.78}
ELOS = 4


def osso_capa(c, i):
    return ("capa_%s_%d" if i < 4 else "pano_%s_%d") % (c, i)


for _c, _u in COLS.items():
    for _i in range(1, ELOS + 1):
        JUNTAS[osso_capa(_c, _i)] = ("chest" if _i == 1 else osso_capa(_c, _i - 1), tuple(capa(_u, (_i - 1) / ELOS)))
ROSTO = v3(0, 1.86, .015)            # origem do desenho do rosto
PONTA_CAPA = {c: capa(u, 1.0) for c, u in COLS.items()}

OSSOS = list(JUNTAS)
J = {b: v3(*JUNTAS[b][1]) for b in OSSOS}
G_ = J["espada"]                      # centro do punho no cabo


def troca_lado(b):
    if b.endswith(".R"):
        return b[:-2] + ".L"
    if b.startswith("saia_"):
        return b[:-1] + "L"
    return b


# ---------------------------------------------------------------- atalhos (uma forma só)
def loft(nome, an, **kw):
    return M.loft(nome, [an, an], **kw)


def membro(nome, A, B, perfil, **kw):
    return M.membro(nome, [(A, B)] * 2, [perfil] * 2, **kw)


def tubo(nome, pts, raios, **kw):
    return M.tubo(nome, [pts] * 2, [raios] * 2, **kw)


def bulbo(nome, c, r, giro=0, **kw):
    return M.bulbo(nome, [c, c], [r, r], giro=(giro, giro), **kw)


def painel(nome, cont, sup, **kw):
    return M.painel(nome, cont, lambda f, u, v, h: sup(u, v, h), **kw)


def casca(nome, sup, *a, **kw):
    return M.casca(nome, [sup, sup], *a, **kw)


def forro(nome, sup, *a, **kw):
    return M.forro(nome, [sup, sup], *a, **kw)


def anel(y, rx, rz, z=0.0, e=2.4, x=0.0):
    return (v3(x, y, z), X * rx, Z * rz, e)


# y, meia largura, meia profundidade, z, expoente
TORSO = [(.96, .17, .145, 0, 2.6), (1.05, .205, .165, 0, 2.5), (1.15, .200, .155, 0, 2.4), (1.24, .190, .148, 0, 2.4),
         (1.36, .222, .168, .005, 2.5), (1.48, .268, .195, .012, 2.6), (1.60, .292, .205, .010, 2.7), (1.70, .270, .185, 0, 2.6),
         (1.77, .170, .135, -.01, 2.3), (1.82, .098, .098, -.01, 2)]


def pele_torso(ang, y, h=0.0):
    """Ponto na superfície do tronco: ang em graus (0 = frente), h = afastamento."""
    ys = [r[0] for r in TORSO]
    rx, rz, cz, e = (np.interp(y, ys, [r[i] for r in TORSO]) for i in (1, 2, 3, 4))
    a = np.radians(ang)
    s, c = np.sin(a), np.cos(a)
    e = 2 / e
    return v3(np.sign(s) * abs(s) ** e * (rx + h), y, cz + np.sign(c) * abs(c) ** e * (rz + h))


def montar():
    P = []

    def add(p, par=False):
        P.append(p)
        if par:
            P.append(M.espelhar(p, troca_lado))
        return p

    # ============================================================ tronco
    w = [{"hips": 1}] * 3 + [{"hips": .45, "spine": .55}, {"spine": .75, "chest": .25}, {"spine": .2, "chest": .8}] + [{"chest": 1}] * 4
    add(loft("tronco", [anel(y, rx, rz, z, e) for y, rx, rz, z, e in TORSO], n_seg=20, mats="casaco", pesos=w))
    pc = {"chest": 1}

    # peitoral vinho com moldura de ouro
    def peito(s, t, h):
        a = -66 + 132 * s
        y = 1.685 - (.30 + .06 * np.cos(np.radians(a * 1.36))) * t
        return pele_torso(a, y, .028 + h + .022 * np.sin(np.pi * min(1, t * 1.25)) * np.cos(np.radians(a * .8)))
    add(casca("peitoral", peito, 8, 4, mats=("vinho", "ouro"), pesos=pc, borda=(.055, .10), relevo=.013, aba=.03))
    # duas lâminas em V na barriga
    for i, (yt, m) in enumerate(((1.40, {"spine": .5, "chest": .5}), (1.315, {"spine": 1}))):
        def lam(u, v, h, yt=yt):
            return pele_torso(u * 58, yt - .055 * (1 - v) - .055 * (1 - abs(u)), .020 + h + .012 * (1 - abs(u)))
        add(painel("lamina_%d" % i, [(-1, 1), (-.5, 1), (0, 1), (.5, 1), (1, 1), (1, -1), (.5, -1), (0, -1), (-.5, -1), (-1, -1)], lam,
                   mats=("vinho", "ouro"), pesos=m, moldura=.26, relevo=.010, fundo=.02))
    # colar de ouro em V com o rubi
    for s in (1, -1):
        pts = [pele_torso(s * a, y, .052) for a, y in ((58, 1.735), (42, 1.665), (24, 1.60), (7, 1.555))]
        add(tubo("colar_%d" % s, pts, [.026, .030, .032, .036], n_seg=6, achata=(1.0, .75), mats="ouro", pesos=pc, cima=(0, 1, .3)))

    def broche(u, v, h):
        return v3(u * .088, 1.555 + v * .108, .262 - abs(u) * .02) + Z * h
    los = [(0, 1), (.55, .42), (1, 0), (.55, -.42), (0, -1), (-.55, -.42), (-1, 0), (-.55, .42)]
    add(painel("broche", los, broche, mats=("rubi", "ouro"), pesos=pc, moldura=.38, relevo=.022, fundo=.05, pico=.040))

    # gola alta aberta na frente
    def gola(s, t, h):
        a = np.radians(34 + 292 * s)
        r = .150 + .055 * t + h
        alt = .175 + .035 * np.cos(np.radians(292 * (s - .5)) * .5)
        return v3(np.sin(a) * r * 1.08, 1.775 + alt * t - .02 * np.cos(a) * (1 - t), -.012 + np.cos(a) * r)
    add(casca("gola", gola, 12, 3, mats=("vinho", "ouro"), pesos={"chest": .75, "neck": .25}, borda=(.05, .20), relevo=.010, aba=.02, lados="ifb"))
    add(forro("gola_forro", gola, 12, 3, fundo=.016, mats="casaco", pesos={"chest": .75, "neck": .25}))
    add(loft("pescoco", [anel(1.74, .085, .085, -.01, 2), anel(1.80, .078, .080, -.005, 2), anel(1.90, .075, .078, .008, 2)], n_seg=12, mats="pele",
             pesos=[{"chest": 1}, {"neck": 1}, {"head": 1}]))

    # ============================================================ cinto, leão e saias
    an = [anel(1.085 + .125 * y, .203 + e, .163 + e, 0, 2.4) for e, y in ((.0, 0), (.024, .0), (.030, .20), (.014, .25), (.014, .75), (.030, .80), (.024, 1), (0, 1))]
    add(loft("cinto", an, n_seg=20, mats=["ouro", "ouro", "couro", "couro", "couro", "ouro", "ouro"], pesos={"hips": 1}, tampa=(False, False)))
    add(leao_fivela)
    pano = {"saia_FR": (22, [(-1, 1), (0, 1), (1, 1), (1.08, .1), (1.10, -.62), (.35, -.92), (-.45, -1.05), (-1.02, -.55), (-1.02, .1)]),
            "saia_R": (24, [(-1, 1), (0, 1), (1, 1), (1.04, .1), (1.04, -.80), (0, -1.06), (-1.04, -.80), (-1.04, .1)]),
            "saia_TR": (25, [(-1, 1), (0, 1), (1, 1), (1.04, .1), (1.04, -.92), (0, -1.0), (-1.04, -.80), (-1.04, .1)])}
    for nome, (meia, cont) in pano.items():
        def ss(u, v, h, nome_=nome, ang=SAIAS[nome], meia=meia, l=COMP_SAIA[nome]):   # atrás abre menos: a capa passa por cima
            t = (1 - v) / 2
            q = cintura(ang + u * meia * (1 + .06 * t), .020 + (.045 if nome_ == "saia_TR" else .105) * t + h)
            return q + v3(0, 1.145 - l * t, 0)
        add(painel(nome, cont, ss, mats=("casaco_saia", "ouro"), pesos={nome: 1}, moldura=.15, relevo=.010, fundo=.016, pico=.006), par=True)

    # tabardo da frente: vinho, borda de ouro, chama pintada
    def aba(u, v, h):
        t = (1 - v) / 2
        return v3(u * (.090 + .030 * t), 1.115 - .72 * t, .190 + .030 * np.sin(min(1, t * 1.6) * np.pi / 2) + .018 * t - abs(u) * .018) + Z * h
    add(tira("tabardo", aba, 10, .012, ("vinho_aba", "vinho_aba"), lambda t: np.clip((t - .34) / .22, 0, 1), "aba_1", "aba_2"))

    # ============================================================ pernas
    q0, q1, ft = J["thigh.R"], J["shin.R"], J["foot.R"]
    pw = [{"hips": .7, "thigh.R": .3}, {"hips": .2, "thigh.R": .8}, {"thigh.R": 1}, {"thigh.R": 1}, {"thigh.R": .6, "shin.R": .4}, {"shin.R": 1}]
    add(membro("coxa", q0 + (0, .05, 0), q1 - (0, .05, 0),
               [(0, .105, .125), (.2, .128, .142), (.5, .126, .138), (.76, .112, .122), (.9, .094, .108), (1, .085, .095)],
               n_seg=12, mats="calca", pesos=pw, expo=2.2), par=True)
    add(membro("greva", q1 + (0, .01, 0), ft + (0, .0, 0),
               [(0, .085, .095), (.02, .100, .110), (.10, .104, .114), (.12, .092, .102), (.35, .098, .112, 0, .012), (.70, .080, .090), (.80, .078, .088), (.82, .098, .108), (.97, .104, .114), (.99, .08, .09)],
               n_seg=12, mats=["ouro", "ouro", "ouro", "greva", "greva", "greva", "ouro", "ouro", "ouro"], pesos={"shin.R": 1}, expo=2.3), par=True)
    # vinco de ouro na canela
    add(tubo("vinco", [q1 + v3(.000 + .025 * t, -.05 - .33 * t, -.012 - .025 * t + d) for t, d in ((0, .112), (.3, .128), (.65, .118), (1, .100))], [.020, .018, .016, .013],
             n_seg=5, mats="ouro", pesos={"shin.R": 1}), par=True)

    def joelho(u, v, h):
        return q1 + v3(.006 + u * .098, .015 + v * .150, .090 - abs(u) ** 1.5 * .070 - max(0, v) * .012) + Z * h
    add(painel("joelheira", [(0, 1.05), (.62, .50), (1, .06), (.55, -.55), (0, -1.05), (-.55, -.55), (-1, .06), (-.62, .50)], joelho,
               mats=("ouro", "ouro"), pesos={"shin.R": .65, "thigh.R": .35}, moldura=.26, relevo=.014, fundo=.04, pico=.070), par=True)
    # bota com bico e peito de pé em chapa
    def corte(faixa, folga=0.0):
        return [(ft + v3(.010, hh / 2 - ft[1] + folga * .5, zz), X * (rx + folga), Y * (hh / 2 + folga * .5), ex) for zz, rx, hh, ex in faixa]
    add(loft("bota", corte(((-.125, .055, .09, 3), (-.115, .080, .145, 3), (-.03, .092, .205, 3), (.05, .094, .19, 3), (.13, .104, .135, 3.2), (.21, .108, .110, 3.2), (.265, .090, .088, 3.2), (.29, .055, .06, 3))),
             n_seg=14, mats="couro_preto", pesos={"foot.R": 1}, fase=np.pi / 14), par=True)
    add(loft("bico", corte(((.120, .100, .135, 3.2), (.125, .110, .150, 3.2), (.150, .116, .142, 3.2), (.215, .116, .122, 3.2), (.275, .096, .098, 3.2), (.303, .055, .066, 3)), .004),
             n_seg=14, mats=["ouro", "ouro", "ouro_claro", "ouro_claro", "ouro"], pesos={"foot.R": 1}, fase=np.pi / 14), par=True)
    add(loft("peito_pe", corte(((.020, .088, .205, 3), (.025, .104, .222, 3), (.085, .108, .188, 3), (.090, .092, .172, 3))),
             n_seg=14, mats="ouro", pesos={"foot.R": 1}, fase=np.pi / 14), par=True)

    # ============================================================ braços
    ua, fa, ha = J["upper_arm.R"], J["forearm.R"], J["hand.R"]
    pw = [{"chest": .5, "upper_arm.R": .5}, {"upper_arm.R": 1}, {"upper_arm.R": 1}, {"upper_arm.R": .85, "forearm.R": .15}, {"upper_arm.R": .5, "forearm.R": .5}, {"forearm.R": 1}]
    add(membro("braco", ua + (-.03, .02, 0), fa + unit(ha - fa) * .06,
               [(0, .095, .105), (.22, .108, .114), (.5, .102, .108), (.74, .088, .094), (.88, .080, .086), (1, .080, .086)],
               n_seg=12, mats="calca", pesos=pw, expo=2.1), par=True)
    add(membro("bracadeira", ua, fa, [(.60, .095, .100), (.61, .112, .118), (.66, .117, .123), (.80, .112, .118), (.81, .090, .096)],
               n_seg=12, mats="ouro", pesos={"upper_arm.R": 1}, expo=2.3), par=True)
    add(membro("avambraco", fa, ha,
               [(.05, .080, .085), (.06, .112, .118), (.18, .120, .126), (.20, .102, .108), (.55, .094, .100), (.74, .088, .094), (.76, .104, .110), (.93, .102, .108), (.94, .070, .076)],
               n_seg=12, mats=["ouro", "ouro", "ouro", "vinho", "vinho", "ouro", "ouro", "ouro"], pesos={"forearm.R": 1}, expo=2.5), par=True)

    def cotovelo(u, v, h):
        d = unit(ha - fa)
        return fa + d * .02 - d * v * .085 + v3(u * .062 + .01, 0, -.098 + abs(u) * .035) - Z * h
    add(painel("cotoveleira", los, cotovelo, mats=("ouro", "ouro"), pesos={"forearm.R": 1}, moldura=.3, relevo=.012, fundo=.03, pico=.035), par=True)
    mao(add)

    # ============================================================ ombreiras
    def lame(k):
        a0, a1, R, dy = ((52, 100, (.158, .185, .178), -.012), (78, 122, (.150, .195, .168), -.055))[k]

        def s_(s, t, h):
            a = np.radians(a0 + (a1 - a0) * s)
            b = np.radians(-84 + 168 * t)
            cb, sb = abs(np.cos(b)) ** .70, np.sign(np.sin(b)) * abs(np.sin(b)) ** .9
            n = v3(np.sin(a) * cb, np.cos(a) * cb, sb)
            return ua + v3(.018, dy, 0) + n * (np.array(R) * (1 + .10 * s) + h)
        return s_
    for k, m in ((0, {"ombro.R": .8, "upper_arm.R": .2}), (1, {"ombro.R": .4, "upper_arm.R": .6})):
        add(casca("lame_%d" % k, lame(k), 2, 7, mats=("vinho", "ouro"), pesos=m, borda=(.30, .09), relevo=.012, aba=.02, lados="ftb"), par=True)
        add(forro("lame_forro_%d" % k, lame(k), 2, 6, fundo=.018, mats="casaco", pesos=m), par=True)

    def domo(lado, R, c0):
        def s_(s, t, h):
            a = np.radians(-52 + 142 * s)
            b = np.radians(-84 + 168 * t)
            cb, sb = abs(np.cos(b)) ** .66, np.sign(np.sin(b)) * abs(np.sin(b)) ** .9
            n = v3(np.sin(a) * cb, np.cos(a) * cb, sb)
            fl = 1 + .14 * max(0, s - .55)
            q = v3(.335, 1.70, -.01) + v3(*c0) + n * (np.array(R) * v3(fl, 1, 1) + h)
            return q * v3(lado, 1, 1)
        return s_
    # esquerda: placa vinho; direita: base de ouro do leão
    for lado, nome, mt, os_ in ((-1, "ombreira", ("vinho", "ouro"), "ombro.L"), (1, "ombreira_leao", ("ouro", "ouro_claro"), "ombro.R")):
        f = domo(lado, (.182, .150, .190), (.012, .020, 0))
        add(casca(nome, f, 7, 6, mats=mt, pesos={os_: 1}, borda=(.11, .11), relevo=.013, aba=.025))
        add(forro(nome + "_forro", f, 5, 5, fundo=.022, mats="casaco", pesos={os_: 1}))
    leao_ombro(add)
    pelo(add)
    cabeca(add)
    capa_malha(add)
    espada(add)
    return P


# ---------------------------------------------------------------- tecido fino fechado (tabardo e capa)
def grade_fechada(nome, frente, ns, nt, esp, mats, pesos):
    """Pano com frente, verso e borda. frente(s, t) -> ponto; mats = (frente, verso)."""
    p = M.Peca(nome)
    pts = np.array([[frente(i / ns, j / nt) for j in range(nt + 1)] for i in range(ns + 1)])
    ds, dt = np.gradient(pts, axis=0), np.gradient(pts, axis=1)
    nor = np.cross(ds, dt)
    nor /= np.maximum(1e-9, np.linalg.norm(nor, axis=2))[..., None]
    la = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=2).max(1))])
    al = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=1), axis=2).max(0))])
    for lado in (0, 1):
        for i in range(ns + 1):
            for j in range(nt + 1):
                for f in (0, 1):
                    p.V[f].append(pts[i, j] + nor[i, j] * esp * (.5 if lado == 0 else -.5))
                p.UV.append((la[i], al[j]))
                p.W.append(pesos(i / ns, j / nt))
                p.C.append(lado)
    k = lambda l, i, j: l * (ns + 1) * (nt + 1) + i * (nt + 1) + j
    for i in range(ns):
        for j in range(nt):
            p.F.append((k(0, i, j), k(0, i + 1, j), k(0, i + 1, j + 1), k(0, i, j + 1)))
            p.M.append(mats[0])
            p.F.append((k(1, i, j + 1), k(1, i + 1, j + 1), k(1, i + 1, j), k(1, i, j)))
            p.M.append(mats[1])
    borda = [(i, 0) for i in range(ns)] + [(ns, j) for j in range(nt)] + [(i, nt) for i in range(ns, 0, -1)] + [(0, j) for j in range(nt, 0, -1)]
    for a, b in zip(borda, borda[1:] + borda[:1]):
        p.F.append((k(0, *b), k(0, *a), k(1, *a), k(1, *b)))
        p.M.append(mats[0])
    return p.fechar()


def tira(nome, sup, nt, esp, mats, passo, b1, b2):
    def fr(s, t):
        u = 2 * s - 1
        # barra em ponta: o meio desce mais
        return sup(u, 1 - 2 * t * (1 - .16 * abs(u)), 0)

    def pw(s, t):
        k = float(passo(t))
        return {b1: 1 - k, b2: k} if 0 < k < 1 else {b1 if k <= 0 else b2: 1}
    return grade_fechada(nome, fr, 4, nt, esp, mats, pw)


def capa_malha(add):
    cols = [("l", -.78), ("c", 0.0), ("r", .78)]

    def fr(s, t):
        return capa(2 * s - 1, t)

    def pw(s, t):
        u = 2 * s - 1
        d = {}
        a = np.clip((u + .78) / .78, 0, 2)
        i = min(1, int(a))
        k = a - i
        k = k * k * (3 - 2 * k)
        lin = t * ELOS - .5
        r = int(np.clip(np.floor(lin), 0, ELOS - 1))
        q = np.clip(lin - r, 0, 1) if lin > 0 else 0
        q = q * q * (3 - 2 * q)
        for c, wc in ((cols[i][0], 1 - k), (cols[i + 1][0], k)):
            for e, we in ((r + 1, 1 - q), (min(ELOS, r + 2), q)):
                if wc * we > .004:
                    b = osso_capa(c, e)
                    d[b] = d.get(b, 0) + wc * we
        return d
    add(grade_fechada("capa", fr, 18, 18, .020, ("capa", "forro_capa"), pw))


# ---------------------------------------------------------------- mão fechada no cabo (eixo do cabo = Z)
def mao(add):
    c, e, R = G_, .80, .031
    wf = [{"forearm.R": .4, "hand.R": .6}] + [{"hand.R": 1}] * 5
    h1 = {"hand.R": 1}
    add(loft("dorso_mao", [(c + v3(dx * e, -t * e, 0), X * rx * e, Z * rz * e, 3) for t, rx, rz, dx in
                           ((-.155, .072, .082, .005), (-.10, .086, .105, .022), (-.03, .066, .122, .062), (.05, .058, .124, .072), (.10, .046, .116, .060), (.125, .026, .10, .045))],
             n_seg=12, mats="luva", pesos=wf), par=True)
    add(loft("miolo_mao", [(c + Z * z * e, X * (R - .003), Y * (R - .003), 2) for z in (-.115, .115)], n_seg=8, mats="luva", pesos=h1), par=True)
    for i in range(4):
        z = (-.092 + .061 * i) * e
        pts, ra = [], []
        for a, r in ((-38, .034), (-66, .038), (-98, .036), (-132, .034), (-166, .034), (-200, .031), (-224, .024)):
            a_ = np.radians(a)
            rr = R + .030 * e
            pts.append(c + v3(np.cos(a_) * rr, np.sin(a_) * rr, z))
            ra.append(r * e)
        add(tubo("dedo%d" % i, pts, ra, n_seg=6, achata=(.95, 1.0), expo=2.6, mats="luva", pesos=h1), par=True)
    pts = [c + v3(x, y, z) * e for x, y, z in ((.015, .095, .082), (-.048, .070, .108), (-.092, .015, .104), (-.094, -.045, .078), (-.078, -.066, .058))]
    add(tubo("polegar", pts, [r * e for r in (.040, .041, .038, .033, .020)], n_seg=6, expo=2.6, mats="luva", pesos=h1), par=True)
    # chapa de ouro no dorso
    def dorso(u, v, h):
        return c + v3(.098, .012, 0) * e + v3(-abs(v) * .010, v * .052, u * .070) + X * h
    add(painel("chapa_mao", [(0, 1), (.8, .7), (1, -.3), (.4, -1), (-.4, -1), (-1, -.3), (-.8, .7)], dorso, mats=("ouro", "ouro"), pesos=h1, moldura=.3, relevo=.006, fundo=.016, pico=.012), par=True)


# ---------------------------------------------------------------- espada: 1,62 m, cabo de mão e meia
CABO = (-.215, .085)          # onde o cabo começa e termina, a partir do centro do punho
LAMINA = [(.120, .050, .022), (.150, .078, .026), (.185, .118, .024), (.260, .082, .024), (.330, .112, .022), (.420, .080, .022),
          (.560, .084, .020), (.900, .080, .018), (1.130, .074, .016), (1.250, .052, .012), (1.370, .002, .002)]


def espada(add):
    c = G_
    w = {"espada": 1}
    add(loft("cabo", [(c + Z * z, X * r, Y * r, 2) for z, r in ((CABO[0], .026), (-.12, .030), (-.02, .031), (CABO[1], .028))], n_seg=8, mats="cabo_couro", pesos=w))
    for z in (CABO[0] + .005, CABO[1] - .012):
        add(loft("aro_cabo%d" % (z > 0), [(c + Z * (z + d), X * r, Y * r, 2) for d, r in ((-.016, .030), (-.014, .044), (.014, .044), (.016, .030))], n_seg=8, mats="ouro", pesos=w))
    add(loft("pomo", [(c + Z * z, Y * a, X * b, 2) for z, a, b in ((-.225, .018, .018), (-.262, .058, .044), (-.330, .002, .002))], n_seg=4, mats="ouro_claro", pesos=w))
    # guarda: braços de ouro curvos para a ponta
    for s in (1, -1):
        pts = [c + v3(0, s * y, z) for y, z in ((.02, .112), (.10, .108), (.17, .128), (.225, .172), (.262, .150))]
        add(tubo("guarda_%d" % s, pts, [.042, .034, .033, .044, .004], n_seg=6, achata=(1.0, .72), mats="ouro", pesos=w, cima=(1, 0, 0)))
        pts = [c + v3(0, s * y, z) for y, z in ((.050, .13), (.095, .19), (.118, .27))]
        add(tubo("farpa_%d" % s, pts, [.030, .024, .002], n_seg=5, achata=(1.0, .7), mats="ouro_claro", pesos=w, cima=(1, 0, 0)))
    los = [(0, 1), (.5, .5), (1, 0), (.5, -.5), (0, -1), (-.5, -.5), (-1, 0), (-.5, .5)]
    for lado in (1, -1):
        def ros(u, v, h, lado=lado):
            return c + v3(lado * (.024 + h), v * .092, .122 + u * .092)
        add(painel("roseta_%d" % lado, los, ros, mats=("rubi", "ouro"), pesos=w, moldura=.40, relevo=.018, fundo=.026, pico=.030))
    add(loft("lamina", [(c + Z * z, Y * a, X * b, 2) for z, a, b in LAMINA], n_seg=4, mats="lamina", pesos=w))


# ---------------------------------------------------------------- leões
def _leao_fivela():
    def sup(u, v, h):
        return v3(u * .105, 1.140 + v * .108, .196 - abs(u) * .030) + Z * h
    cont = []
    for i in range(16):
        a = np.pi / 2 - i * np.pi / 8
        r = 1.0 if i % 2 == 0 else .74
        cont.append((np.cos(a) * r, np.sin(a) * r))
    return painel("fivela", cont, sup, mats=("ouro_claro", "ouro"), pesos={"hips": 1}, moldura=.34, relevo=.016, fundo=.03, pico=.034)


leao_fivela = _leao_fivela()


def leao_ombro(add):
    """Cabeça de leão de ouro sobre a ombreira direita, olhando para fora e para a frente."""
    o = v3(.435, 1.815, .055)
    f = unit(v3(.70, -.22, .68))
    r = unit(np.cross(Y, f))
    u = np.cross(f, r)
    w = {"ombro.R": 1}
    pt = lambda a, b, c: o + r * a + u * b + f * c
    an = [(pt(0, b, c), r * ra, u * rb, 2.6) for c, b, ra, rb in ((-.10, .0, .085, .075), (-.05, .010, .108, .098), (.02, .012, .106, .094), (.065, -.006, .078, .072), (.075, -.020, .060, .054), (.135, -.030, .056, .046), (.160, -.034, .040, .032))]
    add(loft("leao_cranio", an, n_seg=10, mats="ouro_claro", pesos=w))
    add(bulbo("leao_nariz", pt(0, -.004, .158), (.024, .020, .024), n_seg=6, n_an=4, mats="ouro", pesos=w))
    add(loft("leao_queixo", [(pt(0, b, c), r * ra, u * rb, 2.6) for c, b, ra, rb in ((.02, -.085, .055, .022), (.10, -.098, .042, .020), (.135, -.096, .026, .014))], n_seg=8, mats="ouro", pesos=w))
    for s in (1, -1):
        add(tubo("leao_testa_%d" % s, [pt(s * .012, .050, .075), pt(s * .050, .062, .052), pt(s * .098, .080, .0)], [.020, .024, .008], n_seg=6, mats="ouro", pesos=w))
        add(bulbo("leao_olho_%d" % s, pt(s * .046, .026, .072), (.017, .011, .014), n_seg=6, n_an=4, mats="brasa", pesos=w))
        add(tubo("leao_presa_%d" % s, [pt(s * .032, -.055, .128), pt(s * .034, -.090, .134), pt(s * .032, -.112, .128)], [.012, .009, .002], n_seg=5, mats="pelo", pesos=w))
        add(tubo("leao_orelha_%d" % s, [pt(s * .078, .075, -.02), pt(s * .108, .118, -.03), pt(s * .118, .150, -.05)], [.034, .026, .003], n_seg=6, mats="ouro", pesos=w))
    # juba de ouro em volta do rosto
    for i in range(9):
        a = np.radians(-40 + 260 * i / 8)
        d = r * np.cos(a) + u * np.sin(a)
        p0 = o - f * .035 + d * .085
        add(tubo("leao_juba_%d" % i, [p0, p0 + d * .050 - f * .020, p0 + d * .085 - f * .075], [.034, .032, .003], n_seg=5, mats="ouro", pesos=w))


def pelo(add):
    """Gola de pelo creme: mechas grossas em duas camadas, das clavículas para as costas."""
    r = np.random.default_rng(4)
    for cam, (n, ra, y0, comp, esp) in enumerate(((15, .205, 1.765, .165, .062), (12, .170, 1.805, .150, .058))):
        for i in range(n):
            s = i / (n - 1)
            a = 48 + 264 * s
            k = r.uniform(-1, 1, 3)
            ar = np.radians(a + k[0] * 3)
            d = v3(np.sin(ar) * 1.15, 0, np.cos(ar))
            larg = 1 + .22 * abs(np.sin(ar))
            p0 = v3(0, y0 + .012 * abs(np.sin(ar)), -.015) + d * ra * larg * .82
            l = comp * (1 + .16 * k[1]) * (1.12 if np.cos(ar) < 0 else .85)
            tg = v3(np.cos(ar), 0, -np.sin(ar)) * k[2] * .025
            pts = [p0, p0 + d * l * .42 + Y * .022, p0 + d * l * .82 - Y * .040 + tg, p0 + d * l * 1.02 - Y * .105 + tg * 2]
            add(tubo("pelo_%d_%d" % (cam, i), pts, [esp * .8, esp, esp * .68, .003], n_seg=6, achata=(1.0, .80), mats="pelo", pesos={"chest": 1}, cima=(0, 1, 0)))
    # juba atrás do leão, no ombro direito
    for i in range(7):
        a = np.radians(-75 + 25 * i)
        b = v3(.375, 1.835, -.035)
        d = unit(v3(np.sin(a) * .35 + .35, .55 - .10 * abs(i - 3), -.55 * np.cos(a) + np.sin(a) * .55))
        add(tubo("pelo_leao_%d" % i, [b, b + d * .085, b + d * .15 - Y * .015, b + d * .19 - Y * .060], [.050, .054, .036, .003], n_seg=6, mats="pelo", pesos={"ombro.R": 1}, cima=(0, 1, .2)))


# ---------------------------------------------------------------- cabeça
def cabeca(add):
    H = v3(0, 1.86, .015)
    hd = {"head": 1}
    hp = lambda x, y, z: H + v3(x, y, z)
    an = [(hp(0, y, z), X * rx, Z * rz, e) for y, rx, rz, z, e in
          ((-.015, .045, .050, .055, 2), (.005, .072, .086, .046, 2.2), (.045, .104, .118, .030, 2.3), (.10, .127, .140, .020, 2.3),
           (.17, .138, .150, .012, 2.3), (.24, .138, .150, .006, 2.2), (.31, .112, .122, .0, 2.1), (.355, .050, .055, .0, 2))]
    add(loft("cranio", an, n_seg=18, mats="pele", pesos=hd))
    add(tubo("nariz", [hp(0, .185, .150), hp(0, .145, .166), hp(0, .112, .182), hp(0, .098, .162)], [.013, .015, .020, .010], n_seg=6, mats="pele", pesos=hd, cima=(1, 0, 0)))
    for nm, x, y, z, r, m in (("olho", .056, .158, .136, (.031, .019, .018), "olho"), ("iris", .053, .158, .1490, (.0145, .0175, .008), "iris")):
        add(bulbo(nm, hp(x, y, z), r, n_seg=8, n_an=4, mats=m, pesos=hd), par=True)
    add(tubo("sobrancelha", [hp(.018, .180, .160), hp(.052, .196, .156), (hp(.094, .212, .128)), hp(.116, .206, .100)], [.011, .015, .011, .003], n_seg=5, mats="cabelo", pesos=hd), par=True)
    add(bulbo("orelha", hp(.138, .135, .005), (.018, .038, .026), giro=-.15, n_seg=7, n_an=4, mats="pele", pesos=hd), par=True)
    # cabelo: calota + mechas grandes e espetadas do sheet
    an = [(hp(0, y, z), X * rx, Z * rz, 2.2) for y, rx, rz, z in ((.02, .108, .085, -.055), (.08, .138, .115, -.050), (.17, .153, .140, -.035), (.25, .156, .152, -.018), (.32, .132, .138, -.012), (.375, .078, .085, -.012), (.392, .02, .02, -.012))]
    add(loft("calota", an, n_seg=16, mats="cabelo", pesos=hd))

    def mecha(i, base, d1, d2, r, l):
        b, d1, d2 = hp(*base), unit(v3(*d1)), unit(v3(*d2))
        add(tubo("mecha_%s" % i, [b - d1 * .02, b + d1 * l * .38, b + d1 * l * .55 + d2 * l * .22, b + d1 * l * .60 + d2 * l * .52], [r * .85, r, r * .66, .003], n_seg=6, achata=(1.0, .72), mats="cabelo", pesos=hd, cima=unit(v3(*base) - v3(0, .15, 0) + v3(0, 0, 1e-3))))
    # topo: jogado para trás e para a esquerda dele, com volume
    for i, (x, z, dx) in enumerate(((-.09, .04, -.5), (-.03, .06, -.15), (.04, .06, .25), (.10, .03, .6), (-.10, -.06, -.7), (0, -.05, .05), (.10, -.07, .7))):
        mecha("topo%d" % i, (x, .335 - abs(x) * .4, z), (dx * .7, 1, -.15), (dx, .35, -1), .062, .20 + .03 * (i % 2))
    # franja: três mechas grandes caindo na testa, abertas no olho direito
    for i, (x, d1, d2, l) in enumerate(((.085, (.45, .35, .8), (.55, -1, .25), .19), (.030, (.30, .45, .9), (.42, -1, .35), .185), (-.030, (-.10, .50, .9), (-.05, -1, .45), .165), (-.085, (-.50, .35, .75), (-.35, -1, .20), .19))):
        mecha("franja%d" % i, (x, .285, .095), d1, d2, .050, l)
    # lados e nuca
    for s in (1, -1):
        for i, (y, z) in enumerate(((.255, .045), (.235, -.035), (.165, .035), (.150, -.045), (.085, -.060))):
            mecha("lado%d_%d" % (s, i), (s * .125, y, z), (s * 1, .20, -.25), (s * .55, -1, -.45), .048 - .003 * i, .165 - .012 * i)
    for i in range(5):
        x = -.10 + .05 * i
        mecha("nuca%d" % i, (x, .20 - .02 * (i % 2), -.135), (x * 3, .1, -1), (x * 3, -1, -.35), .052, .19)
        mecha("nuca_b%d" % i, (x * .9, .10, -.115), (x * 3, -.1, -1), (x * 2, -1, -.15), .046, .165)
