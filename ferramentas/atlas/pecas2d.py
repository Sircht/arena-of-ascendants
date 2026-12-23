"""Peças 2D dos efeitos do Atlas: pinceladas chapadas de duas ou três cores, borda firme, sem névoa.
ATENÇÃO: o jogo usa as imagens do Codex (docs/PECAS_2D_CODEX.md). Este script guarda o desenho antigo.
Uso: python ferramentas/atlas/pecas2d.py   ->  _arquivo/pecas_2d_script/atlas/atlas_*.png
As que o jogo tinge por skin (órbita, constelação, arco, estrela) saem em três tons: escuro vira contorno (até 45),
médio vira a cor do herói (perto de 85) e branco vira o núcleo. Pedra e poeira saem na cor.
A poeira é uma folha de 4 quadros lado a lado."""
import math
import os
import random
from PIL import Image, ImageDraw

PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../_arquivo/pecas_2d_script/atlas")
S = 4   # desenha 4x maior e reduz: borda limpa
os.makedirs(PASTA, exist_ok=True)
R = random.Random(11)


def tela(w, h=None):
    im = Image.new("RGBA", (w * S, (h or w) * S), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def salvar(im, nome):
    # a cor se espalha por baixo do transparente para a redução não criar borda preta
    w, h = im.size[0] // S, im.size[1] // S
    a = im.getchannel("A")
    base = Image.new("RGBA", im.size, (0, 0, 0, 0))
    base.alpha_composite(im)
    p = base.convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA")
    p.save(os.path.join(PASTA, "atlas_%s.png" % nome))


def pol(cx, cy, r, a):
    return (cx + math.cos(a) * r, cy + math.sin(a) * r)


def risco(d, pts, largs, cor):
    """traço de largura variável, ponta fina"""
    e, f = [], []
    for i, (x, y) in enumerate(pts):
        x0, y0 = pts[max(0, i - 1)]
        x1, y1 = pts[min(len(pts) - 1, i + 1)]
        n = math.hypot(x1 - x0, y1 - y0) or 1
        nx, ny = -(y1 - y0) / n, (x1 - x0) / n
        e.append((x + nx * largs[i], y + ny * largs[i]))
        f.append((x - nx * largs[i], y - ny * largs[i]))
    d.polygon(e + f[::-1], fill=cor)


def rachadura():
    n = 512
    im, d = tela(n)
    c = n * S / 2
    ramos = []
    for k in range(9):
        a = k / 9 * math.tau + R.uniform(-.2, .2)
        alc = c * R.uniform(.62, .95)
        pts, lar, r = [(c, c)], [15 * S], 0
        while r < alc:
            r += R.uniform(20, 40) * S
            a += R.uniform(-.24, .24)
            pts.append(pol(c, c, min(r, alc), a))
            lar.append(max(.8 * S, 12 * S * max(0, 1 - r / alc) ** .8))
            if R.random() < .42 and r < alc * .75:
                b, q = a + R.choice((-1, 1)) * R.uniform(.5, .9), pts[-1]
                gal, gl, m = [q], [lar[-1] * .7], R.randint(2, 3)
                for j in range(m):
                    b += R.uniform(-.3, .3)
                    q = pol(q[0], q[1], R.uniform(16, 32) * S, b)
                    gal.append(q)
                    gl.append(lar[-1] * .7 * (1 - (j + 1) / m) + .5 * S)
                ramos.append((gal, gl))
        ramos.append((pts, lar))
    for dx, extra, cor in ((3.5, 4.5, (196, 190, 184, 255)), (0, 1.5, (72, 66, 74, 255)), (0, -2.5, (30, 26, 36, 255))):
        for pts, lar in ramos:
            risco(d, [(x + dx * S, y + dx * S) for x, y in pts], [max(.4 * S, l + extra * S) if l + extra * S > 0 else 0 for l in lar], cor)
    salvar(im, "rachadura")


def fenda():
    """rachadura comprida da esquerda para a direita: corre das mãos até a parede de pilares"""
    n = 512
    im, d = tela(n)
    c = n * S / 2
    pts, lar, gal = [], [], []
    for i in range(19):
        u = i / 18
        pts.append((u * n * S * .97 + 6 * S, c + (0 if i in (0, 18) else R.uniform(-20, 20)) * S))
        lar.append((4 + 11 * math.sin(math.pi * min(1, u * .8 + .2)) ** .8) * S * .8)
        if 1 < i < 17 and i % 2 == 0:
            a = R.choice((-1, 1)) * R.uniform(.5, .95)
            q = pol(*pts[-1], R.uniform(26, 48) * S, a)
            gal.append(([pts[-1], q, pol(*q, R.uniform(16, 34) * S, a * .5)], [6 * S, 3.5 * S, .5 * S]))
    for dx, extra, cor in ((4, 4.5, (196, 190, 184, 255)), (0, 1.5, (72, 66, 74, 255)), (0, -2.5, (30, 26, 36, 255))):
        for ps, ls in gal + [(pts, lar)]:
            risco(d, [(x, y + dx * S) for x, y in ps], [max(0, l + extra * S) for l in ls], cor)
    salvar(im, "fenda")


def constelacao():
    n = 512
    im, d = tela(n)
    c = n * S / 2
    def anel(r, l, cor):
        d.ellipse((c - r, c - r, c + r, c + r), outline=cor, width=int(l * S))
    anel(c * .97, 9, (84, 84, 84, 255))
    anel(c * .962, 2.5, (255, 255, 255, 255))
    anel(c * .89, 2.5, (78, 78, 78, 255))
    for k in range(48):
        a = k / 48 * math.tau
        g = k % 4 == 0
        risco(d, [pol(c, c, c * (.80 if g else .85), a), pol(c, c, c * .89, a)], [2.2 * S if g else 1.1 * S] * 2, (92, 92, 92, 255))
    est = [(.62, .3), (.44, 1.05), (.66, 1.75), (.36, 2.5), (.64, 3.05), (.52, 3.9), (.24, 4.6), (.68, 4.95), (.46, 5.7)]
    pts = [pol(c, c, c * r, a) for r, a in est]
    for i, j in ((0, 1), (1, 2), (1, 3), (3, 4), (3, 6), (6, 5), (6, 8), (8, 7), (8, 0)):
        risco(d, [pts[i], pts[j]], [2.2 * S] * 2, (84, 84, 84, 255))
    for i, p in enumerate(pts):
        r = (17 if i in (1, 6, 7) else 11) * S
        d.polygon([pol(p[0], p[1], r if k % 2 == 0 else r * .3, k * math.pi / 4) for k in range(8)], fill=(255, 255, 255, 255))
    salvar(im, "constelacao")


def orbita():
    n = 512
    im, d = tela(n)
    c = n * S / 2
    for k in range(3):
        for ini, larg, cor, da in ((1.0, 34, (84, 84, 84, 255), 0), (.985, 11, (255, 255, 255, 255), .05)):
            pts, lar = [], []
            for i in range(41):
                u = i / 40
                pts.append(pol(c, c, c * (.93 * ini - .72 * u ** .85), k * math.tau / 3 + da + u * 2.5))
                lar.append(larg * S * max(0, math.sin(math.pi * u)) ** .8 * (1 - .55 * u) * .5 + .3 * S)
            risco(d, pts, lar, cor)
        pts = [pol(c, c, c * (.80 - .5 * i / 24), k * math.tau / 3 + 1.15 + i / 24 * 1.5) for i in range(25)]
        risco(d, pts, [4 * S * math.sin(math.pi * i / 24) + .3 * S for i in range(25)], (92, 92, 92, 255))
    salvar(im, "orbita")


def arco():
    """meia-lua do soco, aponta para a direita"""
    n = 512
    im, d = tela(n)
    c = n * S / 2
    for r, esp, cor, ab in ((.95, .34, (44, 44, 44, 255), 1.04), (.95, .27, (86, 86, 86, 255), .98), (.94, .10, (255, 255, 255, 255), .74)):
        pts, lar = [], []
        for i in range(49):
            u = i / 48 * 2 - 1
            e = c * esp * (1 - abs(u) ** 1.7) * .5
            pts.append(pol(c, c, c * r - e, u * ab))
            lar.append(e + .3 * S)
        risco(d, pts, lar, cor)
    for a, r0, r1 in ((-.52, .52, .72), (-.12, .44, .70), (.30, .50, .71), (.66, .55, .72)):   # riscos de impacto por dentro
        risco(d, [pol(c, c, c * r0, a), pol(c, c, c * (r0 + r1) / 2, a), pol(c, c, c * r1, a)], [.5 * S, 5 * S, 1 * S], (88, 88, 88, 255))
    salvar(im, "arco")


def estrela():
    im, d = tela(128)
    c = 64 * S
    for m, cor in ((1, (210, 210, 210, 255)), (.68, (255, 255, 255, 255))):
        d.polygon([pol(c, c, (60 if k % 4 == 0 else 34 if k % 4 == 2 else 9) * S * m, k * math.pi / 4 - math.pi / 2) for k in range(8)], fill=cor)
    salvar(im, "estrela")


def poeira():
    """rolo de poeira: nasce cheio, abre e se desfaz em gomos"""
    q = 256
    im, d = tela(q * 4, q)
    gomos = [(R.uniform(0, math.tau), R.uniform(.25, 1), R.uniform(.7, 1.15)) for _ in range(11)]
    for f in range(4):
        cx, cy = (q * f + q / 2) * S, q * .56 * S
        esp, tam = (30, 54, 74, 88)[f] * S, (44, 44, 33, 17)[f] * S
        for off, k, cor in ((5, 1.0, (120, 108, 104, 255)), (0, .93, (176, 162, 150, 255)), (-7, .62, (222, 210, 194, 255))):
            for a, r, t in gomos:
                x, y = cx + math.cos(a) * r * esp, cy + math.sin(a) * r * esp * .62 - (f * 7 * S)
                s = tam * t * k * (1 if f < 2 else .6 + .6 * r)
                d.ellipse((x - s + off * S * .5, y - s * .9 + off * S, x + s + off * S * .5, y + s * .9 + off * S), fill=cor)
    salvar(im, "poeira")


if __name__ == "__main__":
    for f in (rachadura, fenda, constelacao, orbita, arco, estrela, poeira):
        f()
    nomes = ["rachadura", "fenda", "constelacao", "orbita", "arco", "estrela", "poeira"]
    print("ok:", ", ".join("%s %d KB" % (n, os.path.getsize(os.path.join(PASTA, "atlas_%s.png" % n)) // 1024) for n in nomes))
