#!/usr/bin/env python3
"""Desenha os projéteis do Aion: a lua do tempo (Q do Tecelão) e a espada-ponteiro (E do Ponteiro).

Uso: python3 ferramentas/aion/projeteis.py
Gera assets/vfx/projeteis/aion_{q,e}_{aliado,inimigo}.png: 8 quadros de 128x72, 4 voando e 4 sumindo,
frente para a direita e centro do corpo a 72% da largura (nucleo/projeteis.gd). Contorno = time.
"""
import math
import random
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parents[2]
L, A, S = 128, 72, 4                      # quadro e quanto maior se desenha
CX, CY = L * 0.72, A * 0.5
TIME = {"aliado": (79, 214, 255), "inimigo": (255, 84, 66)}
OURO, OURO_E, CLARO = (255, 194, 58), (150, 88, 20), (255, 243, 196)
CIANO, AZUL, NOITE = (95, 233, 255), (47, 91, 232), (20, 24, 70)


def pol(d, pts, cor):
    d.polygon([(x * S, y * S) for x, y in pts], fill=cor)


def espada(d, q):
    for i in range(3):                    # riscos de velocidade atrás
        y = CY + (-13, 0, 13)[i]
        ini = 6 + 6 * ((q + i) % 3)
        pol(d, [(ini, y), (62, y - 3.2), (70, y), (62, y + 3.2)], OURO if i != 1 else CLARO)
    pol(d, [(44, CY - 2.6), (66, CY - 2.6), (66, CY + 2.6), (44, CY + 2.6)], OURO_E)             # cabo
    pol(d, [(36, CY), (43, CY - 7), (50, CY), (43, CY + 7)], OURO)                                # pomo
    pol(d, [(62, CY), (68, CY - 21), (74, CY), (68, CY + 21)], OURO)                              # guarda
    pol(d, [(70, CY - 5), (103, CY - 9), (125, CY), (70, CY)], CLARO)                             # lâmina, lado claro
    pol(d, [(70, CY + 5), (103, CY + 9), (125, CY), (70, CY)], OURO)
    pol(d, [(76, CY), (100, CY - 2.6), (115, CY), (100, CY + 2.6)], CIANO)                        # fio
    pol(d, [(60, CY), (68, CY - 8), (76, CY), (68, CY + 8)], CIANO)                               # gema
    pol(d, [(64, CY), (68, CY - 4), (72, CY), (68, CY + 4)], (240, 254, 255))


def meia_lua(raio, dentro, desloca, altura):
    fora = [(CX - 6 + raio * math.cos(t), CY + altura * math.sin(t)) for t in [math.radians(a) for a in range(-90, 91, 6)]]
    volta = [(CX - 6 - desloca + dentro * math.cos(t), CY + altura * math.sin(t)) for t in [math.radians(a) for a in range(90, -91, -6)]]
    return fora + volta


def lua(d, q):
    for i in range(5):                    # caudas de areia
        y = CY + (i - 2) * 11
        comp = (30, 48, 60, 48, 30)[i] - 5 * ((q + i) % 3)
        pol(d, [(CX - 4 - comp, y), (CX - 8, y - 3.4), (CX + 8, y), (CX - 8, y + 3.4)], (AZUL, OURO, CIANO, OURO, AZUL)[i])
    pol(d, meia_lua(38, 14, 4, 33), AZUL)
    pol(d, meia_lua(35, 21, 2, 30), CIANO)
    pol(d, meia_lua(32, 26, 1, 25), (240, 254, 255))
    for k in range(-2, 3):                # marcas de hora na lâmina da lua
        t = math.radians(k * 28)
        x, y = CX - 6 + 24 * math.cos(t), CY + 27 * math.sin(t)
        pol(d, [(x - 4, y), (x, y - 3), (x + 4, y), (x, y + 3)], OURO)


def quadro(forma, q, time):
    img = Image.new("RGBA", (L * S, A * S), (0, 0, 0, 0))
    forma(ImageDraw.Draw(img), q)
    if q >= 4:                            # some em grãos de areia, da cauda para a ponta
        rnd = random.Random(q)
        k = (q - 3) / 4
        furo = Image.new("L", (L // 4, A // 4))
        furo.putdata([255 if rnd.random() * 0.7 + x / (L / 4) * 0.45 > k * 1.05 else 0 for _ in range(A // 4) for x in range(L // 4)])
        img.putalpha(ImageChops.multiply(img.getchannel("A"), furo.resize(img.size, Image.NEAREST)))
    alfa = img.getchannel("A")
    fora = Image.new("RGBA", img.size, TIME[time] + (0,))
    fora.putalpha(alfa.filter(ImageFilter.MaxFilter(17)))
    meio = Image.new("RGBA", img.size, NOITE + (0,))
    meio.putalpha(alfa.filter(ImageFilter.MaxFilter(9)))
    fora.alpha_composite(meio)
    fora.alpha_composite(img)
    return fora.resize((L, A), Image.LANCZOS)


for nome, forma in {"q": lua, "e": espada}.items():
    for time in TIME:
        folha = Image.new("RGBA", (L * 8, A))
        for q in range(8):
            folha.paste(quadro(forma, q, time), (L * q, 0))
        folha.save(RAIZ / f"assets/vfx/projeteis/aion_{nome}_{time}.png")
