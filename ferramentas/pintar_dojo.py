#!/usr/bin/env python3
"""Pinta a máscara do chão do Dojo: assets/arena3d/dojo_pintura.png, lida por shaders/piso_runas.gdshader.

R = pedra (quadra, altar, faixa dos buffs e trilhas), G = manchas de luz, B = sombra de contato.
Lê as posições em data/dojo.json e o tamanho em data/mapas3d/dojo_ilha.json. Mudou alguma? Rode de novo:
    python3 ferramentas/pintar_dojo.py
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parent.parent
PX = 12          # pixels por metro
CELULA = 1.5

ilha = json.loads((RAIZ / "data/mapas3d/dojo_ilha.json").read_text(encoding="utf-8"))
dojo = json.loads((RAIZ / "data/dojo.json").read_text(encoding="utf-8"))
larg, prof = (c * CELULA for c in ilha["celulas"])
W, H = int(larg * PX), int(prof * PX)


def caixa(x0, z0, x1, z1):
    return [(x0 + larg / 2) * PX, (z0 + prof / 2) * PX, (x1 + larg / 2) * PX, (z1 + prof / 2) * PX]


def ruido(passo, semente):
    g = np.random.default_rng(semente).integers(0, 256, (int(prof / passo) + 3, int(larg / passo) + 3), dtype=np.uint8)
    return np.asarray(Image.fromarray(g).resize((W, H), Image.BICUBIC), np.float32) / 255


trilha = Image.new("L", (W, H), 0)
d = ImageDraw.Draw(trilha)
xs = [a["x"] / 24 for a in dojo["alvos"]]
zs = [a["y"] / 24 for a in dojo["alvos"]]
d.rounded_rectangle(caixa(min(xs) - 2.2, min(zs) - 2.2, max(xs) + 2.2, max(zs) + 2.2), 2 * PX, fill=255)
fx = [dojo["carga_suprema"], dojo["recarga"], *dojo["buffs"]["pontos"]]
bx, bz = [b["x"] / 24 for b in fx], [b["y"] / 24 for b in fx]
d.rounded_rectangle(caixa(min(bx) - 2.2, min(bz) - 1.7, max(bx) + 2.2, max(bz) + 1.7), 1.6 * PX, fill=255)
s = dojo["simulador"]
ax, az = s["plataforma_x"] / 24, s["plataforma_y"] / 24
d.ellipse(caixa(ax - 3.4, az - 2.9, ax + 3.4, az + 2.9), fill=255)
d.rectangle(caixa(-1.7, -prof / 2 + 3, 1.7, max(bz)), fill=255)            # do portão até os buffs
r = np.asarray(trilha.filter(ImageFilter.GaussianBlur(0.45 * PX)), np.float32) / 255
r = np.clip(r + (ruido(0.9, 3) - 0.5) * 0.5 * (r > 0.02) * (r < 0.98), 0, 1)   # beirada gasta, sem linha reta

sombra = Image.new("L", (W, H), 0)
d = ImageDraw.Draw(sombra)
for _, peca, x, z, giro, esc in ilha["enfeites"]:
    if peca == "tufo":
        continue
    a, b = {"muro_6": (3.1, 0.9), "ruina_baixa_4": (2.1, 0.7), "arco_ruina": (3.0, 0.9)}.get(peca, (1.2, 1.2))
    if giro % 180:
        a, b = b, a
    d.ellipse(caixa(x - a * esc - 0.4, z - b * esc - 0.2, x + a * esc + 0.4, z + b * esc + 0.6), fill=210)
b = np.asarray(sombra.filter(ImageFilter.GaussianBlur(0.4 * PX)), np.float32) / 255
g = np.clip(0.30 + 0.45 * ruido(6.0, 8) + 0.15 * ruido(2.2, 9), 0, 1)

saida = RAIZ / "assets/arena3d/dojo_pintura.png"
Image.fromarray((np.dstack([r, g, b]) * 255).astype(np.uint8)).save(saida)
print("gravei", saida.relative_to(RAIZ), (W, H))
