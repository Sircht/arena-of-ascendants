"""Pintura da Lyra. Onde mudar cor: PALETA (base, sombra, luz), tirada do sheet. Rosto em rosto()."""
import numpy as np
from boneco.pintura import Tela, mistura, HEX

PALETA = {
    "pele": ("f0c3a4", "b9786a", "ffe6d0"), "cabelo": ("35794c", "153c2b", "78b878"), "cabelo_claro": ("488b55", "1f4c34", "90c985"), "cabelo_escuro": ("2b6650", "133c33", "4a8f6c"),
    "verde": ("4c8238", "234a24", "92bf55"), "verde_escuro": ("2f5638", "163020", "5c8d58"), "verde_claro": ("7da544", "3f6a2c", "c6da78"), "calcao": ("2d5233", "16301f", "507d4d"),
    "branco": ("dfd3cd", "94859a", "fdf7f2"), "placa": ("d2ccd4", "7d7994", "fbf8fa"), "ouro": ("dcaa4e", "85562a", "fff0b0"), "couro": ("73503f", "3a2623", "ab8062"),
    "creme": ("e3dcb8", "95a184", "fffbe6"), "saia": ("4d8240", "1f4a30", "a3c95c"), "saia_centro": ("4a8344", "1c4a34", "a9cc5a"), "forro": ("356b6c", "183d46", "5c9a92"),
    "meia": ("35592f", "1a331f", "648a4c"), "luva": ("33543a", "192e22", "5f8659"), "pena": ("dcd2d2", "8d849a", "fdf8f4"), "pena_verde": ("d3e0ae", "8aa377", "f6ffdc"),
    "gema": ("3fc45a", "12693a", "c9ffb4"), "flor": ("fff2f0", "d9b3bf", "ffffff"), "miolo": ("f3cc55", "b57b2c", "fff2a8"), "folha": ("7fb83e", "3b6d28", "cdee7c"),
    "fita": ("e5c263", "9a6d30", "fff1b5"), "madeira": ("7a5440", "3c2622", "b98a62"), "corda": ("f6ecc4", "c9b071", "ffffff"),
}
OLHO = (.043, 1.779)                       # centro do olho (x, y) no rosto


def rosto(t):
    """Olhos grandes e verdes, cílio marcado, sobrancelha fina, boca pequena e bochecha corada."""
    s = t.peca("cabeca") & (t.N[:, 2] > .15)
    x, y = np.abs(t.P[s][:, 0]), t.P[s][:, 1]
    lado = np.sign(t.P[s][:, 0])
    u, v = (x - OLHO[0]) / .0265, (y - OLHO[1]) / .0215
    abre = np.clip((x - .018) / .05, 0, 1)
    def el(cx, cy, rx, ry, m=.10):
        return np.clip((1 - np.sqrt(((u - cx) / rx) ** 2 + ((v - cy) / ry) ** 2)) / m, 0, 1)
    t.tinge(s, "e58f7e", np.exp(-(((x - .066) / .022) ** 2 + ((y - 1.735) / .014) ** 2)) * .55)
    t.tinge(s, "b9786a", el(0, .25, 1.12, 1.05, .35) * .35)
    t.tinge(s, "fffdf8", el(0, 0, .98, .88))
    iris = el(-.06, .02, .62, .90) * el(0, .0, 1.0, .90)
    t.tinge(s, "3f9a34", iris)
    t.tinge(s, "b9e85a", iris * np.clip(-v * 1.1 + .15, 0, 1))
    t.tinge(s, "17381c", el(-.06, .10, .30, .46) * iris)
    t.tinge(s, "ffffff", np.clip((1 - np.hypot((x * lado - (OLHO[0] * lado + .006)) / .0062, (y - OLHO[1] - .0085) / .0062)) / .3, 0, 1))
    # cílio de cima grosso, com rabinho para fora; linha de baixo leve
    arco = .86 * np.sqrt(np.clip(1 - (u / 1.02) ** 2, 0, 1)) + .20 * np.clip(u, 0, 2)
    t.tinge(s, "2a1f22", np.clip(1 - np.abs(v - arco) / .27, 0, 1) ** .6 * (np.abs(u) < 1.22) * (v > -.15))
    t.tinge(s, "8a4a44", np.clip(1 - np.abs(v + .92 * np.sqrt(np.clip(1 - u ** 2, 0, 1))) / .14, 0, 1) * (np.abs(u) < .8) * (v < 0) * .7)
    sob = OLHO[1] + .038 + .006 * np.cos((x - .045) * 40) - .10 * np.clip(x - .052, 0, 1)
    t.tinge(s, "2f6148", np.clip(1.4 - np.abs(y - sob) / .0042, 0, 1) * (x > .016) * (x < .072))
    # boca
    t.tinge(s, "b4524e", np.clip(1.3 - np.abs(y - 1.7015 - x * .05) / .0028, 0, 1) * (x < .0165))
    t.tinge(s, "e88f85", np.exp(-((x / .012) ** 2 + ((y - 1.6955) / .0040) ** 2)) * .8)
    t.tinge(s, "d99a84", np.exp(-((x / .012) ** 2 + ((y - 1.734) / .006) ** 2)) * .5)
    # luz própria no rosto: a franja não pode engolir os olhos na câmera do jogo
    t.acende(s, "f0c3a4", .10)


def pintar(G):
    t = Tela(G, PALETA)
    P, N, larga, pinc = t.P, t.N, t.larga, t.pinc
    t.metal(t.mat("ouro", "fita"))
    s = t.mat("placa", "branco")
    t.tinge(s, "ffffff", np.exp(-((N[s][:, 1] - .30 - larga[s] * .5) / .22) ** 2) * .5)
    t.tinge(s, "8f93b4", np.clip(-N[s][:, 1] * 1.1 - .1, 0, .45))
    # pele: sombra quente e um calor nas pontas
    s = t.mat("pele")
    t.tinge(s, "e9937c", np.clip(.86 - t.ao[s], 0, 1) * .9)
    # corpete: costuras verticais, calção liso e fio dourado no decote
    s = t.peca("tronco")
    x, y = np.abs(P[s][:, 0]), P[s][:, 1]
    corp = (y > 1.06) & (y < 1.362)
    for x0 in (.028, .074):
        t.tinge(s, "9a8c9b", np.clip(1 - np.abs(x - x0 - (y - 1.2) * .12) / .0040, 0, 1) * corp * .8)
    t.tinge(s, "c9a14e", np.clip(1.4 - np.abs(y - 1.473) / .0055, 0, 1))
    s = t.peca("busto")
    t.tinge(s, "2f5b2a", np.clip((1.392 - P[s][:, 1]) / .05, 0, 1) * .55)
    t.tinge(s, "b9d765", np.clip((P[s][:, 1] - 1.425) / .04, 0, 1) * .45)
    # saia: escuro na cintura, verde vivo e barra clara; fio dourado na beirada; vinha pintada
    for nome, topo, meio, barra in (("saia", "28563a", "4f8a40", "b5d267"), ("saia_centro", "24563c", "5a9640", "bcd75c"), ("creme", "a9b98d", "e6e0bd", "fffbe8"), ("forro", "1d4650", "3a7274", "6faba0")):
        s = t.mat(nome)
        q = np.clip((1.06 - P[s][:, 1]) / .80, 0, 1)
        g = np.where((q < .5)[:, None], mistura(np.tile(HEX(topo), (s.sum(), 1)), HEX(meio), q * 2), mistura(np.tile(HEX(meio), (s.sum(), 1)), HEX(barra), q * 2 - 1))
        ang = np.arctan2(P[s][:, 0], P[s][:, 2])
        dobra = np.sin(ang * 21)
        t.cor[s] = np.clip(g * (.86 + .15 * dobra * np.clip(q * 2, .3, 1) + .24 * larga[s] + .10 * pinc[s] + .55 * (t.ao[s] - .85))[:, None], 0, 1)
        if nome != "forro":
            t.tinge(s, "e0b558", np.clip((t.bo[s] - .30) * 3.0, 0, 1) * .85)
    # bordado de folhas na aba e no painel das costas
    for sel, yb, esc in ((t.peca("aba_frente") & t.mat("verde_claro"), .86, 1.0), (t.mat("saia_centro"), .47, 1.7)):
        x, y = np.abs(P[sel][:, 0]) / esc, (P[sel][:, 1] - yb) / esc
        haste = np.clip(1.3 - x / .0045, 0, 1) * (y > -.05) * (y < .085)
        f = 0
        for y0 in (.0, .035):
            a, b = x - .020, y - y0 - .022 - x * .9
            f = np.maximum(f, np.clip(1.3 - np.hypot(a / .017, b / .010), 0, 1) * 3)
        t.tinge(sel, "f3e6a0", np.clip(np.maximum(haste, f), 0, 1) * .9)
    # penas: veio no meio, ponta branca, raiz fria
    s = t.mat("pena", "pena_verde")
    L = t.uvm[s][:, 1]
    t.tinge(s, "8f8ba6", np.clip(.045 - L, 0, 1) * 12)
    t.tinge(s, "fffaf4", np.clip(L * 5 - .5, 0, 1) * .3)
    t.acende(s, "efe7e4", .03)
    # cabelo: fios largos ao longo da mecha, brilho em faixa no alto da cabeça e pontas claras
    s = t.mat("cabelo", "cabelo_claro", "cabelo_escuro")
    fio = np.sin(t.uvm[s][:, 0] * 420 + larga[s] * 5)
    t.tinge(s, "1f5744", np.clip(fio - .35, 0, 1) * .55)
    t.tinge(s, "a5dc98", np.clip(-fio - .55, 0, 1) * .4)
    y = P[s][:, 1]
    t.tinge(s, "bfe8ae", np.exp(-((y - 1.925 - larga[s] * .05) / .014) ** 2) * .55)
    t.tinge(s, "86c07c", np.clip((1.30 - y) / .35, 0, 1) * .40)
    # meias: losangos discretos; madeira: veio; gema acesa; ponta da flecha é luz
    s = t.mat("madeira")
    t.tinge(s, "3a231f", np.clip(np.sin(t.uvm[s][:, 0] * 260 + larga[s] * 7) - .3, 0, 1) * .7)
    s = t.mat("gema")
    c = np.clip(.5 + N[s] @ np.array([.3, .8, .4]) * .5 + pinc[s] * .3, 0, 1)
    t.cor[s] = mistura(np.tile(HEX("1f8f49"), (s.sum(), 1)), HEX("d2ffb8"), c ** 1.6)
    t.emi[s] = t.cor[s] * .55
    s = t.mat("folha")
    t.acende(s, "7fb83e", .12)
    s = t.mat("corda")
    t.acende(s, "e9f7c0", .7)
    s = t.mat("flor")
    t.tinge(s, "f0b9c8", np.clip(.012 - t.uvm[s][:, 1], 0, 1) * 60)
    t.acende(s, "fff2f0", .18)
    rosto(t)
    return t.imagem()


# nomes de material que o jogo confere (ferramentas/testes/teste_visual_3d.gd)
def material(m):
    if m.startswith("cabelo"):
        return "Lyra cabelo"
    if m in ("flor", "miolo"):
        return "Lyra flor"
    if m in ("branco", "placa", "pena", "creme"):
        return "Lyra branco"
    if m == "gema":
        return "Lyra gema"
    return "Lyra roupa"
