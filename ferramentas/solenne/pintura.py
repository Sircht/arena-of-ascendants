"""Textura pintada da Solenne: cada ponto é pintado com a posição 3D, a normal, a sombra de contato e as quinas.
Mesma técnica do Mori (de onde vêm as contas de base), com as cores da folha dela: verde acolchoado, marfim e ouro, creme, couro,
cabelo louro trançado e pele escura com sardas de ouro. Câmaras da espingarda, frascos e sardas têm luz própria.
Onde mudar cor: PALETA (base, sombra, luz). Desenhos: rosto() e o fim de pintar()."""
import importlib.util
import os
import numpy as np
from scipy import ndimage
from geometria import TAM
from modelo import J, G0, GUN, CABECA

PALETA = {
    "verde": ("1d5552", "0c2a30", "3f8a7c"), "verde_saia": ("205c57", "0d2e33", "46937f"), "verde_dentro": ("123a3e", "08191f", "24605c"), "calca": ("25414d", "101f2a", "4a7078"),
    "marfim": ("e0d6c6", "94858a", "fbf4e6"), "creme": ("e9d6b0", "a88c72", "fbf0d6"), "creme_dentro": ("b9a68e", "786860", "dccbb0"),
    "ouro": ("d2922e", "7a4418", "ffdc7c"), "ouro_escuro": ("93682f", "4c3018", "d6a75a"), "couro": ("4f3224", "26171a", "8a5c3e"), "couro_claro": ("73492d", "39231c", "b07c4c"),
    "pele": ("8a5034", "4c2620", "c07f55"), "rosto": ("945638", "4c2620", "c07f55"), "cabelo": ("e0bf86", "94673f", "fbe6b8"), "madeira": ("5e341f", "2c1614", "9a6038"),
    "cristal": ("ffdf9a", "f0a040", "ffffff"), "vidro": ("8fe6c0", "3aa886", "f4fff0"), "escuro": ("1c120f", "0c0808", "3a2418"), "sola": ("4a3224", "241817", "7c583c"),
}
MATS = list(PALETA)
CENTRO = np.array([0, 1.60, 0])

_s = importlib.util.spec_from_file_location("pintura_mori", os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mori/pintura_base.py"))
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
HEX, Ruido, mistura, risco = _m.HEX, _m.Ruido, _m.mistura, _m.risco


def meio_sol(x, y, r0, r1, r2, raios=9, abre=170, grosso=.012):
    """distância (positivo = dentro) até um meio sol: disco cheio até r0 e raios de ponta fina, um grande e um pequeno."""
    r, a = np.hypot(x, y), np.degrees(np.arctan2(x, y))
    passo = abre / (raios - 1)
    k = np.clip(np.round((a + abre / 2) / passo), 0, raios - 1)
    da = np.radians(a - (k * passo - abre / 2))
    ponta = np.where(k % 2 == 0, r2, r1)
    t = np.clip((r - r0 * 1.22) / (ponta - r0 * 1.22), 0, 1)
    raio = np.minimum(grosso * (1 - t) ** .8 - np.abs(np.sin(da)) * r, np.minimum(r - r0 * 1.22, ponta - r))
    raio = np.where(np.cos(da) > 0, raio, -1)
    return np.where(y > -.002, np.maximum(r0 - r, raio), -1)


def _dourar(cor, s, dentro, larga, forca=1.0):
    """ouro pintado sobre a peça a partir da distância para dentro (metros)."""
    c = cor[s]
    c = mistura(c, HEX("241a16"), np.clip((dentro + .0045) / .003, 0, 1) * .40 * forca)
    c = mistura(c, HEX("cf9232"), np.clip(dentro / .0016 + .5, 0, 1) * forca)
    c = mistura(c, HEX("ffe08c"), np.clip(dentro / .0016 - .8, 0, 1) * np.clip(.55 + larga[s] * 1.4, 0, 1) * forca)
    cor[s] = c


def rosto(P, N, larga):
    """Olhos dourados, sobrancelha escura franzida, boca cheia e séria, sardas de ouro. x e y em metros."""
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    n = len(P)
    c = mistura(np.tile(HEX("965839"), (n, 1)), HEX("b0714a"), N[:, 1] * .7 + .30 + larga * .6)
    c = mistura(c, HEX("5e3024"), np.clip((np.abs(x) - .060) / .05, 0, 1) * .55 + np.clip((1.652 - y) / .06, 0, 1) * .45)
    c = mistura(c, HEX("a3553a"), np.exp(-(((np.abs(x) - .060) / .024) ** 2 + ((y - 1.678) / .018) ** 2)) * .45)
    c = mistura(c, HEX("d09566"), np.exp(-((x / .010) ** 2 + ((y - 1.705) / .030) ** 2)) * .45 + np.exp(-((x / .045) ** 2 + ((y - 1.795) / .022) ** 2)) * .30)
    f = z > .03
    ax, lado = np.abs(x), np.sign(x)
    aa = lambda d, k: np.clip(d * k + .5, 0, 1) * f
    # olho: amêndoa que sobe no canto de fora, pálpebra pesada
    u, v = (ax - .046) / .0285, (y - 1.7205 - (ax - .046) * .24) / .0190
    olho = np.where(v > 0, 1 - np.abs(u) ** 2.4 - (v * 1.22) ** 2, 1 - np.abs(u) ** 2.0 - (v * 1.20) ** 2)
    c = mistura(c, HEX("3c1a18"), aa(olho + .46, 4) * .55)
    c = mistura(c, HEX("fbeede"), aa(olho, 7))
    ix, iy = (ax - .0445) / .0140, (y - 1.7205) / .0165
    iris = 1 - ix ** 2 - iy ** 2
    k = aa(np.minimum(iris, olho), 6)
    ci = mistura(np.tile(HEX("ffd452"), (n, 1)), HEX("d8780f"), np.clip(iy * .8 + .35, 0, 1))
    ci = mistura(ci, HEX("5a2208"), np.clip(1 - iris * 3.0, 0, 1))
    ci = mistura(ci, HEX("1c0a08"), np.clip((.20 - ix ** 2 * 1.4 - iy ** 2) * 9, 0, 1))
    c = c * (1 - k)[:, None] + ci * k[:, None]
    bx, by = (x - lado * .0445 + .005) / .0046, (y - 1.7265) / .0050
    c = mistura(c, HEX("ffffff"), aa(1 - bx ** 2 - by ** 2, 3) * (olho > 0))
    c = mistura(c, HEX("180a0c"), np.clip(1 - np.abs(olho - .02) / .30, 0, 1) * (v > -.02) * f * 1.5)
    c = mistura(c, HEX("180a0c"), aa(1 - ((ax - .0775) / .010) ** 2 - ((y - 1.7345) / .0048) ** 2, 3))
    c = mistura(c, HEX("d99a3e"), np.exp(-(((ax - .050) / .026) ** 2 + ((y - 1.7435) / .0045) ** 2)) * f * .50)          # sombra dourada na pálpebra
    # sobrancelha grossa, funda perto do nariz
    t = np.clip((ax - .014) / .068, 0, 1)
    ys = 1.7440 + .0265 * t - .016 * np.clip(t - .70, 0, 1) / .30 * .8
    c = mistura(c, HEX("2a1412"), aa(1 - np.abs(y - ys) / (.0074 * (1.10 - .72 * t)), 1.6) * (ax > .013) * (ax < .084))
    # boca cheia e fechada
    yc = 1.6440 - 2.2 * x ** 2
    cima = 1 - np.abs(x / .0285) ** 2.2 - np.abs((y - yc - .0045 + .003 * np.exp(-(x / .005) ** 2)) / .0080) ** 2
    baixo = 1 - np.abs(x / .0245) ** 2.2 - np.abs((y - yc + .0068) / .0098) ** 2
    c = mistura(c, HEX("6e2c28"), aa(cima, 3))
    c = mistura(c, HEX("95463a"), aa(baixo, 3))
    c = mistura(c, HEX("cf8468"), np.exp(-((x / .012) ** 2 + ((y - yc + .0080) / .0030) ** 2)) * f * .6)
    c = mistura(c, HEX("30100f"), aa(1 - np.abs(y - yc) / .0024, 1.5) * (np.abs(x) < .028))
    # sardas de ouro: maçãs, nariz e testa
    g = np.random.default_rng(21)
    sarda = np.zeros(n)
    for _ in range(58):
        sx, sy, r = g.normal(0, .050), 1.690 + g.normal(0, .011), g.uniform(.0010, .0021)
        if _ > 50:
            sx, sy = g.normal(0, .040), 1.790 + g.normal(0, .014)
        sarda = np.maximum(sarda, np.clip(1.6 - np.hypot(x - sx, y - sy) / r, 0, 1))
    sarda = sarda * f * (olho < -.3)
    return mistura(c, HEX("ffcf6a"), sarda * .95), sarda


def pintar(G):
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
        quina = .30 if nome in ("pele", "rosto", "cabelo", "creme") else .80
        c = mistura(c, luz, np.clip(bo[s] * 1.2 - .14 + pinc[s] * .35, 0, quina))
        cor[s] = mistura(c, esc, np.clip(-bo[s] * 1.1, 0, .5))

    # marfim: sombra lilás embaixo, luz quente em cima, veio de pedra bem leve
    s = eh("marfim")
    cor[s] = mistura(cor[s], HEX("fff8ea"), np.exp(-((N[s][:, 1] - .38 - larga[s] * .6) / .20) ** 2) * .45)
    cor[s] = mistura(cor[s], HEX("7d7082"), np.clip(-N[s][:, 1] * .9 - .10 + larga[s] * .8, 0, 1) * .42)
    cor[s] = mistura(cor[s], HEX("9a8270"), np.clip(.86 - ao[s] + pinc[s] * .2, 0, 1))
    veio = np.abs(r1(P[s] + r2(P[s], 9.0)[:, None] * .05, 11.0) - .5)
    cor[s] = mistura(cor[s], HEX("a8978a"), np.clip(1 - veio / .018, 0, 1) * .38)
    # ouro: faixa clara, reflexo embaixo, fundo alaranjado
    s = eh("ouro", "ouro_escuro")
    k = np.where(eh("ouro")[s], 1.0, .5)
    cor[s] = mistura(cor[s], HEX("ffe796"), np.exp(-((N[s][:, 1] - .32 - larga[s] * .7) / .22) ** 2) * .45 * k)
    cor[s] = mistura(cor[s], HEX("7c4a20"), np.clip((pinc[s] - .14) * 5, 0, 1) * .30)
    cor[s] = mistura(cor[s], HEX("8a4c1c"), np.clip(-N[s][:, 1] * 1.0 - .12 + larga[s] * .6, 0, .55) * k)
    cor[s] = mistura(cor[s], HEX("4a2814"), np.clip(.80 - ao[s], 0, 1) * 1.3)
    # acolchoado em losangos com botão de ouro: túnica, mangas e calça
    s = (peca("tunica", "busto") & eh("verde")) | (peca("coxa", "manga", "panturrilha", "quadril") & eh("calca"))
    tun = peca("tunica", "busto")[s]
    ang = np.where(tun, np.arctan2(P[s][:, 0], P[s][:, 2]) * .150, uvm[s][:, 0])
    alt = np.where(tun, P[s][:, 1], uvm[s][:, 1])
    lado = np.where(tun, .047, .056)
    a, b = (ang + alt * .72) / lado, (ang - alt * .72) / lado
    da, db = np.abs(a - np.round(a)), np.abs(b - np.round(b))
    fundo = np.minimum(da, db)
    cor[s] = mistura(cor[s], HEX("061a1e"), np.clip(1 - fundo / .075, 0, 1) * .80)
    cor[s] = mistura(cor[s], np.where(tun[:, None], HEX("4c9c88"), HEX("5a8288")), np.clip((fundo - .16) / .3, 0, 1) * .42 * np.clip(.7 + N[s][:, 1], .3, 1))
    cor[s] = mistura(cor[s], HEX("e8b24c"), np.clip((.085 - np.hypot(da, db)) / .03, 0, 1))
    # verde liso: dobras compridas da saia e da capa
    s = eh("verde_saia", "verde_dentro") | (peca("capa") & eh("verde"))
    d = np.sin(np.where(peca("capa")[s], P[s][:, 0] * 46 / (1 + (1.5 - P[s][:, 1]) * .9), np.arctan2(P[s][:, 0], P[s][:, 2]) * 17) + larga[s] * 5)
    cor[s] = mistura(cor[s], HEX("08262b"), np.clip(d - .05, 0, 1) * .45)
    cor[s] = mistura(cor[s], HEX("4f9a86"), np.clip(-d - .45, 0, 1) * .45)
    # creme: dobras quentes
    s = eh("creme", "creme_dentro")
    d = np.sin(P[s][:, 0] * 70 + P[s][:, 1] * 6 + larga[s] * 5)
    cor[s] = mistura(cor[s], HEX("b39a84"), np.clip(d - .15, 0, 1) * .42)
    cor[s] = mistura(cor[s], HEX("fffaea"), np.clip(-d - .30, 0, 1) * .45)
    # couro: poro e costura clara; madeira: veio comprido
    s = eh("couro", "couro_claro", "sola")
    cor[s] = mistura(cor[s], HEX("24151a"), np.clip(larga[s] * 2 + pinc[s], 0, 1) * .45)
    cor[s] = mistura(cor[s], HEX("c0905c"), np.clip((fina[s] - .33) * 8, 0, 1) * .35)
    s = eh("madeira")
    q = P[s] - G0
    ve = np.sin((q[:, 1] * 260 + np.sin(q[:, 2] * 14 + q[:, 1] * 30) * 2.2 + larga[s] * 6))
    cor[s] = mistura(cor[s], HEX("30180f"), np.clip(ve - .20, 0, 1) * .60)
    cor[s] = mistura(cor[s], HEX("b4733f"), np.clip(-ve - .45, 0, 1) * .55)
    # pele: rubor quente
    s = eh("pele")
    cor[s] = mistura(cor[s], HEX("6a3026"), np.clip(larga[s] * 1.5 + .85 - ao[s], 0, 1) * .45)
    # cabelo: as duas pernas da trança riscadas em espinha, raiz funda, ponta clara
    s = eh("cabelo")
    ilha = PC[m][s]
    larg = np.zeros(len(G["nomes"]))
    np.maximum.at(larg, ilha, uvm[s][:, 0])
    u = uvm[s][:, 0] / np.maximum(larg[ilha], 1e-6)
    tr = peca("tranca", "rente", "solta")[s]
    zig = np.abs((u * 2) % 1 - .5) * 2                      # 0 no meio da face, 1 na beira
    fase = uvm[s][:, 1] / .034 + zig * .62
    vao = np.abs(fase - np.round(fase))
    cor[s] = mistura(cor[s], HEX("7c573e"), np.clip(1 - vao / .13, 0, 1) * .78 * tr)
    cor[s] = mistura(cor[s], HEX("7c573e"), np.clip(1 - np.minimum(zig, 1) / .10, 0, 1) * .50 * tr)
    cor[s] = mistura(cor[s], HEX("ffe9bd"), np.clip((vao - .26) / .2, 0, 1) * np.clip(.55 + N[s][:, 1] * .6, 0, 1) * .55 * tr)
    fio = np.sin(np.arctan2(P[s][:, 0], P[s][:, 2]) * 46 + larga[s] * 5)
    cor[s] = mistura(cor[s], HEX("6e4b38"), np.where(tr, 0, .45 + .35 * np.clip(fio, 0, 1)))
    cor[s] = mistura(cor[s], HEX("8a6448"), np.clip(.80 - ao[s], 0, 1) * 1.2)

    # ------------------------------------------------------------ desenhos de ouro
    x, y = P[:, 0], P[:, 1]
    # capa: sol nascente na barra e a flâmula creme com a cruz
    s = peca("capa") & eh("verde")
    X_, Y_ = x[s], y[s]
    meia = np.interp(Y_, (.72, .84, 1.12, 1.50), (.0, .088, .080, .050))
    dentro = np.minimum(meia - np.abs(X_), Y_ - .715)
    cor[s] = mistura(cor[s], np.where((np.sin(X_ * 90 + larga[s] * 5) > .5)[:, None], HEX("cdbb9e"), HEX("e6d8bd")) * (.78 + .22 * np.clip(N[s][:, 1] + .9 + larga[s], 0, 1))[:, None], np.clip(dentro / .002 + .5, 0, 1))
    _dourar(cor, s, .0075 - np.abs(dentro - .003), larga)
    _dourar(cor, s, np.maximum(np.minimum(.0085 - np.abs(X_), .046 - np.abs(Y_ - .985)), np.minimum(.0085 - np.abs(Y_ - .995), .034 - np.abs(X_))), larga)
    a = np.degrees(np.arctan2(X_, Y_ - .990))
    r = np.hypot(X_, Y_ - .990)
    _dourar(cor, s, np.where((r > .050) & (r < .074) & (np.abs(X_) < .070), .0028 - np.abs(np.sin(np.radians((a + 15) % 30 - 15))) * r, -1), larga)
    _dourar(cor, s, .0050 - np.abs(Y_ - .800 - np.abs(X_) * .9) - np.maximum(0, np.abs(X_) - .060), larga)
    _dourar(cor, s, meio_sol(X_, Y_ - .395, .085, .235, .335, 11, 164, .019), larga)
    s = peca("capa") & eh("creme")
    _dourar(cor, s, np.minimum(.0060 - np.abs((y[s] - .47) - np.abs(np.abs(x[s]) - .37) * 1.3), .5), larga)
    _dourar(cor, s, np.minimum(.0045 - np.abs((y[s] - .51) - np.abs(np.abs(x[s]) - .37) * 1.3), .5), larga)
    # tabardo: cruz no sol e divisas
    s = peca("tabardo") & eh("creme") & (N[:, 2] > 0)
    X_, Y_ = x[s] - .046, y[s]
    _dourar(cor, s, np.maximum(np.minimum(.0085 - np.abs(X_), .036 - np.abs(Y_ - .860)), np.minimum(.0085 - np.abs(Y_ - .866), .028 - np.abs(X_))), larga)
    a, r = np.degrees(np.arctan2(X_, Y_ - .864)), np.hypot(X_, Y_ - .864)
    _dourar(cor, s, np.where((r > .040) & (r < .062), .0030 - np.abs(np.sin(np.radians((a + 15) % 30 - 15))) * r, -1), larga)
    for y0 in (.735, .705, .675):
        _dourar(cor, s, .0050 - np.abs(Y_ - y0 - np.abs(X_) * .9) - np.maximum(0, np.abs(X_) - .055), larga)
    # saia: filete por dentro da barra
    # marfim: raios nas folhas da ombreira, filetes de greva e braçal
    s = nomes == "ombreira0"
    s &= eh("marfim")
    q = P[s] - J["upper_arm.R"]
    a = np.degrees(np.arctan2(q[:, 2], np.maximum(.02, q[:, 1])))
    desce = np.arctan2(q[:, 0], np.maximum(.02, q[:, 1]))
    _dourar(cor, s, np.where((desce > .92) & (desce < 1.25), .0032 - np.abs((a + 6) % 12 - 6) * .0016, -1), larga)
    s = peca("greva") & eh("marfim")
    X_ = x[s] - np.interp(y[s], (J["foot.R"][1], J["shin.R"][1]), (J["foot.R"][0], J["shin.R"][0]))
    _dourar(cor, s, np.where(P[s][:, 2] > 0, .0038 - np.abs(np.abs(X_) - .030 * np.clip((y[s] - .20) / .22, .12, 1)), -1), larga)
    s = peca("bracal") & ~peca("bracal_bico") & eh("marfim")
    _dourar(cor, s, .0030 - np.abs(np.abs(P[s][:, 2]) - .030 * np.clip((y[s] - 1.03) / .12, .1, 1)), larga)
    s = peca("bota") & eh("marfim")
    _dourar(cor, s, np.where(P[s][:, 2] > .09, .0035 - np.abs(np.hypot(x[s] - J["foot.R"][0], P[s][:, 2] - .20) - .070), -1), larga)

    # ------------------------------------------------------------ luz: câmaras, frascos, boca do cano
    s = eh("cristal")
    q = P[s] - G0
    faceta = np.round(np.arctan2(q[:, 1] - GUN["eixo"], np.abs(q[:, 0]) - .044) / (np.pi / 4)) + np.round(q[:, 2] / .026) * 3
    fz = (np.sin(faceta * 12.9898) * 43758.5453) % 1
    c = mistura(np.tile(HEX("ffc552"), (s.sum(), 1)), HEX("fff6d6"), fz * 1.2)
    c = mistura(c, HEX("d9b6ff"), np.clip(fz * 7 - 5.8, 0, 1) * .6)
    c = mistura(c, HEX("9df5d2"), np.clip(1 - fz * 8, 0, 1) * .7)
    cor[s], emi[s] = c, c * .62
    s = eh("vidro")
    t = np.zeros(s.sum())
    for i in range(3):
        k = nomes[s] == "frasco%d" % i
        if k.any():
            t[k] = (y[s][k] - y[s][k].min()) / max(1e-6, np.ptp(y[s][k]))
    c = mistura(np.tile(HEX("ffd25c"), (s.sum(), 1)), HEX("6df0b6"), t * 1.7 - .25)
    c = mistura(c, HEX("f6fff4"), np.clip(np.sin(P[s] @ np.array([90, 60, 90]) + larga[s] * 8) - .3, 0, 1) * .8 + np.clip(t * 4 - 3, 0, 1) * .4)
    cor[s], emi[s] = c, c * .58
    s = peca("gun_") & ~eh("cristal", "escuro")                       # a luz da câmara esquenta o que está perto
    k = np.clip(1 - np.abs(P[s][:, 2] - .250) / .13, 0, 1) ** 1.5
    cor[s] = mistura(cor[s], HEX("ffdc8c"), k * .22)
    emi[s] += HEX("ffb038") * (k * .12)[:, None]
    s = peca("gun_fundo", "gun_boca") & eh("escuro")
    k = np.clip((.66 - P[s][:, 2]) / .09, 0, 1)
    cor[s] = mistura(cor[s], HEX("d8862a"), k * .55)
    emi[s] = HEX("ff9c30") * (k * .30)[:, None]
    # rosto: o de dentro é a mesma peça, só a frente ganha desenho
    s = nomes == "rosto"
    cor[s], sarda = rosto((P[s] - CENTRO) / CABECA + CENTRO, N[s], larga[s])
    emi[s] = HEX("ffb648") * (sarda * .28)[:, None]

    # acerto para a luz do jogo: o sol da arena bate de cima; sem isto o marfim estoura e perde o desenho
    for nomes_, peso, tom in (("marfim creme creme_dentro", .80, "bfa27a"), ("ouro", .92, "b87420"), ("verde verde_saia calca", .90, "164a4a"), ("cabelo", .74, "b98a52"), ("pele rosto", .95, "7a432c")):
        s = eh(*nomes_.split())
        ceu = np.clip(N[s][:, 1], 0, 1)
        cor[s] = mistura(cor[s] * (1 - (1 - peso) * (.45 + .55 * ceu))[:, None], HEX(tom), .05 + .09 * ceu)
    img, im2 = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    img[m], im2[m] = np.clip(cor, 0, 1), np.clip(emi, 0, 1)
    ij = ndimage.distance_transform_edt(~m, return_distances=False, return_indices=True)
    img, im2 = img[ij[0], ij[1]], im2[ij[0], ij[1]]
    return (img * 255).astype(np.uint8), (im2 * 255).astype(np.uint8)
