"""Esqueleto da Lyra. Nomes do padrão do repo (hips, spine, chest, head, upper_arm.R...).

Lados: no repo ".R" é +X (a mão que segura o arco). Repouso em pose T, igual aos outros heróis.
Prefixos "cape" e "skirt" são os que arena3d/heroi_visual_3d.gd reconhece como tecido (mola em
tempo real) e que atrasam para TRÁS do movimento; por isso o cabelo das costas chama
capeCabelo*. Mechas da frente e abas curtas usam nomes fora dessa lista de propósito: só o
clipe mexe nelas, para a mola não empurrar para dentro do peito ou da coxa.
"""
import numpy as np

A = lambda *a: np.array(a, float)
OSSOS = []   # (nome, pai, cabeça, ponta, eixo Z aproximado)


def o(n, pai, a, b, z=(0, 1, 0)):
    OSSOS.append((n, pai, A(*a), A(*b), A(*z)))


o("hips", None, (0, 0, .70), (0, 0, .80))
o("spine", "hips", (0, 0, .80), (0, 0, .92))
o("chest", "spine", (0, 0, .92), (0, 0, 1.13))
o("head", "chest", (0, .01, 1.17), (0, .01, 1.60))
OMBRO, COTOVELO, PULSO, MAO = .160, .355, .540, .660
ZB = 1.075
for s, l in ((1, "R"), (-1, "L")):
    o("upper_arm." + l, "chest", (s * OMBRO, .01, ZB), (s * COTOVELO, .01, ZB), (0, 0, 1))
    o("forearm." + l, "upper_arm." + l, (s * COTOVELO, .01, ZB), (s * PULSO, .01, ZB), (0, 0, 1))
    o("hand." + l, "forearm." + l, (s * PULSO, .01, ZB), (s * MAO, .01, ZB), (0, 0, 1))
    # dedos: indicador sozinho e os outros três juntos (massa grande, lê melhor de longe)
    for nome, y in (("indicador", -.034), ("dedos", .012)):
        a = PULSO + .082
        o(f"{nome}_1.{l}", "hand." + l, (s * a, .01 + y, ZB), (s * (a + .056), .01 + y, ZB), (0, 0, 1))
        o(f"{nome}_2.{l}", f"{nome}_1.{l}", (s * (a + .056), .01 + y, ZB), (s * (a + .100), .01 + y, ZB), (0, 0, 1))
    o("polegar_1." + l, "hand." + l, (s * (PULSO + .022), -.034, ZB - .006), (s * (PULSO + .058), -.066, ZB - .016), (0, 0, 1))
    o("polegar_2." + l, "polegar_1." + l, (s * (PULSO + .058), -.066, ZB - .016), (s * (PULSO + .098), -.080, ZB - .022), (0, 0, 1))
QX, ZQ, ZJ, ZT = .088, .665, .375, .105
for s, l in ((1, "R"), (-1, "L")):
    o("thigh." + l, "hips", (s * QX, 0, ZQ), (s * QX, -.008, ZJ))
    o("shin." + l, "thigh." + l, (s * QX, -.008, ZJ), (s * QX, .012, ZT))
    o("foot." + l, "shin." + l, (s * QX, .012, ZT), (s * QX, -.125, .03), (0, 0, 1))

# arco no referencial da mão: origem na empunhadura, Y para o alvo, Z para a ponta de cima (-Y no repouso)
PEGA = A(PULSO + .050, .01, ZB - .036)
YB, ZBW, XB = A(1, 0, 0), A(0, -1, 0), A(0, 0, -1)
ARCO = np.column_stack([XB, YB, ZBW])          # colunas = eixos do arco no repouso


def arco_mundo(x, y, z):
    return PEGA + ARCO @ A(x, y, z)


CORDA0 = A(0, -.205, .058)                    # ponto de encaixe com a corda solta
APOIO = A(-.026, 0, .058)                     # onde a flecha encosta no arco
o("arco", "hand.R", PEGA, arco_mundo(0, 0, .14), (1, 0, 0))
o("arco_cima", "arco", arco_mundo(0, -.005, .24), arco_mundo(0, -.20, .70), (1, 0, 0))
o("arco_baixo", "arco", arco_mundo(0, -.005, -.24), arco_mundo(0, -.20, -.70), (1, 0, 0))
o("corda", "arco", arco_mundo(*CORDA0), arco_mundo(CORDA0[0], CORDA0[1] + .08, CORDA0[2]), (0, 0, 1))
o("flecha", "arco", arco_mundo(*CORDA0), arco_mundo(CORDA0[0], CORDA0[1] + .12, CORDA0[2]), (0, 0, 1))


def cadeia(n, pai, pts):
    for i in range(len(pts) - 1):
        o(f"{n}_{i + 1}", pai if i == 0 else f"{n}_{i}", pts[i], pts[i + 1])


# cabelo das costas: três cadeias, da nuca ao quadril
for n, x0, x1, x2, x3 in (("capeCabeloC", 0, 0, 0, 0), ("capeCabeloL", -.12, -.15, -.18, -.20), ("capeCabeloR", .12, .15, .18, .20)):
    cadeia(n, "head", [(x0, .15, 1.36), (x1, .20, 1.12), (x2, .225, .87), (x3, .25, .60)])
for l, s in (("L", -1), ("R", 1)):
    cadeia("mecha" + l, "head", [(s * .165, -.10, 1.40), (s * .185, -.125, 1.20), (s * .175, -.135, .98)])
cadeia("capeFita", "head", [(0, .235, 1.47), (0, .275, 1.30), (0, .295, 1.12)])
# saia longa: costas e laterais
cadeia("skirtC", "hips", [(0, .105, .735), (0, .175, .54), (0, .225, .35), (0, .265, .16)])
for l, s in (("L", -1), ("R", 1)):
    cadeia("skirtT" + l, "hips", [(s * .10, .085, .735), (s * .165, .150, .54), (s * .205, .195, .35), (s * .245, .235, .17)])
    cadeia("skirtS" + l, "hips", [(s * .135, .02, .735), (s * .205, .055, .54), (s * .250, .085, .36), (s * .285, .11, .21)])
    o("aba." + l, "hips", (s * .075, -.095, .735), (s * .10, -.135, .55))
o("aba.C", "hips", (0, -.115, .735), (0, -.150, .53))
NOMES = [b[0] for b in OSSOS]
POS = {b[0]: (b[2], b[3]) for b in OSSOS}


def cadeia_peso(nome, topo=None, n=3, suave=.35):
    """Peso ao longo de uma cadeia, misturando os elos pela altura do ponto."""
    cab = [POS[f"{nome}_{i + 1}"][0] for i in range(n)] + [POS[f"{nome}_{n}"][1]]
    comp = np.concatenate([[0], np.cumsum([np.linalg.norm(cab[i + 1] - cab[i]) for i in range(n)])])
    eixo = np.array(cab)

    def f(p):
        # posição ao longo da cadeia pela projeção mais próxima
        mel = (9, 0)
        for i in range(n):
            d = eixo[i + 1] - eixo[i]
            t = np.clip((p - eixo[i]) @ d / (d @ d), 0, 1)
            dist = np.linalg.norm(p - eixo[i] - d * t)
            if dist < mel[0] - 1e-9:
                mel = (dist, comp[i] + t * (comp[i + 1] - comp[i]))
        x = mel[1]
        w = {}
        for i in range(n):
            meio = (comp[i] + comp[i + 1]) / 2
            larg = (comp[i + 1] - comp[i])
            w[f"{nome}_{i + 1}"] = max(0, 1 - abs(x - meio) / larg)
        if x < (comp[0] + comp[1]) / 2:
            w = {f"{nome}_1": 1}
        if x > (comp[-1] + comp[-2]) / 2:
            w = {f"{nome}_{n}": 1}
        s = sum(w.values())
        w = {k: v / s for k, v in w.items() if v > 1e-3}
        if topo and x < comp[1] * suave:
            a = 1 - x / (comp[1] * suave)
            w = {k: v * (1 - a) for k, v in w.items()}
            w[topo] = w.get(topo, 0) + a
        return w
    return f


def mistura(a, b, t):
    out = {k: v * (1 - t) for k, v in a.items()}
    for k, v in b.items():
        out[k] = out.get(k, 0) + v * t
    return out


# ------------------------------------------------------------------ proporção
# Pedido do Christopher (21/12/2026): personagens "muito achatados". A câmera de 60 graus encurta tudo que
# é alto, então pernas e tronco são alongados e o tronco ganha fundura. Cabeça, mãos e arco não esticam.
# Para mudar a silhueta, mexa SÓ aqui: a malha, os ossos e as poses seguem juntos.
Z_ANTES = [0, .105, .70, 1.17, 3.0]
Z_DEPOIS = [0, .105, .82, 1.34, 3.17]          # pernas x1,20; tronco x1,11; da nuca para cima só sobe
FUNDO = 1.10                                    # tronco mais fundo (perfil)
PERNA = 1.20                                    # quanto passo e agachamento crescem com a perna
RIGIDOS = ("upper_arm", "forearm", "hand", "indicador", "dedos", "polegar", "arco", "corda", "flecha")


def zmap(z):
    return float(np.interp(z, Z_ANTES, Z_DEPOIS))


def esticar_ponto(p, pesos):
    """Leva um ponto da proporção antiga para a nova; braço, mão e arco só sobem com o ombro."""
    x, y, z = p
    r = sum(v for k, v in pesos.items() if k.startswith(RIGIDOS)) / max(sum(pesos.values()), 1e-9)
    f = 1 + (FUNDO - 1) * np.interp(z, [.50, .72, 1.08, 1.20], [0, 1, 1, 0])
    mole = A(x, y * f, zmap(z))
    duro = A(x, y, z + zmap(ZB) - ZB)
    return mole * (1 - r) + duro * r


def esticar():
    """Chamar uma vez, depois de criar a malha e antes de criar o rig."""
    global PEGA
    for i, (n, pai, a, b, z) in enumerate(OSSOS):
        OSSOS[i] = (n, pai, esticar_ponto(a, {n: 1}), esticar_ponto(b, {n: 1}), z)
        POS[n] = OSSOS[i][2:4]
    PEGA = esticar_ponto(PEGA, {"arco": 1})
