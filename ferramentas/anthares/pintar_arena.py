# Pinta o chão da arena do Duelo Real: a pedra entalhada da praça do mapa (ferramentas/mapa/pintar_selo.py), escura,
# com a estrela vermelha de dezesseis pontas e dois aros de bronze.
#   assets/anthares/duelo/pedra.webp   2048 x 2048, vista de cima. O alfa não é transparência: 1 - brasa nas juntas.
# Uso: python3 ferramentas/anthares/pintar_arena.py
# ONDE MUDAR: raios das fiadas em FIADAS, tamanho da estrela em RAIOS, cores em TOM.
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, distance_transform_edt, label
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../mapa"))
import pintar_chao as chao
from pintar_chao import cor, passo, mix, folha

N = 2048
S = chao.R + "/assets/anthares/duelo"
rng = np.random.default_rng(14)
chao.rng = rng
chao.T = N

# (raio de dentro, raio de fora, número de pedras); 1.0 = beira da imagem
FIADAS = [(.0, .118, 1), (.158, .30, 10), (.30, .45, 13), (.45, .60, 18), (.60, .765, 22), (.812, 1.05, 27)]
RAIOS = [(.172, .755, .056), (.172, .44, .036)]
TOM = {"pedra": ("5f5562", "857988"), "miolo": ("8f3a30", "a84a38"), "sol": ("8c2f28", "bb4a34"), "beira": ("4c4452", "6d6271")}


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
    tipo += [("miolo" if n == 0 else "beira" if n >= 5 else "pedra")] * qtd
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
some = np.zeros(len(tipo), bool); some[0] = True
junta = 4.6 + 1.5 * np.clip(ruido(90), -1, 1.6)
m = gaussian_filter(((borda > junta) & ~some[k]).astype(np.float32), 4) > .52
partes, _ = label(m)                          # lasca fina demais para ser pedra vira terra
m &= np.bincount(partes.ravel())[partes] > 1500
dist, fora = [distance_transform_edt(q).astype(np.float32) for q in (m, ~m)]

# ---- fundo das juntas: terra, com musgo perto da beira
c = mix(cor("2b2230"), cor("3a2d3a"), passo(-1, 1, ruido(30)))
c = mix(c, cor("1a141f"), np.exp(-fora / 8) * .7)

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
sulco = np.abs(r - .083) * N / 2
b = (a + math.pi / 12) % (math.tau / 12) - math.pi / 24
traco = np.maximum(np.abs(b) * r, np.abs(r - .099) - .008) * N / 2
sulco = np.minimum(sulco, np.where(r < .12, traco + 1, 99))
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
for raio, meia in ((.138, .0125), (.788, .0145)):
    aro = (meia - np.abs(r - raio)) * N / 2
    gasto = ruido(26) + .4 * ruido(8)
    bronze = mix(cor("9a6a30"), cor("d29c4c"), passo(-1.2, 1.2, gasto))
    redondo = -(x * .6 + y * .8) / np.maximum(r, .01) * np.sign(r - raio)
    bronze = np.clip(bronze * (1 + .38 * redondo * passo(9, 1, aro))[..., None], 0, 1)
    c = mix(c, cor("1c1520"), np.exp(-np.maximum(-aro, 0) / 5) * .8)
    c = mix(c, bronze, passo(-.5, 1.8, aro))
    if raio < .5: brasa_fora = aro
    else: brasa_fora = np.maximum(brasa_fora, aro)

# ---- junta funda e a brasa dentro dela
c = c * (1 - .45 * np.exp(-((dist - 1) / 2.5) ** 2) * (dist > 0))[..., None]
quente = passo(.35, 1.25, ruido(120) + .25 * ruido(30))
brasa = np.exp(-np.maximum(dist, 0) / 5) * np.clip(fora / 3, 0, 1) * quente
brasa = np.maximum(brasa, .5 * np.exp(-dist / 9) * quente * (dist > 0)) * passo(1, -4, brasa_fora)
saida = np.dstack([np.clip(chao.aviva(c, 1.0, .6), 0, 1), 1 - .9 * np.clip(brasa, 0, 1)])
Image.fromarray((saida * 255 + .5).astype(np.uint8), "RGBA").save(S + "/pedra.webp", quality=94, exact=True)
