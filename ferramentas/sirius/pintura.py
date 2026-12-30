"""Textura pintada do Sirius: cada ponto é pintado com a posição 3D, a normal, a sombra de contato e as quinas.
Mesma técnica do Gravion, com as cores da folha dele: marinho, roxo, ouro, madeira escura e azul elétrico no cristal.
Onde mudar cor: PALETA (base, sombra, luz). Desenhos: fim de pintar()."""
import importlib.util
import os
import numpy as np
from scipy import ndimage
from geometria import TAM
from modelo import J, CABECA, CORRENTES, suave

PALETA = {
    "marinho": ("1f2260", "0d0e30", "444aa0"), "marinho_escuro": ("12133a", "080818", "2a2c62"), "roxo": ("4b2a8f", "24114e", "8058cc"), "capa": ("1d2058", "0c0d2c", "3f4694"), "capa_dentro": ("4a2890", "221048", "7a50c8"),
    "ouro": ("c98a30", "6e3e16", "ffdc84"), "ouro_escuro": ("8a5a24", "4a2a10", "c99248"), "armad": ("26264a", "0e0e20", "5c5c94"), "calca": ("191a34", "0a0a18", "363862"), "couro": ("2a2230", "120e16", "564a5c"),
    "pele": ("d09a7a", "8a5244", "f4c8a6"), "rosto": ("d8a484", "94604e", "f8d0b0"), "cabelo": ("b9bcc8", "646878", "f6f8ff"),
    "madeira": ("4a2e22", "1e120e", "82583c"), "lobo": ("20203c", "0a0a18", "5a5c90"), "cristal": ("2a86ff", "0f4ae0", "c4ecff"), "tambor": ("1c1c34", "0a0a16", "44466e"), "couro_luz": ("5a74b8", "2c3c78", "a8c8ff"),
}
MATS = list(PALETA)
_s = importlib.util.spec_from_file_location("pintura_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/pintura_base.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
HEX, Ruido, mistura, risco = _m.HEX, _m.Ruido, _m.mistura, _m.risco
CENTRO = np.array([0, 1.635, 0])


def dourar(cor, s, d, grossa, larga):
    """linha de ouro pintada: sombra na beira, miolo dourado, luz no meio."""
    c = cor[s]
    c = mistura(c, HEX("0a0a24"), np.clip((grossa * 1.8 - d) / (grossa * .6), 0, 1) * .5)
    c = mistura(c, HEX("cf9438"), np.clip((grossa - d) / (grossa * .35), 0, 1))
    cor[s] = mistura(c, HEX("ffe9a0"), np.clip((grossa * .45 - d) / (grossa * .3), 0, 1) * (.45 + larga[s]))


def rosto(P, N, larga):
    """Homem maduro e severo: olho azul estreito, sobrancelha grisalha baixa, vinco na testa e do nariz à boca, sem barba."""
    x, y, z = P[:, 0], P[:, 1] - .035, P[:, 2]
    c = mistura(np.tile(HEX("d09a7a"), (len(P), 1)), HEX("f6cba8"), N[:, 1] * .6 + .35 + larga * .5)
    c = mistura(c, HEX("9a6450"), np.clip((np.abs(x) - .056) / .05, 0, 1) * .60 + np.clip((1.650 - y) / .06, 0, 1) * .45)
    f, ax = z > .03, np.abs(x)
    aa = lambda d, k: np.clip(d * k + .5, 0, 1) * f
    c = mistura(c, HEX("7c4638"), aa(1 - ((ax - .044) / .038) ** 2 - ((y - 1.732) / .020) ** 2, 2) * .55)
    u, w = (ax - .046) / .028, (y - 1.721 - (ax - .046) * .22) / .0140
    olho = np.where(w > 0, 1 - np.abs(u) ** 2.4 - (w * 1.45) ** 2, 1 - np.abs(u) ** 2.0 - (w * 1.15) ** 2)
    c = mistura(c, HEX("eef4ff"), aa(olho, 7))
    ix, iy = (ax - .0445) / .0130, (y - 1.7205) / .0150
    k = aa(np.minimum(1 - ix ** 2 - iy ** 2, olho), 6)
    ci = mistura(np.tile(HEX("1f7cff"), (len(P), 1)), HEX("a8e0ff"), np.clip(-iy * .8 + .3, 0, 1))
    ci = mistura(ci, HEX("06123a"), np.clip((.18 - ix ** 2 * 1.6 - iy ** 2) * 9, 0, 1))
    c = c * (1 - k)[:, None] + ci * k[:, None]
    e = HEX("2a8cff") * (k * .5)[:, None]
    c = mistura(c, HEX("1c1420"), np.clip(1 - np.abs(olho - .02) / .30, 0, 1) * (w > -.05) * f * 1.3)
    t = np.clip((ax - .012) / .074, 0, 1)
    ys = 1.7405 + .026 * t - .018 * np.clip(t - .70, 0, 1) / .30
    c = mistura(c, HEX("8e8e9c"), aa(1 - np.abs(y - ys) / (.0092 * (1.15 - .70 * t)), 1.6) * (ax > .011) * (ax < .088))
    vinco = lambda d, g: aa(1 - np.abs(d) / g, 1.2)
    c = mistura(c, HEX("8a5444"), vinco(y - 1.783 - .004 * np.cos(x * 60), .0030) * (ax < .060) * .55 + vinco(y - 1.800, .0026) * (ax < .045) * .4)
    c = mistura(c, HEX("84503f"), vinco(ax - .0075, .0028) * (np.abs(y - 1.752) < .013) * .6)
    c = mistura(c, HEX("8a5444"), vinco(ax - .034 - (1.690 - y) * .28, .0038) * (y < 1.692) * (y > 1.645) * .75)
    c = mistura(c, HEX("965a48"), vinco(ax - .070 - (1.70 - y) * -.35, .010) * (y < 1.705) * (y > 1.640) * .5)                # maçã funda
    c = mistura(c, HEX("9a5e4c"), aa(1 - np.abs(x - .012) / .006 - np.abs(y - 1.700) / .05, 1.2) * .5)
    yb = 1.6480 - 2.2 * x ** 2
    c = mistura(c, HEX("5e302c"), aa(1 - np.abs(y - yb) / .0034, 1.4) * (ax < .031))
    c = mistura(c, HEX("b0705e"), aa(1 - np.abs(y - yb + .0085) / .0050, 1.0) * (ax < .020) * .6)
    return c, e


def pintar(G):
    B, ID, PC = _m.rasterizar(G, MATS)
    m = ID >= 0
    P, N = B[m][:, :3].astype(float), B[m][:, 3:6].astype(float)
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, uvm, id_ = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), B[m][:, 8:10], ID[m]
    nomes = G["nomes"][PC[m]].astype(str)
    eh = lambda *n: np.isin(id_, [MATS.index(x) for x in n])
    peca = lambda *n: np.any([np.char.startswith(nomes, x) for x in n], axis=0)
    r1, r2 = Ruido(31), Ruido(53)
    larga = r1(P, 6.0) * .6 + r1(P, 13.0) * .4 - .5
    pinc = r2(P * np.array([1, .35, 1]), 48.0) - .5
    fina = r2(P * np.array([.5, 1, .5]), 100.0) - .5
    cor, emi = np.zeros((len(P), 3)), np.zeros((len(P), 3))
    faceta = .22 * np.sign(np.sin(N[:, 0] * 9 + N[:, 2] * 7 + N[:, 1] * 5))                                                # cada plano com o seu tom
    for k, nome in enumerate(MATS):
        s = id_ == k
        if not s.any():
            continue
        base, esc, luz = (np.tile(HEX(h), (s.sum(), 1)) for h in PALETA[nome])
        val = .54 + .28 * N[s][:, 1] + .08 * N[s][:, 2] + .24 * larga[s] + .12 * pinc[s] + .75 * (ao[s] - .80)
        if nome in ("armad", "lobo", "tambor", "cristal"):
            val += faceta[s] * .8
        c = np.where((val < .5)[:, None], mistura(esc, base, val * 2), mistura(base, luz, (val - .5) * 1.5))
        c = mistura(c, luz, np.clip(bo[s] * 1.2 - .14 + pinc[s] * .35, 0, .30 if nome in ("pele", "rosto", "cabelo") else .85))
        cor[s] = mistura(c, esc, np.clip(-bo[s] * 1.1, 0, .5))
    s = eh("ouro", "ouro_escuro")
    f = np.exp(-((N[s][:, 1] - .32 - larga[s] * .7) / .22) ** 2)
    cor[s] = mistura(cor[s], HEX("ffeaa4"), f * .42)
    cor[s] = mistura(cor[s], HEX("7c4a20"), np.clip(-N[s][:, 1] * 1.0 - .12 + larga[s] * .6, 0, .55) + np.clip((pinc[s] - .16) * 4, 0, 1) * .25)
    s = eh("armad", "lobo", "tambor")
    cor[s] = mistura(cor[s], HEX("4b2a8f"), np.clip(-N[s][:, 1] * .6 + larga[s] * 1.4, 0, 1) * .40)

    # casaco: lapelas roxas que abrem para o ombro, frente em raio de ouro
    s = peca("casaco")
    x, y, z = np.abs(P[s][:, 0]), P[s][:, 1], P[s][:, 2]
    zig = .010 * (np.abs(((P[s][:, 1] / .052) % 1) - .5) * 4 - 1)
    dentro = .020 + np.clip((y - 1.16) / .36, 0, 1) * .048
    fora_ = .040 + np.clip((y - 1.12) / .40, 0, 1) * .080
    lap = (z > 0) & (x > dentro) & (x < fora_)
    cor[s] = mistura(cor[s], HEX("5a34a8"), lap * (.80 + larga[s] * .5))
    dourar(cor, s, np.where(z > 0, np.abs(x - fora_), 1), .0045, larga)
    dourar(cor, s, np.where(z > 0, np.abs(P[s][:, 0] - zig), 1), .0085, larga)
    a = np.arctan2(P[s][:, 0], z)
    d = np.sin(a * 11 + larga[s] * 5 + y * 9) * np.clip((1.36 - y) / .18, .1, 1)
    cor[s] = mistura(cor[s], HEX("0c0d2c"), np.clip(d - .3, 0, 1) * .55 * ~lap)
    # ombreiras: ondas de ouro que seguem a ponta
    for nome, y0 in (("ombro_a", 1.60), ("ombro_b", 1.52)):
        s = (nomes == nome) & eh("marinho", "roxo")
        q = P[s]
        for r in (.55, .75):
            dourar(cor, s, np.abs(np.hypot((q[:, 0] - .46) * .9, q[:, 2] * 1.6) - r * .36 - .012 * np.sin(q[:, 2] * 60)), .0040, larga)
    # panos: dobras compridas, roxo para as pontas
    for nome in ("aba_r", "capa"):
        s = (nomes == nome) & eh("marinho", "roxo", "capa", "capa_dentro")
        y = P[s][:, 1]
        u = uvm[s][:, 0]
        d = np.sin(u * (26 if nome == "capa" else 55) + larga[s] * 4 + y * 3)
        cor[s] = mistura(cor[s], HEX("0a0b26"), np.clip(d - .15, 0, 1) * .55)
        cor[s] = mistura(cor[s], HEX("5a60b8"), np.clip(-d - .45, 0, 1) * .40)
        cor[s] = mistura(cor[s], HEX("5c32b0"), np.clip((.62 - y) / .45 + larga[s] * .9, 0, 1) * .55)
        if nome == "capa":
            cor[s] = mistura(cor[s], HEX("080818"), np.clip((y - 1.38) / .2, 0, 1) * .55)
    s = eh("cabelo")
    fio = np.sin(uvm[s][:, 0] * 210 + larga[s] * 7) * .55 + np.sin(uvm[s][:, 0] * 97 + 1 + larga[s] * 4) * .45
    cor[s] = mistura(cor[s], HEX("6a6e80"), np.clip(fio - .20, 0, 1) * .8)
    cor[s] = mistura(cor[s], HEX("ffffff"), np.clip(-fio - .30, 0, 1) * .6)
    s = eh("calca")
    d = np.sin(P[s][:, 1] * 46 + larga[s] * 8)
    cor[s] = mistura(cor[s], HEX("07070f"), np.clip(d - .35, 0, 1) * .5)
    s = eh("couro")
    cor[s] = mistura(cor[s], HEX("7c6c84"), np.clip((fina[s] - .33) * 8, 0, 1) * .35)
    s = eh("madeira")
    q = P[s] - J["cajado"]
    veio = np.sin(np.arctan2(q[:, 0], q[:, 2]) * 5 + q[:, 1] * 11 + larga[s] * 10)
    cor[s] = mistura(cor[s], HEX("140b08"), np.clip(veio - .1, 0, 1) * .75)
    cor[s] = mistura(cor[s], HEX("946848"), np.clip(-veio - .5, 0, 1) * .6)
    s = nomes == "rosto"
    c, e = rosto((P[s] - CENTRO) / CABECA + CENTRO, N[s], larga[s])
    cor[s], emi[s] = c, e
    # cristal: cada faceta um tom, quinas quase brancas
    s = eh("cristal")
    tom = np.clip(.45 + .5 * N[s][:, 1] + .3 * N[s][:, 0] + larga[s] * .5 + faceta[s], 0, 1)
    c = mistura(np.tile(HEX("1450f0"), (s.sum(), 1)), HEX("4ab4ff"), tom)
    c = mistura(c, HEX("e4f8ff"), np.clip(bo[s] * 1.4 - .15, 0, .9) + np.clip((fina[s] - .28) * 7, 0, 1) * .4)
    cor[s], emi[s] = c * .75, c
    # pele do tambor: três vírgulas escuras girando em volta do centro, sobre couro claro que acende
    s = eh("couro_luz")
    q = (P[s] - J["tamb_1"])[:, :2] / .135
    dentro = np.full(len(q), 9.0)
    for k in range(3):
        for t in np.linspace(0, 1, 22):                                                                                     # cabeça redonda e cauda que afina
            g = np.radians(120 * k + 118 * t)
            centro = (.40 + .36 * t ** .8) * np.array([np.cos(g), np.sin(g)])
            dentro = np.minimum(dentro, np.linalg.norm(q - centro, axis=1) - .285 * (1 - t) ** .75)
    r = np.hypot(q[:, 0], q[:, 1])
    tinta = np.clip(.5 - dentro / .05, 0, 1)
    claro = mistura(np.tile(HEX("e6f4ff"), (s.sum(), 1)), HEX("6f9ce8"), np.clip((r - .35) / .75, 0, 1) ** 1.5)
    cor[s] = mistura(claro, HEX("0c1038"), tinta)
    emi[s] = HEX("4a9cff") * (.42 * (1 - tinta))[:, None]

    for nomes_, peso, tom in (("ouro", .90, "b87a28"), ("pele rosto", .90, "b87c60"), ("cabelo", .84, "9a9eb0")):              # o sol da arena bate de cima
        s = eh(*nomes_.split())
        ceu = np.clip(N[s][:, 1], 0, 1)
        cor[s] = mistura(cor[s] * (1 - (1 - peso) * (.45 + .55 * ceu))[:, None], HEX(tom), .05 + .08 * ceu)
    img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)
