"""Fênix e pena solta da skin Arauto da Fênix (assets/solenne/fenix_ult.png e pena.png), desenhada pena por pena.
Vista de cima, voando para +x: a cauda sai da boca da arma (0, 0), as asas abrem até os lados do cone de 70 graus e o bico
chega perto do arco. Vermelho = tom (0 fundo, 0,5 cor, 1 núcleo), verde = quanto a luz nasce ali, alfa = silhueta.
A cor de verdade vem do shader (shaders/solenne_fenix.gdshader). Uso: python ferramentas/solenne/fenix_ult.py"""
import os
import numpy as np
from PIL import Image, ImageDraw

LADO, MEIA = 1024, .60                                      # textura quadrada; y vai de -MEIA a MEIA
S = 3
tela = Image.new("RGBA", (LADO * S, LADO * S), (0, 0, 0, 0))
d = ImageDraw.Draw(tela)
px = lambda p: (p[0] * LADO * S, (p[1] / (2 * MEIA) + .5) * LADO * S)
tinta = lambda t, luz=0.0: (int(255 * np.clip(t, 0, 1)), int(255 * np.clip(luz, 0, 1)), 0, 255)


def poli(pts, t, luz=0.0):
    d.polygon([px(p) for p in pts], fill=tinta(t, luz))


def pena(a, b, larg, t0, t1, curva=0.0, cheia=.55):
    """da raiz a até a ponta b: contorno escuro, duas metades em tons diferentes, facetas até a ponta e raque clara."""
    a, b = np.array(a, float), np.array(b, float)
    n = np.array([-(b - a)[1], (b - a)[0]])
    q = np.linspace(0, 1, 15)
    eixo = a + (b - a) * q[:, None] + n * (curva * np.sin(np.pi * q * .5) ** 2 * 1.0)[:, None] * q[:, None]
    tg = np.gradient(eixo, axis=0)
    nn = np.stack([-tg[:, 1], tg[:, 0]], 1) / np.linalg.norm(tg, axis=1)[:, None]
    w = larg * np.interp(q, (0, .15, cheia, .85, 1), (.35, .75, 1, .62, 0))
    e, r = eixo + nn * w[:, None], eixo - nn * w[:, None]
    fora = .0045
    poli(list(eixo + nn * (w + fora)[:, None]) + list((eixo - nn * (w + fora)[:, None])[::-1]) , .04)
    for i in range(14):
        t = t0 + (t1 - t0) * round(q[i + 1] * 5) / 5         # tons em degraus
        poli([eixo[i], eixo[i + 1], e[i + 1], e[i]], t + .07, max(0, t - .5))
        poli([eixo[i], eixo[i + 1], r[i + 1], r[i]], t - .09, max(0, t - .6))
    d.line([px(p) for p in eixo[:13]], fill=tinta(min(1, t1 + .15), .6), width=int(1.6 * S))


def curva(P, n):
    """passa pelos pontos (Catmull-Rom)"""
    P = np.array(P, float)
    P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    for u in np.linspace(0, len(P) - 3 - 1e-6, n):
        i, f = int(u), u % 1
        a, b, c, e = P[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - e) * f * f + (3 * b - a - 3 * c + e) * f ** 3))
    return np.array(out)


# cauda: fitas compridas que nascem na arma
for y, x, l, k in ((.075, .16, .020, .16), (.045, .10, .020, .10), (.105, .27, .019, .18), (0, .045, .024, 0)):
    for s in ((-1, 1) if y else (1,)):
        pena((.50, .012 * s), (x, y * s), l, .22, .72, -k * s, .72)

for s in (-1, 1):
    m = np.array((1, s))
    asa = curva([(.545, .030), (.690, .110), (.800, .215), (.846, .330), (.785, .478)], 61)
    # três fiadas: remiges compridas, cobertura do meio e penas pequenas do ombro
    for n, i0, i1, comp, larg, t0, t1 in ((13, 6, 60, (.17, .27, .35, .33), .0200, .16, .66), (12, 5, 54, (.10, .14, .17, .13), .0175, .34, .80), (11, 4, 50, (.05, .07, .08, .06), .0150, .56, .98)):
        for j in range(n):
            u = j / (n - 1)
            a = asa[int(i0 + (i1 - i0) * u)]
            g = np.radians(np.interp(u, (0, .35, .7, 1), (174, 172, 190, 211)))       # para trás; na ponta segue o lado do cone
            c = np.interp(u, (0, .4, .75, 1), comp)
            b = a + np.array((np.cos(g), np.sin(g))) * c
            pena(a * m, b * m, larg, t0, t1, -.10 * s)
    fio = [np.array(p) * m for p in asa]
    d.line([px(p) for p in fio], fill=tinta(.05), width=int(15 * S), joint="curve")
    d.line([px(p) for p in fio], fill=tinta(.80, .5), width=int(10 * S), joint="curve")
    d.line([px(p + np.array((.003, 0))) for p in fio], fill=tinta(1, 1), width=int(4 * S), joint="curve")

# corpo e pescoço em escamas de pena
for x, w, t in ((.46, .040, .30), (.51, .050, .42), (.56, .050, .52), (.61, .042, .60), (.66, .034, .68), (.71, .028, .76), (.755, .026, .84)):
    for y in (-.62, .62, 0):
        pena((x + .055, y * w * .5), (x - .035, y * w * 1.25), w * .55, t + .10, t - .08, 0, .5)
# crista e cabeça
for y, c in ((.050, .105), (.030, .125), (.010, .135)):
    for s in (-1, 1):
        pena((.830, .008 * s), (.830 - c, y * s * 1.25), .0085, .60, 1.0, -.16 * s)
cab = [(.900, 0), (.880, .019), (.850, .027), (.818, .021), (.795, 0)]
poli([(x + (.004 if x > .85 else -.004), y * 1.18) for x, y in cab] + [(x, -y * 1.18) for x, y in cab[::-1]], .04)
poli(cab, .92, .6)
poli([(x, -y) for x, y in cab], .74, .4)
poli([(.945, 0), (.900, .012), (.884, .014), (.884, -.014), (.900, -.012)], .04)
poli([(.940, 0), (.900, .009), (.886, .010), (.886, 0)], 1.0, 1)
poli([(.940, 0), (.900, -.009), (.886, -.010), (.886, 0)], .82, .7)
for s in (-1, 1):
    poli([(.878, .010 * s), (.862, .018 * s), (.856, .010 * s)], .02)

a = np.asarray(tela).astype(np.float32)
al = a[..., 3:] / 255
a[..., :3] *= al
red = lambda v: v.reshape(LADO, S, LADO, S, -1).mean((1, 3))
al, c = red(al), red(a[..., :3])
sai = np.dstack([c / np.maximum(al, 1e-3), al * 255]).clip(0, 255).astype(np.uint8)
arq = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/solenne/fenix_ult.png")
Image.fromarray(sai, "RGBA").save(arq, optimize=True)
print(os.path.getsize(arq) // 1024, "KB")

# uma pena solta, em cinza claro (o tom vira cor no efeito): rastro do Shift, impacto dos tiros e morte
S, N = 4, 128
solta = Image.new("RGBA", (N * S, N * S), (0, 0, 0, 0))
p = ImageDraw.Draw(solta)
q = np.linspace(0, 1, 45)
eixo = np.stack([.36 + .30 * q ** 1.8, .97 - .82 * q], 1)                    # curva como pena de cauda
tg = np.gradient(eixo, axis=0)
tg /= np.linalg.norm(tg, axis=1)[:, None]
w = .235 * np.interp(q, (0, .16, .20, .50, .78, .92, 1), (0, 0, .45, .85, 1, .62, .05))
for fora, tons in ((.012, None), (0, 1)):                                 # contorno escuro e depois as barbas, uma a uma
    for i in range(7, 44):
        for lado in (-1, 1):
            if i in (15, 16, 17, 28, 29) and lado > 0 or i in (21, 22, 34, 35, 36) and lado < 0:
                continue                                                  # falhas: é o que separa pena de folha
            n = np.array((-tg[i, 1], tg[i, 0])) * lado
            ponta = eixo[i] + n * (w[i] + fora) + tg[i] * (.10 + fora)
            t = .48 if tons is None else (.70 if lado > 0 else .56) + (.14 if i % 4 == 0 and lado > 0 else 0)
            largo = tg[i] * (.021 + fora)
            p.polygon([tuple(v * N * S) for v in (eixo[i] - largo, eixo[i] + largo, ponta + largo * .4, ponta - largo * .4)], fill=(int(255 * t),) * 3 + (255,))
p.line([tuple(v * N * S) for v in eixo], fill=(255, 255, 255, 255), width=int(2.6 * S))
arq = os.path.join(os.path.dirname(arq), "pena.png")
solta.resize((N, N), Image.LANCZOS).save(arq, optimize=True)
