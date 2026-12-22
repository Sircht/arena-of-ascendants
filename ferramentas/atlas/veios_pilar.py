"""Pinta os veios dos pilares do E do Atlas: rachaduras de luz com ramos, dentro da pedra.

Uso: python3 ferramentas/atlas/veios_pilar.py
Saída (assets/atlas/3d/):
  veio_pilar_luz.png   brilho em tons de cinza; a cor vem de data/atlas_3d.json, pilares.variantes
  veio_pilar_sulco.png rachadura escura em volta e fio claro no meio, por cima da pedra

A imagem é a pedra "desenrolada": metade de cima = bloco principal (volta inteira na largura);
metade de baixo = os três blocos encostados, um terço da largura cada. As faixas têm que
bater com _faixa_veio em arena3d/jogo_base.gd. A parte de cima de cada faixa é o topo da pedra.
Para outro desenho, mude VEIOS (posição, altura e grossura) ou SEMENTE.
"""
import math
import pathlib
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

LADO = 1024          # tamanho final da imagem
S = 4                # desenha maior e reduz, para a borda sair lisa
SEMENTE = 6127
PASTA = pathlib.Path(__file__).resolve().parents[2] / "assets/atlas/3d"

# faixa: x, y, largura, altura em pixels finais
COLUNA = (0, 0, 1024, 512)
BLOCOS = [(0, 512, 341, 512), (341, 512, 341, 512), (682, 512, 341, 512)]
# bloco encostado é baixo e gordo: desenha achatado e estica no fim, para o veio não virar sanfona
ALTO_BLOCO = 170
MIUDO = 0.62         # tamanho das dobras e dos ramos nos blocos, perto do bloco principal
# cada veio: (onde na volta 0..1, altura de início, altura do fim, grossura em pixels)
# altura 0 = chão, 1 = topo
# poucos e grossos, como os veios do corpo do Atlas: de longe, fio fino vira sujeira na pedra
VEIOS_COLUNA = [(0.07, 0.02, 1.00, 14.0), (0.31, 0.10, 0.86, 11.0), (0.55, 0.00, 1.00, 14.0),
                (0.80, 0.16, 0.92, 12.0)]
VEIOS_BLOCO = [[(0.30, 0.10, 0.95, 7.0), (0.80, 0.25, 0.90, 6.0)],
               [(0.12, 0.20, 0.90, 6.0), (0.62, 0.05, 0.95, 7.0)],
               [(0.45, 0.12, 0.95, 7.0), (0.95, 0.25, 0.88, 6.0)]]


def rachadura(rng, x, y, x_fim, y_fim, grossura, passo=46.0, k=1.0):
    """Linha quebrada de (x, y, grossura): trechos retos com dobras secas, como pedra que partiu."""
    dist = math.hypot(x_fim - x, y_fim - y)
    n = max(3, int(dist / (passo * k)))
    nx, ny = -(y_fim - y) / dist, (x_fim - x) / dist
    pontos = []
    lado = rng.choice((-1, 1))
    for i in range(n + 1):
        t = i / n
        desvio = 0.0 if i in (0, n) else lado * rng.uniform(7.0, 19.0) * k
        if rng.random() < 0.72:
            lado = -lado
        t2 = t if i in (0, n) else t + rng.uniform(-0.28, 0.28) / n
        # nasce fina, engrossa no meio e termina em ponta
        g = grossura * (0.12 + 0.88 * math.sin(math.pi * min(1.0, 0.16 + t * 0.84)) ** 0.8)
        g *= rng.uniform(0.75, 1.2)
        pontos.append((x + (x_fim - x) * t2 + nx * desvio, y + (y_fim - y) * t2 + ny * desvio, g))
    x0, y0, _ = pontos[-1]
    pontos[-1] = (x0, y0, 0.6)
    return pontos


def planejar(rng, larg, alt, veios, k):
    linhas = []
    for u, ini, fim, g in veios:
        x = u * larg
        tronco = rachadura(rng, x, alt * (1 - ini), x + rng.uniform(-45, 45) * k, alt * (1 - fim), g, k=k)
        linhas.append(tronco)
        # ramos: saem das dobras, para cima e para os lados, cada vez mais finos
        lado = rng.choice((-1, 1))
        for i in range(2, len(tronco) - 1, 3):
            bx, by, bg = tronco[i]
            comp = rng.uniform(55, 95) * (0.6 + g / k / 20) * k
            ang = math.radians(rng.uniform(32, 62))
            ramo = rachadura(rng, bx, by, bx + lado * math.sin(ang) * comp, by - math.cos(ang) * comp,
                             bg * 0.62, 34.0, k)
            ramo[0] = (bx, by, bg * 0.7)
            linhas.append(ramo)
            lado = -lado
    return linhas


def desenhar(linhas, faixa, alto, extra, escala=1.0):
    """Máscara da faixa. extra = pixels a mais em volta do veio. Repete dos lados para não ter emenda."""
    _, _, larg, alt = faixa
    img = Image.new("L", (larg * S, alto * S), 0)
    d = ImageDraw.Draw(img)
    for volta in (-larg, 0, larg):
        for linha in linhas:
            for (x1, y1, g1), (x2, y2, g2) in zip(linha, linha[1:]):
                x1v, x2v = x1 + volta, x2 + volta
                dist = math.hypot(x2v - x1v, y2 - y1) or 1.0
                nx, ny = -(y2 - y1) / dist, (x2v - x1v) / dist
                r1, r2 = max(0.0, g1 * escala + extra) / 2, max(0.0, g2 * escala + extra) / 2
                d.polygon([(px * S, py * S) for px, py in (
                    (x1v + nx * r1, y1 + ny * r1), (x2v + nx * r2, y2 + ny * r2),
                    (x2v - nx * r2, y2 - ny * r2), (x1v - nx * r1, y1 - ny * r1))], fill=255)
                for px, py, r in ((x1v, y1, r1), (x2v, y2, r2)):
                    d.ellipse([(px - r) * S, (py - r) * S, (px + r) * S, (py + r) * S], fill=255)
    return img.resize((larg, alt), Image.LANCZOS)


def borrar(img, raio):
    # borra com a volta emendada, senão aparece um risco vertical na junção
    larg, alt = img.size
    m = 48
    maior = Image.new("L", (larg + 2 * m, alt))
    for dx in (m - larg, m, m + larg):
        maior.paste(img, (dx, 0))
    return maior.filter(ImageFilter.GaussianBlur(raio)).crop((m, 0, m + larg, alt))


def main():
    rng = random.Random(SEMENTE)
    luz = Image.new("L", (LADO, LADO), 0)
    sulco = Image.new("RGBA", (LADO, LADO), (22, 24, 40, 0))
    for faixa, veios in zip([COLUNA] + BLOCOS, [VEIOS_COLUNA] + VEIOS_BLOCO):
        alto, k = (faixa[3], 1.0) if faixa == COLUNA else (ALTO_BLOCO, MIUDO)
        linhas = planejar(rng, faixa[2], alto, veios, k)
        fenda = desenhar(linhas, faixa, alto, 4.5 * k, 1.2)
        cor = desenhar(linhas, faixa, alto, 0.6 * k)
        fio = desenhar(linhas, faixa, alto, -1.2 * k, 0.45)
        halo = borrar(cor, 13).point(lambda v: min(255, int(v * 0.85)))
        brilho = ImageChops.lighter(halo, cor.point(lambda v: int(v * 0.80)))
        brilho = ImageChops.lighter(brilho, fio)
        luz.paste(brilho, faixa[:2])
        # pedra escura na beira da rachadura e luz quase branca só no fio do meio
        alfa = ImageChops.lighter(fenda.point(lambda v: int(v * 0.80)), borrar(fenda, 4).point(lambda v: int(v * 0.45)))
        tinta = Image.composite(Image.new("RGB", cor.size, (235, 245, 255)),
                                Image.new("RGB", cor.size, (22, 24, 40)), fio)
        tinta.putalpha(ImageChops.lighter(alfa, fio))
        sulco.paste(tinta, faixa[:2])
    PASTA.mkdir(parents=True, exist_ok=True)
    luz.save(PASTA / "veio_pilar_luz.png")
    sulco.save(PASTA / "veio_pilar_sulco.png")


if __name__ == "__main__":
    main()
