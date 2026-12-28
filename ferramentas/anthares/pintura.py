"""Textura pintada do Anthares: cada ponto é pintado com a posição 3D, a normal, a sombra de contato e as quinas.
Mesma técnica do Mori (de onde vêm as contas de base), com as cores da arte: ouro velho e bronze, carmim de estrela,
carvão, linho cru, pele queimada de sol. Tatuagens, gemas, fio da lâmina e fogo têm luz própria.
Onde mudar cor: PALETA (base, sombra, luz). Desenhos: fim de pintar()."""
import importlib.util
import os
import numpy as np
from scipy import ndimage
from geometria import TAM
from modelo import J, GEMA_D

HEROI = "anthares"
PALETA = {
    "ouro": ("b4802f", "573418", "f3cc72"), "ouro_velho": ("a67930", "4c3018", "e6bf68"), "ouro_fundo": ("4a311c", "23160f", "8a622f"), "bronze": ("8f6531", "3f281a", "cf9f55"),
    "carmim": ("9c1622", "3e0713", "d8393a"), "carmim_dentro": ("5e0d1a", "26050e", "90222b"), "tunica": ("8a1420", "360610", "c23034"), "carvao": ("36323a", "17151b", "5c5660"), "colete": ("3a3034", "191418", "62525a"),
    "linho": ("b39d7c", "65523f", "dccaa6"), "couro": ("4e3324", "22150f", "85603e"), "couro_claro": ("6c472e", "33211a", "a5754a"), "cinto": ("3c2820", "1a100d", "6c4a34"), "cabo": ("30242a", "120d11", "57444a"),
    "pele": ("a96a45", "5a3022", "dba176"), "barba": ("33261f", "130d0b", "6e5544"), "boca": ("7d4236", "3f1f1b", "a5644f"), "escuro": ("0c090b", "050304", "1b1518"),
    "gema": ("e01a22", "5e0410", "ffb08a"), "lamina": ("2b272d", "100e13", "6a6068"), "fio": ("ff4a24", "c01618", "ffd08a"), "fogo": ("f23a1c", "a80f16", "ff8a3c"), "fogo_miolo": ("ffb04a", "ff6a26", "ffe9b0"),
}
MATS = list(PALETA)

_s = importlib.util.spec_from_file_location("pintura_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/pintura_base.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
HEX, Ruido, mistura = _m.HEX, _m.Ruido, _m.mistura


def bordado(x, h, per=.074, alto=.125):
    """distância até o desenho da barra: haste no meio e folhas que abrem dos dois lados, repetido a cada per metros."""
    u = np.abs((x / per) % 1 - .5) * per
    k = h / alto
    d = np.where(k < 1, u, 9.0)                                                                           # haste
    for a, b, l in ((.10, .48, .030), (.36, .74, .022), (.62, .98, .014)):
        t = (k - a) / (b - a)
        d = np.minimum(d, np.where((t > 0) & (t < 1), np.abs(u - l * np.sin(np.pi * np.clip(t, 0, 1)) ** .7) + .0006, 9.0))
    d = np.minimum(d, np.abs(h - .016))                                                                   # filete corrido da barra
    return np.minimum(d, np.abs(np.hypot(((x / per) % 1) * per - per * .5, h - alto * 1.03) - .004))


def circuito(u, v, passo, semente, chance=.50):
    """linhas geométricas: beiras de uma malha de quadrados, umas acesas e outras não, com cantos cortados."""
    rng = np.random.default_rng(semente)
    H, V_, D = rng.random((64, 64)) < chance * .8, rng.random((64, 64)) < chance, rng.random((64, 64)) < .16
    a, b = u / passo, v / passo
    i, j = np.floor(a).astype(int), np.floor(b).astype(int)
    fa, fb = a - i, b - j
    d = np.full(len(u), 9.0)
    for di in (0, 1):
        liga = V_[(i + di) % 64, j % 64]
        d = np.where(liga, np.minimum(d, np.abs(fa - di)), d)
        liga = H[i % 64, (j + di) % 64]
        d = np.where(liga, np.minimum(d, np.abs(fb - di)), d)
    return np.where(D[i % 64, j % 64], np.minimum(d, np.abs(fa + fb - 1) * .707), d) * passo


def pintar(G):
    B, ID, PC = _m.rasterizar(G, MATS)
    m = ID >= 0
    P, N = B[m][:, :3].astype(float), B[m][:, 3:6].astype(float)
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, uvm, id_ = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), B[m][:, 8:10].astype(float), ID[m]
    pc = PC[m]
    nomes = G["nomes"][pc].astype(str)
    eh = lambda *n: np.isin(id_, [MATS.index(x) for x in n])
    peca = lambda *n: np.any([np.char.startswith(nomes, x) for x in n], axis=0)
    r1, r2, r3 = Ruido(5), Ruido(13), Ruido(29)
    larga = r1(P, 6.0) * .6 + r1(P, 13.0) * .4 - .5
    pinc = r2(P * np.array([1, .35, 1]), 48.0) - .5
    fina = r2(P * np.array([.5, 1, .5]), 100.0) - .5
    manchas = r3(P, 24.0) * .6 + r3(P, 52.0) * .4 - .5
    cor, emi = np.zeros((len(P), 3)), np.zeros((len(P), 3))
    for k, nome in enumerate(MATS):
        s = id_ == k
        if not s.any():
            continue
        base, esc, luz = (np.tile(HEX(h), (s.sum(), 1)) for h in PALETA[nome])
        v = .52 + .28 * N[s][:, 1] + .08 * N[s][:, 2] + .26 * larga[s] + .14 * pinc[s] + .80 * (ao[s] - .80)
        c = np.where((v < .5)[:, None], mistura(esc, base, v * 2), mistura(base, luz, (v - .5) * 1.4))
        quina = .28 if nome in ("pele", "barba", "carmim", "carmim_dentro", "carvao", "linho", "fogo", "fogo_miolo") else .85
        c = mistura(c, luz, np.clip(bo[s] * 1.2 - .14 + pinc[s] * .35, 0, quina))
        cor[s] = mistura(c, esc, np.clip(-bo[s] * 1.1, 0, .5))

    # ouro velho e bronze: faixa clara, manchas de tempo, riscos de batalha, fundo queimado
    s = eh("ouro", "ouro_velho", "bronze")
    f = np.exp(-((N[s][:, 1] - .32 - larga[s] * .7) / .22) ** 2)
    cor[s] = mistura(cor[s], HEX("ffdf94"), f * np.where(eh("bronze")[s], .26, .38))
    cor[s] = mistura(cor[s], HEX("4a2c1a"), np.clip((manchas[s] - .06) * 6, 0, 1) * np.where(eh("ouro")[s], .28, .50))
    cor[s] = mistura(cor[s], HEX("ffe7ac"), np.clip((fina[s] - .36) * 10, 0, 1) * .55)
    cor[s] = mistura(cor[s], HEX("6a3a1c"), np.clip(-N[s][:, 1] - .12 + larga[s] * .6, 0, .55))
    cor[s] = mistura(cor[s], HEX("2e1a12"), np.clip(.82 - ao[s], 0, 1) * 1.4)
    # carmim: dobras compridas, fundo vinho, luz quente
    s = eh("carmim", "carmim_dentro", "tunica")
    a = np.arctan2(P[s][:, 0], P[s][:, 2])
    d = np.sin(a * 15 + larga[s] * 5 + P[s][:, 1] * 2)
    d = np.where(peca("faixa_peito")[s], np.sin(uvm[s][:, 0] * 105 + larga[s] * 5), d)
    d = np.where(peca("manto_rolo")[s], np.sin(uvm[s][:, 0] * 90 + uvm[s][:, 1] * 6 + larga[s] * 6), d)
    d = np.where(peca("ombro_pano")[s], np.sin(uvm[s][:, 1] * 62 + larga[s] * 6), d)
    d = np.where(peca("tunica")[s], larga[s], d)
    cor[s] = mistura(cor[s], HEX("2f0510"), np.clip(d - .10, 0, 1) * .55)
    cor[s] = mistura(cor[s], HEX("e5493c"), np.clip(-d - .35, 0, 1) * np.where(eh("carmim")[s], .45, .15))
    cor[s] = mistura(cor[s], HEX("2a0610"), np.clip((manchas[s] - .16) * 5, 0, 1) * .35)
    s = eh("carvao")
    d = np.sin(np.arctan2(P[s][:, 0], P[s][:, 2]) * 17 + larga[s] * 5)
    cor[s] = mistura(cor[s], HEX("131117"), np.clip(d - .05, 0, 1) * .55)
    cor[s] = mistura(cor[s], HEX("6d6670"), np.clip(-d - .45, 0, 1) * .40)
    # linho cru: dobras, sujeira nas pontas
    s = eh("linho")
    d = np.sin(uvm[s][:, 0] * 48 + larga[s] * 9 + P[s][:, 1] * 9)
    cor[s] = mistura(cor[s], HEX("6b553f"), np.clip(d - .05, 0, 1) * .50)
    cor[s] = mistura(cor[s], HEX("e6d6b4"), np.clip(-d - .40, 0, 1) * .45)
    cor[s] = mistura(cor[s], HEX("4b382b"), np.clip((manchas[s] - .10) * 5, 0, 1) * .40)
    # pó e sangue velho: tudo escurece perto da barra
    s = eh("carmim", "carmim_dentro", "carvao", "linho") & (P[:, 1] < .75)
    cor[s] = mistura(cor[s], HEX("261414"), np.clip((.62 - P[s][:, 1]) / .32 + larga[s] * 1.2, 0, 1) * .50)
    s = eh("couro", "couro_claro", "cinto", "colete")
    cor[s] = mistura(cor[s], HEX("1c100d"), np.clip(larga[s] * 2 + pinc[s], 0, 1) * .45)
    cor[s] = mistura(cor[s], HEX("a87a4c"), np.clip((fina[s] - .34) * 8, 0, 1) * .35)
    s = nomes == "tronco"                                                                                 # placas de couro costuradas do colete
    cor[s] = mistura(cor[s], HEX("120d10"), np.clip(np.abs(np.sin(P[s][:, 1] * 42)) * -9 + 1.6, 0, 1) * .75)
    # pele queimada: músculo marcado, sombra quente
    s = eh("pele")
    cor[s] = mistura(cor[s], HEX("8a4530"), np.clip(larga[s] * 1.6 + .85 - ao[s], 0, 1) * .45)
    ub, fb_ = J["upper_arm.L"], J["forearm.L"]
    s = nomes == "nu_braco_L"
    s = s if s.any() else peca("nu_braco")
    t = np.clip((ub[1] - P[s][:, 1]) / (ub[1] - fb_[1]), 0, 1)
    cor[s] = mistura(cor[s], HEX("5c2e20"), np.exp(-((t - .40 - .06 * np.sin(uvm[s][:, 0] * 12)) / .035) ** 2) * .55)      # vinco do deltoide
    cor[s] = mistura(cor[s], HEX("5c2e20"), np.exp(-((uvm[s][:, 0] % .32 - .16) / .010) ** 2) * (t > .42) * .40)              # entre bíceps e tríceps
    # barba: fios
    s = eh("barba")
    a = np.arctan2(P[s][:, 0], P[s][:, 2] - .02)
    fio = np.sin(a * 46 + np.sin(P[s][:, 1] * 60) * 1.4 + larga[s] * 8) * .6 + np.sin(a * 23 + P[s][:, 1] * 40) * .4
    cor[s] = mistura(cor[s], HEX("0c0808"), np.clip(fio - .1, 0, 1) * .8)
    cor[s] = mistura(cor[s], HEX("7a6252"), np.clip(-fio - .45, 0, 1) * .55)

    linha = lambda s, d, grossa, forca=.95: _dourar(cor, s, d, grossa, forca, larga)
    # bordado de ouro nas barras dos panos: h = distância até a ponta da ilha
    fimv = np.zeros((len(G["nomes"]), 2))
    np.maximum.at(fimv, pc, uvm)
    for nome, alto, per in (("saia_carvao", .125, .078), ("saia_lado", .135, .078), ("saia_frente", .165, .080), ("manto_aba", .120, .066), ("capa", .120, .095)):
        s = peca(nome) & eh("carmim", "carvao")
        h = fimv[pc[s]][:, 1] - uvm[s][:, 1]
        gasto = np.clip(manchas[s] * 3 - .35, 0, 1) * .006
        linha(s, bordado(uvm[s][:, 0], h, per, alto) + gasto, .0036, .92)
        lado = np.minimum(uvm[s][:, 0], fimv[pc[s]][:, 0] - uvm[s][:, 0])
        linha(s, np.abs(lado - .009) + gasto, .0042, .9)
    s = eh("tunica") & peca("tunica")
    linha(s, bordado(uvm[s][:, 1], np.abs(uvm[s][:, 0] - .02), .070, .150), .0032, .9)
    s = eh("tunica") & peca("peitoral")
    linha(s, bordado(P[s][:, 0], P[s][:, 1] - 1.545, .064, .10), .0030, .8)
    # cinturão e placa: arabescos gravados
    s = eh("cinto") & (nomes == "cinto")
    x, y = np.arctan2(P[s][:, 0], P[s][:, 2]) * .24, P[s][:, 1] - 1.166
    onda = .026 * np.sin(x * 62)
    d = np.minimum(np.abs(y - onda) * .55, np.abs(np.hypot((x * 62 / np.pi + .5) % 1 * np.pi / 62 - np.pi / 124, y + np.sign(np.sin(x * 62)) * .014) - .012))
    linha(s, d, .0034)
    s = eh("cinto") & peca("cinto_placa")
    x, y = np.abs(P[s][:, 0]), P[s][:, 1] - 1.166
    r = np.hypot(x - .098, y)
    linha(s, np.abs((r * 95 + np.arctan2(y, x - .098)) % (2 * np.pi) - np.pi) / 95, .0034)
    # placas de armadura: filete por dentro e gravação que segue a borda
    s = peca("ombreira", "greva", "bracal") & eh("bronze")
    x = uvm[s][:, 1]
    d = np.abs(np.abs(uvm[s][:, 0] - fimv[pc[s]][:, 0] * .5) - fimv[pc[s]][:, 0] * .26)
    cor[s] = mistura(cor[s], HEX("2a180f"), np.clip((.0030 - d) / .0015, 0, 1) * .75)
    cor[s] = mistura(cor[s], HEX("f0c878"), np.exp(-((d - .0052) / .0018) ** 2) * .45)
    # elmo e viseira: escamas finas e linhas gravadas
    s = nomes == "elmo"
    ang = np.degrees(np.abs(np.arctan2(P[s][:, 0], P[s][:, 2] - .02)))
    d = np.min([np.abs(P[s][:, 1] - (y0 + .030 * np.sin(np.radians(ang * 1.5)))) for y0 in (2.150, 2.190)], axis=0)
    cor[s] = mistura(cor[s], HEX("2c1a10"), np.clip((.0024 - d) / .0012, 0, 1) * .8)
    cor[s] = mistura(cor[s], HEX("ffe3a0"), np.exp(-((d - .0042) / .0014) ** 2) * .5)
    # penas de metal: raque e barbas
    s = peca("asa_p")
    U, V = uvm[s][:, 0] / np.maximum(fimv[pc[s]][:, 0], 1e-6), uvm[s][:, 1]
    face = np.abs(np.cos(U * 2 * np.pi))
    cor[s] = mistura(cor[s], HEX("3f2614"), np.clip(np.sin(V * 420 + face * 8) - .35, 0, 1) * .55 * face ** .5)
    cor[s] = mistura(cor[s], HEX("ffe6a6"), np.clip((.18 - face) / .08, 0, 1) * .55)
    # cabo: couro trançado
    s = eh("cabo")
    a = np.arctan2(P[s][:, 0] - J["lanca"][0], P[s][:, 2] - J["lanca"][2])
    d = np.minimum(np.abs(np.sin(P[s][:, 1] * 90 + a)), np.abs(np.sin(P[s][:, 1] * 90 - a)))
    cor[s] = mistura(cor[s], HEX("0a0709"), np.clip(1 - d * 4.5, 0, 1) * .85)

    # ---------------------------------------------------------------- luz própria: brasa de estrela vermelha
    brasa = lambda k: mistura(np.tile(HEX("c90f1c"), (len(k), 1)), HEX("ffb066"), np.clip(k, 0, 1))
    for nome, sem in (("nu_braco", 21), ("nu_antebraco", 8)):                                               # tatuagens acesas do braço nu
        s = peca(nome) & eh("pele")
        per = fimv[pc[s]][:, 0]
        passo = per / np.round(per / .052)
        d = circuito(uvm[s][:, 0] / passo * .05, uvm[s][:, 1], .05, sem)
        fora = np.where((uvm[s][:, 1] < .075) if nome == "nu_braco" else (uvm[s][:, 1] > fimv[pc[s]][:, 1] - .030), 0, 1)
        nucleo, halo = np.clip((.0033 - d) / .0014, 0, 1) * fora, np.exp(-(d / .0065) ** 2) * fora
        cor[s] = mistura(cor[s], HEX("7a0f12"), halo * .55)
        cor[s] = mistura(cor[s], HEX("ff5a36"), nucleo)
        emi[s] += HEX("ff2f1c") * (nucleo * .80 + halo * .20)[:, None]
    s = eh("gema")
    q = np.clip(N[s] @ np.array([-.45, .75, .5]), 0, 1)
    cor[s] = mistura(np.tile(HEX("a80a18"), (s.sum(), 1)), HEX("ff5a3a"), q ** 1.6)
    cor[s] = mistura(cor[s], HEX("ffe0c0"), np.clip(bo[s] * 1.2 - .45, 0, .5))
    emi[s] = cor[s] * .60
    s = eh("fio")                                                                                         # fio da lâmina: branco quente na ponta, carmim perto da base
    x = np.abs(P[s][:, 0] - J["lanca"][0])
    d = J["lanca"][1] - P[s][:, 1]
    cor[s] = brasa(.30 + .5 * np.clip((d - 1.1) / .6, 0, 1) + larga[s] * .8)
    emi[s] = cor[s] * .80
    s = eh("lamina")                                                                                      # aço escuro com arabescos de ouro e brasa subindo da borda
    x, d = P[s][:, 0] - J["lanca"][0], J["lanca"][1] - P[s][:, 1]
    larg = np.interp(d, (.870, .930, 1.00, 1.10, 1.22, 1.38, 1.54, 1.66, 1.72), (.030, .100, .124, .120, .104, .080, .048, .018, .001))
    u = np.abs(x) / np.maximum(larg, .004)
    cor[s] = mistura(cor[s], HEX("0d0b10"), np.clip(manchas[s] * 3, 0, 1) * .5)
    f = .50 + .26 * np.sin(d * 58)
    g = np.minimum(np.abs(u - f) * larg * .7, np.abs(np.hypot((d * 58 / np.pi) % 1 * np.pi / 58 - np.pi / 116, (u - .42) * larg) - .012))
    linha(s, np.where((d > .95) & (d < 1.55), g, 9), .0034)
    k = np.clip((u - .70) / .30, 0, 1) ** 1.6
    cor[s] = mistura(cor[s], HEX("e02a1c"), k * .85)
    emi[s] += HEX("ff2c18") * (k * .45)[:, None]
    r = np.linalg.norm(P - (J["lanca"] - np.array([0, GEMA_D, 0])), axis=1)                                # a gema esquenta o ouro em volta
    s = peca("lc_") & eh("ouro", "ouro_fundo")
    k = np.clip(1 - r[s] / .13, 0, 1) ** 1.6
    cor[s] = mistura(cor[s], HEX("ff7a48"), k * .30)
    emi[s] += HEX("ff3018") * (k * .16)[:, None]
    s = eh("fogo", "fogo_miolo")
    d = J["lanca"][1] - P[s][:, 1]
    x = np.abs(P[s][:, 0] - J["lanca"][0])
    onda = np.sin(d * 34 + np.sin(x * 40) * 2 + larga[s] * 8)
    c = brasa(np.where(eh("fogo_miolo")[s], .85, .22) + .22 * onda + .20 * np.clip(1 - x / .08, 0, 1))
    c = mistura(c, HEX("8a0a16"), np.clip((d - 1.75) / .4, 0, 1) * .6 + np.clip((x - .13) / .08, 0, 1) * .5)
    cor[s], emi[s] = c, c * .85

    # acerto para a luz do jogo: o sol da arena bate de cima
    for nomes_, peso, tom in (("linho", .80, "9a866a"), ("ouro ouro_velho bronze", .88, "8a5c24"), ("carmim tunica", .92, "7a0f1c"), ("pele", .88, "8c5236")):
        s = eh(*nomes_.split())
        ceu = np.clip(N[s][:, 1], 0, 1)
        cor[s] = mistura(cor[s] * (1 - (1 - peso) * (.45 + .55 * ceu))[:, None], HEX(tom), .05 + .10 * ceu)
    img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)


def _dourar(cor, s, d, grossa, forca, larga):
    """linha de ouro sobre a peça: sombra em volta, miolo dourado e luz no meio."""
    c = cor[s]
    c = mistura(c, HEX("1c0c0c"), np.clip((grossa * 1.8 - d) / (grossa * .6), 0, 1) * .45 * forca)
    c = mistura(c, HEX("b98534"), np.clip((grossa - d) / (grossa * .35), 0, 1) * forca)
    c = mistura(c, HEX("f6d27e"), np.clip((grossa * .45 - d) / (grossa * .3), 0, 1) * np.clip(.45 + larga[s], 0, 1) * forca)
    cor[s] = c
