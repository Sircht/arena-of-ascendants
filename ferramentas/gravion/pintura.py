"""Textura pintada do Gravion: cada ponto é pintado com a posição 3D, a normal, a sombra de contato e as quinas.
Mesma técnica do Mori (de onde vêm as contas de base), com as cores do conceito: azul real, ouro, aço escuro e pele clara.
Roxo só no fio das lâminas e nos olhos. Onde mudar cor: PALETA (base, sombra, luz). Desenhos: fim de pintar()."""
import importlib.util
import os
import numpy as np
from scipy import ndimage
from geometria import TAM
from modelo import J, CABECA, CORRENTES, suave

HEROI = "gravion"
PALETA = {
    "azul": ("183a96", "0b1a4c", "3a6cd2"), "azul_escuro": ("112458", "080f2c", "234588"), "ouro": ("d39a3c", "7c4a1c", "ffe08a"), "escuro": ("23252f", "101118", "464b5e"),
    "couro": ("2c2a33", "15141b", "565466"), "calca": ("333752", "17182a", "5e6792"), "aco": ("4a4f66", "20222f", "95a0be"), "aco_claro": ("6d748c", "33374a", "b9c3da"),
    "luva": ("24252f", "0f1016", "4f5468"), "pele": ("e0a583", "a0604e", "ffd3b0"), "rosto": ("e8b08e", "b0705c", "ffdcbe"), "cabelo": ("262530", "0d0c13", "5c5c78"), "raspado": ("6e5a58", "4a3a3e", "8f7672"),
    "lamina": ("8c93a8", "4a4f64", "d4dbec"), "fio": ("8a38f4", "5a1cc4", "c89aff"), "gema": ("1d1a2a", "0c0a14", "6a5a9a"),
}
MATS = list(PALETA)

_s = importlib.util.spec_from_file_location("pintura_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/pintura_base.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
HEX, Ruido, mistura = _m.HEX, _m.Ruido, _m.mistura
CENTRO = np.array([0, 1.635, 0])


def rosto(P, N, larga):
    """Olhar frio: olho estreito violeta, sobrancelha reta e baixa, cicatriz na bochecha, canto de sorriso. Medidas na cabeça da Vorana."""
    x, y, z = P[:, 0], P[:, 1] - .035, P[:, 2]
    c = mistura(np.tile(HEX("e4aa88"), (len(P), 1)), HEX("ffd8ba"), N[:, 1] * .6 + .35 + larga * .5)
    c = mistura(c, HEX("b87460"), np.clip((np.abs(x) - .058) / .05, 0, 1) * .60 + np.clip((1.650 - y) / .06, 0, 1) * .45)
    f = z > .03
    ax = np.abs(x)
    aa = lambda d, k: np.clip(d * k + .5, 0, 1) * f
    c = mistura(c, HEX("8a4c42"), aa(1 - ((ax - .044) / .036) ** 2 - ((y - 1.733) / .017) ** 2, 2) * .45)                # olheira funda
    u, w = (ax - .046) / .029, (y - 1.722 - (ax - .046) * .30) / .0165
    olho = np.where(w > 0, 1 - np.abs(u) ** 2.4 - (w * 1.35) ** 2, 1 - np.abs(u) ** 2.0 - (w * 1.15) ** 2)
    c = mistura(c, HEX("f4f0ff"), aa(olho, 7))
    ix, iy = (ax - .0445) / .0135, (y - 1.7215) / .0160
    iris = 1 - ix ** 2 - iy ** 2
    k = aa(np.minimum(iris, olho), 6)
    ci = mistura(np.tile(HEX("8a3cff"), (len(P), 1)), HEX("d8a8ff"), np.clip(-iy * .8 + .3, 0, 1))
    ci = mistura(ci, HEX("1a0a34"), np.clip((.20 - ix ** 2 * 1.6 - iy ** 2) * 9, 0, 1))
    c = c * (1 - k)[:, None] + ci * k[:, None]
    e = np.zeros_like(c) + HEX("8a40ff") * (k * .55)[:, None]
    bx, by = (x - np.sign(x) * .0445 + .004) / .0040, (y - 1.7270) / .0040
    c = mistura(c, HEX("ffffff"), aa(1 - bx ** 2 - by ** 2, 3) * (olho > 0))
    c = mistura(c, HEX("140f1c"), np.clip(1 - np.abs(olho - .02) / .30, 0, 1) * (w > -.05) * f * 1.4)
    t = np.clip((ax - .014) / .070, 0, 1)
    ys = 1.7440 + .024 * t - .016 * np.clip(t - .70, 0, 1) / .30
    c = mistura(c, HEX("17141e"), aa(1 - np.abs(y - ys) / (.0072 * (1.15 - .70 * t)), 1.6) * (ax > .013) * (ax < .086))
    c = mistura(c, HEX("a0604e"), aa(1 - np.abs(x - .012) / .006 - np.abs(y - 1.700) / .05, 1.2) * .5)                    # sombra do nariz
    xb = x - .004
    yb = 1.6480 + 3.5 * xb ** 2 + .13 * xb
    c = mistura(c, HEX("6a3230"), aa(1 - np.abs(y - yb) / .0034, 1.4) * (np.abs(xb) < .032))
    c = mistura(c, HEX("c07a66"), aa(1 - np.abs(y - yb + .0085) / .0050, 1.0) * (np.abs(xb) < .020) * .6)
    # cicatriz: corte claro com beira escura, na bochecha -X
    a, b = np.array([-.080, 1.704]), np.array([-.040, 1.676])
    d = b - a
    s = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1]) / (d @ d), 0, 1)
    q = np.hypot(x - a[0] - d[0] * s, y - a[1] - d[1] * s)
    c = mistura(c, HEX("8a4038"), aa(.0040 - q, 700) * .8)
    c = mistura(c, HEX("ffd0bc"), aa(.0014 - q, 900))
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
    r1, r2 = Ruido(17), Ruido(29)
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
        quina = .30 if nome in ("pele", "rosto", "cabelo", "raspado") else .85
        c = mistura(c, luz, np.clip(bo[s] * 1.2 - .14 + pinc[s] * .35, 0, quina))
        cor[s] = mistura(c, esc, np.clip(-bo[s] * 1.1, 0, .5))
    # ouro: faixa clara, sombra quente
    s = eh("ouro")
    f = np.exp(-((N[s][:, 1] - .32 - larga[s] * .7) / .22) ** 2)
    cor[s] = mistura(cor[s], HEX("ffeaa4"), f * .42)
    cor[s] = mistura(cor[s], HEX("7c4a20"), np.clip(-N[s][:, 1] * 1.0 - .12 + larga[s] * .6, 0, .55) + np.clip((pinc[s] - .16) * 4, 0, 1) * .25)
    # aço: riscos claros e reflexo azul do casaco
    s = eh("aco", "aco_claro")
    cor[s] = mistura(cor[s], HEX("c4cee6"), np.clip((fina[s] - .34) * 9, 0, 1) * .55)
    cor[s] = mistura(cor[s], HEX("3a5aa6"), np.clip(-N[s][:, 1] * .8 + .05 + larga[s], 0, 1) * .28)
    # casaco: dobras que puxam para o cinto
    s = peca("casaco") & eh("azul")
    a = np.arctan2(P[s][:, 0], P[s][:, 2])
    d = np.sin(a * 11 + larga[s] * 5 + P[s][:, 1] * 9) * np.clip((1.36 - P[s][:, 1]) / .18, .15, 1)
    cor[s] = mistura(cor[s], HEX("10245e"), np.clip(d - .25, 0, 1) * .65)
    cor[s] = mistura(cor[s], HEX("3f74da"), np.clip(-d - .45, 0, 1) * .55)
    x, y, z = np.abs(P[s][:, 0]), P[s][:, 1], P[s][:, 2]
    # losango de ouro nas costas e linha que desce dos ombros
    dl = np.abs(x / .050 + np.abs(y - 1.395) / .085 - 1) * .042
    _dourar(cor, s, np.where(z < 0, dl, 1), .0075, larga)
    _dourar(cor, s, np.where(z < 0, np.abs(x - .100 - (y - 1.40) * .22) + np.clip(1.20 - y, 0, 1), 1), .0055, larga)
    _dourar(cor, s, np.where(z > 0, np.abs(x - .112 - (y - 1.36) * .30) + np.clip(y - 1.45, 0, 1) + np.clip(1.24 - y, 0, 1), 1), .0055, larga)
    # abas: dobra comprida, beira clara, losangos vazados e ponta toda de ouro
    for nome in ("aba_r", "lado_r"):
        s = (nomes == nome) & eh("azul", "azul_escuro")
        C = suave(CORRENTES[nome][1], 60)
        t = np.array([np.argmin(((C - q) ** 2).sum(1)) for q in P[s]]) / 59
        us = uvm[s][:, 0]
        meio = np.median(us)
        u = us - meio
        d = np.sin(u * 60 + larga[s] * 4 + t * 3)
        cor[s] = mistura(cor[s], HEX("10245e"), np.clip(d - .15, 0, 1) * .55)
        cor[s] = mistura(cor[s], HEX("4478da"), np.clip(-d - .45, 0, 1) * .55)
        cor[s] = mistura(cor[s], HEX("0c1a48"), np.clip(.30 - t, 0, 1) * 1.2)
        for c0, r in ((.52, 1.0), (.66, .8)) if nome == "aba_r" else ((.60, .7),):
            dl = np.abs(np.abs(u) / (.036 * r) + np.abs(t - c0) / (.085 * r) - 1) * .032 * r
            _dourar(cor, s, dl, .0080, larga)
        ponta = np.clip((t - .80 - np.abs(u) * 1.2) * 30, 0, 1)
        cor[s] = mistura(cor[s], HEX("cf9438"), ponta)
        cor[s] = mistura(cor[s], HEX("ffe9a0"), ponta * np.clip(1 - np.abs(u) / .012, 0, 1) * .7)
        cor[s] = mistura(cor[s], HEX("6e4018"), np.exp(-((t - .80 - np.abs(u) * 1.2) / .012) ** 2) * .8)
    s = peca("gola") & eh("azul_escuro")
    cor[s] = mistura(cor[s], HEX("0a1434"), np.clip(1.60 - P[s][:, 1], 0, .12) * 4)
    # couro e calça: costura e trama
    s = eh("calca")
    a = np.arctan2(P[s][:, 2], P[s][:, 0] - .12)
    d = np.sin(P[s][:, 1] * 46 + np.sin(a * 2) * 2 + larga[s] * 6)
    cor[s] = mistura(cor[s], HEX("12131f"), np.clip(d - .35, 0, 1) * .55)
    cor[s] = mistura(cor[s], HEX("5a6490"), np.clip(-d - .60, 0, 1) * .5)
    s = eh("couro", "luva")
    cor[s] = mistura(cor[s], HEX("7a7890"), np.clip((fina[s] - .33) * 8, 0, 1) * .35)
    # músculo do braço
    s = peca("braco")
    q = P[s] - J["upper_arm.R"]
    L = np.linalg.norm(J["forearm.R"] - J["upper_arm.R"])
    t = q @ ((J["forearm.R"] - J["upper_arm.R"]) / L) / L
    cor[s] = mistura(cor[s], HEX("a86450"), np.exp(-((t - .42) / .045) ** 2) * .60 + np.clip(t - .8, 0, 1) * .8)
    cor[s] = mistura(cor[s], HEX("ffe0c6"), np.exp(-((t - .22) / .12) ** 2) * np.clip(N[s][:, 1] + .3, 0, 1) * .5)
    # cabelo: preto azulado com fios claros; lado raspado com pontilhado
    s = eh("cabelo")
    fio = np.sin(uvm[s][:, 0] * 210 + larga[s] * 7) * .55 + np.sin(uvm[s][:, 0] * 97 + 1 + larga[s] * 4) * .45
    cor[s] = mistura(cor[s], HEX("0a0910"), np.clip(fio - .20, 0, 1) * .8)
    cor[s] = mistura(cor[s], HEX("7c7fa6"), np.clip(-fio - .40, 0, 1) * np.clip(N[s][:, 1] + .5, 0, 1) * .75)
    s = eh("raspado")
    cor[s] = mistura(cor[s], HEX("2c2630"), np.clip((r2(P[s], 260.0) - .42) * 5, 0, 1) * .75)
    for i in range(2):                                                                                       # dois riscos na navalha, lado -X
        k = np.abs(P[s][:, 1] - 1.862 - i * .020 - (P[s][:, 2]) * .28) + np.clip(P[s][:, 0], 0, 1) * 3
        cor[s] = mistura(cor[s], HEX("d49a80"), np.clip((.0042 - k) / .002, 0, 1))
    s = nomes == "rosto"
    c, e = rosto((P[s] - CENTRO) / CABECA + CENTRO, N[s], larga[s])
    cor[s], emi[s] = c, e

    # lâmina: aço claro, faixa escura no meio, luz roxa que vaza do fio
    s = peca("lam")
    q = P[s] - J["lam_1"]
    aço = eh("lamina")[s]
    dorso = np.interp(np.clip((q[:, 2] - .10) / .78, 0, 1), (0, .10, .5, .85, 1), (.052, .064, .022, .018, .040))
    tz = np.clip((q[:, 2] - .10) / .78, 0, 1)
    fora = -.075 - .110 * np.sin(np.pi * tz * .55) ** 1.1 + .2205 * tz ** 2.2
    k = np.clip((dorso - q[:, 0]) / np.maximum(.01, dorso - fora), 0, 1)                                       # 0 no dorso, 1 no fio
    c = cor[s]
    c = mistura(c, HEX("4c5168"), np.clip(1 - np.abs(k - .22) / .10, 0, 1) * aço * .75)
    c = mistura(c, HEX("e6ecfa"), np.clip(1 - np.abs(k - .46 - larga[s] * .15) / .10, 0, 1) * aço * .55)
    c = mistura(c, HEX("9a7ae0"), np.clip((k - .62) / .38, 0, 1) * aço * .65)
    c = mistura(c, HEX("cf9438"), np.clip(1 - np.abs(k - .20 - np.sin(tz * 22) * .06) / .035, 0, 1) * aço * (tz < .55))
    cor[s] = c
    emi[s] += HEX("8a40ff") * (np.clip((k - .70) / .30, 0, 1) * aço * .22)[:, None]
    s = eh("fio")
    cor[s] = mistura(np.tile(HEX("8230f0"), (s.sum(), 1)), HEX("c794ff"), np.clip(N[s][:, 1] - .35, 0, 1) * .8)
    emi[s] = cor[s] * np.array([.75, .50, 1.0]) * .80
    s = eh("gema")
    cor[s] = mistura(cor[s], HEX("a58ae0"), np.clip((N[s] @ np.array([-.45, .75, .5])) - .55, 0, 1) * 1.4)

    # acerto para a luz do jogo: o sol da arena bate de cima
    for nomes_, peso, tom in (("lamina", .84, "7f8aa8"), ("ouro", .92, "b87a28"), ("pele rosto", .90, "c08468")):
        s = eh(*nomes_.split())
        ceu = np.clip(N[s][:, 1], 0, 1)
        cor[s] = mistura(cor[s] * (1 - (1 - peso) * (.45 + .55 * ceu))[:, None], HEX(tom), .05 + .08 * ceu)
    img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)


def _dourar(cor, s, d, grossa, larga):
    """linha de ouro pintada: sombra na beira, miolo dourado, luz no meio."""
    c = cor[s]
    c = mistura(c, HEX("0c1a48"), np.clip((grossa * 1.8 - d) / (grossa * .6), 0, 1) * .5)
    c = mistura(c, HEX("cf9438"), np.clip((grossa - d) / (grossa * .35), 0, 1))
    c = mistura(c, HEX("ffe9a0"), np.clip((grossa * .45 - d) / (grossa * .3), 0, 1) * (.45 + larga[s]))
    cor[s] = c
