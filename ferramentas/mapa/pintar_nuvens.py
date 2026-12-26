# Pinta o mar de nuvens que fica embaixo das Ilhas dos Ascendentes (mapa da Disputa das Runas).
#   assets/arena3d/runas/mar_nuvens.png   2048 x 2048, visto de cima, repete dos quatro lados sem emenda
# Uso: python3 ferramentas/mapa/pintar_nuvens.py [arquivo de saída]
# Cada nuvem é um monte de bolas empilhadas; o desenho vem da altura delas: fundo azul, sombra, meio-tom e
# um topo creme do lado do sol, chapados como o resto do jogo. O jogo só lê a imagem pronta.
# ONDE MUDAR: cores em TOM (da mais funda para a mais clara), quantidade em BANCOS.
import math, os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SAIDA = sys.argv[1] if len(sys.argv) > 1 else R + "/assets/arena3d/runas/mar_nuvens.png"
N = 2048
TOM = ["24416f", "35588a", "4f77a8", "7a9cc4", "aebfd6", "e3d9cc"]
BANCOS = [(18, 150, .0), (22, 108, .55), (24, 66, 1.0)]     # quantos, tamanho (px), camada (0 = funda)
SOL = np.array([-.52, -.52, .68])                           # do alto, da esquerda
rng = np.random.default_rng(1207)
cor = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255
passo = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def ruido(s):
    f = np.fft.fft2(rng.standard_normal((N, N)).astype(np.float32))
    k = np.fft.fftfreq(N)[:, None] ** 2 + np.fft.fftfreq(N)[None] ** 2
    r = np.fft.ifft2(f * np.exp(-2 * (math.pi * s) ** 2 * k)).real.astype(np.float32)
    return r / r.std()


borra = lambda a, s: gaussian_filter(a, s, mode="wrap")
torto = ruido(26) * 7 + ruido(9) * 1.2        # contorno de nuvem, não de bola de bilhar
alto = np.zeros((N, N), np.float32) - 400
funda = np.zeros((N, N), np.float32)


def bola(x, y, r, h, camada):
    m = int(r + 24)
    i = np.arange(int(y) - m, int(y) + m)
    j = np.arange(int(x) - m, int(x) + m)
    a, b = np.ix_(i % N, j % N)
    d = np.hypot(i[:, None] - y, j[None] - x) + torto[a, b]
    z = h + np.sqrt(np.maximum(r * r - d * d, 0)) * .95
    novo = (d < r) & (z > alto[a, b])
    alto[a, b] = np.where(novo, z, alto[a, b])
    funda[a, b] = np.where(novo, camada, funda[a, b])


for n, tam, camada in BANCOS:
    for _ in range(n):
        x, y, g = rng.uniform(0, N), rng.uniform(0, N), rng.normal(0, .30)
        comp = tam * rng.uniform(2.0, 3.6)
        for k in np.linspace(-1, 1, rng.integers(9, 15)):
            r = tam * (.36 + .72 * (1 - k * k)) * rng.uniform(.75, 1.15)
            px, py = x + k * comp * math.cos(g), y + k * comp * math.sin(g) + rng.normal(0, tam * .28)
            h = camada * 150 + (1 - abs(k)) * tam * .3
            bola(px, py, r, h, camada)
            for _ in range(4):          # cachos menores por cima
                a, q = rng.uniform(0, math.tau), rng.uniform(.3, .95)
                bola(px + math.cos(a) * r * q, py + math.sin(a) * r * q, r * rng.uniform(.24, .46), h + r * .62 * math.sqrt(1 - q * q * .8), camada)

ceu = alto < -300
z = np.where(ceu, -60, alto)
liso = borra(z, 5)
gy, gx = (np.roll(liso, -1, 0) - np.roll(liso, 1, 0)) / 2, (np.roll(liso, -1, 1) - np.roll(liso, 1, 1)) / 2
nz = 1 / np.sqrt(1 + (gx * .75) ** 2 + (gy * .75) ** 2)
luz = (-gx * .75 * SOL[0] - gy * .75 * SOL[1] + SOL[2]) * nz
# sombra de contato: perto de algo bem mais alto do lado do sol
sombra = np.clip((np.roll(borra(z, 14), (26, 26), (0, 1)) - z) / 90, 0, 1)
luz = luz - .55 * sombra

t = [cor(h) for h in TOM]
fundo = t[0] + (t[1] - t[0]) * passo(-.6, 1.3, ruido(70) + .3 * ruido(20))[..., None]
nuvem = t[2] + (t[3] - t[2]) * passo(.22, .36, luz)[..., None]
nuvem = nuvem + (t[4] - nuvem) * passo(.60, .68, luz)[..., None]
nuvem = nuvem + (t[5] - nuvem) * (passo(.84, .88, luz) * (.25 + .75 * funda))[..., None]
nuvem = nuvem + (fundo - nuvem) * ((1 - funda) * .62)[..., None]        # as de baixo somem no azul
cheio = borra((~ceu).astype(np.float32), 1.0)[..., None]
img = fundo * (1 - .25 * borra((~ceu).astype(np.float32), 26))[..., None] * (1 - cheio) + nuvem * cheio
img = img * (1 + .02 * ruido(2.2))[..., None]
os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
Image.fromarray((np.clip(img, 0, 1) * 255 + .5).astype(np.uint8)).save(SAIDA)
print("gravei", SAIDA)
