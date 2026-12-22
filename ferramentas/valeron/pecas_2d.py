"""Desenhos 2D do Valeron (assets/vfx/valeron/), no formato "desenho" da base (docs/EFEITOS_SKILL.md):
o cinza é o TOM (escuro = contorno, médio = cor do herói, claro = núcleo) e o jogo pinta com a paleta.
Cada PNG é uma tira 4 x 2 (8 quadros). Uso: python ferramentas/valeron/pecas_2d.py [nomes]
ATENÇÃO: o jogo usa as imagens do Codex (docs/PECAS_2D_CODEX.md). Este script grava o desenho antigo em _arquivo/."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

DEST = Path(__file__).resolve().parents[2] / "_arquivo/pecas_2d_script/valeron"
SS = 2


def tela(n):
    global X, Y, R, A
    e = (np.arange(n * SS, dtype=np.float32) + .5) / (n * SS) * 2 - 1
    X, Y = np.meshgrid(e, e)
    R, A = np.hypot(X, Y), np.arctan2(Y, X)


def tons(d, contorno=.022, nucleo=.075, b=.010):
    """d = distância até a borda (positivo dentro). Vira contorno, corpo e núcleo."""
    s = lambda lim: np.clip((d - lim) / b, 0, 1)
    return np.stack([.22 + .33 * s(contorno) + .45 * s(nucleo), s(0)], -1)


def por_cima(a, b):
    k = b[..., 1:]
    return np.concatenate([a[..., :1] * (1 - k) + b[..., :1] * k, np.maximum(a[..., 1:], k)], -1)


def salvar(nome, n, f):
    tela(n)
    folha = np.zeros((2 * n, 4 * n, 4), np.uint8)
    for i in range(8):
        q = f((i + .6) / 8.2).reshape(n, SS, n, SS, 2)
        a = q[..., 1].mean((1, 3))
        t = (q[..., 0] * q[..., 1]).mean((1, 3)) / np.maximum(a, 1e-4)
        y, x = i // 4 * n, i % 4 * n
        folha[y:y + n, x:x + n, :3] = (np.clip(t, 0, 1) * 255)[..., None].astype(np.uint8)
        folha[y:y + n, x:x + n, 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(folha).save(DEST / (nome + ".png"))


def linha(p, q, l0, l1):
    """distância a um traço que afina de l0 para l1"""
    p, q = np.array(p, float), np.array(q, float)
    e = q - p
    k = np.clip(((X - p[0]) * e[0] + (Y - p[1]) * e[1]) / max(1e-9, e @ e), 0, 1)
    return l0 + (l1 - l0) * k - np.hypot(X - p[0] - e[0] * k, Y - p[1] - e[1] * k)


def poligono(pts):
    pts = np.array(pts, float)
    d, dentro = np.full(X.shape, 9.0, np.float32), np.zeros(X.shape, bool)
    for a, b in zip(pts, np.roll(pts, -1, 0)):
        d = np.minimum(d, -linha(a, b, 0, 0))
        c = (a[1] <= Y) != (b[1] <= Y)
        dentro ^= c & (X < a[0] + (Y - a[1]) / (b[1] - a[1] + 1e-12) * (b[0] - a[0]))
    return np.where(dentro, d, -d)


def corte_fogo(t):
    """lâmina em arco com línguas de fogo atrás; varre de cima para baixo e queima até sumir"""
    cab = -1.10 + 2.20 * min(1, (t + .14) / .54) ** .9
    ini = -1.10 + 2.05 * max(0, (t - .26) / .74) ** 1.1
    p = np.clip((A - ini) / max(cab - ini, .05), 0, 1)          # 0 = rabo, 1 = fio
    lingua = np.zeros_like(A)
    for k, (f, amp) in enumerate(((13, .15), (21, .08))):
        s = (A * f / 2.2 + R * 2.6 + k * .37 + t * 1.6) % 1.0
        lingua += amp * np.maximum(0, 1 - np.abs(s - .35) / np.where(s < .35, .35, .65)) ** 1.4
    larg = .34 * np.sin(np.pi * p ** 1.8) * (1 - .55 * t)
    fora = .80 + lingua * (1 - p) ** .6 * min(1, t / .3) * (1 - .4 * t)
    dentro = .82 - larg - lingua * .5 * (1 - p)
    d = np.minimum(fora - R, R - dentro)
    d = np.where((A < ini) | (A > cab) | (larg < .004), -1, d)
    if t > .5:
        d = d - (t - .5) * .10 * (1 + np.sin(A * 31 + R * 40))
    return tons(d * .9)


def fenda(t):
    """cone de fendas que corre para a frente (+X) a partir do centro"""
    rng = np.random.default_rng(6)
    corre, some = min(1, t / .30), max(0, (t - .42) / .58)
    d = np.full(X.shape, -1, np.float32)
    for i in range(7):
        a = np.radians(-58 + 116 * i / 6 + rng.uniform(-4, 4))
        p, alcance, r = np.zeros(2) + (np.cos(a) * .05, np.sin(a) * .05), corre * rng.uniform(.80, .97), .05
        passos = 9
        for j in range(passos):
            r2 = r + .92 / passos
            if r >= alcance:
                break
            a2 = a + rng.uniform(-.13, .13) * min(1, .34 / r)          # longe do centro o mesmo ângulo desvia mais
            q = np.array([np.cos(a2), np.sin(a2)]) * min(r2, alcance)
            l = lambda u: (.021 * (1 - u) ** .6 + .0075) * (1 - some) ** .8 * (1.15 if i % 2 == 0 else .75)
            d = np.maximum(d, linha(p, q, l(r), l(r2)))
            if rng.random() < .55 and r > .2:                     # ramo lateral
                b = a2 + rng.choice([-1, 1]) * rng.uniform(.5, .9)
                d = np.maximum(d, linha(q, q + np.array([np.cos(b), np.sin(b)]) * .11, l(r2) * .7, .002))
            p, r = q, r2
    return tons(d, .0045, .0105, .003)


def coroa(t):
    """explosão vista de cima: coroa de línguas de fogo que abre, gira de leve e se solta em brasas"""
    rng = np.random.default_rng(4)
    ab = 1 - (1 - t) ** 2.6
    d = np.full(X.shape, -1, np.float32)
    n = 15
    for i in range(n):
        a = (i + rng.uniform(-.25, .25)) * 2 * np.pi / n
        comp = rng.uniform(.22, .42) * np.sin(np.pi * min(1, t * .85 + .12)) ** .8
        r0 = .10 + .52 * ab
        cur = .28 + .2 * t
        ant, la = None, .105 * (1 - t) ** .55
        for k in range(6):                                         # língua curva que afina
            u = k / 5
            r, b = r0 + comp * u, a + cur * u * u
            q = (np.cos(b) * r, np.sin(b) * r)
            if ant is not None:
                d = np.maximum(d, linha(ant, q, la * (1 - (k - 1) / 5) ** .8, la * (1 - u) ** .8))
            ant = q
        if t > .3:                                                  # brasa que se solta
            r = r0 + comp + .16 * (t - .3)
            d = np.maximum(d, .030 * (1 - t) ** .5 - np.hypot(X - np.cos(a + cur) * r, Y - np.sin(a + cur) * r))
    if t < .40:                                                     # clarão do meio
        d = np.maximum(d, .10 + .52 * ab - R)
        d = np.minimum(d, R - (.62 * max(0, (t - .10) / .30)))
    return tons(d * .9, .014, .045, .007)


def leao(t):
    """brasão do leão de frente: juba de fogo, rosto e olhos; aparece com um tranco e se abre em faíscas"""
    esc = 1.18 - .30 * np.exp(-t * 9) * np.cos(t * 26) if t < .55 else 1.18 + .25 * (t - .55)
    x, y = X * esc * 1.04, Y * esc * 1.04 + .04
    global R, A
    X0, Y0, R0, A0 = X, Y, R, A
    globals().update(X=x, Y=y, R=np.hypot(x, y), A=np.arctan2(y, x))
    s = np.abs(((A / (2 * np.pi) * 15 + .25 + .035 * np.sin(t * 20)) % 1) - .5) * 2
    alt = .80 + .16 * np.cos(A * 5 + .6)
    juba = (.52 + (alt - .46) * (1 - s) ** 1.35 - R) * .62
    img = tons(juba, .022, .20)
    ex = np.abs(X)
    G = [(0, -.42), (.20, -.38), (.30, -.50), (.42, -.40), (.36, -.22), (.40, .02), (.28, .22), (.20, .44), (0, .54)]
    face = poligono(G + [(-a, b) for a, b in G[-2:0:-1]])
    img = por_cima(img, tons(face, .024, .050))
    traco = np.full(X.shape, -1, np.float32)
    X1 = X
    globals().update(X=ex)
    olho = poligono([(.09, -.05), (.27, -.15), (.25, -.05), (.14, .00)])
    traco = np.maximum(traco, poligono([(.04, -.10), (.30, -.25), (.30, -.18), (.08, -.04)]))      # sobrancelha
    traco = np.maximum(traco, olho)
    traco = np.maximum(traco, poligono([(-.02, .14), (.11, .13), (.06, .22), (-.02, .26)]))          # focinho
    traco = np.maximum(traco, linha((0, .24), (0, .32), .013, .013))
    traco = np.maximum(traco, linha((0, .32), (.13, .37), .016, .006))
    traco = np.maximum(traco, linha((.10, .02), (.13, .16), .008, .012))
    globals().update(X=X1)
    k = np.clip(traco / .010, 0, 1)[..., None]
    img = por_cima(img, np.concatenate([np.full_like(k, .20), k], -1))
    if t > .55:                                                       # rasga em fios na saída
        u = (t - .55) / .45
        img[..., 1] *= np.clip((np.sin(A * 23) * .5 + .5 + .25 - u * 1.3) / .06, 0, 1)
    globals().update(X=X0, Y=Y0, R=R0, A=A0)
    return img


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for nome, n, f in (("corte_fogo", 384, corte_fogo), ("fenda", 512, fenda), ("coroa", 512, coroa), ("leao", 256, leao)):
        if len(sys.argv) < 2 or nome in sys.argv[1:]:
            salvar(nome, n, f)
    print("desenhos em", DEST)
