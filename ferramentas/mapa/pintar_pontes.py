# Pinta a madeira entalhada das pontes da Disputa das Runas.
#   assets/arena3d/runas/ponte_entalhada.png   1024 x 1024, uma folha só com todas as peças da ponte
# Uso: python3 ferramentas/mapa/pintar_pontes.py [arquivo de saída]
# O entalhe nasce de uma altura desenhada aqui. Dela saem a sombra dentro do corte e a quina clara em volta, já
# na cor: o jogo só lê a imagem, sem relevo calculado na placa de vídeo.
# ONDE MUDAR: cores em MADEIRA, OURO, FERRO; o lugar de cada peça na folha em LUGAR, que é o mesmo de
# arena3d/ponte_runas.gd (mudou aqui, mude lá).
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter

R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SAIDA = sys.argv[1] if len(sys.argv) > 1 else R + "/assets/arena3d/runas/ponte_entalhada.png"
N, S = 1024, 2                       # tamanho final e quantas vezes maior é pintado
LUGAR = {                            # x, y, largura, altura (px)
    "tabuas": (0, 0, 1024, 512),     # 8 fileiras de 64 px, duas tábuas por fileira
    "tranca": (0, 512, 1024, 128),   # viga da beira: trança entalhada
    "runas": (0, 640, 1024, 128),    # travessa: runas entre losangos
    "poste": (0, 768, 128, 256),     # face do poste
    "topo": (128, 768, 128, 128),    # chapéu do poste, visto de cima
    "ferro": (128, 896, 128, 128),   # cinta de ferro com cravos
    "lisa": (256, 768, 512, 256),    # madeira sem entalhe: corrimão e laterais
}
MADEIRA = ["261c16", "46352a", "6b533d", "967a58"]
CORTE, OURO, FERRO = "150e09", "c99a48", ["26262b", "55555c", "8d8a86"]
rng = np.random.default_rng(2412)
M = N * S
cor = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
passo = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
rampa = lambda t, tons: np.stack([np.interp(t, np.linspace(0, 1, len(tons)), [cor(c)[k] for c in tons]) for k in range(3)], -1).astype(np.float32)


def recorte(nome):
    x, y, l, a = (v * S for v in LUGAR[nome])
    return np.s_[y:y + a, x:x + l]


def fibra(a, l, semente, tom):
    """veio da madeira ao longo do comprimento: ondas largas, poucas linhas fundas e um nó de vez em quando"""
    r = np.random.default_rng(semente)
    y, x = np.mgrid[0:a, 0:l].astype(np.float32)
    onda = gaussian_filter(r.standard_normal((a, l)).astype(np.float32), (10 * S, 70 * S), mode="wrap")
    onda /= onda.std() + 1e-6
    v = y / (a / 5.0) + onda * .55
    for _ in range(int(r.integers(0, 2)) if l < 1100 * S else 3):
        nx, ny = r.uniform(.15, .85) * l, r.uniform(.3, .7) * a
        d = np.hypot((x - nx) / (26 * S), (y - ny) / (11 * S))
        v += 1.5 * np.exp(-d * d) * np.sign(ny - a / 2 + .1)
    linha = np.abs((v % 1) - .5) * 2
    fino = gaussian_filter(r.standard_normal((a, l)).astype(np.float32), (.9 * S, 28 * S), mode="wrap")
    fino /= fino.std() + 1e-6
    t = tom + .10 * onda + .05 * fino - .24 * passo(.80, 1.0, linha)
    return t


def linhas(a, l, tracos, grosso, fecho=True):
    """altura 0..1 de riscos grossos com ponta redonda; tracos = listas de pontos em px finais"""
    im = Image.new("L", (l, a), 0)
    d = ImageDraw.Draw(im)
    g = grosso * S
    for t in tracos:
        p = [(x * S, y * S) for x, y in t]
        d.line(p, 255, int(g), joint="curve")
        for x, y in p:
            d.ellipse((x - g / 2, y - g / 2, x + g / 2, y + g / 2), fill=255)
    return np.asarray(im, np.float32) / 255


def entalhar(t, alto, fundo_ouro=None, forca=1.0):
    """alto: 1 = madeira que ficou, 0 = cortada. Devolve a cor com sombra no corte e fio claro na quina."""
    h = gaussian_filter(alto, 1.2 * S)
    vale = gaussian_filter(alto, 5 * S)
    c = rampa(np.clip(t, 0, 1), MADEIRA)
    corte = (1 - h)[..., None] * forca
    base = c * .34 + cor(CORTE) * .45
    if fundo_ouro is not None:
        base = base * (1 - fundo_ouro[..., None]) + (cor(OURO) * (.55 + .5 * t[..., None])) * fundo_ouro[..., None]
    c = c * (1 - corte) + base * corte
    fio = np.clip(h - vale, 0, 1) * h
    c += fio[..., None] * np.array([.80, .64, .43], np.float32) * forca
    sombra = np.clip(vale - h, 0, 1) * (1 - h)
    return c * (1 - .55 * sombra[..., None] * forca)


def moldura(a, l, m, g):
    """dois frisos retos junto das beiras de cima e de baixo"""
    alto = np.ones((a, l), np.float32)
    for y in (m, a // S - m - g):
        alto[y * S:(y + g) * S] = 0
    return alto


def tabuas():
    out = np.zeros((512 * S, M, 3), np.float32)
    for j in range(8):
        for i in range(2):
            a, l = 64 * S, 512 * S
            r = np.random.default_rng(100 + j * 2 + i)
            t = fibra(a, l, 200 + j * 2 + i, r.uniform(.44, .66))
            alto = np.ones((a, l), np.float32)
            # rachaduras que entram pela ponta e lascas gastas na beira
            for _ in range(int(r.integers(1, 3))):
                y0, comp, lado = r.uniform(12, 52), r.uniform(50, 150), r.random() < .5
                p = [(k * comp / 6, y0 + r.uniform(-2.2, 2.2)) for k in range(7)]
                alto -= linhas(a, l, [[(512 - x if lado else x, y) for x, y in p]], 2.4) * .8
            c = entalhar(t, np.clip(alto, 0, 1), forca=.9)
            y, x = np.mgrid[0:a, 0:l].astype(np.float32) / S
            borda = np.minimum(np.minimum(y, 63.5 - y), np.minimum(x, 511.5 - x) * .8)
            c *= (.62 + .38 * passo(0, 7, borda))[..., None]
            c += (passo(4, 7, borda) * (1 - passo(7, 12, borda)))[..., None] * np.array([.11, .09, .06], np.float32)
            for cx in (15, 497):                      # cravos de ferro nas duas pontas
                for cy in (17, 47):
                    d = np.hypot(x - cx, y - cy)
                    c *= (1 - .55 * (1 - passo(4, 9, d)))[..., None]
                    k = 1 - passo(4.2, 5.4, d)
                    c = c * (1 - k[..., None]) + rampa(np.clip(.75 - ((x - cx) + (y - cy)) * .07, 0, 1), FERRO) * k[..., None]
            out[j * a:(j + 1) * a, i * l:(i + 1) * l] = c
    return out


def tranca():
    """três fitas trançadas, cada uma passando por cima e por baixo das outras"""
    a, l = 128 * S, M
    y, x = np.mgrid[0:a, 0:l].astype(np.float32) / S
    t = fibra(a, l, 31, .60)
    P, A = 256.0, 27.0
    alto, dono = np.zeros((a, l), np.float32), np.full((a, l), -9.0, np.float32)
    for k in range(3):
        f = math.tau * (x / P + k / 3)
        cy = 64 + A * np.sin(f)
        inc = np.sqrt(1 + (A * math.tau / P * np.cos(f)) ** 2)
        d = np.abs(y - cy) / inc
        z = np.sin(2 * f)                              # quem está por cima troca a cada cruzamento
        dentro, volta = d < 9.5, d < 13.5
        vence = z > dono
        alto = np.where(volta & vence, np.where(dentro, 1.0 - .5 * (np.abs(d) < 1.6), 0), alto)
        dono = np.where(volta & vence, z, dono)
    mold = moldura(a, l, 17, 4)
    fora = (y < 21) | (y > 107)
    alto = np.where(fora, mold, alto)
    ouro = ((~fora) & (np.abs(y - 64) < 46)).astype(np.float32) * .55
    return entalhar(t, alto, gaussian_filter(ouro, S))


RUNAS = [   # traços em uma caixa de 0 a 1 (x para o lado, y para baixo); sinais inventados para o jogo
    [[(.5, 0), (.95, .3), (.5, .6), (.05, .3), (.5, 0)], [(.5, .6), (.5, 1)]],
    [[(.05, 0), (.95, 0), (.05, 1), (.95, 1)], [(.3, .5), (.7, .5)]],
    [[(0, .3), (.5, 0), (1, .3)], [(0, .65), (.5, .35), (1, .65)], [(.5, .7), (.5, 1)]],
    [[(.1, 0), (.1, .7), (.5, 1), (.9, .7), (.9, 0)], [(.5, .1), (.5, .6)]],
    [[(0, 0), (.5, .45), (1, 0)], [(0, 1), (.5, .55), (1, 1)]],
    [[(.5, 0), (.95, .5), (.5, 1), (.05, .5), (.5, 0)], [(.5, .36), (.5, .64)]],
    [[(.05, 1), (.05, .3), (.5, 0), (.95, .3), (.95, 1)], [(.05, .62), (.95, .62)]],
    [[(.9, 0), (.1, .25), (.1, .75), (.9, 1)], [(.5, .5), (.9, .5)]],
]


def runas():
    a, l = 128 * S, M
    t = fibra(a, l, 47, .52)
    alto = moldura(a, l, 14, 5)
    sulco, ouro = [], []
    for i in range(8):
        cx = 64 + i * 128
        sulco += [[(cx - 21 + px * 42, 36 + py * 56) for px, py in tr] for tr in RUNAS[i]]
        ouro.append([(cx + 64, 46), (cx + 76, 64), (cx + 64, 82), (cx + 52, 64), (cx + 64, 46)])
    runa = linhas(a, l, sulco, 11)
    fio = linhas(a, l, sulco, 5)
    los = linhas(a, l, ouro + [[(x - M / S, y) for x, y in ouro[-1]]], 5)
    alto = alto * (1 - np.maximum(runa, los))
    return entalhar(t, alto, gaussian_filter(fio, .5 * S))


def poste():
    a, l = 256 * S, 128 * S
    t = fibra(l, a, 58, .58).T
    alto = np.ones((a, l), np.float32)
    # nó entalhado no meio, espiral em cima e escamas no pé
    esp = [[(64 + math.cos(k * .35) * (4 + k * 1.05), 66 + math.sin(k * .35) * (4 + k * 1.05)) for k in range(32)]]
    alto -= linhas(a, l, esp, 7)
    selo = [[(64, 124), (94, 153), (64, 182), (34, 153), (64, 124)], [(64, 143), (64, 163)]]
    alto -= linhas(a, l, selo, 11)
    alto -= linhas(a, l, [[(x, 206), (x + 16, 224), (x + 32, 206)] for x in (0, 32, 64, 96)] + [[(x, 226), (x + 16, 244), (x + 32, 226)] for x in (0, 32, 64, 96)], 5)
    alto -= linhas(a, l, [[(0, 16), (128, 16)], [(0, 112), (128, 112)], [(0, 194), (128, 194)]], 6)
    alto = np.clip(alto, 0, 1)
    y, x = np.mgrid[0:a, 0:l].astype(np.float32) / S
    c = entalhar(t, alto, gaussian_filter(linhas(a, l, selo, 5), .5 * S))
    b = np.minimum(x, 127.5 - x)
    return c * (.7 + .3 * passo(0, 9, b))[..., None] + (passo(3, 7, b) * (1 - passo(7, 13, b)))[..., None] * .07


def topo():
    a = 128 * S
    y, x = np.mgrid[0:a, 0:a].astype(np.float32) / S - 64
    t = fibra(a, a, 63, .66)
    r, an = np.hypot(x, y), np.arctan2(y, x)
    b = 64 - np.maximum(np.abs(x), np.abs(y))
    alto = np.ones((a, a), np.float32)
    alto[(b > 9) & (b < 14)] = 0
    alto[(r > 34) & (r < 40)] = 0
    alto[(r > 9) & (r < 31) & (np.abs(np.sin(an * 4)) * r < 5.5)] = 0
    ouro = (r < 9).astype(np.float32)
    alto[r < 9] = 0
    return entalhar(t, alto, gaussian_filter(ouro, S)) * (.7 + .3 * passo(0, 7, b))[..., None]


def ferro():
    a = 128 * S
    y, x = np.mgrid[0:a, 0:a].astype(np.float32) / S
    n = gaussian_filter(rng.standard_normal((a, a)).astype(np.float32), 5 * S, mode="wrap")
    c = rampa(np.clip(.42 + .12 * n / n.std(), 0, 1), FERRO)
    b = np.minimum(x, 127.5 - x)
    c = c * (.6 + .4 * passo(0, 14, b))[..., None] + (passo(8, 16, b) * (1 - passo(16, 28, b)))[..., None] * .16
    for cy in (32, 96):
        d = np.hypot(x - 64, y - cy)
        c *= (1 - .5 * (1 - passo(16, 28, d)))[..., None]
        k = (1 - passo(15, 18, d))[..., None]
        c = c * (1 - k) + rampa(np.clip(.8 - ((x - 64) + (y - cy)) * .025, 0, 1), FERRO) * k
    return c


if __name__ == "__main__":
    folha = np.zeros((M, M, 3), np.float32)
    for nome, f in (("tabuas", tabuas), ("tranca", tranca), ("runas", runas), ("poste", poste), ("topo", topo), ("ferro", ferro)):
        folha[recorte(nome)] = f()
    folha[recorte("lisa")] = rampa(np.clip(fibra(256 * S, 512 * S, 77, .50), 0, 1), MADEIRA)
    folha[768 * S:, 768 * S:] = folha[768 * S:, 512 * S:768 * S]     # sobra da folha: a mesma madeira, sem uso
    im = Image.fromarray((np.clip(folha, 0, 1) * 255).astype(np.uint8)).resize((N, N), Image.LANCZOS)
    im.save(SAIDA)
    print("gravei", SAIDA, os.path.getsize(SAIDA))
