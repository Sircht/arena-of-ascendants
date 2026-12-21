"""Pintura da Lyra em blocos de cor: sombra, meio tom e luz por material, com desenho à mão
(rosto, folhas douradas, nervuras, mechas) definido por formas, sem ruído e sem normal map.
Cada texel recebe a cor da sua face; a oclusão assada só escolhe entre os três tons."""
import numpy as np

H = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
# chave: (material no GLB, sombra, meio tom, luz)  -  paleta tirada do sheet oficial
PALETA = {
    "cabelo":   ("Lyra cabelo", "2f6660", "5da07f", "9bd3a6"),
    "cabelo_s": ("Lyra cabelo", "23504f", "3f7a68", "5da07f"),
    "cabelo_l": ("Lyra cabelo", "3b7768", "74b48e", "b4e2b4"),
    "pele":     ("Lyra pele",   "d98f78", "f7c9ae", "ffe3cd"),
    "branco":   ("Lyra branco", "a9a3bb", "ece3dc", "fffaf2"),
    "branco_s": ("Lyra branco", "8d88a6", "c3bbc6", "e2d9d6"),
    "marfim":   ("Lyra branco", "a7a992", "e4e1c4", "fbf7e2"),
    "verde":    ("Lyra verde",  "1d4433", "3c7a42", "77ab4f"),
    "verdeE":   ("Lyra verde",  "16302a", "2b5238", "4b7a48"),
    "limaP":    ("Lyra verde",  "6f8f56", "b9cc7c", "e6ecb0"),
    "teal":     ("Lyra verde",  "1f4650", "3a6d70", "578f8a"),
    "ouro":     ("Lyra ouro",   "8d5522", "dba145", "ffe39a"),
    "ouroC":    ("Lyra ouro",   "b98438", "f0c867", "fff0b4"),
    "miolo":    ("Lyra ouro",   "c07a24", "f3b83e", "ffe482"),
    "couro":    ("Lyra couro",  "3a241f", "6b4a37", "94694a"),
    "couroE":   ("Lyra couro",  "2a1a1b", "4a3029", "6b4a37"),
    "madeira":  ("Lyra couro",  "4a2c22", "8a5a38", "bd8650"),
    "flor":     ("Lyra flor",   "c9b3c8", "fff4f2", "ffffff"),
    "gema":     ("Lyra gema",   "0b7a4a", "2fd06a", "c8ffc0"),
    "lima":     ("Lyra folha",  "4b7a2c", "93c840", "d3f07a"),
    "folhaE":   ("Lyra folha",  "24502f", "4b8a3c", "86bd55"),
    "corda":    ("Lyra corda",  "d8c890", "fff3c4", "ffffff"),
}
TONS = {k: np.array([H(c) for c in v[1:]]) for k, v in PALETA.items()}
OURO = TONS["ouro"]


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(c, d, a):
    a = np.asarray(a, float)[..., None]
    return c * (1 - a) + np.asarray(d) * a


def tom3(T, L, duro=.10):
    a, b = sm(.40 - duro, .40 + duro, L), sm(.72 - duro, .72 + duro, L)
    return T[0] * (1 - a)[:, None] + (T[1] * (1 - b)[:, None] + T[2] * b[:, None]) * a[:, None]


def folha2(x, y, cx, cy, ang, comp, larg):
    """Máscara de folha pontuda (forma desenhada, borda firme)."""
    c, s = np.cos(ang), np.sin(ang)
    u = ((x - cx) * s + (y - cy) * c) / comp
    v = ((x - cx) * c - (y - cy) * s) / larg
    ok = (u > 0) & (u < 1)
    r = np.where(ok, np.clip(4 * u * (1 - u), 0, 1) ** .8 * (1.15 - .4 * u), 0)
    return sm(0, .18, r - np.abs(v)) * ok


def losango(x, y, cx, cy, a, b):
    return 1 - np.abs(x - cx) / a - np.abs(y - cy) / b


def ramo(x, y, base, k=1.0):
    """Brasão da Lyra: haste com folhas em pares e ponta em broto."""
    m = folha2(x, y, 0, base, 0, .34 * k, .060 * k)
    for i, (h, c) in enumerate(((.02, .30), (-.10, .27), (-.20, .20))):
        for s in (1, -1):
            m = np.maximum(m, folha2(x, y, s * .012, base + h * k, s * (.62 + .18 * i), c * k, .052 * k))
    return np.maximum(m, sm(.012, .006, np.abs(x)) * (y > base - .26 * k) * (y < base + .1 * k))


def pintar(chave, parte, L, st, p, n):
    T = TONS[chave]
    s, t = st[:, 0], st[:, 1]
    x = (s - .5) * 2
    duro = .035 if chave in ("ouro", "ouroC", "miolo", "gema") else .08
    if parte in ("cabelo", "cabelo_topo") and chave != "cabelo_s":
        if parte == "cabelo_topo":
            fio = np.abs(((s * 8) % 2) - 1)
            L = L - .16 - .30 * sm(.62, .88, fio) * sm(.06, .22, t) - .08 * sm(.30, .0, t)      # mechas largas saindo do alto
            anel = sm(.05, .02, np.abs(t - .50 - .06 * fio) - .040)      # brilho em coroa, recortado
            L = L + .22 * anel * sm(.25, .55, n[:, 2])
        else:
            L = L - .20 * sm(.026, .010, np.abs(s - .36 - .03 * np.sin(t * 6))) * sm(.04, .25, t) * sm(1, .75, t)   # um sulco só
            zig = .06 * np.abs(((s * 5) % 2) - 1)
            L = L + .20 * sm(.030, .012, np.abs(t - .28 - zig) - .050) * (s < .72)
            L = L + .12 * sm(.72, .98, t) - .10 * sm(.16, .0, t)
        return tom3(T, L, duro)
    if parte == "pena":
        L = L + .10 * sm(.45, .9, t) - .16 * sm(.35, .0, t)
        L = L - .20 * sm(.10, .04, np.abs(x)) * sm(.95, .6, t)
        for c in (.42, .62, .80):                                          # três cortes da barba da pena
            L = L - .28 * sm(.040, .015, np.abs(t - c - .22 * (np.abs(x) - .5))) * sm(.35, .6, np.abs(x))
        return tom3(T, L, duro)
    if parte == "folha":
        L = L + .14 * np.sign(x) * .5 + .10 * sm(.5, 1, t)
        c = tom3(T, L, duro)
        return mix(c, T[2], .75 * sm(.10, .03, np.abs(x)) * sm(.95, .75, t))
    if parte == "flor":
        c = tom3(T, L + .12 * sm(.2, .8, t), duro)
        c = mix(c, H("f3b9c4"), .55 * sm(.42, .10, t))
        return mix(c, H("e59aae"), .5 * sm(.09, .03, np.abs(x)) * sm(.62, .3, t))
    if parte == "gema":
        c = tom3(T, L, duro)
        return mix(c, [1, 1, 1], .8 * (losango(s, t, .30, .75, .14, .22) > 0))
    if parte == "rosto":
        return rosto(T, L, p, n)
    c = None
    if parte == "painel_costas" and chave == "verde":
        T2 = np.array([H("4f7c36"), H("93b84c"), H("d3e07c")])
        k = sm(.38, .92, t + .10 * np.abs(x))[:, None]
        c = tom3(T, L, duro) * (1 - k) + tom3(T2, L + .05, duro) * k
        m = ramo(x * .36, .82 - t, 0.20, .95)
        c = mix(c, tom3(OURO, L + .18, .05), m)
        c = mix(c, tom3(OURO, L + .05, .05), sm(.02, .0, np.abs(losango(x, t, 0, .42, .30, .085)) - .10) * (t < .55))
    elif parte in ("petala_verde", "petala_lima", "petala_clara") and chave in ("verde", "limaP", "marfim"):
        T1, T2 = {"petala_verde": (TONS["verde"], np.array([H("71935a"), H("bfd287"), H("eef0bd")])),
                  "petala_lima": (np.array([H("35603c"), H("6f9f52"), H("a9c56c")]), np.array([H("a3a98a"), H("ecebc6"), H("fffbe4")])),
                  "petala_clara": (np.array([H("86907c"), H("cfd6b0"), H("ecedcb")]), TONS["marfim"])}[parte]
        # passagem em chevron, um corte de tinta e não degradê borrado
        k = sm(-.05, .06, t - .50 - .16 * (1 - np.abs(x)))
        k2 = sm(-.05, .06, t - .74 - .14 * (1 - np.abs(x)))
        a, b = tom3(T1, L, duro), tom3(T2, L, duro)
        c = a * (1 - k)[:, None] + (a * .45 + b * .55) * (k * (1 - k2))[:, None] + b * k2[:, None]
        if parte != "petala_clara":
            c = mix(c, tom3(OURO, L + .12, .05), (np.abs(losango(x, t, 0, .66, .42, .15) - .16) < .13) & (np.abs(x) < .5))
    elif parte == "aba_frente" and chave == "verde":
        c = mix(tom3(T, L, duro), tom3(OURO, L + .15, .05), ramo(x * .40, .74 - t, .16, .86))
    elif parte == "aba" and chave == "verde":
        c = mix(tom3(T, L, duro), T[2], .8 * folha2(x, t, 0, .22, 0, .52, .24))
    elif parte == "corpete":
        c = tom3(T, L, duro)
        if chave == "branco":
            ax, frente = np.abs(p[:, 0]), p[:, 1] < 0
            c = mix(c, T[0], .55 * sm(.0045, .002, np.abs(ax - .030 - (p[:, 2] - .80) * .12)) * frente)
            for z in (.800, .835, .870, .905):
                d = np.hypot(ax - .052, (p[:, 2] - z))
                c = mix(c, OURO[1], (d < .0085) & frente)
                c = mix(c, OURO[2], (np.hypot(ax - .054, p[:, 2] - z - .002) < .004) & frente)
            c = mix(c, OURO[1], sm(.006, .004, ax) * ~frente * (p[:, 2] < .94))     # amarração das costas
            for z in (.79, .825, .86, .895, .93):
                c = mix(c, OURO[1], (np.abs(np.abs(p[:, 2] - z) - ax * .45) < .0045) & (ax < .032) & ~frente)
    elif parte == "aljava" and chave == "couro":
        c = tom3(T, L, duro)
        for c0 in (.0, .25, .5, .75, 1.0):
            c = mix(c, tom3(OURO, L + .12, .05), ramo((s - c0) * 1.35, t - .42, .16, .62))
    elif parte == "faixa":
        c = tom3(T, L, duro)
        c = mix(c, TONS["verde"][1], losango(x, t, 0, .70, .34, .12) > 0)
        c = mix(c, OURO[2], (np.abs(losango(x, t, 0, .70, .50, .18) - .08) < .09))
    elif parte == "arco" and chave == "madeira":
        c = tom3(T, L + .10 * np.sin(s * 12.566 + t * 22) * .8, duro)        # torção da madeira em faixas largas
    elif parte == "perna" and chave == "verdeE":
        c = tom3(T, L + .10 * sm(.10, .03, np.abs((s % .5) - .25)), duro)
    elif parte == "bracelete" and chave == "branco":
        c = mix(tom3(T, L, duro), OURO[1], np.abs(np.abs(((s * 4) % 1) - .5) * .5 - np.abs(t - .5) * .9) < .025)
    return tom3(T, L, duro) if c is None else c


def rosto(T, L, p, n):
    x, z, frente = p[:, 0], p[:, 2], (p[:, 1] < -.05)
    ax = np.abs(x)
    c = tom3(T, L * .55 + .38, .12)
    c = mix(c, H("f2988a"), .42 * sm(1, .2, np.hypot((ax - .098) / .036, (z - 1.322) / .020)) * frente)
    c = mix(c, T[0], .55 * sm(1, .5, np.hypot(x / .016, (z - 1.303) / .006)) * frente)         # sombra do nariz
    c = mix(c, T[2], .7 * sm(1, .4, np.hypot(x / .009, (z - 1.330) / .012)) * frente)
    # boca pequena e firme
    boca = sm(.0036, .0018, np.abs(z - 1.256 - 7 * x * x)) * sm(.026, .021, ax)
    c = mix(c, H("9b4540"), boca * frente)
    c = mix(c, H("e79a88"), .6 * sm(1, .5, np.hypot(x / .015, (z - 1.248) / .0055)) * frente)
    # olho grande: lido por três massas, cílio escuro, íris verde e brilho
    u, v = (ax - .070) / .040, (z - 1.388) / .046
    topo = .86 * np.clip(1 - np.abs(u) ** 2.6, 0, 1) ** .6 + .14 * u
    base = -.80 * np.clip(1 - np.abs(u) ** 2.4, 0, 1) ** .7
    d = (np.abs(u) < 1) & (v < topo) & (v > base) & frente
    c = mix(c, H("fbf6f0"), d)
    c = mix(c, H("b9b4c8"), d & (v > topo - .26))
    r = np.hypot((u + .05) / .70, (v - .02) / .92)
    iris = d & (r < 1)
    c = np.where(iris[:, None], np.where((v > .12)[:, None], H("1f6a3c"), np.where((v > -.32)[:, None], H("4fb44a"), H("b8ea6a"))), c)
    c = mix(c, H("123a2c"), iris & (r > .84))
    c = mix(c, H("0d2a24"), iris & (np.hypot((u + .06) / .26, (v - .06) / .38) < 1))
    ux = (x - np.sign(x) * .070) / .040                                      # brilho do mesmo lado nos dois olhos
    c = mix(c, [1, 1, 1], iris & (np.hypot((ux + .22) / .20, (v - .34) / .24) < 1))
    c = mix(c, H("e9ffd8"), iris & (np.hypot((ux - .20) / .12, (v + .34) / .14) < 1))
    cil = (u > -1.04) & (u < 1.30) & frente
    alto = np.where(u < 1, topo, .14 + (u - 1) * .9)
    c = mix(c, H("17302b"), cil & (v > alto - .05) & (v < alto + .27 - .10 * np.clip(-u, 0, 1)))
    c = mix(c, H("6a4a44"), (np.abs(u) < .75) & (np.abs(v - base + .03) < .045) & frente)
    # sobrancelha decidida, da cor da sombra do cabelo
    zb = 1.462 + .16 * (ax - .070) - 5 * (ax - .075) ** 2
    c = mix(c, H("2c6156"), (np.abs(z - zb) < .0058 * sm(.128, .06, ax) + .001) & (ax > .030) & (ax < .122) & frente)
    return c


def rasterizar(S, tris, ao):
    """tris: dict de arrays por triângulo. Devolve a imagem SxSx3 (v para baixo) e a máscara."""
    img = np.zeros((S, S, 3))
    mask = np.zeros((S, S), bool)
    for uv, st, P, N, chave, parte, bordas in tris:
        q = uv * S
        a, b = np.floor(q.min(0) - 1).astype(int), np.ceil(q.max(0) + 1).astype(int)
        a, b = np.maximum(a, 0), np.minimum(b, S)
        if (b <= a).any():
            continue
        X, Y = np.meshgrid(np.arange(a[0], b[0]) + .5, np.arange(a[1], b[1]) + .5)
        e0, e1 = q[1] - q[0], q[2] - q[0]
        det = e0[0] * e1[1] - e0[1] * e1[0]
        if abs(det) < 1e-9:
            continue
        dx, dy = X - q[0, 0], Y - q[0, 1]
        w1, w2 = (dx * e1[1] - dy * e1[0]) / det, (e0[0] * dy - e0[1] * dx) / det
        w0 = 1 - w1 - w2
        folga = 1.0 / np.sqrt(abs(det))
        d = (w0 > -folga) & (w1 > -folga) & (w2 > -folga)
        if not d.any():
            continue
        W = np.clip(np.stack([w0[d], w1[d], w2[d]], 1), 0, 1)
        W /= W.sum(1, keepdims=True)
        ix, iy = X[d].astype(int), Y[d].astype(int)
        n = W @ N
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        o = ao[iy, ix]
        L = .40 + .24 * n[:, 2] + .13 * (n @ np.array([-.45, -.35, .82])) + .20
        L = L - .80 * (1 - o)
        xy = np.stack([X[d], Y[d]], 1)
        for (i, j, tipo) in bordas:                     # quina viva ganha filete de luz; canto interno, sombra
            r = q[j] - q[i]
            c = np.clip(((xy - q[i]) @ r) / max(r @ r, 1e-9), 0, 1)
            dist = np.linalg.norm(xy - q[i] - c[:, None] * r, axis=1) * 2048 / S
            L = L + (.24 if tipo > 0 else -.18) * (.35 if parte.startswith('cabelo') else 1) * sm(4.2, 1.4, dist)
        cor = pintar(chave, parte, L, W @ st, W @ P, n)
        novo = ~mask[iy, ix] | (np.minimum(np.minimum(w0[d], w1[d]), w2[d]) >= 0)
        img[iy[novo], ix[novo]] = cor[novo]
        mask[iy[novo], ix[novo]] = True
    return np.clip(img, 0, 1), mask


def dilatar(img, mask, n):
    img, mask = img.copy(), mask.copy()
    for _ in range(n):
        for eixo, d in ((0, 1), (0, -1), (1, 1), (1, -1)):
            m2, i2 = np.roll(mask, d, eixo), np.roll(img, d, eixo)
            novo = m2 & ~mask
            img[novo] = i2[novo]
            mask |= novo
    img[~mask] = H("3f7a68")
    return img
