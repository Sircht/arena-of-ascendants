"""Textura pintada do Tekton: cada ponto é pintado com a posição 3D, a normal, a sombra de contato e as quinas.
Mesma técnica do Gravion e do Mori, com as cores da folha dele: índigo profundo, ouro quente, luz azul nas juntas e cristal âmbar.
Desenhos finos de ouro (órbitas e constelações) nas fitas, na saia, no peito e nas faces do obelisco.
Onde mudar cor: PALETA (base, sombra, luz). Desenhos: fim de pintar()."""
import importlib.util
import os
import numpy as np
from scipy import ndimage
from geometria import TAM
from modelo import J, CORRENTES, CRISTAL, suave

HEROI = "tekton"
PALETA = {
    "anil": ("2c2269", "130e33", "5a4fb0"), "anil_claro": ("3a2f85", "1a1444", "7468cc"), "anil_escuro": ("1b1545", "0c0924", "352c74"), "pano": ("33287c", "16103c", "6257bc"),
    "ouro": ("c08430", "6a3c16", "f6cc74"), "ouro_escuro": ("8a5a24", "4a2a10", "c99248"), "anel": ("c48834", "6e4018", "f4cc78"), "mao": ("2e2472", "130e36", "6055ba"),
    "energia": ("38b4ff", "1a6ee0", "b8f0ff"), "cristal": ("ffb01e", "e07a08", "fff0a0"), "face": ("271e66", "110c33", "4e44a4"),
}
MATS = list(PALETA)

_s = importlib.util.spec_from_file_location("pintura_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/pintura_base.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
HEX, Ruido, mistura, risco = _m.HEX, _m.Ruido, _m.mistura, _m.risco


def _dourar(cor, s, d, grossa, larga, emi=None):
    """linha de ouro pintada: sombra na beira, miolo dourado, luz no meio."""
    c = cor[s]
    c = mistura(c, HEX("120e34"), np.clip((grossa * 1.8 - d) / (grossa * .6), 0, 1) * .5)
    k = np.clip((grossa - d) / (grossa * .35), 0, 1)
    c = mistura(c, HEX("d29a3c"), k)
    c = mistura(c, HEX("ffe9a0"), np.clip((grossa * .5 - d) / (grossa * .3), 0, 1) * (.5 + larga[s]))
    cor[s] = c
    if emi is not None:
        emi[s] = np.maximum(emi[s], HEX("ffb040") * (k * emi_forca)[:, None])


emi_forca = .22


def orbita(x, y, cx, cy, r, raios_=(1.0, .62), linhas=()):
    """distância até um desenho de órbitas: círculos concêntricos e linhas com estrelas nas pontas"""
    d = np.hypot(x - cx, y - cy)
    m = np.minimum.reduce([np.abs(d - r * k) for k in raios_])
    for a, k0, k1 in linhas:
        a = np.radians(a)
        p = np.stack([np.array([cx, cy]) + r * k * np.array([np.cos(a), np.sin(a)]) for k in (k0, k1)])
        m = np.minimum(m, risco(x, y, p)[0])
        m = np.minimum(m, np.maximum(0, np.hypot(x - p[1][0], y - p[1][1]) - r * .07))
    return m


def pintar(G):
    B, ID, PC = _m.rasterizar(G, MATS)
    m = ID >= 0
    P, N = B[m][:, :3].astype(float), B[m][:, 3:6].astype(float)
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, uvm, id_ = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), B[m][:, 8:10], ID[m]
    nomes = G["nomes"][PC[m]].astype(str)
    eh = lambda *n: np.isin(id_, [MATS.index(x) for x in n])
    peca = lambda *n: np.any([np.char.startswith(nomes, x) for x in n], axis=0)
    r1, r2 = Ruido(23), Ruido(41)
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
        c = mistura(c, luz, np.clip(bo[s] * 1.2 - .14 + pinc[s] * .35, 0, .85))
        cor[s] = mistura(c, esc, np.clip(-bo[s] * 1.1, 0, .5))
    # ouro: faixa clara, sombra quente, riscos de uso
    s = eh("ouro", "anel", "ouro_escuro")
    f = np.exp(-((N[s][:, 1] - .32 - larga[s] * .7) / .22) ** 2)
    cor[s] = mistura(cor[s], HEX("ffeaa4"), f * .42)
    cor[s] = mistura(cor[s], HEX("7c4a20"), np.clip(-N[s][:, 1] * 1.0 - .12 + larga[s] * .6, 0, .55) + np.clip((pinc[s] - .16) * 4, 0, 1) * .25)
    # placas índigo: brilho azulado de baixo, vindo da luz das juntas, e poeira de estrelas
    s = eh("anil", "anil_claro", "mao")
    cor[s] = mistura(cor[s], HEX("3f86e8"), np.clip(-N[s][:, 1] * .8 - .10 + larga[s] * .5, 0, 1) * .30)
    s = eh("anil", "anil_claro", "pano", "face")
    est = np.clip((r2(P[s], 150.0) - .80) * 14, 0, 1)
    cor[s] = mistura(cor[s], HEX("c9b8ff"), est * .55)

    # anéis: marcas gravadas em volta
    s = eh("anel")
    q = P[s] - np.array(CRISTAL)
    a = np.arctan2(q[:, 2], q[:, 0])
    fora = np.abs(q[:, 1]) < .013
    marca = (np.abs(((a * 24 / np.pi) % 1) - .5) < .13) & fora
    cor[s] = mistura(cor[s], HEX("6a3c14"), marca * .75)
    cor[s] = mistura(cor[s], HEX("fff0b4"), np.clip((np.abs(q[:, 1]) - .015) / .004, 0, 1) * .55)
    emi[s] += HEX("ff9a2a") * (.10 + .10 * np.clip(-(q[:, [0, 2]] * N[s][:, [0, 2]]).sum(1) * 4, 0, 1))[:, None]    # face de dentro pega a luz do cristal

    # cristal: cada faceta com o seu tom, veio claro nas quinas
    s = eh("cristal")
    tom = np.clip(.50 + .55 * N[s][:, 1] + .25 * N[s][:, 0] + larga[s] * .5, 0, 1)
    c = mistura(np.tile(HEX("c85e06"), (s.sum(), 1)), HEX("f29a18"), tom * 1.2)
    c = mistura(c, HEX("ffdf80"), np.clip(bo[s] * 1.5 - .25, 0, .9) + np.clip((fina[s] - .30) * 7, 0, 1) * .35)
    cor[s], emi[s] = c * .75, c * .50
    # luz das juntas: miolo claro, beira azul
    s = eh("energia")
    c = mistura(np.tile(HEX("2a9cff"), (s.sum(), 1)), HEX("a8ecff"), np.clip(.45 + larga[s] * 1.6 + np.clip((fina[s] - .2) * 4, 0, 1) * .5, 0, 1))
    cor[s], emi[s] = c * .8, c * .62

    # peito: órbitas em volta da gema e linhas que sobem aos ombros
    s = peca("peito") & eh("anil", "anil_claro")
    x, y, z = P[s].T
    d = np.where(z > 0, orbita(x, y, 0, 1.448, .085, (1.0,), ((35, 1, 1.75), (145, 1, 1.75), (-90, 1, 1.4))), orbita(x, y, 0, 1.450, .070, (1.0, .6, .18), ((90, 1, 1.5), (-35, 1, 1.9), (215, 1, 1.9))))
    _dourar(cor, s, d, .0042, larga, emi)
    # panos: dobras compridas e o desenho no sentido do comprimento
    desenhos = {"frente": ((.44, .060), (.68, .036)), "tras": ((.40, .078), (.66, .050)), "saia_r": ((.48, .060), (.72, .032)), "fita_r": ((.36, .042), (.68, .092))}
    for nome, lista in desenhos.items():
        s = (nomes == nome) & eh("anil", "anil_escuro", "pano")
        C = suave(CORRENTES[nome][1], 90)
        comp = np.linalg.norm(np.diff(C, axis=0), axis=1).sum()
        t = np.concatenate([np.argmin(((C[None] - q[:, None]) ** 2).sum(2), 1) for q in np.array_split(P[s], max(1, s.sum() // 20000))]) / 89
        L = t * comp
        us = uvm[s][:, 0]
        u = us - np.median(us[np.abs(t - .5) < .1])
        d = np.sin(u * 55 + larga[s] * 4 + t * 4)
        cor[s] = mistura(cor[s], HEX("120e36"), np.clip(d - .15, 0, 1) * .50)
        cor[s] = mistura(cor[s], HEX("7a72e0"), np.clip(-d - .45, 0, 1) * .50)
        cor[s] = mistura(cor[s], HEX("120e34"), np.clip(.16 - t, 0, 1) * 3)
        liga = np.abs(u - .012 * np.sin(L * 9)) + np.where((t > .10) & (t < .92), 0, 1)
        dist = np.full(s.sum(), 1.0)
        for c0, r in lista:
            dist = np.minimum(dist, orbita(u, L, 0, c0 * comp, r, (1.0, .60), ((30, .6, 1.25), (150, .6, 1.25), (-60, .6, 1.3), (240, .6, 1.3))))
            liga = np.where(np.hypot(u, L - c0 * comp) < r, 1, liga)
        _dourar(cor, s, np.minimum(dist, liga * 1.25), .0040, larga, emi)
        for c0, r in lista:                                                                                    # conta de ouro no meio da órbita
            g = np.hypot(u, L - c0 * comp) / (r * .26)
            cor[s] = mistura(cor[s], HEX("7c4a18"), np.clip((1.25 - g) * 6, 0, 1))
            cor[s] = mistura(cor[s], HEX("ffc64a"), np.clip((1.0 - g) * 5, 0, 1))
            cor[s] = mistura(cor[s], HEX("fff2b8"), np.clip((.50 - np.hypot(u + r * .06, L - c0 * comp + r * .06) / (r * .26)) * 4, 0, 1))
            emi[s] = np.maximum(emi[s], HEX("ffb040") * (np.clip((1.0 - g) * 5, 0, 1) * .45)[:, None])
        ponta = np.clip((t - .90 - np.abs(u) * 1.0) * 30, 0, 1)
        cor[s] = mistura(cor[s], HEX("cf9438"), ponta)
    # faces do obelisco: órbitas e constelação, iguais nas quatro
    s = eh("face")
    q = P[s] - J["obe_1"]
    lado = np.where(np.abs(q[:, 0]) > np.abs(q[:, 2]), q[:, 2] * np.sign(q[:, 0]), -q[:, 0] * np.sign(q[:, 2]))
    y = q[:, 1]
    d = orbita(lado, y, 0, -.030, .045, (1.0, .55), ((90, 1, 1.9), (25, .55, 1.25), (155, .55, 1.25), (-90, 1, 1.45)))
    d = np.minimum(d, orbita(lado, y, .0, .075, .024, (1.0,), ((90, 1, 2.0),)))
    d = np.minimum(d, orbita(lado, y, .026, .018, .034, (1.0,)))
    _dourar(cor, s, d, .0024, larga, emi)
    cor[s] = mistura(cor[s], HEX("2a7de0"), np.clip((-.09 - y) / .06, 0, 1) * .45)
    s = peca("obe_base", "obe_friso") & (np.abs(N[:, 1]) < .5)
    q = P[s] - J["obe_1"]
    a = np.where(np.abs(q[:, 0]) > np.abs(q[:, 2]), q[:, 2], q[:, 0])
    cor[s] = mistura(cor[s], HEX("5a3212"), ((np.abs(((a / .022) % 1) - .5) < .16) & (np.abs(q[:, 1] + .163) < .009)) * .8)

    # acerto para a luz do jogo: o sol da arena bate de cima
    for nomes_, peso, tom in (("ouro anel", .90, "b87a28"), ("anil anil_claro pano face mao", .90, "3a3290")):
        s = eh(*nomes_.split())
        ceu = np.clip(N[s][:, 1], 0, 1)
        cor[s] = mistura(cor[s] * (1 - (1 - peso) * (.45 + .55 * ceu))[:, None], HEX(tom), .05 + .08 * ceu)
    img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)
