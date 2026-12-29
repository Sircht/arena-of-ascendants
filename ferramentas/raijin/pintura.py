"""Textura pintada do Raijin: planos de cristal azul claro, raios dourados nas rachaduras. A folha de solidez diz o quanto cada
ponto aparece (branco cabeça, preto ponta da juba): quem a usa é shaders/raijin.gdshader. O brilho leva dourado e azul separados por cor.
Onde mudar cor: PALETA (base, sombra, luz). Onde mudar o que aparece mais: fim de pintar(), `sol`."""
import importlib.util
import os
import numpy as np
from scipy import ndimage
from geometria import TAM
from modelo import J

PALETA = {
    "gelo": ("7fa4e0", "3a58b0", "dcecff"), "gelo_claro": ("9dbdf0", "4a6cc4", "f0f8ff"), "pelo": ("8eb4ee", "4468c8", "f4faff"), "escuro": ("20305c", "101a38", "4a66a8"), "presa": ("f0f6ff", "a8c0ec", "ffffff"), "olho": ("5ac8ff", "2a80ff", "e8fbff"),
    "cristal": ("2a86ff", "0f4ae0", "c4ecff"), "cristal_beira": ("7cc4ff", "2a6cf0", "eefaff"), "ouro": ("e0a03c", "8a5420", "ffe89a"), "tambor": ("1c1c34", "0a0a16", "44466e"), "couro_luz": ("5a74b8", "2c3c78", "a8c8ff"),
}
MATS = list(PALETA)
_s = importlib.util.spec_from_file_location("pintura_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/pintura_base.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
HEX, Ruido, mistura = _m.HEX, _m.Ruido, _m.mistura


def pintar(G):
    B, ID, PC = _m.rasterizar(G, MATS)
    m = ID >= 0
    P, N = B[m][:, :3].astype(float), B[m][:, 3:6].astype(float)
    N = N / np.maximum(1e-6, np.linalg.norm(N, axis=1))[:, None]
    ao, bo, uvm, id_ = B[m][:, 6], np.clip(B[m][:, 7], -1, 1), B[m][:, 8:10], ID[m]
    nomes = G["nomes"][PC[m]].astype(str)
    eh = lambda *n: np.isin(id_, [MATS.index(x) for x in n])
    peca = lambda *n: np.any([np.char.startswith(nomes, x) for x in n], axis=0)
    r1, r2, r3 = Ruido(61), Ruido(67), Ruido(71)
    larga = r1(P, 6.0) * .6 + r1(P, 13.0) * .4 - .5
    fina = r2(P * np.array([.5, 1, .5]), 100.0) - .5
    cor, emi = np.zeros((len(P), 3)), np.zeros((len(P), 3))
    faceta = np.sin(N[:, 0] * 11 + N[:, 2] * 8 + N[:, 1] * 6)
    for k, nome in enumerate(MATS):
        s = id_ == k
        if not s.any():
            continue
        base, esc, luz = (np.tile(HEX(h), (s.sum(), 1)) for h in PALETA[nome])
        val = .52 + .26 * N[s][:, 1] + .20 * larga[s] + .5 * (ao[s] - .85) + .20 * faceta[s]
        c = np.where((val < .5)[:, None], mistura(esc, base, val * 2), mistura(base, luz, (val - .5) * 1.7))
        cor[s] = mistura(c, luz, np.clip(bo[s] * 1.5 - .12, 0, .85))
    # raios nas rachaduras: linha fina onde dois ruídos se cruzam, dourada, com beira clara
    s = eh("gelo", "gelo_claro", "pelo")
    q = P[s] + (r2(P[s], 14.0)[:, None] - .5) * .05
    d = np.abs(r3(q * np.array([1, .8, .6]), 7.0) - .5)
    d2 = np.abs(r1(q, 11.0) - .5)
    raio = np.clip(1 - d / .020, 0, 1) * np.clip((r2(P[s], 3.0) - .34) * 5, 0, 1) + .7 * np.clip(1 - d2 / .014, 0, 1) * np.clip((r3(P[s], 4.0) - .50) * 6, 0, 1)
    raio = np.clip(raio, 0, 1)
    cor[s] = mistura(cor[s], HEX("ffd860"), raio * .9)
    emi[s] = HEX("ffc23a") * (raio ** 1.3)[:, None]
    # ponta das lascas: dourada na juba, azul no resto
    s = peca("juba", "crista")
    fio = np.clip(bo[s] * 1.5 - .75, 0, 1) + np.clip((fina[s] - .30) * 5, 0, 1) * .5
    cor[s] = mistura(cor[s], HEX("ffe27a"), fio * .7)
    emi[s] = np.maximum(emi[s], HEX("ffc850") * (fio * .55)[:, None])
    s = eh("olho")
    cor[s], emi[s] = HEX("bfeeff"), HEX("4ab8ff")
    s = eh("cristal", "cristal_beira")
    tom = np.clip(.45 + .5 * N[s][:, 1] + .3 * N[s][:, 0] + larga[s] * .5 + faceta[s] * .2, 0, 1)
    c = mistura(np.tile(HEX("1450f0"), (s.sum(), 1)), HEX("54c0ff"), tom)
    c = mistura(c, HEX("e8faff"), np.clip(bo[s] * 1.4 - .15, 0, .9) + np.clip((fina[s] - .28) * 7, 0, 1) * .4)
    cor[s], emi[s] = c * .75, c * .7
    s = eh("ouro")
    emi[s] = HEX("ffb040") * .16
    s = eh("couro_luz")
    emi[s] = HEX("3a90ff") * .55
    # quanto cada parte aparece
    sol = np.full(len(P), .42)
    sol[peca("tronco")] = .34
    sol[peca("pescoco")] = .52
    s = peca("cabeca", "queixo", "orelha", "nariz", "dente", "olho")
    sol[s] = 1.0
    s = peca("frente", "tras", "pata")
    sol[s] = np.interp(P[s][:, 1], (0, .22, .55, .95), (.26, .22, .34, .42))
    for ini in ("juba", "crista", "peito", "tufo", "cauda"):
        s = peca(ini)
        t = uvm[s][:, 1]
        fim = np.zeros(s.sum())
        for n_ in np.unique(nomes[s]):
            k = nomes[s] == n_
            fim[k] = t[k] / max(1e-6, t[k].max())
        sol[s] = np.interp(fim, (0, .3, 1), (.50, .42, .10) if ini != "cauda" else (.40, .34, .06))
    sol = np.clip(sol + np.clip(bo * 1.2, 0, 1) * .16, 0, 1)
    sol[eh("cristal", "cristal_beira", "ouro", "tambor", "couro_luz")] = 1
    img, im2 = np.zeros((TAM, TAM, 4), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m] = np.clip(np.concatenate([cor, sol[:, None]], 1), 0, 1)
    im2[m] = np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    # o azul do corpo vai pintado no PNG: o que se vê no arquivo é o que aparece no jogo
    lin = img[..., :3] ** 2.2 * (np.array([.50, .76, 1.15]) + (1 - np.array([.50, .76, 1.15])) * np.clip((img[..., 3:] - .7) / .3, 0, 1) ** 2 * (3 - 2 * np.clip((img[..., 3:] - .7) / .3, 0, 1)))
    img[..., :3] = np.clip(lin, 0, 1) ** (1 / 2.2)
    return tuple((a * 255).astype(np.uint8) for a in (img[..., :3], im2, img[..., 3]))
