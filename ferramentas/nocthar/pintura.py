"""Pintura do atlas: cada texel sabe onde esta no corpo e recebe luz de cima, sombra de
encaixe, filete nas quinas e pincelada larga. Nada de foto nem de ruido fino.

Onde mudar: PALETA (sombra, meio, luz de cada tinta) e a funcao desenhos() (barras, sol, rosto).
"""
import numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy import ndimage
from PIL import Image
from formas import TINTAS

LADO = 2048
TOM, CLAROS = .90, .34          # brilho geral e quanto os claros descem


def c(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


# sombra, meio, luz. Tons do sheet, um passo mais claros para ler no chao da arena.
PALETA = {
    "jaqueta": ("261a3a", "47315f", "7a5a98"), "gola": ("22172f", "3d2a52", "6a4c86"),
    "casaco_D": ("2a1c40", "4a3268", "7b57a4"), "casaco_E": ("2a1c40", "4a3268", "7b57a4"),
    "tabardo": ("2b1a44", "50327a", "8558bb"), "tira": ("8a7598", "cdb9d2", "f6e8ee"),
    "forro": ("3b1d6b", "6a36b0", "a169ea"), "capa": ("21162f", "3f2b57", "6e4f90"),
    "capa_viva": ("35196a", "6b35bb", "b479ff"), "capa_viva_dentro": ("3a1a78", "7a40d2", "c08bff"),
    "mantelete": ("2a1c3c", "4b3464", "8162a2"), "mantelete_baixo": ("251836", "432d5b", "70518e"),
    "punho": ("2a1c3c", "4b3464", "8162a2"), "couro": ("2c1a2c", "573650", "8a5c78"),
    "calca": ("20172c", "3a2b4a", "5f4a74"), "bota": ("2a1c26", "573a45", "8f6a6e"),
    "luva": ("1f1629", "3b2c4a", "6b557f"), "mao": ("a8757f", "e3b3ae", "ffe3d6"),
    "rosto": ("a8757f", "ecc0b8", "ffe9dd"), "rosto_lado": ("a8757f", "e3b3ae", "ffe0d4"), "nariz": ("bd8a8c", "f0c8be", "fff0e6"),
    "cabelo": ("6a5fa8", "b3addf", "eeeeff"), "pele_bicho": ("6f649c", "bdb4dc", "f3f1ff"),
    "ouro": ("7c4526", "d9983f", "ffe49a"), "ouro_barra": ("8a4e28", "dda045", "ffe49a"), "ouro_cetro": ("7c4526", "e0a043", "fff0b0"),
    "chifre": ("1f1230", "432a5c", "8b64ad"), "gema": ("5a14b0", "a63bff", "f3c8ff"),
    "orbe": ("07040f", "150b26", "3a1b66"), "chama": ("7a22e0", "b45bff", "f0d0ff"), "anel": ("9a3cff", "cf8cff", "fbeaff"),
}


def ruido(p, freq, semente=0):
    """Ruido de valor 3D suave (pincelada larga)."""
    q = p * freq + semente * 17.3
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    def h(a):
        n = (a[..., 0] * 73856093) ^ (a[..., 1] * 19349663) ^ (a[..., 2] * 83492791)
        n = (n ^ (n >> 13)) * 1274126177
        return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0
    r = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
                r = r + w * h(i + np.array((dx, dy, dz)))
    return r


def oclusao(me):
    """Sombra de encaixe por vertice: 40 raios curtos na semiesfera."""
    bvh = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices for p in me.polygons])
    k = np.arange(40) + .5
    fi = np.arccos(1 - k / 40)
    te = np.pi * (1 + 5 ** .5) * k
    dirs = np.stack([np.sin(fi) * np.cos(te), np.sin(fi) * np.sin(te), np.cos(fi)], 1)
    ao = np.ones(len(me.vertices))
    for v in me.vertices:
        n = np.array(v.normal)
        a = np.cross(n, (1, 0, 0) if abs(n[0]) < .8 else (0, 1, 0))
        a /= np.linalg.norm(a)
        m = np.stack([a, np.cross(n, a), n])
        o = v.co + v.normal * .006
        s = 0
        for d in dirs @ m:
            hit = bvh.ray_cast(o, Vector(d), .22)
            if hit[0] is not None:
                s += 1 - hit[3] / .22
        ao[v.index] = 1 - s / 40
    return ao


def quinas(me):
    """Convexidade por vertice: positiva na quina para fora, negativa na dobra."""
    soma = np.zeros(len(me.vertices))
    cont = np.zeros(len(me.vertices))
    co = np.array([v.co for v in me.vertices])
    no = np.array([v.normal for v in me.vertices])
    e = np.array([x.vertices for x in me.edges])
    d = co[e[:, 1]] - co[e[:, 0]]
    comp = np.maximum(np.linalg.norm(d, axis=1), 1e-6)
    k = np.einsum("ij,ij->i", no[e[:, 1]] - no[e[:, 0]], d) / comp
    for i in (0, 1):
        np.add.at(soma, e[:, i], k)
        np.add.at(cont, e[:, i], 1)
    return soma / np.maximum(cont, 1)


def rasterizar(me):
    """Para cada texel: posicao, normal, param, tinta, oclusao e quina."""
    me.calc_loop_triangles()
    lt = me.loop_triangles
    n = len(lt)
    tl = np.zeros(n * 3, int); lt.foreach_get("loops", tl); tl = tl.reshape(-1, 3)
    tv = np.zeros(n * 3, int); lt.foreach_get("vertices", tv); tv = tv.reshape(-1, 3)
    tp = np.zeros(n, int); lt.foreach_get("polygon_index", tp)
    uv = np.zeros(len(me.loops) * 2); me.uv_layers["UVMap"].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)
    par = np.zeros(len(me.loops) * 2); me.uv_layers["param"].data.foreach_get("uv", par); par = par.reshape(-1, 2)
    tinta = np.zeros(len(me.polygons), int); me.attributes["tinta"].data.foreach_get("value", tinta)
    nl = np.zeros(len(me.loops) * 3); me.corner_normals.foreach_get("vector", nl); nl = nl.reshape(-1, 3)
    co = np.array([v.co for v in me.vertices])
    co = np.stack([co[:, 0], co[:, 2], -co[:, 1]], 1)
    nl = np.stack([nl[:, 0], nl[:, 2], -nl[:, 1]], 1)
    ao, qn = oclusao(me), quinas(me)
    dados = np.zeros((LADO, LADO, 10), np.float32)
    ti = np.full((LADO, LADO), -1, np.int16)
    for k in range(n):
        q = uv[tl[k]] * LADO - .5
        x0, y0 = np.floor(q.min(0)).astype(int)
        x1, y1 = np.ceil(q.max(0)).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0)
        x1, y1 = min(x1, LADO - 1), min(y1, LADO - 1)
        a, b, d = q
        det = (b[0] - a[0]) * (d[1] - a[1]) - (d[0] - a[0]) * (b[1] - a[1])
        if abs(det) < 1e-9:
            continue
        X, Y = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        w1 = ((X - a[0]) * (d[1] - a[1]) - (d[0] - a[0]) * (Y - a[1])) / det
        w2 = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / det
        w0 = 1 - w1 - w2
        m = (w0 > -.02) & (w1 > -.02) & (w2 > -.02)
        if not m.any():
            continue
        w = np.stack([w0[m], w1[m], w2[m]], 1)
        v = np.concatenate([co[tv[k]], nl[tl[k]], par[tl[k]], ao[tv[k]][:, None], qn[tv[k]][:, None]], 1)
        dados[Y[m], X[m]] = w @ v
        ti[Y[m], X[m]] = tinta[tp[k]]
    return dados, ti


def faixa(x, a, b, s=.004):
    return np.clip((x - a) / s + .5, 0, 1) * np.clip((b - x) / s + .5, 0, 1)


def sol(x, y, r):
    """Emblema do eclipse: anel, quatro pontas longas e quatro curtas. x, y em metros do centro."""
    d = np.hypot(x, y)
    a = np.arctan2(x, y)
    m = faixa(d, r * .62, r * .92, r * .06)
    for k in range(8):
        dif = np.abs((a - k * np.pi / 4 + np.pi) % (2 * np.pi) - np.pi)
        comp = r * ((2.5 if k == 4 else 2.0 if k == 0 else 1.75) if k % 2 == 0 else 1.32)
        larg = (.24 if k % 2 == 0 else .17) * np.clip((comp - d) / (comp - r * .85), 0, 1)
        m = np.maximum(m, (d > r * .85) * np.clip((larg - dif) / .05 + .5, 0, 1) * (d < comp))
    return m


def pintar(me, pasta_saida):
    dados, ti = rasterizar(me)
    p, n, par = dados[..., :3], dados[..., 3:6], dados[..., 6:8]
    ao, qn = dados[..., 8], dados[..., 9]
    n = n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-6)
    cor = np.zeros((LADO, LADO, 3), np.float32)
    # luz principal de cima e da frente, rebote roxo por baixo
    luz = .50 + .34 * n[..., 1] + .10 * n[..., 2] - .06 * n[..., 0]
    largo = ruido(p * (1, .45, 1), 16, 1) - .5
    fino = ruido(p * (1, .30, 1), 46, 2) - .5
    base_t = luz + largo * .22 + fino * .08 - (1 - ao) * .62
    for nome in PALETA:
        if nome not in TINTAS:
            continue
        m = ti == TINTAS.index(nome)
        if not m.any():
            continue
        s, md, l = (c(h) for h in PALETA[nome])
        t = base_t[m]
        P, U = p[m], par[m]
        q = qn[m]
        U = np.clip(U, 0, 1)
        if nome.startswith("ouro"):
            t = t + .10 + np.clip(q * 1.1, -.35, .45) + .22 * np.sin(P[:, 1] * 70 + P[:, 0] * 40 + 3 * largo[m])
        elif nome in ("cabelo", "pele_bicho"):
            # raiz escura, ponta clara, dois fios largos pintados
            t = t + (.30 if nome == "pele_bicho" else .20) * (U[:, 1] - .45) + .12 * np.cos(U[:, 0] * 4 * np.pi) + np.clip(q * .5, -.1, .2) + .05
        elif nome.startswith("capa_viva"):
            t = t * .55 + .62 * U[:, 1] ** 1.6 - .02 + .10 * np.cos(U[:, 0] * 8 * np.pi)
        elif nome in ("capa", "casaco_D", "casaco_E", "tabardo", "mantelete", "mantelete_baixo", "punho", "tira"):
            dobra = np.cos(U[:, 0] * (8 if nome == "capa" else 10) * np.pi)
            t = t + .08 * dobra - .14 * (U[:, 1] - .5) + .08
        elif nome == "forro":
            t = t + .30 * U[:, 1]
        elif nome in ("rosto", "rosto_lado", "mao", "nariz"):
            t = .30 + .75 * t + .10
        elif nome == "chifre":
            t = t + .16 * np.cos(U[:, 1] * 2 * np.pi * 7) + .26 * U[:, 1] - .10
        elif nome in ("gema", "chama"):
            t = .55 + .5 * n[m][:, 1] + .3 * largo[m]
        elif nome == "orbe":
            borda = ruido(P, 26, 5)
            t = .15 + .9 * np.clip(borda - .62, 0, 1) * 3 + .35 * np.clip(-n[m][:, 1], 0, 1)
        elif nome == "anel":
            t = .5 + .5 * np.cos(U[:, 1] * 2 * np.pi)
        else:
            t = t + np.clip(q * .7, -.2, .25) + .05
        # degraus macios: leitura de pincel, nao de degrade de computador
        t = np.clip(t, 0, 1)
        deg = np.round(t * 5) / 5
        t = (t * .52 + deg * .48)[:, None]
        k = np.where(t < .5, s + (md - s) * t * 2, md + (l - md) * (t - .5) * 2)
        cor[m] = desenhos(nome, k, P, n[m], U, q, t[:, 0])
    # sangria das ilhas
    vazio = ti < 0
    idx = ndimage.distance_transform_edt(vazio, return_distances=False, return_indices=True)
    cor = np.nan_to_num(cor[idx[0], idx[1]])
    # a luz da arena e forte e quente: os claros descem mais que os escuros para nao estourar no branco
    lum = cor @ np.array((.3, .59, .11))
    cor = cor * (TOM * (1 - CLAROS * lum))[..., None]
    im = Image.fromarray((np.clip(cor, 0, 1)[::-1] * 255 + .5).astype("uint8"))
    im.save(pasta_saida)
    print("cobertura do atlas: %.0f%%" % (100 * (~vazio).mean()))


def mistura(k, m, cor2):
    m = np.clip(m, 0, 1)[:, None]
    return k * (1 - m) + cor2 * m


def ouro(t, extra=0.0):
    s, md, l = (c(h) for h in PALETA["ouro"])
    t = np.clip(t + .12 + extra, 0, 1)[:, None]
    return np.where(t < .5, s + (md - s) * t * 2, md + (l - md) * (t - .5) * 2)


def desenhos(nome, k, P, N, U, q, t):
    """Barras, filetes, emblema e rosto, sempre em volumes largos."""
    escuro = c("1b1029")
    x, y = P[:, 0], P[:, 1]
    if nome in ("casaco_D", "casaco_E"):
        u = U[:, 0] if nome == "casaco_E" else 1 - U[:, 0]
        frente = np.maximum(faixa(U[:, 1], .885, 1.1, .008), faixa(u, -.1, .050, .006))
        som = np.maximum(faixa(U[:, 1], .862, .885, .01), faixa(u, .050, .062, .006))
        k = mistura(k, som * .75, escuro)
        k = mistura(k, frente, ouro(t, .10))
    elif nome == "tabardo":
        b = np.maximum(faixa(U[:, 1], .915, 1.1, .008), np.maximum(faixa(U[:, 0], -.1, .125, .01), faixa(U[:, 0], .875, 1.1, .01)))
        s = np.maximum(faixa(U[:, 1], .890, .915, .01), np.maximum(faixa(U[:, 0], .125, .165, .01), faixa(U[:, 0], .835, .875, .01)))
        k = mistura(k, s * .7, escuro)
        k = mistura(k, b, ouro(t, .10))
        k = mistura(k, sol(x, y - .575, .036), ouro(t, .22))
    elif nome == "capa":
        b = np.maximum(faixa(U[:, 1], .930, 1.1, .006), np.maximum(faixa(U[:, 0], -.1, .042, .004), faixa(U[:, 0], .958, 1.1, .004)))
        s = np.maximum(faixa(U[:, 1], .910, .930, .008), np.maximum(faixa(U[:, 0], .042, .056, .004), faixa(U[:, 0], .944, .958, .004)))
        k = mistura(k, s * .8, escuro)
        k = mistura(k, b, ouro(t, .12))
        # sol do eclipse nas costas, grande: e a leitura da camera do jogo
        k = mistura(k, sol(x * .92, (y - 1.045), .092) , escuro * .8)
        k = mistura(k, sol(x, y - 1.05, .088), ouro(t, .28))
    elif nome in ("mantelete", "mantelete_baixo"):
        k = mistura(k, faixa(U[:, 1], .855, .885, .01) * .7, escuro)
        k = mistura(k, faixa(U[:, 1], .885, 1.1, .01), ouro(t, .10))
    elif nome == "punho":
        k = mistura(k, faixa(U[:, 1], .74, .80, .02) * .7, escuro)
        k = mistura(k, faixa(U[:, 1], .80, 1.1, .02), ouro(t, .10))
    elif nome == "gola":
        k = mistura(k, faixa(U[:, 1], .80, 1.1, .03), ouro(t, .05))
    elif nome == "capa_viva" or nome == "capa_viva_dentro":
        v = U[:, 1]
        chama = np.clip((v + .10 * np.cos(U[:, 0] * 10 * np.pi) + .12 * (ruido(P, 12, 9) - .5) - .84) / .10, 0, 1)
        k = mistura(k, chama * .85, c("d3a2ff"))
    elif nome == "chifre":
        v, u = U[:, 1], U[:, 0]
        racho = np.abs((u * 3 + .16 * np.sin(v * 22) + .10 * np.sin(v * 51)) % 1 - .5)
        m = np.clip((.055 - racho) / .03, 0, 1) * faixa(v, .16, .74, .08) * (ruido(P, 30, 4) > .42)
        k = mistura(k, m, c("c465ff"))
    elif nome == "orbe":
        # rachaduras de luz violeta na esfera negra
        r = np.abs(ruido(P, 13, 7) - .5)
        k = mistura(k, np.clip((.030 - r) / .02, 0, 1) * .85, c("a347ff"))
    elif nome == "rosto":
        k = rosto(k, P, N)
    elif nome == "bota":
        k = mistura(k, faixa(y, -.01, .022, .006) * .8, c("1d131d"))
    return k


def rosto(k, P, N):
    """Pintado de frente: olhos violeta acesos, sobrancelha fechada, boca curta."""
    x, y, frente = P[:, 0], P[:, 1], np.clip(N[:, 2] * 3, 0, 1)
    ax = np.abs(x)
    # sombra do cabelo, da face e do queixo
    k = mistura(k, np.clip((y - 1.735) / .05, 0, 1) * .55, c("9a6f86"))
    k = mistura(k, faixa(ax, .068, .2, .03) * faixa(y, 1.55, 1.65, .05) * .35, c("b57f8a"))
    # orbita
    k = mistura(k, np.clip(1 - np.hypot((ax - .050) / .040, (y - 1.689) / .026), 0, 1) * 1.3 * frente, c("8a5a86"))
    # olho amendoado, canto de fora mais alto
    ey = y - 1.684 - (ax - .050) * .22
    olho = (np.hypot((ax - .050) / .0275, ey / .0150) < 1) * frente
    k = mistura(k, olho, c("f7edff"))
    iris = (np.hypot((ax - .048) / .0145, ey / .0165) < 1) * olho
    k = mistura(k, iris, c("8f2bff"))
    k = mistura(k, iris * (ey < .001), c("d58aff"))
    k = mistura(k, (np.hypot((ax - .048) / .0055, ey / .009) < 1) * olho, c("2a0a4d"))
    k = mistura(k, (np.hypot((x - np.sign(x) * .048 + .005) / .0042, (ey - .006) / .0042) < 1) * olho, c("ffffff"))
    # cilio grosso em cima
    cil = faixa(ey - .0150 * np.sqrt(np.clip(1 - ((ax - .050) / .034) ** 2, 0, 1)), -.0035, .0050, .002) * faixa(ax, .020, .083, .003) * frente
    k = mistura(k, cil, c("2b1537"))
    # sobrancelha descendo para o centro
    sb = y - 1.713 - (ax - .05) * .34
    k = mistura(k, faixa(sb, -.0050, .0055, .002) * faixa(ax, .018, .086, .004) * frente, c("6b568f"))
    # boca e sombra do labio
    k = mistura(k, faixa(y - 1.6005 - ax * .10, -.0022, .0026, .002) * faixa(ax, -1, .026, .004) * frente, c("6f3b4e"))
    k = mistura(k, faixa(y, 1.586, 1.592, .004) * faixa(ax, -1, .015, .008) * .5 * frente, c("b97f86"))
    return k
