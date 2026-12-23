#!/usr/bin/env python3
# Pinta as texturas do Dojo (arte própria, feita por código). Uso: python3 ferramentas/pintar_dojo.py
#   assets/arena3d/dojo_piso.png    chão inteiro do Dojo, já com altar, raias e faixa dos buffs
#   assets/arena3d/dojo_deck.png    madeira escura da plataforma e das bordas (repete)
#   assets/arena3d/dojo_parede.png  painel azul da parede do fundo (repete na horizontal)
#   assets/vfx/projeteis/treino_*.png  tiro dos dummies, azul do aliado e vermelho do inimigo
# As posições vêm de data/dojo.json: mudou altar, dummies ou buffs de lugar, rode de novo.
import json, math, pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = pathlib.Path(__file__).resolve().parent.parent
SAIDA = RAIZ / "assets/arena3d"
D = json.loads((RAIZ / "data/dojo.json").read_text(encoding="utf-8"))
M = D["mapa"]
L, P = float(M["tatame_largura_m"]), float(M["tatame_profundidade_m"])
E = 80                       # pixels por metro
W, H = int(L * E), int(P * E)
rng = np.random.default_rng(7)

PEDRA = (58, 66, 92)        # laje azul do pátio
CREME = (158, 141, 113)      # pedra clara do altar e da faixa dos buffs
OURO = (196, 140, 52)
OURO_ESC = (112, 74, 28)
NOITE = (34, 40, 72)
AZUL = (44, 104, 206)
VERM = (190, 52, 52)


def px(x_sim, y_sim):        # pixel da simulação (24 = 1 m, relativo ao centro) -> pixel da pintura
    return W / 2 + x_sim / 24 * E, H / 2 + y_sim / 24 * E


def ruido(w, h, escala, forca):
    a = rng.random((max(2, h // escala), max(2, w // escala))) * 255
    im = Image.fromarray(a.astype(np.uint8)).resize((w, h), Image.BICUBIC)
    return (np.asarray(im, np.float32) / 255 - 0.5) * forca


def lajes(w, h, lado, cor, junta, desvio=9):
    """Lajes com cor variada, quina clara em cima e sombra embaixo."""
    im = Image.new("RGB", (w, h), junta)
    d = ImageDraw.Draw(im)
    for j in range(-1, h // lado + 2):
        desl = lado // 2 if j % 2 else 0
        for i in range(-1, w // lado + 2):
            x, y = i * lado + desl, j * lado
            v = int(rng.integers(-desvio, desvio + 1))
            c = tuple(max(0, min(255, k + v)) for k in cor)
            d.rounded_rectangle([x + 3, y + 3, x + lado - 3, y + lado - 3], 7, fill=tuple(int(k * .80) for k in c))
            d.rounded_rectangle([x + 3, y + 3, x + lado - 4, y + lado - 7], 7, fill=tuple(min(255, int(k * 1.13)) for k in c))
            d.rounded_rectangle([x + 6, y + 7, x + lado - 7, y + lado - 9], 6, fill=c)
    return im


def tingir(im, mascara, cor, forca):
    camada = Image.new("RGB", im.size, cor)
    im.paste(Image.blend(im, camada, forca), (0, 0), mascara)


def mascara(desenho, borrar=0):
    m = Image.new("L", (W, H), 0)
    desenho(ImageDraw.Draw(m))
    return m.filter(ImageFilter.GaussianBlur(borrar)) if borrar else m


def pintar_piso():
    im = lajes(W, H, int(E * 1.6), PEDRA, NOITE)
    creme = lajes(W, H, int(E * 1.0), CREME, (104, 88, 66), 7)
    d = ImageDraw.Draw(im)
    alvos = D["alvos"]
    xs = [a["x"] for a in alvos]
    ys = sorted({a["y"] for a in alvos})
    x0, x1 = px(min(xs) - 42, 0)[0], px(max(xs) + 42, 0)[0]
    y0, y1 = px(0, ys[0] - 36)[1], px(0, ys[-1] + 36)[1]
    meio = W / 2

    # quadra: metade azul do time aliado, metade vermelha do inimigo
    esq = mascara(lambda q: q.rectangle([x0, y0, meio, y1], fill=255))
    dir_ = mascara(lambda q: q.rectangle([meio, y0, x1, y1], fill=255))
    tingir(im, esq, AZUL, 0.15)
    tingir(im, dir_, VERM, 0.22)
    # raias: faixa mais clara por onde os tiros passam
    for y in ys:
        cy = px(0, y)[1]
        tingir(im, mascara(lambda q: q.rectangle([x0, cy - E * .52, x1, cy + E * .52], fill=255)), (150, 160, 205), 0.17)
        for lado, cor in ((-1, AZUL), (1, VERM)):
            for k in range(3):   # setas apontando para o outro lado
                cx = meio + lado * E * (2.2 + k * 1.15)
                p = -lado
                d.line([(cx - p * 13, cy - 24), (cx + p * 13, cy), (cx - p * 13, cy + 24)],
                       fill=tuple(min(255, int(c * .75 + 50)) for c in cor), width=9, joint="curve")
        for yy in (cy - E * .52, cy + E * .52):
            d.line([(x0, yy), (x1, yy)], fill=(98, 108, 150), width=3)
    moldura(d, [x0, y0, x1, y1])
    d.line([(meio, y0), (meio, y1)], fill=OURO_ESC, width=14)
    d.line([(meio, y0), (meio, y1)], fill=OURO, width=7)
    for a in alvos:              # base de cada dummy na cor do time
        cx, cy = px(a["x"], a["y"])
        anel(d, cx, cy, E * .86, 10, OURO_ESC, NOITE)
        anel(d, cx, cy, E * .76, 9, AZUL if a["time"] == "aliado" else VERM, NOITE)

    # altar: medalhão de pedra clara, com um menor para o terminal, ligados por um passo
    S = D["simulador"]
    ax, ay = px(S["plataforma_x"], S["plataforma_y"])
    tx, ty = px(S["x"], S["y"])
    R, r = E * (float(S["plataforma_raio_m"]) + 1.0), E * 1.05
    for extra, cor in ((13, OURO_ESC), (9, OURO), (0, None)):
        def forma(q, e=extra):
            q.ellipse([ax - R - e, ay - R - e, ax + R + e, ay + R + e], fill=255)
            q.ellipse([tx - r - e, ty - r - e, tx + r + e, ty + r + e], fill=255)
            q.rectangle([tx, ty - E * .5 - e, ax, ty + E * .5 + e], fill=255)
        m = mascara(forma)
        if cor:
            im.paste(cor, (0, 0), m)
        else:
            im.paste(creme, (0, 0), m)
    d.ellipse([ax - R + 22, ay - R + 22, ax + R - 22, ay + R - 22], outline=OURO_ESC, width=5)
    for k in range(16):          # raios de sol em volta do altar
        a = math.tau * k / 16
        r0, r1 = R - 26, R - (62 if k % 2 else 48)
        d.line([(ax + math.cos(a) * r0, ay + math.sin(a) * r0), (ax + math.cos(a) * r1, ay + math.sin(a) * r1)], fill=OURO, width=7)

    # faixa dos buffs: uma laje clara só, com todos na mesma linha
    pecas = [D["carga_suprema"], D["recarga"]] + D["buffs"]["pontos"]
    bx = [b["x"] for b in pecas]
    a0, b0 = px(min(bx) - 52, pecas[0]["y"] - 35)
    a1, b1 = px(max(bx) + 52, pecas[0]["y"] + 35)
    im.paste(creme, (0, 0), mascara(lambda q: q.rounded_rectangle([a0, b0, a1, b1], 26, fill=255)))
    moldura(d, [a0, b0, a1, b1], 26)
    ordem = sorted(bx)
    for u, v in zip(ordem, ordem[1:]):   # losango de ouro entre um buff e outro
        cx, cy = px((u + v) / 2, pecas[0]["y"])
        d.polygon([(cx, cy - 20), (cx + 13, cy), (cx, cy + 20), (cx - 13, cy)], fill=OURO, outline=OURO_ESC)

    # friso em volta de tudo e cantos
    moldura(d, [26, 26, W - 26, H - 26])
    for sx in (0, 1):
        for sy in (0, 1):
            cx, cy = (W - 74 if sx else 74), (H - 74 if sy else 74)
            d.polygon([(cx, cy - 26), (cx + 26, cy), (cx, cy + 26), (cx - 26, cy)], fill=OURO, outline=OURO_ESC)

    # sombra suave na beirada e grão de pincel
    a = np.asarray(im, np.float32)
    yy, xx = np.mgrid[0:H, 0:W]
    beira = np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy)).astype(np.float32)
    a *= (0.74 + 0.26 * np.clip(beira / 170, 0, 1))[..., None]
    a += (ruido(W, H, 90, 20) + ruido(W, H, 14, 9))[..., None]
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(SAIDA / "dojo_piso.png")


def anel(d, cx, cy, r, larg, cor, miolo):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=cor)
    d.ellipse([cx - r + larg, cy - r + larg, cx + r - larg, cy + r - larg], fill=miolo)


def moldura(d, c, raio=0):
    x0, y0, x1, y1 = c
    for e, cor, g in ((4, OURO_ESC, 15), (0, OURO, 7)):
        d.rounded_rectangle([x0 - e, y0 - e, x1 + e, y1 + e], raio, outline=cor, width=g)


def pintar_deck():
    n = 512
    im = Image.new("RGB", (n, n), (48, 28, 20))
    d = ImageDraw.Draw(im)
    h = n // 8
    for j in range(8):
        base = np.array([112, 70, 42]) + rng.integers(-12, 13)
        corte = int(rng.integers(60, n - 60))
        for x0, x1 in ((0, corte), (corte, n)):
            c = tuple(int(v) for v in base + rng.integers(-6, 7))
            d.rectangle([x0 + 2, j * h + 2, x1 - 2, (j + 1) * h - 3], fill=c)
            d.line([(x0 + 2, j * h + 3), (x1 - 2, j * h + 3)], fill=tuple(int(v * 1.22) for v in c), width=3)
            for _ in range(5):
                y = j * h + int(rng.integers(12, h - 8))
                d.line([(x0 + int(rng.integers(6, 40)), y), (x1 - int(rng.integers(6, 40)), y)], fill=tuple(int(v * .86) for v in c), width=2)
            for xp in (x0 + 12, x1 - 12):
                d.ellipse([xp - 3, j * h + h // 2 - 3, xp + 3, j * h + h // 2 + 3], fill=(60, 36, 24))
    im.save(SAIDA / "dojo_deck.png")


def pintar_parede():
    w, h = 512, 256
    im = Image.new("RGB", (w, h), (40, 58, 122))
    d = ImageDraw.Draw(im)
    a = np.asarray(im, np.float32) * np.linspace(1.18, .78, h)[:, None, None]
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    d.rectangle([0, h - 58, w, h], fill=(128, 112, 90))
    for i in range(4):
        d.rectangle([i * 128 + 3, h - 54, i * 128 + 125, h - 4], fill=(158, 140, 112))
        d.line([(i * 128 + 3, h - 53), (i * 128 + 125, h - 53)], fill=(190, 172, 140), width=4)
    d.rectangle([0, h - 66, w, h - 58], fill=OURO)
    for i in range(2):
        x = i * 256
        d.rectangle([x + 20, 22, x + 236, h - 84], outline=OURO_ESC, width=8)
        d.rectangle([x + 23, 25, x + 233, h - 87], outline=OURO, width=4)
        cx, cy = x + 128, 98
        for r, c in ((46, OURO_ESC), (41, OURO)):
            pts = []
            for k in range(8):
                rr = r if k % 2 == 0 else r * .26
                pts.append((cx + math.sin(math.tau * k / 8) * rr, cy - math.cos(math.tau * k / 8) * rr))
            d.polygon(pts, fill=c)
        d.ellipse([cx - 9, cy - 9, cx + 9, cy + 9], fill=(240, 214, 150))
    im.save(SAIDA / "dojo_parede.png")


def pintar_tiro(nome, cor, claro):
    """8 quadros lado a lado: 4 voando e 4 sumindo. A ponta fica à direita."""
    cw, ch, z = 192, 96, 2
    folha = Image.new("RGBA", (cw * 8, ch))
    for k in range(8):
        f = Image.new("RGBA", (cw * z, ch * z))
        d = ImageDraw.Draw(f)
        some = max(0, k - 3) / 4            # 0 voando, até 1 sumido
        cx, cy, r = 138 * z, 48 * z, 25 * z * (1 - some * .75)
        cauda = (112 + 8 * math.sin(k * math.pi / 2)) * z * (1 - some)
        for esc, c in ((1.30, (18, 20, 40)), (1.0, cor), (.55, claro)):
            rr, onda = r * esc, 7 * z * math.sin(k * math.pi / 2 + 1)
            d.polygon([(cx, cy - rr), (cx - cauda * .45, cy - rr * .52 + onda * .5), (cx - cauda * min(1, esc), cy + onda),
                       (cx - cauda * .45, cy + rr * .52 + onda * .5), (cx, cy + rr)], fill=c + (255,))
            d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=c + (255,))
        d.ellipse([cx - r * .1, cy - r * .42, cx + r * .5, cy + r * .1], fill=(255, 255, 255, 255))
        if some:                            # faíscas saindo
            for a in range(6):
                q = math.tau * a / 6 + .4
                x, y, t = cx + math.cos(q) * 42 * z * some, cy + math.sin(q) * 38 * z * some, 6 * z * (1.1 - some)
                d.ellipse([x - t, y - t, x + t, y + t], fill=cor + (255,))
        folha.paste(f.resize((cw, ch), Image.LANCZOS), (k * cw, 0))
    folha.save(RAIZ / "assets/vfx/projeteis" / f"treino_{nome}.png")


if __name__ == "__main__":
    pintar_tiro("aliado", (38, 120, 255), (150, 215, 255))
    pintar_tiro("inimigo", (232, 48, 44), (255, 176, 120))
    pintar_piso()
    pintar_deck()
    pintar_parede()
    print("texturas do Dojo prontas em", SAIDA)
