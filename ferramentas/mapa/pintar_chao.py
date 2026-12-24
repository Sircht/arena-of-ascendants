# Pinta o chão dos quatro biomas, a pedra do caminho e as pinceladas de folha e de pedra dos props.
# Regra de todos: área calma para o olho descansar, detalhe em grupos, nada salpicado por igual.
#   piso_jardim.png    relva em vários verdes, com touceiras agrupadas
#   piso_gelo.png      neve macia com poças de gelo liso
#   piso_deserto.png   areia com ondas do vento só em alguns trechos
#   piso_lava.png      placas de basalto, com brasa em poucas juntas
#   piso_caminho.png   pedras de tamanhos bem diferentes assentadas em terra batida
#   atlas_props.png    os quadros da folha e da pedra (os outros ficam como estavam)
# Uso: python3 ferramentas/mapa/pintar_chao.py [pasta de saída]
# ONDE MUDAR: cores no começo da função de cada chão.
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, distance_transform_edt, label

R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
S = sys.argv[1] if len(sys.argv) > 1 else R + "/assets/arena3d/biomas"
T = 1024
rng = np.random.default_rng(2412)
cor = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
passo = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
mix = lambda a, b, k: a + (b - a) * (k[..., None] if isinstance(k, np.ndarray) else k)


traco = np.random.default_rng(31)      # entalhes: sorte à parte, para não mudar o desenho do resto


def ruido(s, t=T):
    r = gaussian_filter(rng.standard_normal((t, t)).astype(np.float32), s, mode="wrap")
    return (r - r.mean()) / r.std()


def poligono(dr, pts, c, a=255):
    """Desenha repetindo do outro lado da borda, para a textura emendar."""
    x, y = zip(*pts)
    for ox in (-T, 0, T):
        for oy in (-T, 0, T):
            if max(x) + ox > 0 and min(x) + ox < T and max(y) + oy > 0 and min(y) + oy < T:
                dr.polygon([(p + ox, q + oy) for p, q in pts], fill=tuple(int(max(0, min(1, v)) * 255) for v in c) + (a,))


def folha(dr, x, y, ang, comp, larg, c, a=255, curva=0.0):
    """Pincelada em forma de lâmina: larga embaixo, fina e dobrada na ponta."""
    esq, dir_ = [], []
    for t, w in ((0, .55), (.35, 1.0), (.7, .62), (1, 0)):
        g = ang + curva * t
        px, py = x + math.cos(g) * comp * t, y + math.sin(g) * comp * t
        nx, ny = -math.sin(g) * larg * w / 2, math.cos(g) * larg * w / 2
        esq.append((px + nx, py + ny)); dir_.append((px - nx, py - ny))
    poligono(dr, esq + dir_[::-1], c, a)


def relva():
    fundo, meio, luz, ponta, sombra = (cor(h) for h in ("6a7f48", "77894c", "8a9a55", "a3ab66", "536a40"))
    g1, g2 = ruido(110), ruido(42)
    c = mix(fundo, meio, passo(-1.1, 1.1, g1 + .3 * g2))
    # nuances: verde frio e fundo de um lado, verde quente de sol do outro, em manchas grandes de borda macia
    frio, quente, seco = ruido(74) + .35 * ruido(20), ruido(66) + .35 * ruido(18), ruido(50) + .3 * ruido(12)
    c = mix(c, cor("4b6942"), passo(.25, 1.15, frio) * .85)
    c = mix(c, cor("98a452"), passo(.35, 1.2, quente) * .80)
    c = mix(c, cor("a39a5c"), passo(1.25, 1.8, seco) * .55)
    chao = c
    im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    # massa de base: pinceladas largas, quase do mesmo tom
    for _ in range(1500):
        x, y = rng.uniform(0, T, 2)
        q = chao[int(y), int(x)] * (1 + rng.normal(0, .06)) + rng.normal(0, .012, 3)     # leva a cor do lugar para o vizinho
        folha(dr, x, y, -1.57 + rng.normal(0, .5), rng.uniform(45, 90), rng.uniform(14, 28), q, 120, rng.normal(0, .3))
    # touceiras: só onde a máscara manda; o resto fica liso de propósito
    onde = ruido(58)
    pts = []
    while len(pts) < 330:
        x, y = rng.uniform(0, T, 2)
        m = onde[int(y), int(x)]
        if (m > .45 and rng.random() < .35 + .5 * m) or (m > -.1 and rng.random() < .05):
            pts.append((x, y, float(np.clip(.42 + .28 * m + rng.normal(0, .14), .35, 1.15))))
    for x, y, f in sorted(pts, key=lambda p: p[1]):
        n, tom = rng.integers(5, 8), rng.normal(0, .06)
        aqui = chao[int(y), int(x)] / meio      # a touceira puxa o verde do lugar onde nasce
        for k in range(7):      # pé escuro que assenta a touceira
            a = k * .9
            poligono(dr, [(x + math.cos(a + d) * 17 * f, y + 2 + math.sin(a + d) * 8 * f) for d in (0, 1.2, 2.4, 3.6, 4.8)], sombra, 26)
        for i in range(n):
            k = (i + .5) / n * 2 - 1
            comp = rng.uniform(30, 48) * f * (1 - .25 * abs(k))
            ang, dobra = -1.57 + k * .85 + rng.normal(0, .08), k * .55
            bx = x + k * 11 * f
            folha(dr, bx, y, ang, comp, 11 * f, mix(sombra, meio, .55 + tom) * (.5 + .5 * aqui), 235, dobra)
            folha(dr, bx + math.cos(ang) * comp * .3, y + math.sin(ang) * comp * .3, ang + dobra * .3, comp * .68, 7 * f,
                  mix(luz, ponta, float(np.clip(.35 - .5 * k + tom * 3, 0, 1))) * (.45 + .55 * aqui), 225, dobra * .7)
    c = np.asarray(im).astype(np.float32) / 255
    c = mix(c @ np.array([.3, .59, .11], np.float32)[:, None] * np.ones(3, np.float32), c, .84)       # verde oliva, sem gritar
    return aviva(c)


def diagrama(raios, torto=9):
    """Placas com pesos: a grande empurra a pequena, então os tamanhos variam de verdade."""
    P = []
    for r in raios:
        melhor, folga = None, -1e9
        for _ in range(260):
            p = rng.uniform(0, T, 2)
            d = min((np.hypot(*((p - q + T / 2) % T - T / 2)) - r - s for q, s in P), default=0)
            if d > folga:
                melhor, folga = p, d
            if d > 0:
                break
        P.append((melhor, r))
    y, x = np.mgrid[0:T, 0:T].astype(np.float32)
    x, y = x + torto * (ruido(30, T) + .33 * ruido(9, T)), y + torto * (ruido(30, T) + .33 * ruido(9, T))
    d1 = np.full((T, T), 1e9, np.float32); d2 = d1.copy(); k1 = np.zeros((T, T), int); k2 = k1.copy()
    for i, (p, r) in enumerate(P):
        d = ((x - p[0] + T / 2) % T - T / 2) ** 2 + ((y - p[1] + T / 2) % T - T / 2) ** 2 - r * r
        a = d < d1
        b = ~a & (d < d2)
        d2 = np.where(a, d1, np.where(b, d, d2)); k2 = np.where(a, k1, np.where(b, i, k2))
        d1 = np.where(a, d, d1); k1 = np.where(a, i, k1)
    C = np.array([p for p, _ in P])
    e = C[k1] - C[k2]; e = (e + T / 2) % T - T / 2
    borda = (d2 - d1) / (2 * np.linalg.norm(e, axis=-1) + 1e-3)
    return P, C, k1, borda, x, y


def bordas(mascara):
    """Distância em px até a beira, por dentro e por fora, com emenda."""
    g = np.tile(mascara, (3, 3))[T - 100:2 * T + 100, T - 100:2 * T + 100]
    return [distance_transform_edt(q)[100:-100, 100:-100].astype(np.float32) for q in (g, ~g)]


def pincela(c, n, comp, larg, ang, var, alfa=110, onde=None):
    """Pinceladas do tom do próprio lugar: quebram o degradê liso sem criar mancha nova."""
    im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    for _ in range(n):
        x, y = rng.integers(0, T, 2)
        if onde is None or onde[y, x]:
            folha(dr, x, y, ang + rng.normal(0, .3), rng.uniform(.6, 1.3) * comp, rng.uniform(.7, 1.3) * larg, c[y, x] * (1 + rng.normal(0, var)), alfa, rng.normal(0, .35))
    return np.asarray(im).astype(np.float32) / 255


def cai_sombra(mascara, dx, dy, s=1.1):
    """Sombra seca que a parte alta (mascara) joga em volta, para o lado oposto ao sol."""
    m = mascara.astype(np.float32)
    cai = m
    for t in np.linspace(.25, 1, 5):
        cai = np.maximum(cai, np.roll(m, (round(dy * t), round(dx * t)), (0, 1)))
    return np.clip(gaussian_filter(cai, s, mode="wrap") - m, 0, 1)


def entalha(c, onde, n, larg, passos, escuro, claro):
    """Trincas cavadas: risco escuro e um fio de luz na beira de baixo."""
    im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    feitas = 0
    for _ in range(n * 30):
        x, y = traco.uniform(0, T, 2)
        if feitas == n or not onde[int(y), int(x)]:
            continue
        a, lin = traco.uniform(0, math.tau), []
        for k in range(traco.integers(*passos)):
            comp = traco.uniform(9, 20)
            fx, fy = x + math.cos(a) * comp, y + math.sin(a) * comp
            if not onde[int(fy) % T, int(fx) % T]:
                break
            lin.append((x, y, a, comp, larg * (1 - .18 * k))); x, y, a = fx, fy, a + traco.normal(0, .55)
        for x, y, a, comp, w in lin:
            folha(dr, x + 1.6, y + 2.0, a, comp * 1.2, w, claro, 190)
        for x, y, a, comp, w in lin:
            folha(dr, x, y, a, comp * 1.2, w, escuro, 235)
        feitas += len(lin) > 0
    return np.asarray(im).astype(np.float32) / 255


def aviva(c, fino=.75, largo=.30):
    """Firma a borda das formas: o jogo reduz a pintura na tela e o que era macio virava borrado."""
    return c + fino * (c - gaussian_filter(c, (1.3, 1.3, 0), mode="wrap")) + largo * (c - gaussian_filter(c, (5, 5, 0), mode="wrap"))


def neve():
    c = mix(cor("b3bbde"), cor("d3daee"), passo(-1.2, 1.1, ruido(95) + .3 * ruido(34)))
    c = mix(c, cor("aeb0dd"), passo(.5, 1.4, ruido(70)) * .55)         # sombra lilás
    c = mix(c, cor("e2ecf3"), passo(.6, 1.3, ruido(60)) * .6)
    c = pincela(c, 1100, 100, 26, -.35, .012, 80)
    gelo = gaussian_filter((ruido(62) + .16 * ruido(14) > 1.0).astype(np.float32), 5, mode="wrap") > .5
    dentro, fora = bordas(gelo)
    liso = mix(cor("83abcf"), cor("a2c6de"), passo(-1, 1.2, ruido(40)))
    liso = pincela(liso, 1500, 95, 13, -.75, .05, 120, gelo)           # reflexo em diagonal
    _, _, _, junta, _, _ = diagrama(rng.uniform(55, 120, 26), 22)
    liso = mix(liso, cor("d3e8f2"), (1 - passo(.8, 3.2, junta)) * passo(.0, .7, ruido(55)) * .75)
    liso = mix(liso, cor("6d92bd"), np.exp(-dentro / 11) * .6)        # a neve faz sombra na poça
    c = mix(c, cor("eef4f8"), np.exp(-((fora - 7) / 7) ** 2) * (.25 + .5 * passo(-.8, 1, ruido(30))))    # beira fofa
    liso = mix(liso, cor("5b7fae"), cai_sombra(~gelo, 6, 9) * .75)     # a beira da neve é um degrau
    c = mix(c, cor("fbfdff"), np.exp(-((fora - 2.5) / 2) ** 2) * .55)
    return aviva(mix(c, liso, passo(0, 1.6, dentro)))


def areia():
    c = mix(cor("b99468"), cor("cfae7e"), passo(-1.2, 1.1, ruido(100) + .3 * ruido(36)))
    c = mix(c, cor("a98262"), passo(.6, 1.4, ruido(74)) * .55)
    c = mix(c, cor("dcc293"), passo(.6, 1.3, ruido(64)) * .6)
    c = pincela(c, 1600, 90, 20, -.25, .028, 95)
    y, x = np.mgrid[0:T, 0:T].astype(np.float32) * math.tau / T
    w = ruido(80) * 1.5 + ruido(30) * .35
    fase = ((13 * y - 3 * x + w) / math.tau) % 1.0                     # ondas do vento
    onde = passo(.15, 1.0, ruido(66) + .15 * ruido(14))
    crista = np.exp(-((fase - .52) / .13) ** 2)
    vale = np.exp(-((fase - .74) / .10) ** 2)
    c = mix(c, cor("e6cf9f"), crista * onde * .60)
    c = mix(c, cor("96724f"), vale * onde * .50)
    im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    for _ in range(5):                                                 # poucos seixos, juntos
        cx, cy = rng.uniform(0, T, 2)
        for _ in range(rng.integers(4, 8)):
            a, b, r = cx + rng.normal(0, 24), cy + rng.normal(0, 16), rng.uniform(5, 15)
            f = [(math.cos(t) * r * rng.uniform(.85, 1.1), math.sin(t) * r * .75) for t in np.arange(0, 6.2, .8)]
            poligono(dr, [(a + p + r * .25, b + q + r * .4) for p, q in f], cor("8d6b4c"), 150)
            poligono(dr, [(a + p, b + q) for p, q in f], cor("ab8a66"))
            poligono(dr, [(a + p * .65 - r * .1, b + q * .6 - r * .15) for p, q in f], cor("c9ab83"))
    return aviva(np.asarray(im).astype(np.float32) / 255, .9, .55)


def basalto():
    raios = np.concatenate([rng.uniform(120, 165, 8), rng.uniform(60, 95, 14), rng.uniform(26, 42, 16)])
    P, C, k, junta, x, y = diagrama(raios, 15)
    m = gaussian_filter((junta > 6).astype(np.float32), 5, mode="wrap") > .52
    dentro, fora = bordas(m)
    tom = rng.uniform(0, 1, len(P))[k]
    c = mix(cor("544e52"), cor("6b6262"), np.clip(.15 + .6 * tom + .16 * ruido(38), 0, 1))
    c = mix(c, cor("7d6a68"), passo(.6, 1.4, ruido(70)) * .5)          # cinza quente
    c = pincela(c, 1500, 60, 17, -.75, .05, 110)
    alto = gaussian_filter(np.minimum(dentro, 15), 2.2, mode="wrap")
    gy, gx = np.gradient(alto)
    lado = (gx * .6 + gy * .8) * np.exp(-np.maximum(dentro - 5, 0) / 6) * (.5 + .5 * passo(-.8, .8, ruido(24)))
    c = mix(c, cor("9a8d8c"), np.clip(lado * 1.5, 0, .75)); c = mix(c, cor("2f2a33"), np.clip(-lado * 1.4, 0, .75))
    c = entalha(c, dentro > 16, 26, 4.2, (2, 5), cor("332d36"), cor("93878a"))
    onde = passo(.62, 1.15, ruido(105) + .1 * ruido(20))                # só um canto da placa arde
    fresta = mix(cor("352f38"), cor("433b42"), passo(-1, 1, ruido(20)))
    fresta = mix(fresta, cor("d2602a"), onde * passo(-1, 5, fora) * .95)
    fresta = mix(fresta, cor("f4b65c"), onde * passo(5.5, 10, fora))
    c = mix(fresta, c, passo(0, 2.4, dentro))
    return aviva(mix(c, cor("a8502c"), (.50 * np.exp(-dentro / 11) + .34 * np.exp(-dentro / 38)) * onde * m), .7, .25)


def pedras():
    terra, terra2, junta = cor("8b7a5c"), cor("9c8a68"), cor("66583f")
    raios = np.concatenate([rng.uniform(88, 112, 13), rng.uniform(52, 72, 26), rng.uniform(24, 38, 50)])
    P, C, k1, borda, x, y = diagrama(raios)
    dentro = borda > 8.5 + 2.5 * np.clip(ruido(70), -1, 1.6)
    # pedra que sumiu: fica a terra batida, em grupos
    fora = rng.random(len(P)) < np.where(raios < 45, .22, 0)
    dentro &= ~fora[k1]
    m = gaussian_filter(dentro.astype(np.float32), 6, mode="wrap") > .52     # quina arredondada pelo uso
    grande = np.tile(m, (3, 3))[T - 100:2 * T + 100, T - 100:2 * T + 100]
    dist = distance_transform_edt(grande)[100:-100, 100:-100].astype(np.float32)
    # terra
    c = mix(terra, terra2, passo(-1, 1, ruido(26) + .5 * ruido(8)))
    longe = distance_transform_edt(~grande)[100:-100, 100:-100].astype(np.float32)
    c = mix(c, junta, np.exp(-longe / 7) * .72)
    c = mix(c, cor("4a3d2c"), cai_sombra(m, 5, 8) * .80)      # a pedra é alta: sombra seca na terra
    im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    c = np.asarray(im).astype(np.float32) / 255
    # pedra: um tom por pedra, plano inclinado, borda clara do lado do sol e escura do outro
    tom, quente = rng.normal(0, .5, len(P))[k1], rng.uniform(0, 1, len(P))[k1]
    base = mix(mix(cor("9d9581"), cor("aa9c80"), quente), cor("bfb498"), np.clip(.3 + .32 * tom + .10 * ruido(20), 0, 1))
    alto = gaussian_filter(np.minimum(dist, 15), 2.2, mode="wrap")
    gy, gx = np.gradient(alto)
    lado = -(gx * .6 + gy * .8)          # sol vindo de cima e da esquerda
    lado = -lado * np.exp(-np.maximum(dist - 5, 0) / 6)
    # cada pedra é um plano levemente tombado para um lado
    rx, ry = (x - C[k1][..., 0] + T / 2) % T - T / 2, (y - C[k1][..., 1] + T / 2) % T - T / 2
    giro = rng.uniform(-.9, .9, len(P))[k1]
    base = base * (1 - .10 * np.clip((rx * np.sin(.6 + giro) + ry * np.cos(.6 + giro)) / raios[k1], -1, 1))[..., None]
    forca = .55 + .45 * passo(-.8, .8, ruido(24))      # a borda falha em alguns trechos, como no pincel
    base = mix(base, cor("e6dcc0"), np.clip(lado * forca * 1.5, 0, .80))
    base = mix(base, cor("6a604e"), np.clip(-lado * forca * 1.3, 0, .75))
    seg = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(seg, "RGBA")
    px = np.asarray(seg).astype(np.float32) / 255
    for _ in range(900):                 # poucas pinceladas largas, no sentido da luz
        a, b = rng.integers(0, T, 2)
        if dist[b, a] < 12:
            continue
        folha(dr, a, b, -.75 + rng.normal(0, .3), rng.uniform(22, 48), rng.uniform(8, 15), px[b, a] * (1 + rng.normal(0, .045)), 120)
    px = entalha(np.asarray(seg).astype(np.float32) / 255, dist > 13, 28, 4.6, (2, 5), cor("6b604c"), cor("dcd1b3"))
    c = mix(c, px, passo(0, 1.6, dist))
    im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    for _ in range(150):                 # seixo solto só na terra
        a, b = rng.integers(0, T, 2)
        if longe[b, a] < 7:
            continue
        r = rng.uniform(3, 7)
        forma = [(a + math.cos(t) * r * rng.uniform(.85, 1.1), b + math.sin(t) * r * .8) for t in np.arange(0, 6.2, .8)]
        poligono(dr, [(p + 1.5, q + 2.5) for p, q in forma], junta, 150); poligono(dr, forma, cor("b3a88c"))
    return aviva(np.asarray(im).astype(np.float32) / 255, .6, .2)


def quadro_folha():
    """Folhas largas sobrepostas em três tons, sem linha de contorno."""
    global T
    velho, T = T, 512
    im = Image.fromarray((np.clip(.46 + .05 * np.repeat(ruido(40, T)[..., None], 3, -1), 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    for k in range(520):
        v = .36 + .22 * k / 520 + rng.normal(0, .025)
        folha(dr, *rng.uniform(0, T, 2), 1.57 + rng.normal(0, .8), rng.uniform(40, 62), rng.uniform(20, 30), (v, v, v), 210, rng.normal(0, .3))
    a = gaussian_filter(np.asarray(im)[..., 0].astype(np.float32), .8, mode="wrap")
    T = velho
    return a


def quadro_pedra():
    """Pedra talhada: planos largos de tom diferente, pincelada em diagonal e poucas trincas com lábio claro."""
    global T
    velho, T = T, 512
    P, C, k, junta, _, _ = diagrama(np.concatenate([rng.uniform(70, 100, 6), rng.uniform(34, 52, 9)]), 12)
    v = .50 + .115 * rng.uniform(-1, 1, len(P))[k] + .035 * ruido(26, T)
    gy, gx = np.gradient(gaussian_filter(np.minimum(junta, 14), 2, mode="wrap"))
    v += np.clip(gx * .6 + gy * .8, -1, 1) * np.exp(-junta / 7) * .26 * passo(-.6, .8, ruido(30, T))
    im = Image.fromarray((np.clip(np.repeat(v[..., None], 3, -1), 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    for _ in range(420):
        x, y = rng.integers(0, T, 2)
        q = float(np.clip(v[y, x] + rng.normal(0, .035), 0, 1))
        folha(dr, x, y, -.9 + rng.normal(0, .3), rng.uniform(26, 60), rng.uniform(9, 18), (q, q, q), 130, rng.normal(0, .25))
    for _ in range(8):                                  # trinca: risco escuro com luz do lado de baixo
        x, y, a = *rng.uniform(0, T, 2), rng.uniform(.6, 2.4)
        for _ in range(rng.integers(3, 6)):
            c = rng.uniform(14, 30); a += rng.normal(0, .5)
            folha(dr, x + 1.8, y + 1.8, a, c * 1.15, 4, (.86, .86, .86), 200); folha(dr, x, y, a, c * 1.15, 4.5, (.10, .10, .10), 235)
            x, y = x + math.cos(a) * c, y + math.sin(a) * c
    a = gaussian_filter(np.asarray(im)[..., 0].astype(np.float32), .7, mode="wrap")
    T = velho
    return a


def salva(nome, a):
    Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(f"{S}/{nome}")


if __name__ == "__main__":
    salva("piso_jardim.png", relva())
    salva("piso_gelo.png", neve())
    salva("piso_deserto.png", areia())
    salva("piso_lava.png", basalto())
    salva("piso_caminho.png", pedras())
    atlas = np.asarray(Image.open(R + "/assets/arena3d/biomas/atlas_props.png").convert("L")).copy()
    atlas[:512, 512:] = quadro_folha()
    atlas[:512, :512] = quadro_pedra()
    Image.fromarray(atlas).save(S + "/atlas_props.png")
