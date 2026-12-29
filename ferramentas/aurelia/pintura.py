"""Textura pintada da Aurelia: cada ponto é pintado com a posição 3D, a normal, a sombra de contato e as quinas.
Mesma técnica do Mori (de onde vêm as contas de base), com as cores da folha dela: branco e ouro, azul-marinho, couro, gema verde.
As asas e a auréola têm luz própria pintada. Onde mudar cor: PALETA (base, sombra, luz). Desenhos: fim de pintar()."""
import importlib.util
import os
import numpy as np
from scipy import ndimage
from geometria import TAM
from modelo import J, PA, ESCUDO, GEMA

HEROI = "aurelia"
PALETA = {
    "placa": ("dcd8cc", "8d8a98", "fbf8ee"), "pano": ("dfd9cb", "938c95", "faf6ea"), "pano_dentro": ("d2c9bb", "9a919a", "eee6d6"), "azul": ("24386f", "121c40", "4766a8"),
    "ouro": ("cf8f26", "7a4416", "ffd56c"), "ouro_claro": ("e6a834", "93571e", "ffe28a"), "malha": ("2c2f42", "14151f", "4d5470"), "couro": ("5c3d29", "2c1c18", "95683f"), "couro_claro": ("7a5234", "3e281e", "b5844f"),
    "escuro": ("0d0c13", "07070b", "1c1a26"), "pele": ("d99c7c", "9c5c4c", "f6c8a6"), "cabelo": ("dda03a", "8f5520", "ffdf86"), "aco": ("4c5c78", "232c42", "8496b4"), "gema": ("1fb83c", "0a5a24", "a4ff9a"),
    "pena": ("f6e3ae", "d39a45", "fffbe4"), "pena_meio": ("faefcc", "d9ac62", "fffdf0"), "pena_raiz": ("fbf6e2", "d8b67c", "ffffff"), "luz": ("ffd86b", "ffb63c", "fff6d8"), "brasa": ("ffc64e", "e08a24", "fff2b4"),
}
MATS = list(PALETA)

_s = importlib.util.spec_from_file_location("pintura_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/pintura_base.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
HEX, Ruido, mistura, risco = _m.HEX, _m.Ruido, _m.mistura, _m.risco

# arabescos dourados do elmo e das placas: linhas (ângulo em graus, altura) dos dois lados do elmo
ARABESCO = [[(38, 1.925), (52, 1.895), (64, 1.850), (60, 1.825), (50, 1.835), (54, 1.858)], [(64, 1.850), (84, 1.840), (98, 1.865), (92, 1.888), (82, 1.878)], [(104, 1.715), (118, 1.700), (130, 1.715)]]
# desenho do tabardo (x em metros a partir do meio, y): cruz fina do meio e losangos dos lados
CRUZ = [[(0, .900), (0, .720)], [(-.036, .840), (.036, .840)], [(-.020, .872), (0, .900), (.020, .872)], [(-.020, .745), (0, .720), (.020, .745)]]


def pintar(G, luz_pena=(1.0, .82, .46), extra=None):
    B, ID, PC = _m.rasterizar(G, MATS)
    m = ID >= 0
    P, N = B[m][:, :3].astype(float), B[m][:, 3:6].astype(float)
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, uvm, id_ = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), B[m][:, 8:10], ID[m]
    nomes = G["nomes"][PC[m]].astype(str)
    eh = lambda *n: np.isin(id_, [MATS.index(x) for x in n])
    peca = lambda *n: np.any([np.char.startswith(nomes, x) for x in n], axis=0)
    r1, r2 = Ruido(5), Ruido(13)
    larga = r1(P, 6.0) * .6 + r1(P, 13.0) * .4 - .5
    pinc = r2(P * np.array([1, .35, 1]), 48.0) - .5
    fina = r2(P * np.array([.5, 1, .5]), 100.0) - .5
    cor, emi = np.zeros((len(P), 3)), np.zeros((len(P), 3))
    for k, nome in enumerate(MATS):
        s = id_ == k
        if not s.any():
            continue
        base, esc, luz = (np.tile(HEX(h), (s.sum(), 1)) for h in PALETA[nome])
        v = .54 + .28 * N[s][:, 1] + .08 * N[s][:, 2] + .24 * larga[s] + .12 * pinc[s] + .75 * (ao[s] - .80)
        c = np.where((v < .5)[:, None], mistura(esc, base, v * 2), mistura(base, luz, (v - .5) * 1.5))
        quina = .30 if nome in ("pele", "cabelo", "pano", "pena", "pena_meio", "pena_raiz") else .85
        c = mistura(c, luz, np.clip(bo[s] * 1.2 - .14 + pinc[s] * .35, 0, quina))
        cor[s] = mistura(c, esc, np.clip(-bo[s] * 1.1, 0, .5))

    # branco: sombra lilás embaixo, banho quente em cima, encontro escuro com o ouro
    s = eh("placa")
    f = np.exp(-((N[s][:, 1] - .38 - larga[s] * .6) / .20) ** 2)
    cor[s] = mistura(cor[s], HEX("fffdf4"), f * .45)
    cor[s] = mistura(cor[s], HEX("77748c"), np.clip(-N[s][:, 1] * .9 - .10 + larga[s] * .8, 0, 1) * .42)
    cor[s] = mistura(cor[s], HEX("a08a78"), np.clip(.86 - ao[s] + pinc[s] * .2, 0, 1) * 1.0)
    cor[s] = mistura(cor[s], HEX("b7ae9f"), np.clip((fina[s] - .34) * 8, 0, 1) * .45)
    # ouro: faixa clara, reflexo embaixo, fundo alaranjado
    s = eh("ouro", "ouro_claro")
    f = np.exp(-((N[s][:, 1] - .32 - larga[s] * .7) / .22) ** 2)
    cor[s] = mistura(cor[s], HEX("ffe08a"), f * .40)
    cor[s] = mistura(cor[s], HEX("7c4a20"), np.clip((pinc[s] - .14) * 5, 0, 1) * .34)
    cor[s] = mistura(cor[s], HEX("8a4c1c"), np.clip(-N[s][:, 1] * 1.0 - .12 + larga[s] * .6, 0, .55))
    cor[s] = mistura(cor[s], HEX("5a3216"), np.clip(.80 - ao[s], 0, 1) * 1.3)
    # pano branco: dobras compridas
    s = eh("pano", "pano_dentro")
    a = np.arctan2(P[s][:, 0], P[s][:, 2])
    d = np.sin(a * 13 + larga[s] * 5 + P[s][:, 1] * 2)
    d = np.where(peca("faixa_r", "faixa_l")[s], np.sin(uvm[s][:, 0] * 70 + larga[s] * 5), d)
    d = np.where(peca("capa")[s], np.sin(P[s][:, 0] * 62 + larga[s] * 5), d)
    cor[s] = mistura(cor[s], HEX(PALETA["pano"][0]), np.where(eh("pano")[s], np.clip(.25 - N[s][:, 1], 0, 1) * .55, 0))   # o avesso da luz não acinzenta o branco
    cor[s] = mistura(cor[s], HEX("a79ca6"), np.clip(d - .15, 0, 1) * np.where(eh("pano")[s], .46, .22))
    cor[s] = mistura(cor[s], HEX("fffcf2"), np.clip(-d - .30, 0, 1) * .55)
    cor[s] = mistura(cor[s], HEX("b79c84"), np.clip((.74 - P[s][:, 1]) / .25 + larga[s], 0, 1) * .25)
    s = eh("azul")
    d = np.sin(np.arctan2(P[s][:, 0], P[s][:, 2]) * 17 + larga[s] * 5)
    cor[s] = mistura(cor[s], HEX("0f1838"), np.clip(d - .05, 0, 1) * .55)
    cor[s] = mistura(cor[s], HEX("5a78bc"), np.clip(-d - .45, 0, 1) * .55)
    # malha das pernas: trama leve; couro: poro e costura clara
    s = eh("malha")
    cor[s] = mistura(cor[s], HEX("151723"), np.clip(np.sin(P[s][:, 1] * 260) * np.sin(uvm[s][:, 0] * 260), 0, 1) * .5)
    s = eh("couro", "couro_claro")
    cor[s] = mistura(cor[s], HEX("2a1a16"), np.clip(larga[s] * 2 + pinc[s], 0, 1) * .45)
    cor[s] = mistura(cor[s], HEX("b98a58"), np.clip((fina[s] - .33) * 8, 0, 1) * .40)
    s = peca("mc_cabo")
    ve = np.sin((P[s][:, 1] + .5 * np.arctan2(P[s][:, 0] - J["maca"][0], P[s][:, 2] - J["maca"][2]) * .03) * 230)
    cor[s] = mistura(cor[s], HEX("24140f"), np.clip(ve - .35, 0, 1) * .9)
    s = peca("cinto")
    cor[s] = mistura(cor[s], HEX("d2a566"), np.clip(np.sin(np.arctan2(P[s][:, 0], P[s][:, 2]) * 60) - .4, 0, 1) * np.clip(1 - np.abs(np.abs(N[s][:, 1]) - .0) * 3, 0, 1) * np.exp(-((uvm[s][:, 1] % .044 - .010) / .004) ** 2) * .8)
    # pele: rubor no cotovelo e no ombro
    s = eh("pele")
    cor[s] = mistura(cor[s], HEX("cf7f66"), np.clip(larga[s] * 1.5 + .85 - ao[s], 0, 1) * .45)
    # cabelo: fios ao longo da mecha, raiz funda, ponta clara
    s = eh("cabelo")
    fio = np.sin(uvm[s][:, 0] * 190 + larga[s] * 7) * .55 + np.sin(uvm[s][:, 0] * 87 + 1 + larga[s] * 4) * .45
    cor[s] = mistura(cor[s], HEX("94561e"), np.clip(fio - .20, 0, 1) * .75)
    cor[s] = mistura(cor[s], HEX("ffe9a0"), np.clip(-fio - .25, 0, 1) * .75)
    cor[s] = mistura(cor[s], HEX("7e451a"), np.clip((P[s][:, 1] - 1.56) / .12, 0, 1) * .45)
    cor[s] = mistura(cor[s], HEX("ffe08a"), np.exp(-((P[s][:, 1] - 1.40 + larga[s] * .1) / .06) ** 2) * .35)

    linha = lambda s, d, grossa, forca=.95: _dourar(cor, s, d, grossa, forca, larga)
    # arabescos do elmo
    s = nomes == "elmo"
    ang = np.degrees(np.abs(np.arctan2(P[s][:, 0], P[s][:, 2] + .010)))
    d = np.min([risco(ang * .0025, P[s][:, 1], [(a * .0025, y) for a, y in q])[0] for q in ARABESCO], axis=0)
    linha(s, d + fina[s] * .001, .0062)
    s = peca("viseira") & eh("ouro_claro")
    ang = np.degrees(np.abs(np.arctan2(P[s][:, 0], P[s][:, 2])))
    y = P[s][:, 1]
    d = np.min([risco(ang * .0026, y, [(a * .0026, h) for a, h in q])[0] for q in ([(10, 1.862), (22, 1.835), (34, 1.842), (42, 1.822), (36, 1.808), (28, 1.816)], [(42, 1.822), (56, 1.812)], [(14, 1.700), (14, 1.625)], [(26, 1.700), (26, 1.640)], [(38, 1.700), (38, 1.655)])], axis=0)
    cor[s] = mistura(cor[s], HEX("6e4018"), np.clip((.0040 - d) / .002, 0, 1) * .85)
    cor[s] = mistura(cor[s], HEX("fff0b8"), np.exp(-((d - .0062) / .0022) ** 2) * .55)
    # tabardo: cruz no meio, filete de dentro e losangos
    s = peca("tab_frente") & eh("pano")
    x, y = P[s][:, 0] - .006, P[s][:, 1]
    d = np.min([risco(x, y, q)[0] for q in CRUZ], axis=0)
    linha(s, d, .0070)
    d = np.abs(np.abs(np.abs(x) - .075) / .030 + np.abs(y - .720) / .042 - .85) * .025
    linha(s, d, .0055)
    for nome in ("tab_lado", "tab_tras", "tab_costa"):
        s = peca(nome) & eh("pano")
        x = np.abs(np.degrees(np.arctan2(P[s][:, 0], P[s][:, 2]))) - {"tab_lado": 62, "tab_tras": 116, "tab_costa": 162}[nome]
        d = np.abs(np.abs(x) * .0045 / .034 + np.abs(P[s][:, 1] - .770) / .050 - 1) * .030
        linha(s, d, .0065)
        linha(s, np.hypot(x * .0045, P[s][:, 1] - .770) - .004, .006)
    s = peca("capa") & eh("pano")
    for x0 in (-.115, 0, .115):
        d = np.abs(np.abs(P[s][:, 0] - x0) / .030 + np.abs(P[s][:, 1] - .860) / .055 - 1) * .026
        linha(s, d, .0065)
    s = peca("faixa_r", "faixa_l") & eh("pano")
    t = np.abs(uvm[s][:, 1] - np.median(uvm[s][:, 1]))
    linha(s, np.abs(uvm[s][:, 1] - .600) * .9 + .3 * np.abs(uvm[s][:, 0] - .10), .010)
    linha(s, np.abs(uvm[s][:, 1] - .655) * .9 + .3 * np.abs(uvm[s][:, 0] - .10), .007)
    # placas: filete fino de ouro por dentro das ombreiras, braçais e grevas
    s = peca("ombreira") & ~peca("ombreira_baixo") & eh("placa")
    for c0 in (.050, .062):
        linha(s, np.abs(uvm[s][:, 0] - c0 * 1.9 + larga[s] * .004), .0032)
    s = peca("greva") & eh("placa")
    x = P[s][:, 0] - np.interp(P[s][:, 1], (J["foot.R"][1], J["shin.R"][1]), (J["foot.R"][0], J["shin.R"][0]))
    linha(s, np.abs(np.abs(x) - .034 * np.clip((P[s][:, 1] - .20) / .25, .15, 1)) + (P[s][:, 2] < 0) * 1.0, .0042)
    s = nomes == "bracal"
    linha(s & eh("placa"), np.abs(uvm[s & eh("placa")][:, 1] - .110), .0040)

    # escudo: aço escovado, borda interna funda, luz verde da gema em volta
    s = peca("es_face") & eh("aco")
    x, y = P[s][:, 0] - J["escudo"][0], P[s][:, 1] - J["escudo"][1]
    ve = np.sin(x * 120 + larga[s] * 8) * .5 + pinc[s]
    cor[s] = mistura(cor[s], HEX("1c253c"), np.clip(ve - .25, 0, 1) * .45)
    cor[s] = mistura(cor[s], HEX("9fb2d0"), np.clip(y * 1.8 - .20 + larga[s] * 1.2, 0, 1) * .60)
    cor[s] = mistura(cor[s], HEX("1a2238"), np.clip(-y * 1.6 - .20 + larga[s], 0, 1) * .45)
    r = np.linalg.norm(P - GEMA, axis=1)
    s = peca("es_") & ~eh("gema") & (N[:, 2] > -.2)
    k = np.clip(1 - r[s] / .17, 0, 1) ** 1.8
    cor[s] = mistura(cor[s], HEX("58e86a"), k * .40)
    emi[s] += HEX("2ee04a") * (k * .22)[:, None]
    s = eh("gema")
    q = np.clip((N[s] @ np.array([-.45, .75, .5])), 0, 1)
    cor[s] = mistura(np.tile(HEX("0f8a30"), (s.sum(), 1)), HEX("4fe860"), q ** 2)
    cor[s] = mistura(cor[s], HEX("d8ffcc"), np.clip(bo[s] * 1.2 - .45, 0, .5))
    emi[s] = cor[s] * .55

    # maça: ouro que guarda sol; o miolo brilha e esquenta o aro
    r = np.linalg.norm(P - (J["maca"] - np.array([0, PA["centro"], 0])), axis=1)
    s = peca("mc_") & ~eh("brasa")
    k = np.clip(1 - r[s] / .30, 0, 1) ** 1.3
    cor[s] = mistura(cor[s], HEX("ffd676"), k * .35)
    emi[s] += HEX("ffb038") * (k * .26)[:, None]
    s = eh("brasa")
    cor[s] = mistura(np.tile(HEX("ffcf5c"), (s.sum(), 1)), HEX("fff8d8"), np.clip(1.2 - r[s] / .07, 0, 1))
    emi[s] = cor[s] * .75

    # asas de luz: raque clara, barbas finas em diagonal, ponta dourada; toda a pena acende
    s = eh("pena", "pena_meio", "pena_raiz")
    ilha = PC[m][s]
    U, V = uvm[s][:, 0], uvm[s][:, 1]
    fimv = np.zeros(len(G["nomes"]))
    np.maximum.at(fimv, ilha, V)
    larg_ = np.zeros(len(G["nomes"]))
    np.maximum.at(larg_, ilha, U)
    t = V / np.maximum(fimv[ilha], 1e-6)
    a = (U / np.maximum(larg_[ilha], 1e-6)) * 2 * np.pi                                  # em volta da pena: 90 e 270 são as faces largas
    face = np.abs(np.cos(a))
    cor[s] = mistura(cor[s], HEX("f0b24a"), np.clip((t - .52) / .5, 0, 1) ** 1.3 * np.where(eh("pena")[s], .85, .55))
    barba = np.sin(V * 330 + face * 9 + larga[s] * 5)
    cor[s] = mistura(cor[s], HEX("c98f3e"), np.clip(barba - .45, 0, 1) * .40 * face ** .5)
    cor[s] = mistura(cor[s], HEX("fffef4"), np.clip((.16 - face) / .06, 0, 1) * .75)
    cor[s] = mistura(cor[s], HEX("c48a3c"), np.clip((face - .86) / .1, 0, 1) * .35 + np.clip(.84 - ao[s], 0, 1) * .8)
    emi[s] = cor[s] * np.array(luz_pena) * (.20 + .34 * np.clip(t, 0, 1) ** 1.2)[:, None]
    s = eh("luz")
    cor[s] = mistura(cor[s], HEX("fffbe6"), np.clip(N[s][:, 1], 0, 1) * .5)
    emi[s] = cor[s] * .85

    if extra:
        extra(P, N, nomes, cor, emi)
    # acerto para a luz do jogo: o sol da arena bate de cima; sem isto o branco estoura e perde o desenho
    for nomes_, peso, tom in (("placa pano pano_dentro", .80, "b9ae9f"), ("ouro ouro_claro", .90, "b87420"), ("azul", .80, "1b2a58"), ("cabelo", .86, "b87a2c"), ("pele", .90, "c08468"), ("aco", .78, "38465f")):
        s = eh(*nomes_.split())
        ceu = np.clip(N[s][:, 1], 0, 1)
        cor[s] = mistura(cor[s] * (1 - (1 - peso) * (.45 + .55 * ceu))[:, None], HEX(tom), .06 + .10 * ceu)
    img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)


def _dourar(cor, s, d, grossa, forca, larga):
    """linha de ouro pintada sobre a peça: miolo dourado, sombra embaixo e luz na beira."""
    c = cor[s]
    c = mistura(c, HEX("6e6470"), np.clip((grossa * 1.7 - d) / (grossa * .6), 0, 1) * .35 * forca)
    c = mistura(c, HEX("c8953a"), np.clip((grossa - d) / (grossa * .35), 0, 1) * forca)
    c = mistura(c, HEX("ffe49a"), np.clip((grossa * .45 - d) / (grossa * .3), 0, 1) * (.45 + larga[s]) * forca)
    cor[s] = c
