"""Desenhos 2D da Vorana: peças de efeito (assets/vfx/vorana/) e os tiros (assets/vfx/projeteis/vorana*.png).
Peças: o cinza é o TOM (escuro = contorno, médio = cor do herói, claro = núcleo) e o jogo pinta com a paleta
(docs/EFEITOS_SKILL.md, "desenho"). Tira 4 x 2 = 8 quadros. Tiros: tira 8 x 1, 4 de voo e 4 apagando, já em cores,
em chama pintada sem contorno de equipe (aliado ambar, inimigo vermelho profundo). Uso: python ferramentas/vorana/pecas_2d.py"""
import os
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage
RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / "ferramentas/valeron"))
import pecas_2d as base                                      # mesmas contas de traço do Valeron
from pecas_2d import tons, por_cima, linha, salvar


def chama(p, ang, comp, larg, curva, n=6):
    """uma língua de fogo: sai de p na direção ang, entorta e afina"""
    d, ant = np.full(base.X.shape, -1, np.float32), None
    for k in range(n):
        u = k / (n - 1)
        a = ang + curva * u
        q = (p[0] + np.cos(a) * comp * u, p[1] + np.sin(a) * comp * u)
        if ant is not None:
            d = np.maximum(d, linha(ant, q, larg * (1 - (k - 1) / (n - 1)) ** .75, larg * (1 - u) ** .75))
        ant = q
    return d


def aro(t):
    """aro de fogo visto de cima: anel que abre girando, com línguas para fora"""
    ab = 1 - (1 - t) ** 2.8
    r = .16 + .56 * ab
    esp = .105 * (1 - t) ** .7
    d = esp - np.abs(base.R - r)
    rng = np.random.default_rng(5)
    for i in range(14):
        a = i * 2 * np.pi / 14 + t * 1.5 + rng.uniform(-.1, .1)
        c = rng.uniform(.26, .42) * np.sin(np.pi * min(1, t * .8 + .2)) ** .7
        d = np.maximum(d, chama((np.cos(a) * r, np.sin(a) * r), a + 1.15, c, .115 * (1 - t) ** .6, -.7))
    if t > .45:                                              # o anel se parte em pedaços
        d = d - (t - .45) * .20 * (1 + np.sin(base.A * 7 + 2 + np.sin(base.A * 3)))
    return tons(d * .9, .013, .042, .007)


def piao(t):
    """dois braços de fogo em espiral saindo das mãos (ult)"""
    d = np.full(base.X.shape, -1, np.float32)
    vida = np.sin(np.pi * np.clip(t * .9 + .1, 0, 1)) ** .6
    for lado in (0, np.pi):
        ant = None
        for k in range(16):
            u = k / 15
            a = lado + t * 1.7 - u * 2.3                      # cauda atrasada em relação à mão
            r = .92 - .30 * u + .02 * np.sin(u * 9 + t * 8)
            q = (np.cos(a) * r, np.sin(a) * r)
            l = .115 * vida * (1 - u) ** .7 * min(1, u * 7 + .35)
            if ant is not None:
                d = np.maximum(d, linha(ant[0], q, ant[1], l))
            if k % 3 == 1 and k < 13:
                d = np.maximum(d, chama(q, a - 1.25, .27 * vida, l * .95, .6, 5))
            ant = (q, l)
    return tons(d * .9, .012, .036, .007)


def rajada(t):
    """rajada da ult: balas de fogo saindo do corpo para todos os lados até a borda do raio"""
    d = np.full(base.X.shape, -1, np.float32)
    rng = np.random.default_rng(11)
    for i in range(18):
        a = i * 2 * np.pi / 18 + rng.uniform(-.12, .12) + t * .22
        u = np.clip(t * 1.25 - rng.uniform(0, .22), 0, 1)      # cada bala sai num instante um pouco diferente
        r = .16 + .74 * (1 - (1 - u) ** 1.7)
        k = min(1, u * 6) * (1 - max(0, (u - .72) / .28)) ** .6
        if k <= .02:
            continue
        cab = (np.cos(a) * r, np.sin(a) * r)
        d = np.maximum(d, .050 * k - np.hypot(base.X - cab[0], base.Y - cab[1]))
        d = np.maximum(d, chama(cab, a + np.pi, (.32 - .10 * u) * k, .048 * k, .25, 5))
    return tons(d * 1.1, .010, .030, .006)


def boca(t):
    """clarão do tiro na ponta do dedo: estrela curta que aponta para a frente (+X)"""
    d = np.full(base.X.shape, -1, np.float32)
    k = (1 - t) ** .6
    for a, c, l in ((0, 1.15, .26), (.55, .70, .17), (-.55, .70, .17), (1.35, .42, .12), (-1.35, .42, .12)):
        ini = .45 * t
        p = (-.50 + np.cos(a) * ini, np.sin(a) * ini)
        d = np.maximum(d, chama(p, a, c * (.45 + .55 * min(1, t * 3)) * (1 - .3 * t), l * k, .12 * np.sign(a)))
    d = np.maximum(d, .25 * k - np.hypot(base.X + .5, base.Y))
    return tons(d, .016, .055, .010)


# ------------------------------------------------------------------ tiros
HEX = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255
FOGO = [("5a1220", -.02), ("c22818", .018), ("f4641a", .050), ("ffae34", .090), ("fff0a4", .140)]
# Tiro basico/Q: chama pintada na identidade de fogo da Vorana, SEM contorno
# de equipe (nada de borda azul/vermelha dilatada) e sem nucleo branco estourado.
# Aliado le ambar, inimigo vermelho profundo: os dois sao fogo, sem linha no chao.
FOGO_TIRO = {
    "aliado": [("4a0d18", -.02), ("9c1e10", .016), ("e04a12", .048), ("f9821e", .088), ("ffc44d", .132), ("ffe08a", .175)],
    "inimigo": [("420a16", -.02), ("8f140f", .016), ("c92e10", .048), ("e85d16", .088), ("f99a2e", .132), ("ffd06a", .175)],
}


def tiro(nome, w, h, comp, larg, lingua):
    """bala de fogo: cabeça redonda à direita, cauda em línguas. comp e larg na escala da altura"""
    ss = 3
    folhas = FOGO_TIRO
    out = {k: np.zeros((h, w * 8, 4)) for k in folhas}
    xs = (np.arange(w * ss) + .5) / ss / h * 2                 # 0 .. 2w/h
    ys = (np.arange(h * ss) + .5) / ss / h * 2 - 1
    base.X, base.Y = (a.astype(np.float32) for a in np.meshgrid(xs, ys))
    fim = 2 * w / h - .16
    rng = np.random.default_rng(8)
    ruido = ndimage.zoom(rng.random((12, 20)), (h * ss / 12, w * ss / 20), order=1)[:h * ss, :w * ss]
    for i in range(8):
        f = i % 4 if i < 4 else 3
        some = max(0, (i - 3) / 4.3)
        cab = fim - larg
        d = larg - np.hypot(base.X - cab, base.Y)
        d = np.maximum(d, linha((cab, 0), (cab + larg * 1.12, 0), larg * .80, .02))
        d = np.maximum(d, linha((cab, 0), (cab - comp * .62, .05 * np.sin(f * 1.6)), larg * .96, .03))
        for k in range(lingua):
            lado = (-1) ** k
            fase = f * np.pi / 2 + k * 1.9
            p = (cab - comp * (.05 + .16 * k), lado * larg * (.55 - .05 * k))
            c = comp * (.42 + .10 * np.sin(fase))
            d = np.maximum(d, chama(p, np.pi + lado * (.16 + .10 * np.sin(fase)), c, larg * (.52 - .05 * k), -lado * .28, 5))
        for k in range(3):                                      # brasas soltas na cauda
            u = ((f / 4 + k * .37) % 1.0)
            d = np.maximum(d, larg * .17 * (1 - u * .6) - np.hypot(base.X - (cab - comp * (.55 + .42 * u)), base.Y - larg * .7 * np.sin(k * 2.4 + 1)))
        if some:
            d = d - (ruido * .9 + .1) * some * larg * 1.5
        # o miolo é mais quente perto da cabeça
        quente = d * np.clip(.38 + .45 * (base.X - (cab - comp)) / comp, .3, .95) * (.36 / larg) ** .8
        a = np.clip(d / .02 + .5, 0, 1)
        for time, paleta in folhas.items():
            cor = np.tile(HEX(paleta[0][0]), d.shape + (1,))
            for cc, lim in paleta[1:]:
                k = np.clip((quente - lim) / .014, 0, 1)[..., None]
                cor = cor * (1 - k) + HEX(cc) * k
            c = cor
            A = a
            pr = (c * A[..., None]).reshape(h, ss, w, ss, 3).mean((1, 3))
            am = A.reshape(h, ss, w, ss).mean((1, 3))
            out[time][:, i * w:(i + 1) * w, :3] = pr / np.maximum(am, 1e-4)[..., None]
            out[time][:, i * w:(i + 1) * w, 3] = am
    for time, im in out.items():
        Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).save(RAIZ / ("assets/vfx/projeteis/%s_%s.png" % (nome, time)))


if __name__ == "__main__":
    base.DEST = RAIZ / "assets/vfx/vorana"
    base.DEST.mkdir(parents=True, exist_ok=True)
    for nome, n, f in (("aro", 384, aro), ("piao", 384, piao), ("rajada", 448, rajada), ("boca", 192, boca)):
        salvar(nome, n, f)
    tiro("vorana", 128, 72, 2.05, .42, 4)
    tiro("vorana_q", 128, 72, 2.55, .52, 5)
    print("desenhos em", base.DEST)
