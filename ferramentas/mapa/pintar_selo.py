# Pinta o selo do centro da arena: um sol de pedra ocre embutido numa praça redonda de pedra antiga.
#   assets/arena3d/biomas/selo_centro.png   2048 x 2048, vista de cima, transparente fora da última fiada
# Uso: python3 ferramentas/mapa/pintar_selo.py [pasta de saída]
# ONDE MUDAR: raios das fiadas em FIADAS, tamanho do sol em RAIOS, cores em TOM.
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, distance_transform_edt, label
import pintar_chao as chao
from pintar_chao import cor, passo, mix, folha

N = 2048
S = sys.argv[1] if len(sys.argv) > 1 else chao.R + "/assets/arena3d/biomas"
rng = np.random.default_rng(77)
chao.rng = rng
chao.T = N

# (raio de dentro, raio de fora, número de pedras); 1.0 = beira da imagem
FIADAS = [(.0, .215, 1), (.262, .40, 11), (.40, .565, 13), (.565, .72, 19), (.72, .80, 30), (.80, .955, 21)]
RAIOS = [(.285, .70, .062), (.285, .53, .040)]      # sol: raio comprido e curto (começo, ponta, meia largura)
TOM = {"pedra": ("9d9482", "bdb299"), "miolo": ("aa9f88", "c4b89c"), "sol": ("8a5c3c", "b07e50"), "beira": ("857b6a", "a1967f")}


def ruido(s):
    k = max(1, int(s // 6))
    r = gaussian_filter(rng.standard_normal((N // k + 1, N // k + 1)).astype(np.float32), s / k)
    r = np.kron(r, np.ones((k, k), np.float32))[:N, :N] if k == 1 else np.asarray(Image.fromarray(r).resize((N, N), Image.BICUBIC))
    return (r - r.mean()) / r.std()


y, x = (np.mgrid[0:N, 0:N].astype(np.float32) + .5) / N * 2 - 1
torto, torto2 = ruido(40), ruido(40)
tx, ty = x + .0045 * torto + .0016 * ruido(11), y + .0045 * torto2 + .0016 * ruido(11)
r, a = np.hypot(tx, ty), np.arctan2(ty, tx) % math.tau

# ---- desenho: número da pedra e distância até a junta, em px
k = np.zeros((N, N), int)
borda = np.full((N, N), -99., np.float32)
tipo = ["pedra"]
for n, (r0, r1, qtd) in enumerate(FIADAS):
    faixa = (r >= r0) & (r < r1)
    d = np.minimum(r - r0 if r0 else 9, r1 - r)
    larg = rng.uniform(.62, 1.45, qtd); fim = np.cumsum(larg) / larg.sum() * math.tau
    ini = rng.uniform(0, math.tau)
    b = (a - ini) % math.tau
    i = np.minimum(np.searchsorted(fim, b), qtd - 1)
    if qtd > 1:
        com = np.concatenate([[0], fim])[i]
        d = np.minimum(d, np.minimum(b - com, fim[i] - b) * r)
    k = np.where(faixa, len(tipo) + i, k)
    borda = np.where(faixa, d * N / 2, borda)
    tipo += [("miolo" if n == 0 else "beira" if n >= 4 else "pedra")] * qtd
for j in range(16):
    r0, r1, w = RAIOS[j % 2]
    g = -math.pi / 2 + j * math.tau / 16
    ao_longo, ao_lado = tx * math.cos(g) + ty * math.sin(g), np.abs(-tx * math.sin(g) + ty * math.cos(g))
    t = (ao_longo - r0) / (r1 - r0)
    meia = w * np.where(t < .16, .55 + t / .16 * .45, 1 - (t - .16) / .84)      # losango comprido
    d = np.minimum(meia - ao_lado, ao_longo - r0) * N / 2
    dentro = (d > 0) & (t < 1)
    # o raio comprido é feito de duas pedras
    corte = np.abs(t - .47) * (r1 - r0) * N / 2 if j % 2 == 0 else 99
    k = np.where(dentro, len(tipo) + (np.where(t > .47, 1, 0) if j % 2 == 0 else 0), k)
    borda = np.where(dentro, np.minimum(d, corte), np.where(ao_longo > 0, np.minimum(borda, -d), borda))
    tipo += ["sol", "sol"]
# ---- pedras que faltam na beira: a praça se desfaz no chão em volta
beira = [i for i, t in enumerate(tipo) if t == "beira"]
some = np.zeros(len(tipo), bool); some[rng.choice(beira[30:], 3, replace=False)] = True; some[0] = True
junta = 4.6 + 1.5 * np.clip(ruido(90), -1, 1.6)
m = gaussian_filter(((borda > junta) & ~some[k]).astype(np.float32), 4) > .52
partes, _ = label(m)                          # lasca fina demais para ser pedra vira terra
m &= np.bincount(partes.ravel())[partes] > 1500
dist, fora = [distance_transform_edt(q).astype(np.float32) for q in (m, ~m)]

# ---- fundo das juntas: terra, com musgo perto da beira
c = mix(cor("7d6d50"), cor("8f7e5e"), passo(-1, 1, ruido(30)))
c = mix(c, cor("6e7a45"), passo(.2, .9, ruido(70) + 2.2 * (r - .72)) * .8)
c = mix(c, cor("51462f"), np.exp(-fora / 8) * .7)

# ---- pedra: um tom por peça, plano tombado, quina clara do lado do sol
par = np.array([[cor(h) for h in TOM[t]] for t in tipo])
tom, giro = rng.uniform(0, 1, len(tipo))[k], rng.uniform(0, math.tau, len(tipo))[k]
f = np.clip(.12 + .66 * tom + .10 * ruido(36), 0, 1)[..., None]
p = par[k, 0] * (1 - f) + par[k, 1] * f
cx = np.bincount(k.ravel(), x.ravel(), len(tipo)) / np.maximum(1, np.bincount(k.ravel(), minlength=len(tipo)))
cy = np.bincount(k.ravel(), y.ravel(), len(tipo)) / np.maximum(1, np.bincount(k.ravel(), minlength=len(tipo)))
p = p * (1 + .07 * np.clip(((x - cx[k]) * np.cos(giro) + (y - cy[k]) * np.sin(giro)) * 9, -1, 1))[..., None]
p = mix(p, p * .86, passo(.5, 1.3, ruido(54)) * .8)                       # pátina larga
alto = gaussian_filter(np.minimum(dist, 15), 2.0)
gy, gx = np.gradient(alto)
lado = (gx * .6 + gy * .8) * np.exp(-np.maximum(dist - 5, 0) / 6) * (.5 + .5 * passo(-.8, .8, ruido(30)))
p = mix(p, np.minimum(1, p * 1.32 + .03), np.clip(lado, 0, .60)); p = mix(p, p * .56, np.clip(-lado, 0, .62))

# ---- entalhe no miolo: um anel e doze traços curtos, só relevo, sem brilho
sulco = np.abs(r - .150) * N / 2
b = (a + math.pi / 12) % (math.tau / 12) - math.pi / 24
traco = np.maximum(np.abs(b) * r, np.abs(r - .180) - .013) * N / 2
sulco = np.minimum(sulco, np.where(r < .22, traco + 1, 99))
fundo = np.exp(-(sulco / 4.2) ** 2)
sy, sx = np.gradient(gaussian_filter(fundo, 1.2))
p = mix(p, p * .55, fundo * .8)
p = np.clip(p * (1 + np.clip((sx * .6 + sy * .8) * -2.2, -.3, .35))[..., None], 0, 1)

im = Image.fromarray((np.clip(p, 0, 1) * 255).astype(np.uint8)); dr = ImageDraw.Draw(im, "RGBA")
for _ in range(2600):                                                     # pinceladas do tom do lugar
    i, j = rng.integers(0, N, 2)
    if dist[j, i] > 12:
        folha(dr, i, j, -.75 + rng.normal(0, .35), rng.uniform(24, 56), rng.uniform(8, 17), p[j, i] * (1 + rng.normal(0, .045)), 115, rng.normal(0, .3))
p = np.asarray(im).astype(np.float32) / 255
c = mix(c, p, passo(0, 2.2, dist))

# ---- aro de bronze gasto entre o miolo e o sol: fosco, com falhas e sombra dos dois lados
aro = (.0155 - np.abs(r - .2385)) * N / 2
gasto = ruido(26) + .4 * ruido(8)
bronze = mix(cor("8a5f31"), cor("bd8a47"), passo(-1.2, 1.2, gasto))
bronze = mix(bronze, cor("6f7a5c"), passo(1.0, 1.8, ruido(22)) * .7)      # zinabre
redondo = -(x * .6 + y * .8) / np.maximum(r, .01) * np.sign(r - .2385)
bronze = np.clip(bronze * (1 + .38 * redondo * passo(9, 1, aro))[..., None], 0, 1)
c = mix(c, cor("4a3c28"), np.exp(-np.maximum(-aro, 0) / 5) * .75 * (np.abs(r - .2385) < .06))
c = mix(c, bronze, passo(-.5, 1.8, aro))

# ---- transparência: some a terra depois da última pedra, sem círculo perfeito
alfa = np.maximum(passo(16, 3, fora), passo(.806, .800, r))
c = c * (1 - .45 * np.exp(-((dist - 1) / 2.5) ** 2) * (dist > 0))[..., None]       # junta funda
saida = np.dstack([np.clip(chao.aviva(c, 1.0, .6), 0, 1), alfa])
Image.fromarray((saida * 255 + .5).astype(np.uint8), "RGBA").save(S + "/selo_centro.png")
