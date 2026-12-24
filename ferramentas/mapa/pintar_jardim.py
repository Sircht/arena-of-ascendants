# Pinta o chão do jardim, a pedra do caminho e a pincelada de folha dos props.
#   piso_jardim.png    relva calma, com touceiras agrupadas (o olho descansa entre elas)
#   piso_caminho.png   pedras de tamanhos bem diferentes assentadas em terra batida
#   atlas_props.png    só o quadro da folha (os outros ficam como estavam)
# Uso: python3 ferramentas/mapa/pintar_jardim.py [pasta de saída]
# ONDE MUDAR: cores no começo de relva() e de pedras().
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
    im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    # massa de base: pinceladas largas, quase do mesmo tom
    for _ in range(1500):
        x, y = rng.uniform(0, T, 2)
        q = mix(fundo, luz, float(np.clip(.38 + .16 * g1[int(y), int(x)] + rng.normal(0, .10), 0, 1)))
        folha(dr, x, y, -1.57 + rng.normal(0, .5), rng.uniform(50, 95), rng.uniform(16, 30), q, 70, rng.normal(0, .3))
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
        for k in range(7):      # pé escuro que assenta a touceira
            a = k * .9
            poligono(dr, [(x + math.cos(a + d) * 17 * f, y + 2 + math.sin(a + d) * 8 * f) for d in (0, 1.2, 2.4, 3.6, 4.8)], sombra, 26)
        for i in range(n):
            k = (i + .5) / n * 2 - 1
            comp = rng.uniform(30, 48) * f * (1 - .25 * abs(k))
            ang, dobra = -1.57 + k * .85 + rng.normal(0, .08), k * .55
            bx = x + k * 11 * f
            folha(dr, bx, y, ang, comp, 11 * f, mix(sombra, meio, .55 + tom), 235, dobra)
            folha(dr, bx + math.cos(ang) * comp * .3, y + math.sin(ang) * comp * .3, ang + dobra * .3, comp * .68, 7 * f,
                  mix(luz, ponta, float(np.clip(.35 - .5 * k + tom * 3, 0, 1))), 225, dobra * .7)
    c = np.asarray(im).astype(np.float32) / 255
    return .3 * gaussian_filter(c, (1.4, 1.4, 0), mode="wrap") + .7 * c


def pedras():
    terra, terra2, junta = cor("8b7a5c"), cor("9c8a68"), cor("66583f")
    # diagrama com pesos: pedra grande empurra a pequena, então os tamanhos variam de verdade
    raios = np.concatenate([rng.uniform(88, 112, 13), rng.uniform(52, 72, 26), rng.uniform(24, 38, 50)])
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
    x, y = x + 9 * ruido(30) + 3 * ruido(9), y + 9 * ruido(30) + 3 * ruido(9)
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
    base = mix(base, cor("d6cbae"), np.clip(lado * forca, 0, .50))
    base = mix(base, cor("766c58"), np.clip(-lado * forca, 0, .55))
    seg = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(seg, "RGBA")
    px = np.asarray(seg).astype(np.float32) / 255
    for _ in range(900):                 # poucas pinceladas largas, no sentido da luz
        a, b = rng.integers(0, T, 2)
        if dist[b, a] < 12:
            continue
        folha(dr, a, b, -.75 + rng.normal(0, .3), rng.uniform(22, 48), rng.uniform(8, 15), px[b, a] * (1 + rng.normal(0, .045)), 120)
    px = np.asarray(seg).astype(np.float32) / 255
    c = mix(c, px, passo(0, 2.2, dist))
    im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
    for _ in range(150):                 # seixo solto só na terra
        a, b = rng.integers(0, T, 2)
        if longe[b, a] < 7:
            continue
        r = rng.uniform(3, 7)
        forma = [(a + math.cos(t) * r * rng.uniform(.85, 1.1), b + math.sin(t) * r * .8) for t in np.arange(0, 6.2, .8)]
        poligono(dr, [(p + 1.5, q + 2.5) for p, q in forma], junta, 150); poligono(dr, forma, cor("b3a88c"))
    return np.asarray(im).astype(np.float32) / 255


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


def salva(nome, a):
    Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(f"{S}/{nome}")


if __name__ == "__main__":
    salva("piso_jardim.png", relva())
    salva("piso_caminho.png", pedras())
    atlas = np.asarray(Image.open(R + "/assets/arena3d/biomas/atlas_props.png").convert("L")).copy()
    atlas[:512, 512:] = quadro_folha()
    Image.fromarray(atlas).save(S + "/atlas_props.png")
